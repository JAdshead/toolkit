---
name: implement
description: Implement a GitHub issue or a spec/proposal change end to end. Works in an isolated git worktree, test-first (red, green, refactor), runs the project's full local checks, then reviews the diff through the same correctness, security, tests and simplicity lenses review-pr uses and loops on their findings. Then has review-pr's fresh owners review the branch, and fixes what they find, before anything is pushed, so CI runs once, on the reviewed commit. Opens the pull request only after the user confirms. Use when the user asks to implement, build or ship a specific issue, ticket or change, or says "implement #N".
license: MIT
metadata:
  tags: implement worktree tdd review pull-request ci
---

# Implement

Take one issue or change from requirement to a reviewed, green pull request:

- an isolated git worktree, so the main checkout stays clean
- test-driven development
- independent reviews through the shared lenses (correctness, security, tests, simplicity)
- the owner review (`review-pr`) on the local branch, so its fixes cost no CI runs
- a PR opened at the reviewed commit, with the user deciding when to push, open and merge

A project's own instructions (AGENTS.md, CLAUDE.md, GEMINI.md, CONTRIBUTING) win wherever they differ from this skill.

Put each decision with real options to the user through the `visual-plan` skill: which issue or sub-issue to implement, whether to keep fixing or stop, and, in Phase 4, whether to keep or change the closing issue reference or close an issue that still has open steps. A plain yes or no, such as whether to push, can stay a button.

## Input

`implement <id>`, where `<id>` is:

- **An issue:** `#42` or `42`. Read it with `gh issue view 42 --json title,body,labels,comments` (or the project's tracker).
- **A spec/proposal change:** if the project has a spec or proposal workflow (a `changes/`, `proposals/` or `rfcs/` folder, or a CLI for it), use that workflow's ID and follow its rules for reading, ticking off tasks and archiving.

For an issue, settle the repo's issue-tracking mode, simple or project, from `references/issue-tracking-mode.md`, and use that mode's Read context, Claim, In review and Release operations from `references/issue-tracking.md` in the phases below. If the issue is a parent with open sub-issues, list them and ask which one to implement.

With no argument, list open issues (and pending changes, if such a workflow exists) and ask the user to pick.

**Resume:** `implement <id> --resume` skips setup and continues in the existing worktree for `<id>`.

## Phase 1: Setup

1. Validate, in parallel where the tool allows:
   - the source exists and you have its full text, including acceptance criteria
   - the working tree is clean (`git status --porcelain` is empty)
   - the forge CLI is authenticated (`gh auth status`) if a PR will be opened
2. Discover the project's commands rather than assuming a stack. Read the project instructions, README, `Makefile`, `package.json` scripts, `bin/` or `script/` folders and CI workflow files to find: dependency install, test (unit and integration), lint/format, security audit, and the single "run everything" gate if one exists. Note the default branch and any coverage floor.
3. Create the worktree from the latest default branch:
   ```bash
   git fetch origin
   git worktree add <worktree-dir>/<id> -b implement/<id> origin/<default-branch>
   ```
   Use the project's worktree location if it has one; otherwise a sibling directory outside the repo. Then run the install and setup steps found above. If the project shares a resource between checkouts (a test database, a port), isolate it for this worktree.
4. If the branch or worktree already exists, stop and suggest `--resume` or the cleanup commands.
5. Claim the issue with the mode's Claim operation before writing any code. Asking for `implement <id>` is consent to claim it: don't ask, just say it in one line ("Claiming #42 as implement/42@studio"). The mode's "Before claiming" checks still apply, including its question before making an issue ready. With Agent claims, which go through `scripts/board`, the agent id is `implement/<id>@$(hostname -s)`. With `--resume`, re-run the claim.

## Phase 2: Implement test-first

Delegate this to one implementation subagent, on the session model, if your tool supports them (for example Claude Code's Task/Agent tool); this keeps the orchestrating context small. Otherwise do it yourself. Pass: the worktree path, the full requirement text, the discovered commands, and these instructions:

> Work in small cycles:
> 1. **Red:** write a failing test for the next requirement, at the right level (unit, integration or end-to-end). Run it and confirm it fails for the reason you expect, not a typo or setup error.
> 2. **Green:** write the least code that makes it pass.
> 3. **Refactor:** clean up with the tests green.
>
> Repeat until every requirement and acceptance criterion is covered. Write no production code until a failing test, or a named exception's failing check, needs it; never weaken an assertion to make a test pass. For a bug, the first test reproduces it. Never write a bad test (one that would pass with the code deleted, mostly tests its mocks, or depends on timing). When no good test can reach the behaviour, use the closest repeatable check against the real code instead, show it failing before the change and passing after, and name the exception and why in EXCEPTIONS, for the PR. Only a change with no behaviour (docs, comments, formatting, plain config) skips both, and the commit says so.
>
> For a spec/proposal change, work through its task list in order and tick items off as they are done, committing the task list with the code.
>
> Finish by running the project's full local gate (lint, security audit, all test suites, coverage floor). Then check the real thing: run the changed command, walk the changed flow in the running app, or read back the stored value, and keep the output. Commit with a message that says what changed and why.
>
> Return: FILES_CHANGED, TESTS_ADDED (noting which were written before the code they test), EXCEPTIONS (each behaviour proved by a check instead of a test: why, the check, its output before and after), VERIFICATION (PASS/FAIL with the relevant output), REAL_CHECK (what you ran on the real thing and what happened), COMMIT_SHA.

If verification fails, show the output and ask the user whether to keep fixing or stop.

If the diff touches UI (views, components, templates, styles or copy, email templates included), run the `ui-design` skill's Look and Critique steps on each changed screen before Phase 3, following that skill for the widths, when to skip the critique and when to stop, and making its fixes under the same test rules. Take the screenshots at the head, into `<scratch>/implement-<id>-screens/`, named as `pr-media` names them (`stay-card-1280.png`), and the base's into its `base/` folder, for the reviewers to compare; write the head's sha to `head.txt` there. Phase 3's UX lens and owner review and `pr-media` use these screenshots while `head.txt` is still the head, so they aren't captured twice.

## Phase 3: Review

Review the branch through the lenses in `references/lenses.md`, the same brief `review-pr` uses: Correctness, Security, Tests and Simplicity, plus UX when UI files changed. Build the reviewers' inputs, prompt them and tag their reports as `references/lens-inputs.md` says, with `<slug>` `implement-<id>`; the subagent's EXCEPTIONS go in `exceptions.md`. Each lens returns `VERDICT: CLEAN|BLOCKING`; P1, P2 and UNTRUE findings block, P3 never does, and neither does ELSEWHERE.

Consolidate:

- **Any BLOCKING:** show the findings, then fix the P1, P2 and UNTRUE ones under the same test rules (for a bug, a reproduction first), rerun the full local gate, and rerun only the lenses that blocked, with fresh inputs. When a fix is proved by a named exception, add it to EXCEPTIONS so the rerun lenses and the PR body see it. Also ask how each fix could itself fail.
- **Exit rule:** stop when no lens blocks, or after 3 rounds. Don't run another round for the P3 findings that remain: fix the worthwhile ones in this change, rerun the full local gate, and drop the rest. That commit moves the head, so the lens reports no longer stand in for `review-pr`'s lenses. Never file P3s as an issue. Run the `validate-issues` skill on the ELSEWHERE findings, and offer each it marks FILE to the user as an issue: what goes wrong, how to trigger it, and where, with the validator's evidence. List the ones it drops, one line each with its reason.

**Owner review, before the PR.** When no lens blocks, draft the PR's title and body (Phase 4 says what the body holds), then run the `review-pr` skill on the branch as a branch round (its Before the pull request opens section), for the merge decision. Give it the draft, the lens reports in `<scratch>/implement-<id>-lens/` (those whose `Reviewed:` line is the branch's head stand in for its lens reviews) and, for a UI change, Phase 2's screenshots. On NOT YET it hands the confirmed findings to `address-review`, which fixes them on this branch and pushes nothing, and reviews again; it stops at MERGE, or asks the user after 3 rounds. Nothing is pushed while this runs: every push to an open PR runs its CI again.

## Phase 4: Pull request

Pushing and opening a PR are visible to others. **Ask the user before pushing**, unless the project's instructions or the user's request already say to open the PR. Open it at the commit the owner review passed, with the reviewed title and body:

```bash
git -C <worktree> push -u origin implement/<id>
gh pr create --title "<concise title>" --body "<body>"
```

The body has: a Summary (what and why), a Test plan listing the tests added, any exceptions with their checks and before-and-after output, and the real-thing check and its result, and a closing reference to the issue (for example `Closes #<n>`) or a pointer to the spec/proposal change. Follow the project's PR template if it has one. If the change touches UI, run the `pr-media` skill to capture it and attach the screenshots and GIFs to the PR; give it Phase 2's screenshots, which it attaches instead of capturing again while their `head.txt` is the PR's head. Then apply the mode's In review operation.

## Phase 5: CI

The PR's head is the commit Phase 3's owner review passed, so it is not reviewed again. Read CI for that commit, as `references/ci-status.md` says, holding for a pending check as it describes. Then report. **Never merge**; that is the user's call unless the project's instructions say otherwise.

- **Red CI** (unless the host handles CI failures, as that file says): read the failing job's log (`gh run view <run-id> --log-failed`), diagnose the root cause (a real failure, not something to retry away), fix test-first (a reproduction of the failure, unless the fix has no behaviour: docs, comments, formatting, plain config), run `review-pr` again on the branch, with Phase 2's screenshots if they still show the head, and push once it returns MERGE. Stop after 3 rounds and report.

## Phase 6: Report

```
## Implementation complete
Source:   <issue or change id>
PR:       <url> (CI: green | red | not opened)
Lenses:   correctness / security / tests / simplicity CLEAN (rounds: n)
Owner:    MERGE | NOT YET at <short sha> (review-pr rounds: n)
Tests:    <n> added, <n> written before their code
Coverage: <n>% (floor: <n>%)
Follow-ups: <n P3s fixed here, n dropped; ELSEWHERE bugs offered as issues and n dropped by validate-issues, or none>

Next: merge the PR (your call), then archive the change if the project's workflow requires it.
Worktree: <path>
Remove after merge: git worktree remove <path>
```

## Guardrails

- Keep the change scoped to the requested outcome; prefer the simplest implementation that meets it.
- Production code is written only to make a failing test, or a named exception's failing check, pass.
- Fix every P1 and P2 security finding, and reach the owner review's MERGE, before the PR is opened; if the user chooses to open it with findings still open, list them in its body.
- Mock only at the system boundary; mocking internal code is a review failure.
- Never merge, force-push over requested changes, or skip hooks without the user's say-so.
- On an unrecoverable failure, report what was done, what failed, and the worktree path for manual recovery, and release the issue claim.
