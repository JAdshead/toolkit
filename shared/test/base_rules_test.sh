#!/usr/bin/env bash
# Tests for base-rules: it copies the project's rules files, as they stand on
# the given ref, into a folder, and nothing else.
# Usage: base_rules_test.sh
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
base_rules="$here/../base-rules"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
export GIT_AUTHOR_NAME=Tester GIT_AUTHOR_EMAIL=t@example.com GIT_COMMITTER_NAME=Tester GIT_COMMITTER_EMAIL=t@example.com

failures=0
passes=0

check() {
  local name="$1" expected="$2" actual="$3"
  if [ "$expected" = "$actual" ]; then
    passes=$((passes + 1))
  else
    failures=$((failures + 1))
    printf 'FAIL %s\n  expected: %s\n  actual:   %s\n' "$name" "$expected" "$actual"
  fi
}
listing() { (cd "$1" && find . -type f | sort | tr '\n' ' '); }

repo="$work/repo"
git init -q -b main "$repo"
mkdir -p "$repo/.github/workflows" "$repo/docs"
echo "base agents" > "$repo/AGENTS.md"
echo "base contributing" > "$repo/CONTRIBUTING.md"
echo "on: push" > "$repo/.github/workflows/ci.yml"
echo "nested" > "$repo/docs/AGENTS.md"
echo "readme" > "$repo/README.md"
git -C "$repo" add -A
git -C "$repo" commit -q -m base
git -C "$repo" branch base
echo "head agents" > "$repo/AGENTS.md"
echo "head claude" > "$repo/CLAUDE.md"
git -C "$repo" add -A
git -C "$repo" commit -q -m head

"$base_rules" "$repo" base "$work/out"
check "exits 0" "0" "$?"
check "copies only the rules files on the ref" "./.github/workflows/ci.yml ./AGENTS.md ./CONTRIBUTING.md " "$(listing "$work/out")"
check "copies them as they stand on the ref, not the checkout" "base agents" "$(cat "$work/out/AGENTS.md")"
check "copies workflow files whole" "on: push" "$(cat "$work/out/.github/workflows/ci.yml")"

"$base_rules" "$repo" main "$work/head"
check "reads a different ref" "head claude" "$(cat "$work/head/CLAUDE.md")"

git init -q -b main "$work/bare-rules"
echo "readme" > "$work/bare-rules/README.md"
git -C "$work/bare-rules" add -A
git -C "$work/bare-rules" commit -q -m only
"$base_rules" "$work/bare-rules" main "$work/none"
check "a repo with no rules files gives an empty folder" "0|yes|" "$?|$([ -d "$work/none" ] && echo yes || echo no)|$(listing "$work/none")"

if "$base_rules" "$repo" no-such-ref "$work/bad" 2>/dev/null; then failed=no; else failed=yes; fi
check "fails on a ref that doesn't exist" "yes" "$failed"

"$base_rules" "$repo" 2>/dev/null
check "fails with usage on missing arguments" "2" "$?"

echo "$passes passed, $failures failed"
[ "$failures" -eq 0 ]
