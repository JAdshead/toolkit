#!/usr/bin/env bash
# The unslop skill rewrites issue and PR bodies to remove AI tells, and every
# skill that writes an issue or PR body hands off to it before posting (#32).
# Usage: test/unslop_test.sh
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
root="$here/.."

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
has() { if [ -f "$1" ] && grep -qiF -- "$2" "$1"; then echo yes; else echo no; fi; }

skill="$root/skills/unslop/SKILL.md"
check "the unslop skill exists" "yes" "$([ -f "$skill" ] && echo yes || echo no)"
check "its scope is issue and PR bodies" "yes" "$(has "$skill" "issue and PR bodies")"
check "commit messages are out of scope" "yes" "$(has "$skill" "not commit messages")"
check "rule numbers are stable ids other skills cite" "yes" "$(has "$skill" "stable ids")"
check "required lines such as the attribution footer stay unchanged" "yes|yes" \
  "$(has "$skill" "required lines")|$(has "$skill" "Generated with")"
check "toolkit keeps colons as connectors and parentheses" "yes" "$(has "$skill" "colons as connectors")"
check "the skill has a rule against em dashes and en dashes" "yes" "$(has "$skill" "No em dashes, en dashes")"

# The credit names pstack's link and its license together, so a stray "MIT"
# (in "omit", or the license: MIT frontmatter) can't pass for it.
credit='[pstack](https://github.com/cursor/plugins/tree/main/pstack) (MIT)'
check "the skill credits pstack under MIT" "yes" "$(has "$skill" "$credit")"
check "the README credits pstack for unslop" "yes" \
  "$(grep -F -- "$credit" "$root/README.md" | grep -qF "\`unslop\`" && echo yes || echo no)"
check "the README lists unslop" "yes" "$(has "$root/README.md" "| \`unslop\` |")"

# writes_body FILE...: a skill writes an issue or PR body when its text runs
# gh to create an issue or PR or edit a body, offers its findings as issues
# (every such skill runs validate-issues first), or offers to file an issue.
writes_body() {
  grep -qE "gh (issue|pr) create|gh pr edit|gh issue edit[^\`|]*--body|\`validate-issues\`|\b(file|filing)\b[^.]{0,40}\bas (an |GitHub )?issues?\b" "$@"
}
writers=0
for dir in "$root"/skills/*/; do
  name="$(basename "$dir")"
  # validate-issues only checks findings; its callers write the issues.
  case "$name" in unslop | validate-issues) continue ;; esac
  files=("$dir/SKILL.md")
  for ref in "$dir"/references/*.md; do [ -f "$ref" ] && files+=("$ref"); done
  writes_body "${files[@]}" || continue
  writers=$((writers + 1))
  check "$name writes an issue or PR body, so hands it to unslop" "yes" \
    "$(has "$dir/SKILL.md" "through the \`unslop\` skill")"
done
check "the check finds the skills that write issue or PR bodies" "yes" \
  "$([ "$writers" -ge 10 ] && echo yes || echo no)"

# "List the ones it drops" means validate-issues' drops; a hand-off just
# before it would make "it" read as unslop.
check "no hand-off sits before \"List the ones it drops\"" "" \
  "$(grep -lE "\`unslop\` skill[^.]*\\. List the ones it drops" "$root"/skills/*/SKILL.md)"

echo "$passes passed, $failures failed"
[ "$failures" -eq 0 ]
