#!/usr/bin/env bash
# tackle-issues' UX-lens selector picks UI files the way pr-media's `ui`
# does: its front-end-folder clause matches pr-media's, and it tells
# front-end JS/TS from server code.
# Usage: test/ux_selector_test.sh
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

prompts="$root/skills/tackle-issues/references/review-prompts.md"
selector="$(grep -F "UI files changed" "$prompts" | sed -E "s/.*grep -Eq '([^']*)'.*/\1/")"
pr_media_ui="$(sed -nE "s/^ui_files='([^']*)'$/\1/p" "$root/shared/pr-media")"
folder_clause() { grep -oE '(\(\^\|/\)\([a-z|]+\)|\^[a-z]+)/\.\*\\\.\([a-z|]+\)\$' <<<"$1"; }

check "review-prompts has a selector" "yes" "$([ -n "$selector" ] && echo yes || echo no)"
check "pr-media's ui_files has a front-end-folder clause" "yes" \
  "$([ -n "$(folder_clause "$pr_media_ui")" ] && echo yes || echo no)"
check "the front-end-folder clause matches pr-media's ui_files" \
  "$(folder_clause "$pr_media_ui")" "$(folder_clause "$selector")"

ui() { if grep -Eq "$selector" <<<"$1"; then echo UI; else echo "not UI"; fi; }
check "a Stimulus controller is UI" "UI" "$(ui app/javascript/controllers/x.js)"
check "a .tsx component is UI" "UI" "$(ui src/widgets/Button.tsx)"
check "server TypeScript is not UI" "not UI" "$(ui src/server/api.ts)"
check "a Rails controller is not UI" "not UI" "$(ui app/controllers/u_controller.rb)"
check "a Node server controller is not UI" "not UI" "$(ui server/controllers/auth.ts)"
check "a top-level client/ script is UI" "UI" "$(ui client/lib/menu.mjs)"
check "an API client's code is not UI" "not UI" "$(ui packages/api/src/client/http.ts)"

echo "$passes passed, $failures failed"
[ "$failures" -eq 0 ]
