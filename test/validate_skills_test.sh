#!/usr/bin/env bash
# Tests for bin/validate-skills, run on a scratch tree. Usage: test/validate_skills_test.sh
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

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

long="$(head -c 1500 /dev/zero | tr '\0' x)"
limit="$(head -c 1024 /dev/zero | tr '\0' x)"

# A scratch tree holding one skill, "alpha", whose frontmatter after the
# name line is given as $1.
skill() {
  t="$work/tree"
  rm -rf "$t"
  mkdir -p "$t/bin" "$t/skills/alpha"
  cp "$here/../bin/validate-skills" "$t/bin/"
  printf -- '---\nname: alpha\n%s\n---\n\n# Alpha\n' "$1" > "$t/skills/alpha/SKILL.md"
  out="$("$t/bin/validate-skills" 2>&1)"
  rc=$?
}
says() { if grep -qF -- "$1" <<<"$out"; then echo yes; else echo no; fi; }

too_long="FAIL alpha: description is longer than 1024 characters"
missing="FAIL alpha: frontmatter has no description"

skill "description: Does a thing."
check "a one-line description passes" "0 yes" "$rc $(says "ok   alpha")"

skill "description: $long"
check "a one-line description over 1024 characters fails" "1 yes" "$rc $(says "$too_long")"

skill "description:"
check "an empty one-line description fails" "1 yes" "$rc $(says "$missing")"

skill "description: \"\""
check "an empty quoted description fails" "1 yes" "$rc $(says "$missing")"

skill "description: >
  $long"
check "a folded block description over 1024 characters fails" "1 yes" "$rc $(says "$too_long")"

skill "description: >"
check "an empty folded block description fails" "1 yes" "$rc $(says "$missing")"

skill "description: |
  $long"
check "a literal block description over 1024 characters fails" "1 yes" "$rc $(says "$too_long")"

skill "description: |-"
check "an empty literal block description with a chomping indicator fails" "1 yes" "$rc $(says "$missing")"

skill "description: >-
  Does a thing,
  over two lines.
license: MIT"
check "a short folded block description passes" "0 yes" "$rc $(says "ok   alpha")"

skill "description: >
  ${limit:0:600}
  ${limit:0:600}"
check "folded lines count together toward the limit" "1 yes" "$rc $(says "$too_long")"

skill "description: >
  ${limit:0:511}
  ${limit:0:512}"
check "a folded block description of exactly 1024 characters passes" "0 yes" "$rc $(says "ok   alpha")"

skill "description: Starts on the key line
  and wraps onto ${long}"
check "a plain description wrapped over 1024 characters fails" "1 yes" "$rc $(says "$too_long")"

skill "description: >
license: MIT"
check "a block marker followed by the next key is empty" "1 yes" "$rc $(says "$missing")"

printf '\n%d passed, %d failed\n' "$passes" "$failures"
[ "$failures" -eq 0 ]
