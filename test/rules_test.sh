#!/usr/bin/env bash
# The root rules tell agents in a worktree to run git as plain single commands,
# which worktree-isolated sessions can verify stay inside the worktree.
# Usage: test/rules_test.sh
# shellcheck disable=SC2016 # its patterns are literal shell fragments
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
rules="$here/../rules/AGENTS.md"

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

git_rules="$(awk '/^## Git in worktrees/{on=1; next} /^## /{on=0} on' "$rules")"
check "the Git in worktrees rule asks for plain git -C commands" "yes" \
  "$(grep -qF "**In a worktree, run each git command on its own, as \`git -C <worktree> …\`.**" <<<"$git_rules" && echo yes || echo no)"
check "the Git in worktrees rule names the forms that get refused" "yes" \
  "$(grep -qF "No \`cd … &&\`, pipes, subshells or loops around git" <<<"$git_rules" && echo yes || echo no)"
check "the Git in worktrees section comes just before Pull request review" "## Pull request review" \
  "$(awk '/^## /{if (prev == "## Git in worktrees") {print; exit} prev=$0}' "$rules")"

# Skills follow the rule: no snippet pipes git -C into anything or runs it in a loop.
root="$here/.."
check "no skill or shared snippet pipes or loops git -C" "" \
  "$(grep -rnE --include='*.md' 'git -C [^`|]*\|([^|]|$)|(^|[^[:alnum:]])(do|while|for|xargs)[[:space:]][^`]*git -C' \
    "$root/skills" "$root/shared" || true)"
check "lens inputs copy the base rules with the base-rules script" "yes" \
  "$(grep -qF 'scripts/base-rules" "<worktree>" "origin/<default-branch>" "$in/base-rules"' "$root/shared/lens-inputs.md" && echo yes || echo no)"
check "review-pr copies the base rules with the base-rules script" "yes" \
  "$(grep -qF 'scripts/base-rules" "<scratch>/pr-<pr>" "origin/$base" "$in/base-rules"' "$root/skills/review-pr/SKILL.md" && echo yes || echo no)"

echo "$passes passed, $failures failed"
[ "$failures" -eq 0 ]
