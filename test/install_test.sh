#!/usr/bin/env bash
# Tests for install.sh's rules links. Claude Code gets the rules from the
# plugin's SessionStart hook, which stays silent when a repo's toolkit block
# already has them, so install.sh leaves ~/.claude/CLAUDE.md to the user.
# Usage: test/install_test.sh
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
root="$(cd "$here/.." && pwd -P)"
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

# A PATH without git or claude, so install.sh skips the network and plugin steps.
mkdir -p "$work/bin"
for tool in bash cat cmp cp date dirname basename grep ln mkdir mv readlink rm; do
  ln -s "$(command -v "$tool")" "$work/bin/$tool"
done

fresh() {
  rm -rf "${work:?}/home"
  mkdir -p "$work/home"
}
install() { HOME="$work/home" PATH="$work/bin" "$root/install.sh" >/dev/null 2>&1; }
claude_md() {
  local f="$work/home/.claude/CLAUDE.md"
  if [ -L "$f" ]; then echo "link to $(readlink "$f")"
  elif [ -e "$f" ]; then cat "$f"
  else echo absent; fi
}

fresh
install
check "the install succeeds" "0" "$(install; echo $?)"
check "a fresh install leaves ~/.claude/CLAUDE.md absent" "absent" "$(claude_md)"
check "a fresh install still links the rules for Codex" "$root/rules/AGENTS.md" \
  "$(readlink "$work/home/.codex/AGENTS.md")"
check "a fresh install still links the rules for Gemini" "$root/rules/AGENTS.md" \
  "$(readlink "$work/home/.gemini/toolkit-AGENTS.md")"

fresh
mkdir -p "$work/home/.claude"
ln -s "$root/rules/AGENTS.md" "$work/home/.claude/CLAUDE.md"
check "an install over an earlier one succeeds" "0" "$(install; echo $?)"
check "an earlier install's link to the rules is removed" "absent" "$(claude_md)"
check "removing it leaves the rules file in place" "yes" \
  "$([ -f "$root/rules/AGENTS.md" ] && echo yes || echo no)"

fresh
mkdir -p "$work/home/.claude"
ln -s "$root/rules/AGENTS.md" "$work/home/.claude/CLAUDE.md"
printf 'from before the toolkit\n' > "$work/home/.claude/CLAUDE.md.bak.20250101000000"
out="$(HOME="$work/home" PATH="$work/bin" "$root/install.sh" 2>&1)"
check "removing the link names the backup an earlier install made" "yes" \
  "$(grep -qF 'CLAUDE.md.bak.20250101000000' <<<"$out" && echo yes || echo no)"
check "the backup is left where it is" "from before the toolkit" \
  "$(cat "$work/home/.claude/CLAUDE.md.bak.20250101000000")"

fresh
mkdir -p "$work/home/.claude"
printf 'my own rules\n' > "$work/home/.claude/CLAUDE.md"
install
check "a CLAUDE.md of the user's own is kept" "my own rules" "$(claude_md)"
check "and not backed up" "" "$(cd "$work/home/.claude" && ls -- *.bak.* 2>/dev/null)"

fresh
mkdir -p "$work/home/.claude" "$work/other"
printf 'elsewhere\n' > "$work/other/notes.md"
ln -s "$work/other/notes.md" "$work/home/.claude/CLAUDE.md"
install
check "a link of the user's own to another file is kept" "link to $work/other/notes.md" "$(claude_md)"

printf '%d passed, %d failed\n' "$passes" "$failures"
[ "$failures" -eq 0 ]
