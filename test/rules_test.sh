#!/usr/bin/env bash
# The root rules keep comments to what the code cannot say, ask for short
# reports with just enough context, and tell agents in a worktree to keep
# git apart from values computed at run time, which worktree-isolated
# sessions refuse, and the skills' snippets don't capture git's output.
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

comment_rules="$(awk '/^## Comments/{on=1; next} /^## /{on=0} on' "$rules")"
check "the Comments rule says to make the code say it" "yes" \
  "$(grep -qF '**Make the code say it, not a comment.**' <<<"$comment_rules" && echo yes || echo no)"
check "the Comments rule keeps a comment only for a why the code can't show" "yes" \
  "$(grep -qF 'Keep a comment only for a why the code can'"'"'t show' <<<"$comment_rules" && echo yes || echo no)"
check "the Comments rule treats an excusing comment as wrong code" "yes" \
  "$(grep -qF '**A comment that excuses the code means the code is wrong.**' <<<"$comment_rules" && echo yes || echo no)"
check "the Comments rule bans TODO, FIXME and HACK notes" "yes" \
  "$(grep -qF 'No TODO, FIXME, HACK or "temporary" notes' <<<"$comment_rules" && echo yes || echo no)"
check "the Comments section comes just after Fixes" "## Comments" \
  "$(awk '/^## /{if (prev == "## Fixes") {print; exit} prev=$0}' "$rules")"

comm_rules="$(awk '/^## Communication/{on=1; next} /^## /{on=0} on' "$rules")"
check "the Communication rule says to report short with just enough context" "yes" \
  "$(grep -qF '**Report short, with just enough context.**' <<<"$comm_rules" && echo yes || echo no)"
check "the Communication rule opens a report with what it is about" "yes" \
  "$(grep -qF 'open each report with one line' <<<"$comm_rules" && echo yes || echo no)"
check "the Communication rule drops grammar and filler" "yes" \
  "$(grep -qF 'Grammar optional' <<<"$comm_rules" && echo yes || echo no)"

# No skill or shared markdown captures git's output with $(git …), and no
# shell snippet in it does so with backticks. Each occurrence is its own hit.
captures="$(grep -rnoF --include='*.md' '$(git' "$root/skills" "$root/shared" || true)"
check "no skill or shared markdown captures git output with \$(git" "" "$captures"
# ship-pr's fork push goes to the upstream gh pr checkout set, so neither the
# fork nor the contributor-chosen ref name is typed into the command.
check "ship-pr pushes a fork fix to the branch's upstream" "yes" \
  "$(grep -qF '`git -c push.default=upstream push`' "$root/skills/ship-pr/SKILL.md" && echo yes || echo no)"
# Nor does any fenced shell snippet put a git command in the same block as
# a value computed at run time: $(…), backticks, or a while-read or for-in
# loop. Each such block is one hit, named by its file and opening line.
mixed="$(find "$root/skills" "$root/shared" -name '*.md' -exec awk '
  function report() { if (git && runtime) print FILENAME ":" start }
  FNR == 1 { on = 0 }
  /^ *```/ {
    if (!on) { on = 1; shell = ($0 ~ /```(bash|sh|shell|zsh)$/); start = FNR; git = runtime = 0 }
    else { if (shell) report(); on = 0 }
    next
  }
  on && shell {
    if ($0 ~ /(^|[^A-Za-z0-9_.\/-])git[ `]/) git = 1
    if ($0 ~ /\$\(|`/ || /while .*read / || /for [A-Za-z_]+ in /) runtime = 1
  }' {} + | sed "s|^$root/||")"
check "no skill or shared shell snippet mixes git with \$(…), backticks or a loop" "" "$mixed"

check "lens inputs copy the base rules with the base-rules script" "yes" \
  "$(grep -qF 'scripts/base-rules" "<worktree>" "origin/<default-branch>" "$in/base-rules"' "$root/shared/lens-inputs.md" && echo yes || echo no)"
check "review-pr copies the base rules with the base-rules script" "yes" \
  "$(grep -qF 'scripts/base-rules" "<scratch>/pr-<pr>" "origin/<base>" "$in/base-rules"' "$root/skills/review-pr/SKILL.md" && echo yes || echo no)"

# tackle-issues names the group's worktree and branch <worktree> and
# <branch>; it no longer sets WT or BRANCH.
old_names="$(grep -rnE '\$WT|\$BRANCH|(^|[^A-Za-z_])(WT|BRANCH)=|<WT>' "$root/skills/tackle-issues" | sed "s|^$root/||" || true)"
check "tackle-issues says <worktree> and <branch>, not WT or BRANCH" "" "$old_names"

echo "$passes passed, $failures failed"
[ "$failures" -eq 0 ]
