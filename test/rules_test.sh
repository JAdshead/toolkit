#!/usr/bin/env bash
# The root rules tell agents in a worktree to keep git apart from values
# computed at run time, which worktree-isolated sessions refuse, and the
# skills' snippets don't capture git's output.
# Usage: test/rules_test.sh
# shellcheck disable=SC2016 # its patterns are literal shell fragments
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
root="$here/.."
rules="$root/rules/AGENTS.md"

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
check "the Git in worktrees rule keeps git apart from run-time values" "yes" \
  "$(grep -qF '**In a worktree, keep git apart from values computed at run time.**' <<<"$git_rules" && echo yes || echo no)"
check "the Git in worktrees rule names command substitution and loop variables" "yes" \
  "$(grep -qF 'that also uses `$(…)`, backticks, or a loop or `read` variable' <<<"$git_rules" && echo yes || echo no)"
check "the Git in worktrees rule says to run git on its own and type in what it prints" "yes" \
  "$(grep -qF 'Run `git -C <worktree> …` on its own, read what it prints, and type that value into the next command.' <<<"$git_rules" && echo yes || echo no)"
check "the Git in worktrees section comes just before Pull request review" "## Pull request review" \
  "$(awk '/^## /{if (prev == "## Git in worktrees") {print; exit} prev=$0}' "$rules")"

# No skill or shared markdown captures git's output with $(git …), and no
# shell snippet in it does so with backticks. Each occurrence is its own hit.
# ship-pr's fork push is the one exception: its ref name comes from the
# contributor, so it stays in a variable rather than being typed in.
fork_push='git push "$(git config branch.pr-<n>.remote)" "HEAD:refs/heads/$ref"'
captures="$(grep -rnoF --include='*.md' '$(git' "$root/skills" "$root/shared" |
  grep -vF "$root/skills/ship-pr/SKILL.md:" || true)"
check "no skill or shared markdown captures git output with \$(git" "" "$captures"
check "ship-pr's fork push is its only \$(git" "1|1" \
  "$(grep -oF '$(git' "$root/skills/ship-pr/SKILL.md" | wc -l | tr -d ' ')|$(grep -cF "$fork_push" "$root/skills/ship-pr/SKILL.md")"
backticks="$(find "$root/skills" "$root/shared" -name '*.md' -exec awk '
  /^ *```/ { if (!on) { on = 1; shell = ($0 ~ /```(bash|sh|shell|zsh)$/) } else on = 0; next }
  on && shell && /`git[ `]/ { print FILENAME ":" FNR ": " $0 }' {} +)"
check "no skill or shared shell snippet captures git output with backticks" "" "$backticks"

check "lens inputs copy the base rules with the base-rules script" "yes" \
  "$(grep -qF 'scripts/base-rules" "<worktree>" "origin/<default-branch>" "$in/base-rules"' "$root/shared/lens-inputs.md" && echo yes || echo no)"
check "review-pr copies the base rules with the base-rules script" "yes" \
  "$(grep -qF 'scripts/base-rules" "<scratch>/pr-<pr>" "origin/<base>" "$in/base-rules"' "$root/skills/review-pr/SKILL.md" && echo yes || echo no)"

echo "$passes passed, $failures failed"
[ "$failures" -eq 0 ]
