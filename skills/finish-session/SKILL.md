---
name: finish-session
description: Clean up at the end of a session, after its last pull request merges. Removes every local branch that is merged or whose remote was deleted after a merge, with its worktree, including worktrees subagents made; keeps the worktree the session runs in, anything with uncommitted work, and anything a live session is using. Proves squash merges through the merged PR or the tree before deleting. Then fast-forwards the main checkout and offers to archive the session. Run by ship-pr once after the session's last merge, and by the Finishing rule. Use when the user says clean up, finish the session, prune branches or worktrees, or after a session's last merge.
license: MIT
metadata:
  tags: git worktree branch cleanup
---

# Finish Session

Remove every branch and worktree that is merged, and nothing that may still hold work.

A squash merge leaves the branch's commits off the default branch, so `git branch --merged` misses most merged branches, and a branch whose remote was deleted is not proof of a merge. Delete only what step 2 proves merged. Run git as plain single commands (`git -C <path> …`), with no `cd &&` chains or pipes around git. `<repo>` is the main checkout: the first entry of `git worktree list`. Run it once, from the session that started the work, when no other PR or worktree in this session is still in progress; a subagent leaves it to its parent.

## 1. Fetch

`git -C <repo> fetch --prune`. The default branch is `gh repo view --json defaultBranchRef -q .defaultBranchRef.name`, else what `git -C <repo> symbolic-ref refs/remotes/origin/HEAD` names.

## 2. Find what is merged

List local branches with `git -C <repo> for-each-ref --format='%(refname:short) %(upstream:short) %(upstream:track)' refs/heads`; `[gone]` means the remote branch was deleted. List worktrees with `git -C <repo> worktree list --porcelain`: every one, including those subagents made under the repo's worktree folder (for example `.claude/worktrees/agent-<hex>`), detached ones and ones on branches with no upstream.

A branch other than the default branch is **merged** when one of these holds:

- its tip is on the default branch: `git -C <repo> merge-base --is-ancestor <branch> origin/<default>` exits 0;
- it has a merged PR that covers its tip: `gh pr list --head <branch> --state merged --json number,headRefOid` returns a PR whose `headRefOid` is the tip or has the tip as an ancestor (a branch with commits after its PR merged is not covered);
- merging it would change nothing: the first line of `git -C <repo> merge-tree --write-tree origin/<default> <branch>` equals `git -C <repo> rev-parse origin/<default>^{tree}`.

A detached worktree is merged when its `HEAD` passes the first or third check. A `[gone]` branch that passes none **needs a decision**: list it, never delete it.

## 3. Keep what may hold work

These stay, whatever step 2 found. Say why for each.

- **The worktree this session is running in, and its branch** (`git rev-parse --show-toplevel` from your working directory), and the main checkout, which is never removed.
- **A worktree with uncommitted or untracked changes**: `git -C <path> status --porcelain` prints anything.
- **A worktree a live session may be using.** Keep any worktree a running session works in, if your agent can list sessions; any worktree `locked` by a process that is still running (`ps -p <pid>` from the lock reason); and any with a file changed in the last hour (`find <path> -mmin -60 -print -quit` prints a path), saying that is why, since a session's scratch worktrees don't show in a session list. The one exception: worktrees this session made, itself or through subagents that have finished, are not in use by anyone else, whatever their lock or age.
- **A branch with commits on no remote** (`git -C <repo> log <branch> --not --remotes --oneline` prints anything), unless step 2 proved it merged: a squash merge leaves the branch's own commits on no remote, and the merged PR or the tree check is what shows they are safe.
- **A branch an open PR is based on** (`gh pr list --base <branch> --state open` lists one): deleting it would close or retarget that PR.
- **The default branch itself**, and any branch checked out in a worktree that stays.

## 4. Confirm

Show one list: what goes (each branch and worktree, with the check that proved it merged), what stays and why, and what needs a decision. When the user is present, ask for one confirmation before removing anything. **Unattended**, remove only what step 2 proved merged and step 3 did not keep, and report the rest.

## 5. Remove

For each worktree that goes: `git -C <repo> worktree unlock <path>` if it is locked (its lock is stale or its subagent finished), then `git -C <repo> worktree remove <path>`, never `--force`; if git refuses, keep it and say why. Then for each branch that goes: `git -C <repo> branch -D <branch>`. Delete a remote branch only if this session created or pushed it, never the remote of any other branch, even a merged one: leave those to the repo's auto-delete. For each of the session's own branches, including the one it runs on, whose local branch stays: when step 2 proved it merged, no open PR is based on it, `origin/<branch>` still exists, and a merged PR's `headRefOid` is the tip of `origin/<branch>` or has it as an ancestor, run `git -C <repo> push origin --delete <branch>` (already gone is fine). Finish with `git -C <repo> worktree prune`.

## 6. Update the main checkout

If `git -C <repo> status --porcelain` prints nothing and `git -C <repo> branch --show-current` is the default branch, run `git -C <repo> pull --ff-only`. Otherwise leave it and say why (uncommitted changes, another branch checked out, or a pull that would not fast-forward).

## 7. Report

One line each: removed (branches and worktrees), kept with the reason, needs a decision, and whether the main checkout was updated. Then offer to archive the session if your agent can.
