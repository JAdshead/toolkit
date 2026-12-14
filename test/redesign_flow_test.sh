#!/usr/bin/env bash
# The redesign-flow skill redesigns one area of an app around what its users
# are trying to do: inventory, baseline persona walk, prototypes, a mockup on
# the real CSS, decisions, a sliced build plan, and walks on the real app.
# Usage: test/redesign_flow_test.sh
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
in_section() { if section "$skill" "$1" | grep -qiF -- "$2"; then echo yes; else echo no; fi; }

skill="$root/skills/redesign-flow/SKILL.md"
check "the redesign-flow skill exists" "yes" "$([ -f "$skill" ] && echo yes || echo no)"

check "a look-only problem goes to ui-design" "yes" "$(has "$skill" "\`ui-design\` skill instead")"
check "the frame has a persona with a lot of data" "yes" "$(in_section "1. Frame" "far more data")"
check "the frame has a persona with old data" "yes" "$(in_section "1. Frame" "oldest data")"
check "each goal has an observable end state" "yes" "$(in_section "1. Frame" "observable end state")"

check "the inventory comes before any design" "yes" "$(in_section "2. Inventory" "before designing anything")"
check "the inventory marks each capability" "yes" "$(in_section "2. Inventory" "Keep / Move / Drop")"
check "the inventory covers the ways in" "yes" "$(in_section "2. Inventory" "ways in")"
check "only the user drops a capability" "yes" "$(in_section "2. Inventory" "Only the user drops")"

check "the baseline walk can end the redesign" "yes" "$(in_section "3. Baseline" "not a redesign")"
check "prototypes differ in structure, not styling" "yes" "$(in_section "4. Prototypes" "organising idea")"
check "prototype rounds have a finite exit" "yes" "$(in_section "4. Prototypes" "three rounds")"
check "every prototype route is loaded fresh" "yes" "$(in_section "4. Prototypes" "fresh load")"
check "the old-data persona walks the prototypes too" "yes" "$(in_section "4. Prototypes" "Run every persona")"
check "the mockup uses the app's real stylesheet" "yes" "$(in_section "5. Mockup" "real stylesheet")"
check "the mockup is checked against the inventory" "yes" "$(in_section "5. Mockup" "inventory")"
check "decisions go through visual-plan" "yes" "$(in_section "6. Decisions" "\`visual-plan\`")"
check "wording is checked against the glossary" "yes" "$(in_section "6. Decisions" "glossary")"

check "the tracker gets its screenshots without a pull request" "yes" "$(in_section "7. Build plan" "drag them into the issue")"
check "each slice ships alone" "yes" "$(in_section "7. Build plan" "ships on its own")"
check "only dependent slices are stacked" "yes" "$(in_section "7. Build plan" "Stack only")"
check "the plan says what each slice removes or moves" "yes" "$(in_section "7. Build plan" "removes or moves")"
check "the real app is walked at each switch-over slice" "yes" "$(in_section "8. Build" "switch-over slice")"
check "the build uses implement and ship-pr" "yes" "$(in_section "8. Build" "\`implement\`")"
check "the final walk includes the heavy and old-data personas" "yes" "$(in_section "9. Final walk" "heavy and old included")"

check "persona runs go through the persona-walk skill" "yes" "$(in_section "Persona runs" "\`persona-walk\` skill")"
check "a persona never gets the inventory" "yes" "$(in_section "Persona runs" "never the inventory")"
check "a persona never gets the other prototypes" "yes" "$(in_section "Persona runs" "never the other prototypes")"
check "each stage keeps its own follow-up on friction" "yes" \
  "$(in_section "Persona runs" "skip \`persona-walk\`'s offer of fixes and issues")"
check "each walk writes to its own subfolder" "yes" "$(in_section "Persona runs" "one subfolder per walk")"

check "ux-goal points whole-area redesigns to redesign-flow" "yes" \
  "$(has "$root/skills/ux-goal/SKILL.md" "\`redesign-flow\` skill")"
check "the README lists redesign-flow" "yes" "$(has "$root/README.md" "| \`redesign-flow\` |")"
check "framing writes each screen's intended journey" "yes" "$(in_section "1. Frame" "Journey:")"
check "persona walks are compared with the journey of the design being walked" "yes" "$(in_section "Persona runs" "the journey of the design being walked")"
check "each prototype writes its own journey" "yes" "$(in_section "4. Prototypes" "its own journey")"
check "the mockup writes its own journey" "yes" "$(in_section "5. Mockup" "its own journey")"

echo "$passes passed, $failures failed"
[ "$failures" -eq 0 ]
