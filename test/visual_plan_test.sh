#!/usr/bin/env bash
# The visual-plan skill shows plans and decisions as visuals and clickable
# choices instead of walls of text, one decision at a time, and checks the
# plan landed with a short quiz before asking for approval.
# Usage: test/visual_plan_test.sh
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

skill="$root/skills/visual-plan/SKILL.md"
check "the visual-plan skill exists" "yes" "$([ -f "$skill" ] && echo yes || echo no)"
check "the plan's shape comes before its detail" "yes" "$(has "$skill" "shape first")"
check "what changes is shown as before and after" "yes" "$(has "$skill" "before and after")"
check "decisions are asked one at a time" "yes" "$(has "$skill" "one decision at a time")"
check "choices are clickable, not typed" "yes" "$(has "$skill" "clickable")"
check "a quiz card checks the plan landed before approval" "yes" "$(has "$skill" "quiz card")"
check "a progress map shows where we are" "yes" "$(has "$skill" "you are here")"
check "messages stay on one topic" "yes" "$(has "$skill" "one topic")"
check "a batch of like items may be confirmed together" "yes" "$(has "$skill" "may be confirmed together")"
check "the shape is often a call tree or file tree" "yes" "$(has "$skill" "call tree or file tree")"
check "what changes is shown as a diff of that shape" "yes" "$(has "$skill" "as a diff")"
check "it picks the one smallest picture" "yes" "$(has "$skill" "smallest picture")"
check "each picture sits beside the line it supports" "yes" "$(has "$skill" "beside the short line it supports")"
check "it falls back to text visuals where widgets are unavailable" "yes" "$(has "$skill" "no widget")"
check "it does not point to show-me, which agents cannot load" "no" "$(has "$skill" "show-me")"

# implement and review-pr put their decisions with real options through
# visual-plan, and leave a plain yes or no as a button (#74).
# decision FILE: the line that sends the skill's decisions to visual-plan.
decision() { [ -f "$1" ] && grep -F "decision with real options to the user through the \`visual-plan\` skill" "$1"; }
for skill in implement review-pr; do
  file="$root/skills/$skill/SKILL.md"
  check "$skill sends each decision with real options through visual-plan" "yes" \
    "$(decision "$file" >/dev/null && echo yes || echo no)"
  check "$skill leaves a plain yes or no as a button" "yes" "$(has "$file" "A plain yes or no, such as")"
done
in_decision() { decision "$1" | grep -qiF -- "$2" && echo yes || echo no; }
implement="$root/skills/implement/SKILL.md"
review="$root/skills/review-pr/SKILL.md"
check "implement names its own decisions with real options" "yes|yes|yes|yes" \
  "$(in_decision "$implement" "which issue or sub-issue")|$(in_decision "$implement" "keep fixing or stop")|$(in_decision "$implement" "closing issue reference")|$(in_decision "$implement" "still has open steps")"
# implement has no step of its own for the closing reference; Phase 4 writes
# it, so the decision points there (#96).
check "implement points its closing-reference decisions at Phase 4, where the reference is written" "yes" \
  "$(in_decision "$implement" "in Phase 4, whether to keep or change the closing issue reference or close an issue that still has open steps")"
check "review-pr names its own decisions with real options" "yes|yes|yes" \
  "$(in_decision "$review" "no-run round")|$(in_decision "$review" "a confirmed finding you think is wrong")|$(in_decision "$review" "3 rounds without MERGE")"

rules="$root/rules/AGENTS.md"
check "the shared rules send plans and decisions to visual-plan" "yes" "$(has "$rules" "\`visual-plan\` skill")"
check "the rules' quiz is limited to plans" "yes" "$(has "$rules" "quick quiz before approving a plan")"
check "the README lists visual-plan" "yes" "$(has "$root/README.md" "| \`visual-plan\` |")"

echo "$passes passed, $failures failed"
[ "$failures" -eq 0 ]
