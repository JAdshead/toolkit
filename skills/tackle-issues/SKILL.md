---
name: tackle-issues
description: Work through a batch of open GitHub issues end to end. Picks the top three when no filter is given, or selects by a filter, groups related ones into coherent pull requests, implements each group in its own git worktree, and offers a fresh session per group where the agent can start them, runs parallel specialist code reviews with a finite fix loop, verifies every subagent's output, and asks before pushing or merging anything. Use when the user asks to "tackle issues", "work through issues", "process GitHub issues", "batch implement issues" or "clear the backlog", or asks what to work on next or for the top three issues. Accepts an optional focus filter such as "calendar bugs", "P1 enhancements" or "tech-debt", `all` for every open issue, and --resume to continue interrupted work.
license: MIT
metadata:
  tags: github issues pull-requests worktrees code-review automation
---

# Tackle Issues

Take a set of open GitHub issues from "open" to "pull request ready for a human", one coherent PR per group of related issues, with each group isolated in its own git worktree and reviewed by specialist reviewers before anything leaves the machine.

## Principles

- **The orchestrator stays lean.** It selects, groups, delegates, verifies and asks. Heavy work (implementing, reviewing, fixing) goes to subagents when the agent supports them.
- **Sequential within a group, isolated across groups.** Issues in one PR are implemented one after another on the same branch. Each group has its own worktree, so separate runs (or separate terminals) never touch the same files.
- **Claim before you build.** Issues are claimed as soon as the user confirms the grouping, or, with one session per group, by each session before it builds, so a second run does not pick them up.
- **Follow the repo's issue-tracking mode.** Simple (plain issues and labels) or project (a GitHub Project board). Find work, Claim, In review, Done and Release are the mode's operations from `references/issue-tracking.md`; settle the mode in Phase 0 from `references/issue-tracking-mode.md`. With Agent claims, those operations go through `scripts/board` under one agent id per PR group.
- **Trust, but verify.** Every subagent report is checked against `git log` and `git diff` before it counts as done.
- **Reviews end.** The review loop has a fixed exit rule, not "until nobody has anything to say".
- **Nothing is pushed, opened, merged or closed without the user's go-ahead.** Ask it once per PR group, for everything that group still needs (Phase 6), never one question at a time.
- **After a compaction, re-read this SKILL.md before the next phase.** A summary drops the rules that keep a run short.

## Portability

This skill works in any coding agent that can run shell commands and `gh` (Claude Code, Codex CLI, Gemini CLI and others).

- **Subagents:** where it says "spawn a subagent", use your agent's parallel subagent or task tool if it has one (for example the `Agent`/`Task` tool in Claude Code). If your agent does not support subagents, do the same work yourself, sequentially, following the same prompt.
- **Worktrees:** if your agent supports working in separate git worktrees, use one per PR group. If it cannot change directory between worktrees, process groups one at a time on separate branches in the main checkout instead.
- **Asking the user:** use your agent's question tool if it has one; otherwise ask in plain text and wait.

## Prerequisites

- `gh` installed and authenticated (`gh auth status`).
- A clean working tree (`git status --porcelain` prints nothing).

## Arguments

- `tackle issues` with no filter: the top three open, unassigned, implementable issues (Phase 1 picks them).
- `tackle issues all`: every open, unassigned, implementable issue.
- `tackle issues <focus>`: filter by label or text, e.g. `calendar bugs`, `P1 enhancements`, `tech-debt test quality`.
- `tackle issues --resume`: continue interrupted work (see Resume).

## Phase 0: Learn the project

Before touching any issue, read how this project wants work done. Look at, in order: `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `CONTRIBUTING.md`, `README`, and the CI config (`.github/workflows/`, `.gitlab-ci.yml`, etc.).

Record:
- **Issue-tracking mode**: simple or project, settled with `references/issue-tracking-mode.md`, and in project mode the board, its claim style and its Status names.
- **Verify command** (`VERIFY_CMD`): the lint and test commands the project or CI actually runs, in their parallel form if the project has one. It runs once per group, in Phase 6. See `references/subagent-templates.md` for detection when nothing is documented.
- **Fast check command** (`FAST_CMD`): the project's lint plus affected-tests command, the one it runs before a push (for example a pre-push hook's `bin/test-fast`). Subagents run this, never the full suite. If the project has none, `FAST_CMD` is the linter plus the test files the change touches.
- **Conventions**: commit message style, branch naming, test standards, comment rules, design system or UI guide, files never to edit.
- **Domain reviewers**: any area the project's docs treat as high-risk (payments, auth, data migrations, privacy, legal copy). These become extra reviewers in Phase 5.

Pass these to every implementation and fix subagent (the CI-analysis subagent and `pr-media` capture need none of them). Lens reviewers read the project's rules from `base-rules/` instead, as `references/lens-inputs.md` sets up; a rule that lives anywhere else and a lens must apply goes in a domain lens's prompt. Project rules override the defaults in this skill.

## Phase 1: Discover and filter issues

Run in parallel:

```bash
git status --porcelain
gh auth status
```

and the mode's Find work operation.

Stop with a clear message if the tree is dirty, `gh` is not authenticated, or nothing matches.

With a focus filter:
1. **Label match**: any argument that matches a label name (case-insensitive) becomes `gh issue list --label "<label>"`.
2. **Text search**: remaining arguments become `gh issue list --search "<term>"`.
3. **Union** the results, deduplicated by number.
4. **Project mode:** keep only issues the mode's Find work also returned, so a focus can't pull in Backlog items.

Exclude:
- issues with any assignee (claimed);
- issues already claimed or in progress under the mode's rules;
- tracking issues (titles starting `Epic:`, labelled `epic`/`tracking`, or parents with open sub-issues, whose sub-issues are the work);
- issues that an open pull request or a live session already covers: check `gh pr list`, and your agent's list of sessions if it has one;
- issues that need a decision rather than code (questions, open design discussions). List these separately so the user can see why they were skipped.

### Pick the top three

With no focus filter and no `all`, do not take everything: rank what is left and keep three.

1. What the board's priority or the labels mark most urgent.
2. Then what hurts users now or blocks other issues, before polish.
3. Then the oldest.

## Phase 2: Group into pull requests

**Group together** issues that share a feature area or module, touch the same files, or are small related fixes that read well as one change.

**Keep apart** issues that are unrelated, carry different risk (a risky migration next to a safe copy fix), are large on their own (roughly 500+ changed lines), or need different reviewers.

Sub-issues of one parent usually make one group; don't mix sub-issues of different parents in one PR.

Show every issue in plain words, never a number and title alone, and after a pick name the next two in line so the user can swap one in.

Order groups so independent, low-risk ones come first. With Agent claims, flag any group whose Area is already busy in another run (`scripts/board ... busy`) and suggest leaving it for later unless the user says otherwise. Present the plan and wait for confirmation:

```
## Proposed PR grouping

### PR 1: <theme>
- #<n>: <title>
  <plain words: what it is, who it hurts, and after a pick why it made the top three>
- #<n>: <title>
  <plain words: ...>
Why together: same module / related fix

### PR 2: <theme>
- #<n>: <title>
  <plain words: ...>
Why alone: higher risk, touches the data model

Next in line: #<n> (<plain words>), #<n> (<plain words>)
Skipped: #<n> (needs a product decision), #<n> (epic)

Proceed with this grouping?
```

## One session per group

A long batch runs one context out, and one stuck group holds up the rest. Where your agent can start separate sessions (Claude Code's desktop app can), offer one session per group at the Phase 2 confirmation whenever there is more than one group, and take it as given when the user asked for fresh sessions.

On a yes, start one session per group, three at most. Give each a brief that stands on its own:

- the project in two lines, and what Phase 0 recorded
- the group's slug and issues: number, title, and each in a sentence of plain words
- what to run: for one issue, the `implement` skill on it; for several, this skill from Phase 3 for that one group, already confirmed
- the sibling groups and their issues, so it leaves their work alone

Each session claims its own issues and asks the user for its own go-aheads. Report the sessions started, one line each, and any group not started, for the user to run next, then stop: Phases 3 to 8 do not run here.

## Phase 3: Claim issues and create worktrees

Right after the user confirms, claim every issue in every selected group with the mode's Claim operation. With Agent claims, claim each group in one call under its own agent id (`issues/<group-slug>@$(hostname -s)`). If a group's claim fails, drop that group, tell the user why, and carry on with the rest.

Then one worktree per group, branched from an up-to-date default branch. `<repo>` is the last part of the path `git rev-parse --show-toplevel` prints; run that on its own and type it in, since a worktree-isolated session refuses git beside `$(…)`:

```bash
git fetch origin
git rev-parse --show-toplevel
```

```bash
mkdir -p "$HOME/.worktrees/<repo>/issues"
git worktree add "$HOME/.worktrees/<repo>/issues/<group-slug>" -b "issues/<group-slug>" origin/<default-branch>
```

Below, `<worktree>` is that group's worktree, `$HOME/.worktrees/<repo>/issues/<group-slug>`, and `<branch>` its branch, `issues/<group-slug>`. If the worktree or branch already exists, ask: resume or recreate. Use the project's branch naming if it has one. Some projects need per-worktree setup (install dependencies, build assets, a separate test database so parallel runs do not collide); follow the project's docs. Details in `references/subagent-templates.md`.

## Phase 4: Implement (per group)

For each issue in the group, in order, spawn an **implementation subagent** on the session model (template in `references/subagent-templates.md`). It works only inside the group's worktree, writes a failing test first (or a named exception's failing check), implements, runs the fast check command and its own tests, checks the real thing, and commits.

**After every subagent returns, verify its work yourself:**

```bash
git -C "<worktree>" status --porcelain                 # anything left uncommitted?
git -C "<worktree>" log --oneline origin/<default>..HEAD   # the commits you expect, no extras
git -C "<worktree>" diff --stat origin/<default>...HEAD    # only files in scope
```

Watch for: files outside the issue's scope, extra migrations or config changes, unrelated refactors, a claimed "PASS" with no test run, uncommitted changes, or no commit at all. If the report and the repository disagree, the repository wins: fix it or send the subagent back with the specific problem.

On failure, ask the user whether to skip the issue (unclaim it) or stop the group.

## Phase 5: Review loop (per group, before pushing)

Spawn one fresh reviewer per lens in parallel, through the lenses in `references/lenses.md`, the same brief `review-pr` uses. Build their inputs, prompt them and tag their reports as `references/lens-inputs.md` says, with `<slug>` the group's slug and `<worktree>` the group's worktree. Which lenses run, and how domain reviewers and large diffs are handled, is in `references/review-prompts.md`:

| Lens | When |
|---|---|
| Correctness, Security, Tests, Simplicity | always |
| UX | only if UI files changed |
| Domain (`domain-<name>`) | when the diff touches an area the project's docs treat as high-risk (Phase 0) |

The reports land in `<scratch>/<group-slug>-lens/<lens>.md`, each starting `Reviewed: <sha>`. Phase 6 hands these to `review-pr`, so the branch's head isn't lens-reviewed twice. A P3 fix round moves the head, so after one the reports no longer match it and `review-pr` runs its own lenses.

Severities are the lens brief's: **P1**, **P2** and **UNTRUE** (a comment, doc, UI string or PR text that misdescribes the behaviour) block; **P3** (worth fixing in this PR, including a problem that was already there in the code it touches) and **ELSEWHERE** (a real bug in code the group does not touch and is not about) never do.

**Exit rule.** The loop ends when a round returns no P1, no P2 and nothing untrue. Then:
- take every outstanding P3 from all rounds, and drop those not worth doing now. Fix the rest in one fix round, verified as in Phase 4, with no new review round for them here (`review-pr` reviews the branch's head in Phase 6);
- never file P3s as an issue. The only issue this loop files is for an ELSEWHERE finding that the `validate-issues` skill marks FILE: validate them all now, draft an issue for each that passes, and file it only on the Phase 6 go-ahead;
- do not keep iterating on P3s.

**Fix rounds.** If any P1/P2 or untrue finding remains: show the findings grouped by reviewer, spawn a **fix subagent** on the session model with only those findings, verify its commits as in Phase 4, then re-run only the reviewers that raised them. Before each fix round, check for a shared root cause: if several findings come from one mistake, fix the cause, not each symptom.

**Cap.** After 3 fix rounds with P1/P2 findings still open, stop and ask the user: keep going, push with the known issues listed in the PR, or abandon the group. Escalate immediately on any critical security finding.

## Phase 6: Verify once, owner review, then one go-ahead

1. **One full run.** Once the review loop has exited, run the full verify command once, through `scripts/run-watched` in this skill's folder, so a hang ends in minutes instead of passing for a slow run:
   ```bash
   scripts/run-watched "<scratch>/<group-slug>-verify.log" 20m <max> -- bash -c '<VERIFY_CMD>'
   ```
   `bash -c` keeps a compound verify command (`lint && rspec`) inside the watch; without it the shell runs everything after the first command unwatched. If the verify command has a single quote of its own (`--tag '~slow'`), put it in a script file and run that instead.
   `20m` kills the run once its log has been silent that long; `<max>` is about three times the project's usual full run, or `3h` if you don't know it. Run it in the background when it is long, and before reporting a background run as still running, check its log's mtime (`find <log> -mmin +20` prints the log only if it has been silent 20 minutes or more): a silent log is a hang, not a slow run, so say so. On exit 124, run-watched killed it (a hang or an overrun, not a test failure): report that with the log's last lines and ask. On any other failure, report the failing tests and ask.
2. **Owner review, before pushing.** Draft the PR title and body (template in `references/subagent-templates.md`), then run the `review-pr` skill on the group's branch as a branch round (its Before the pull request opens section), for the merge decision. Give it the draft and the Phase 5 lens reports in `<scratch>/<group-slug>-lens/`: those whose `Reviewed:` line is the branch's head stand in for its lens reviews. On NOT YET it hands the confirmed findings to `address-review`, which fixes them on the group's branch and pushes nothing, and reviews again; it stops at MERGE, or asks the user after 3 rounds. Every push to an open PR runs its CI again, so these rounds stay local.
3. **One combined go-ahead per group.** Ask about each group as soon as it is ready; never hold a finished PR for its sibling. Show the user: branch, commits, diff stat, test result, review summary, the owner review's verdict and the commit it covers, the reviewed PR title and body, the P3s fixed and dropped, any ELSEWHERE finding drafted as an issue, and those `validate-issues` dropped, one line each with its reason. Then ask one combined go-ahead for everything this PR still needs: push the branch, open the PR, file any ELSEWHERE issue, attach `pr-media` screenshots if it touches UI, and ship it with `ship-pr` on the owner's visual sign-off (a PR with no UI change ships on green CI). Offer: all of it; all but shipping (stop at green CI); or change something first. The answer covers this PR only, and only the steps it names.
4. **On a yes:** `git -C "<worktree>" push -u origin <branch>`, then `gh pr create` with the reviewed title and body, which has `Closes #<n>` lines for each issue, then the mode's In review operation, then file any ELSEWHERE issue. If the group touches UI, run the `pr-media` skill as soon as the PR is open, not after review: its capture runs in a subagent that returns file paths, and you attach those. Then Phase 7.

## Phase 7: CI and ship

The PR's head is the commit Phase 6's owner review passed, so it is not reviewed again. If the go-ahead included shipping, run `ship-pr` on the PR and give it that MERGE verdict and its commit, so it goes straight to its merge step: green CI and, for a UI PR, the owner's visual sign-off. Otherwise read CI for that commit, as `references/ci-status.md` says, and report. Any push the go-ahead did not cover needs the user's go-ahead again.

On red CI (unless the host handles CI failures, as that file says), spawn a **CI analysis subagent**, on the lighter model (in Claude Code, `model: "sonnet"`; see `references/subagent-models.md`), to read `gh run view <id> --log-failed` and separate real failures from environmental or flaky ones. Real failures: ask the user, then fix, verify, run `review-pr` again on the branch, and push (with confirmation) once it returns MERGE. Environmental: report, do not "fix" code for them. Stop after 3 attempts and leave the PR open with a summary.

**Never merge** unless the user's go-ahead for that PR included shipping it, or they explicitly ask you to.

## Phase 8: Clean up and report

- Apply the mode's Done operation to claimed issues (the PR closes them on merge), and Release any issue that was skipped or abandoned.
- Report:

```
## Tackle issues: done

| PR | Issues | Review | CI | URL |
|----|--------|--------|----|-----|
| <title> | #<n>, #<n> | clean after 2 rounds | passing | <url> |

P3s: <n> fixed, <n> dropped
ELSEWHERE bugs filed: #<n>, or none; dropped by validate-issues: <n>
Skipped: #<n> (reason)
Worktrees kept at: ~/.worktrees/<repo>/issues/...  (remove with `git worktree remove <path>` after merge)
```

## Resume

`tackle issues --resume`:
1. List worktrees under `~/.worktrees/<repo>/issues/` and their commits ahead of the default branch.
2. Match them to the mode's List my claims operation.
3. Resume at Phase 4 (no commits yet), Phase 5 (commits but no PR) or Phase 7 (PR open). A resumed session has no MERGE verdict for the PR's current head: in Phase 7, run `ship-pr` (or `review-pr`) on the PR with no verdict, so the PR is reviewed.

A group handed to its own session resumes in that session: `implement <id> --resume` for a one-issue group, `tackle issues --resume` for a several-issue group.

## Errors

- **Worktree or branch exists:** ask, resume or recreate.
- **Subagent went off-scope:** revert the out-of-scope changes, note it, retry with a tighter "do not" list.
- **Anything else fails:** report what finished, what did not, worktree paths and issue numbers, and release the claim on issues you are no longer working on.

## References

- `references/subagent-templates.md`: verify-command detection, worktree setup, implementation, fix and CI-analysis prompts, PR body template.
- `references/issue-tracking-mode.md`: which mode the repo is in, simple or project.
- `references/issue-tracking.md`: each mode's issue operations.
- `scripts/board`: Agent claims and status moves on a board with an Agent field.
- `scripts/run-watched`: runs the full verify command and kills it if its log goes silent or it runs too long.
- `references/lenses.md`: the lens brief every reviewer follows, shared with `implement` and `review-pr`.
- `references/lens-inputs.md`: building a lens reviewer's inputs, its prompt, and tagging its report with the commit it reviewed.
- `scripts/base-rules`: copies the project's rules files from the default branch into a lens reviewer's inputs.
- `references/review-prompts.md`: which lenses run, domain reviewers, consolidation and large-diff handling.
