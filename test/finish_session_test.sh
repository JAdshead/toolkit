#!/usr/bin/env bash
# The finish-session skill cleans up after a session's last merge: it removes
# every merged branch and its worktree, subagent worktrees included, and keeps
# anything that may still hold work. The Finishing rule and ship-pr hand off
# to it.
# Usage: test/finish_session_test.sh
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
says() { if grep -qiF -- "$2" <<<"$1"; then echo yes; else echo no; fi; }

skill="$root/skills/finish-session/SKILL.md"
ship="$root/skills/ship-pr/SKILL.md"
rules="$root/rules/AGENTS.md"

check "the finish-session skill exists" "yes" "$([ -f "$skill" ] && echo yes || echo no)"

# Finding candidates: prune first, and prove a squash merge rather than
# trusting git branch --merged or a gone upstream.
check "it fetches with prune first" "yes" "$(has "$skill" "fetch --prune")"
check "it finds branches whose upstream is gone" "yes" "$(has "$skill" "[gone]")"
check "it confirms a squash merge with gh" "yes" "$(has "$skill" "gh pr list --head <branch> --state merged")"
check "a merged PR counts only if it covers the branch tip" "yes" "$(has "$skill" "headRefOid")"
check "without a merged PR, it checks the branch adds nothing to the default branch" "yes" "$(has "$skill" "merge-tree --write-tree origin/<default> <branch>")"
check "an unproven gone branch needs a decision, not deletion" "yes" "$(has "$skill" "needs a decision")"
check "it looks at every worktree, subagent ones included" "yes|yes" \
  "$(has "$skill" "worktree list --porcelain")|$(has "$skill" "subagent")"

# What it never removes.
check "it keeps the worktree it runs in and its branch" "yes" "$(has "$skill" "The worktree this session is running in, and its branch")"
check "it keeps worktrees with uncommitted or untracked changes" "yes" "$(has "$skill" "uncommitted or untracked")"
check "it never forces a worktree removal" "yes" "$(has "$skill" "never \`--force\`")"
check "it keeps worktrees a live session is using" "yes" "$(has "$skill" "live session")"
check "it lists sessions when it can" "yes" "$(has "$skill" "list sessions")"
check "otherwise it keeps worktrees changed in the last hour" "yes" "$(has "$skill" "-mmin -60")"
check "a lock held by a running process keeps the worktree" "yes" "$(has "$skill" "locked")"
# Step 3 deletes nothing step 2 did not prove merged, and a squash-merged
# branch always has commits on no remote, so that check only informs.
step3fs="$(awk '/^## 3\. Keep/{on=1; next} /^## /{on=0} on' "$skill")"
step4fs="$(awk '/^## 4\. Confirm/{on=1; next} /^## /{on=0} on' "$skill")"
check "commits on no remote are reported, not a keep rule that keeps nothing" "no|yes" \
  "$(says "$step3fs" "on no remote")|$(says "$step4fs" "commits on no remote")"
check "it keeps a branch an open PR is based on" "yes" "$(has "$skill" "gh pr list --base <branch> --state open")"
check "only worktrees this session made skip the live-session checks" "yes" "$(has "$skill" "worktrees this session made, itself or through subagents that have finished")"
check "a subagent leaves it to its parent" "yes" "$(has "$skill" "a subagent leaves it to its parent")"
check "it waits while another PR or worktree of the session is in progress" "yes" \
  "$(has "$skill" "when no other PR or worktree in this session is still in progress")"
check "its description says ship-pr runs it after the session's last merge" "yes|no" \
  "$(has "$skill" "Run by ship-pr once after the session's last merge")|$(has "$skill" "Run by ship-pr once after several PRs merge")"
check "it never deletes the default branch" "yes" "$(has "$skill" "the default branch itself")"

# Confirmation, then the cleanup and the main checkout.
check "it shows what goes and what stays, then asks once" "yes" "$(has "$skill" "one confirmation")"
check "unattended, it removes only what it proved merged" "yes" "$(has "$skill" "Unattended")"
step5fs="$(awk '/^## 5\. Remove/{on=1; next} /^## /{on=0} on' "$skill")"
check "it deletes a remote branch only when a merged PR's head covers it" "yes|no" \
  "$(says "$step5fs" "a merged PR's \`headRefOid\` is the tip of \`origin/<branch>\` or has it as an ancestor")|$(says "$step5fs" "passes a step 2 check")"
check "it deletes the remote of every merged branch it created or pushed, its own included" "yes|no" \
  "$(says "$step5fs" "For each branch this session created or pushed (the one it runs on included, though its local branch stays)")|$(says "$step5fs" "whose local branch stays:")"
# A merge proves the commits are safe, not that the shared branch is done
# with: a git-flow develop merged through a release PR passes step 2 too.
check "it deletes only the remotes of branches this session created or pushed" "yes|yes" \
  "$(says "$step5fs" "Delete a remote branch only if this session created or pushed it")|$(says "$step5fs" "never the remote of any other branch, even a merged one")"
check "branch -D is not followed by a remote delete for every branch that goes" "no" \
  "$(says "$step5fs" "branch -D <branch>\`, and if")"
check "it never deletes the remote of a branch an open PR is based on" "yes" \
  "$(says "$step5fs" "no open PR is based on it")"
check "it prunes worktree records" "yes" "$(has "$skill" "worktree prune")"
check "it fast-forwards a clean main checkout on the default branch" "yes" "$(has "$skill" "pull --ff-only")"
check "it offers to archive the session" "yes" "$(has "$skill" "archive")"
check "git runs as plain single commands" "yes" "$(has "$skill" "git -C <path>")"

# Wiring. ship-pr cleans up only its own PR after each merge; the sweep runs
# once, after the session's last merge, so it never removes a worktree that
# another group of the session still needs.
step4="$(awk '/^4\. \*\*Clean up\.\*\*/{on=1} /^5\. /{on=0} on' "$ship")"
check "ship-pr's step 4 runs finish-session once, only outside a subagent with nothing else in progress" "yes|yes|yes" \
  "$(says "$step4" "if you are not running as a subagent and this session has no other PR or worktree still in progress, run the \`finish-session\` skill once, without its archive offer")|$(says "$step4" "not running as a subagent")|$(says "$step4" "no other PR or worktree still in progress")"
check "ship-pr's step 4 updates the main checkout itself only when finish-session does not" "yes" \
  "$(says "$step4" "which also updates the main checkout. Otherwise, unless the caller says to skip it, update the main checkout")"
check "ship-pr's step 4 deletes its own PR's branch, local and remote" "yes|yes" \
  "$(says "$step4" "git branch -D <branch>")|$(says "$step4" "git push origin --delete <branch>")"
check "ship-pr's step 4 keeps a dirty worktree and the one this session runs in" "yes|yes" \
  "$(says "$step4" "leave it and its local branch")|$(says "$step4" "If this session is running inside that worktree")"
check "ship-pr's step 4 keeps a fork PR's worktree this session runs in" "yes" "$(says "$step4" "unless this session runs in it")"
step5="$(awk '/^5\. \*\*Report\*\*/{on=1} /^## /{on=0} on' "$ship")"
check "ship-pr reports what cleanup did, not a fixed claim" "yes|no" \
  "$(says "$step5" "cleanup: <")|$(says "$step5" "branch and worktree removed; default branch updated")"
check "ship-pr offers to archive only once, after its other offers" "1|archive" \
  "$(grep -ci "archive" <<<"$step5")|$(grep -io "archive\|ELSEWHERE findings" <<<"$step5" | tail -n 1)"
several="$(awk '/^## Several PRs/{on=1; next} /^## /{on=0} on' "$ship")"
check "the several-PR run sweeps once with finish-session, after all its PRs, and offers archive last" "yes|yes|archive" \
  "$(says "$several" "run the \`finish-session\` skill once, without its archive offer")|$(says "$several" "no other PR or worktree still in progress")|$(grep -io "archive\|validate-issues" <<<"$several" | tail -n 1)"

finishing="$(awk '/^## Finishing/{on=1; next} /^## /{on=0} on' "$rules")"
check "the Finishing rule names finish-session" "yes" "$(says "$finishing" "run the \`finish-session\` skill before reporting done")"
check "the rule says it removes subagent worktrees and keeps the current one" "yes" \
  "$(says "$finishing" "removes worktrees your subagents made, and keeps the one you are running in")"

# toolkit init copies the rules into projects that may not have the skills.
check "the Finishing rule says what cleanup means without the skill" "yes" \
  "$(says "$finishing" "or, without it, delete the session's merged branches (local and remote) and their worktrees, except the one you are running in, and fast-forward the main checkout if it is clean and on the default branch")"

check "the README lists finish-session" "yes" "$(has "$root/README.md" "| \`finish-session\` |")"

echo "$passes passed, $failures failed"
[ "$failures" -eq 0 ]
