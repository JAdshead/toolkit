#!/usr/bin/env bash
# The claim flow in shared/issue-tracking.md keeps its safety rules, and the
# skills that use it don't restate or contradict them.
# Usage: test/claim_flow_test.sh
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
anywhere() { if grep -rqiF -- "$1" "$root/skills" "$root/shared" "$root/README.md"; then echo yes; else echo no; fi; }

tracking="$root/shared/issue-tracking.md"
implement="$root/skills/implement/SKILL.md"
setup="$root/skills/board-setup/SKILL.md"

# Status names that can't be quoted safely in the commands.
# shellcheck disable=SC2016 # the backticks are literal Markdown
for c in "\`'\`" '`"`' '`$`' 'a backtick' '`\`'; do
  check "a status name containing $c means stop and ask" "yes" "$(has "$tracking" "$c")"
done
check "an unsafe status name means stop and ask the user to rename it" "yes" "$(has "$tracking" "stop and ask the user to rename that option")"
check "the Ready role falls back to Todo on a board without Ready" "yes" "$(has "$tracking" "Ready if the board has it, else Todo")"

# Before claiming.
check "an issue someone else holds is not claimed" "yes" "$(has "$tracking" "If someone else holds it")"
check "an issue already in progress with no holder is not claimed" "yes" "$(has "$tracking" "or that it is already in progress")"
check "an issue not in Ready needs the user's yes" "yes" "$(has "$tracking" "if it isn't in Ready, ask the user")"
check "Make ready only on the user's say-so" "yes" "$(has "$tracking" "Make ready** only on the user's say-so")"
check "a crashed run's claim is released only on the user's say-so" "yes" "$(has "$tracking" "release them only on their say-so")"
check "implement leaves the hold check to the shared rule" "no" "$(has "$implement" "If someone else holds it")"

# Words that no longer fit.
check "the removed Claims: agent form doesn't come back" "no" "$(anywhere "Claims: agent")"
check "claims are not called per-run (a tackle-issues claim is per PR group)" "no" "$(anywhere "per-run claims")"
check "board-setup doesn't assert renaming keeps the option id" "no" "$(has "$setup" "keeps Todo's option id")"

echo "$passes passed, $failures failed"
[ "$failures" = 0 ]
