#!/usr/bin/env bash
# The unslop skill lists numbered patterns that mark AI-written text and
# rewrites a text without them, keeping its meaning. Every skill that writes
# an issue or PR body runs it on the body before the body is shown or posted.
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
check "its frontmatter names it unslop" "yes" \
  "$([ -f "$skill" ] && grep -qx 'name: unslop' "$skill" && echo yes || echo no)"
rules="$([ -f "$skill" ] && grep -cE '^[0-9]+\. ' "$skill" || echo 0)"
check "it lists at least ten numbered rules" "yes" "$([ "$rules" -ge 10 ] && echo yes || echo no)"
check "its rule numbers are stable ids other skills can cite" "yes" "$(has "$skill" "stable ids")"
check "a removed rule leaves a gap rather than renumbering" "yes" "$(has "$skill" "leaves a gap")"
check "it rewrites the text and keeps its meaning" "yes|yes" \
  "$(has "$skill" "rewrite")|$(has "$skill" "keep its meaning")"
check "facts, links, code, numbers and issue references stay unchanged" "yes" \
  "$(has "$skill" "facts, links, code, numbers and issue references")"
check "required lines such as an attribution footer stay unchanged" "yes" "$(has "$skill" "attribution footer")"
check "it bans stock AI vocabulary" "yes|yes" "$(has "$skill" "delve")|$(has "$skill" "leverage")"
check "it credits pstack under MIT" "yes|yes" \
  "$(has "$skill" "github.com/cursor/plugins/tree/main/pstack")|$(has "$skill" "(MIT)")"
check "it carries no Cursor-specific parts" "no|no|no" \
  "$(has "$skill" ".cursor/")|$(has "$skill" "poteto")|$(has "$skill" "disable-model-invocation")"

handoff="Run the \`unslop\` skill on each body before it is shown or posted."
for s in collect-feedback tech-debt refine-issues ux-crawl implement tackle-issues review-pr ship-pr address-review; do
  check "$s runs unslop on each issue or PR body before it is shown or posted" "yes" \
    "$(has "$root/skills/$s/SKILL.md" "$handoff")"
done
check "implement runs unslop on the PR body and on the ELSEWHERE issues" "2" \
  "$(grep -cF -- "$handoff" "$root/skills/implement/SKILL.md")"
check "address-review runs unslop on both places it rewrites the PR description" "2" \
  "$(grep -cF -- "$handoff" "$root/skills/address-review/SKILL.md")"

readme="$root/README.md"
check "the README lists unslop" "yes" "$(has "$readme" "| \`unslop\` |")"
check "the README credits pstack for unslop" "yes" \
  "$(grep -iF 'unslop' "$readme" | grep -qF 'github.com/cursor/plugins/tree/main/pstack' && echo yes || echo no)"

echo "$passes passed, $failures failed"
[ "$failures" -eq 0 ]
