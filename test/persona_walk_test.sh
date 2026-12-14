#!/usr/bin/env bash
# The persona-walk skill has a few personas, each a fresh subagent with no
# source code, try the same goals on a change or a journey, and reports one
# table of persona by goal. redesign-flow runs its walks through it and keeps
# only what is its own.
# Usage: test/persona_walk_test.sh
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
# section FILE HEADING-PREFIX: the lines under a "## " heading, up to the next one.
section() {
  [ -f "$1" ] || return 0
  awk -v h="## $2" 'index($0, h) == 1 { on = 1; next } /^## / { on = 0 } on' "$1"
}
in_section() { if section "$1" "$2" | grep -qiF -- "$3"; then echo yes; else echo no; fi; }

skill="$root/skills/persona-walk/SKILL.md"
redesign="$root/skills/redesign-flow/SKILL.md"

check "the persona-walk skill exists" "yes" "$([ -f "$skill" ] && echo yes || echo no)"

check "one persona and one goal goes to ux-goal" "yes" "$(has "$skill" "\`ux-goal\` skill instead")"
check "a walk has two to four personas" "yes" "$(in_section "$skill" "1. Frame" "two to four")"
check "personas come from the project's own file first" "yes" "$(in_section "$skill" "1. Frame" "\`PERSONAS.md\`")"
check "new personas are saved only on the user's yes" "yes" "$(in_section "$skill" "1. Frame" "offer to save")"
check "a persona is what they know and their device, not a job title" "yes" \
  "$(in_section "$skill" "1. Frame" "never by job title alone")"
check "a caller can bring more goals than three" "yes" \
  "$(in_section "$skill" "1. Frame" "one to three, unless the caller brings its own")"
check "each goal has an observable end state" "yes" "$(in_section "$skill" "1. Frame" "observable end state")"
check "a persona walking a change is not told what changed" "yes" "$(in_section "$skill" "1. Frame" "what changed")"

check "each persona is a fresh subagent with no source code" "yes" "$(in_section "$skill" "2. Walk" "never the source code")"
check "a persona never gets the diff or the pull request's text" "yes" "$(in_section "$skill" "2. Walk" "the diff")"
check "a persona gets none of the orchestrator's reasoning" "yes" "$(in_section "$skill" "2. Walk" "your reasoning")"
check "each persona gets its own browser context" "yes" "$(in_section "$skill" "2. Walk" "own browser context")"
check "the browser is sized to the persona's device" "yes" "$(in_section "$skill" "2. Walk" "persona's device")"
check "personas run one after another without separate browsers" "yes" "$(in_section "$skill" "2. Walk" "one after another")"
check "walks reuse ux-goal's give-up rule" "yes" "$(in_section "$skill" "2. Walk" "give-up rule")"
check "the persona's description replaces ux-goal's first-time line" "yes" \
  "$(in_section "$skill" "2. Walk" "in place of \"using this app for the first time\"")"
check "the persona reports an outcome, not a verdict" "yes" "$(in_section "$skill" "2. Walk" "ends each goal with the outcome")"
check "the persona is not asked for a verdict" "no" "$(in_section "$skill" "2. Walk" "ends each goal with a verdict")"
check "a tool fault is not recorded as friction" "yes" "$(in_section "$skill" "2. Walk" "tool fault")"
check "the walk never uses real credentials or personal data" "yes" \
  "$(has "$skill" "Never real credentials or personal data")"

check "the orchestrator sets the verdict" "yes" "$(in_section "$skill" "3. Report" "and set the verdict")"
check "the report is one table of persona by goal" "yes" "$(in_section "$skill" "3. Report" "persona by goal")"
check "no step reads a shortest path from the code" "yes" \
  "$(in_section "$skill" "3. Report" "no shortest path is read from the code")"
check "the report does not imply a shortest path in code" "no" \
  "$(in_section "$skill" "3. Report" "no shortest path in code to compare with")"
check "looking past what the goal needed next is friction" "yes" \
  "$(in_section "$skill" "3. Report" "looked past what the goal needed next")"
check "friction is ranked by what it cost" "yes" "$(in_section "$skill" "3. Report" "ranked by what it cost")"
check "issues are filed only through ux-goal's confirmation step" "yes" \
  "$(in_section "$skill" "3. Report" "\`ux-goal\` step 6")"

check "redesign-flow runs its walks through persona-walk" "yes" "$(in_section "$redesign" "Persona runs" "\`persona-walk\` skill")"
check "redesign-flow no longer repeats the walk's own rules" "no" "$(in_section "$redesign" "Persona runs" "own browser context")"
check "redesign-flow keeps the inventory away from personas" "yes" "$(in_section "$redesign" "Persona runs" "never the inventory")"
check "redesign-flow still compares walks with the journey of the design being walked" "yes" \
  "$(in_section "$redesign" "Persona runs" "the journey of the design being walked")"

check "ux-goal points several personas to persona-walk" "yes" \
  "$(has "$root/skills/ux-goal/SKILL.md" "\`persona-walk\` skill")"
check "the README lists persona-walk" "yes" "$(has "$root/README.md" "| \`persona-walk\` |")"
check "CI runs this test" "yes" "$(has "$root/.github/workflows/validate.yml" "test/persona_walk_test.sh")"

echo "$passes passed, $failures failed"
[ "$failures" -eq 0 ]
