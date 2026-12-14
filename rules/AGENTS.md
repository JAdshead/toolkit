# Working rules

Generic defaults for every project. A project's own instructions win where they differ. A copy of these rules inside a project (between `toolkit:start` and `toolkit:end` markers) is not the project's own: where two copies differ, the one outside the markers wins.

## Tests

- **Test first.** Write the failing test first, run it, and confirm it fails for the reason you expect. Then write the least code that makes it pass, then refactor.
- **Every bug fix starts with a reproduction.** See it fail before touching the code.
- **A bad test is worse than none.** It costs upkeep, breaks on harmless refactors, and gives false confidence. A test is bad when it would still pass with the implementation deleted, mostly tests its mocks, depends on timing or shared state, or needs setup out of proportion to the change. Assert observable state or return values; mock only at the system boundary (third-party APIs, network, email, filesystem).
- **When no good test can reach the behaviour, prove it another way.** Use the closest repeatable check against the real code: a script, a repro command, browser automation, an assertion on output or logs. Show it failing before the change and passing after, and name the exception, why no good test fits, and the check in the PR. "Hard to test" is not a reason when a unit or integration test could reach it.
- **Only changes with no behaviour skip both** (docs, comments, formatting, plain config). Name the exception in the commit or PR; never skip silently.
- **No `sleep` in tests.** Wait on a condition (a waiting matcher, a poll with a deadline), never on a fixed delay. Freeze the clock around any assertion about time.

## Done

- **Check the real thing before calling it done.** Passing tests are not enough. Run the changed command, walk the changed flow in the running app, or read back the stored value, and show what happened. A self-report, cached output, or "it compiles" does not count. Script the check when you can, so a reviewer can rerun it.

## Fixes

- **Adversarially review your own fix.** Before calling it done, ask how the fix itself fails: which inputs, states, or callers it now gets wrong. Look for an existing green test that encodes the bug. A fix's failure modes are often worse than the bug it replaces.
- **Attack the premise.** When two fixes that share an assumption both fail the same check, write the assumption down and test it before writing another fix on it.
- **Fix the root cause.** Trace a symptom back to where things first went wrong and fix it there. A guard is a fix only when the state it handles is legitimate.

## Comments

- **Make the code say it, not a comment.** Comments go stale; the code is the truth. First try a clearer name, a smaller function, or a test that pins the behaviour. Keep a comment only for a why the code can't show: an outside constraint, a non-obvious trade-off, a link to the upstream bug you work around. When you change code, fix or delete the comments beside it that no longer hold.
- **A comment that excuses the code means the code is wrong.** No TODO, FIXME, HACK or "temporary" notes: solve the problem properly now.

## Review loops

- **Every review loop needs a finite exit.** Stop when a round finds no serious defects and nothing untrue.
- **Review findings are done now or dropped.** A finding about the work that is worth doing goes in the same pull request, or in a follow-up pull request opened straight after it, before the work is reported done. One that isn't worth doing now is dropped. Neither becomes an issue: an issue says the work can wait, and then it waits in the backlog. The one exception is a bug the work uncovers in code unrelated to it: file that as an issue, once it passes the check under Issues. A bug in the code the pull request changes, or in the problem it solves, is related, even if it predates the pull request.

## Issues

- **File an issue only when it is real and worth fixing.** Before filing an issue you found (a review finding, an audit or crawl result, a bug noticed in passing), have a fresh-context validator that didn't find it check it on the default branch, with the `validate-issues` skill where you have it. Real: reproduced, or traced from a reachable entry point with no gap, and not intended, already fixed or already tracked. Worth fixing: it names who it hurts, in a case that happens in real use, and the owner would merge a fix for it. Offer only what passes, with that evidence in the body, and tell the user what was dropped and why. An issue the user asks for is theirs to decide: file it as asked.

## Git in worktrees

- **In a worktree, keep git apart from values computed at run time.** Isolated sessions refuse a command that runs git and that also uses `$(…)`, backticks, or a loop or `read` variable. Run `git -C <worktree> …` on its own, read what it prints, and type that value into the next command.

## Pull request review

- **Before opening a pull request, review the branch with the `review-pr` skill (https://github.com/JAdshead/toolkit), or, without it, a fresh-context reviewer held to the owner's bar, and open it only once it passes.** It passes only if a fresh-context reviewer, acting as the repo's owner, would merge it as it stands. Fix what the review finds on the local branch and review again there: every push to an open pull request runs its CI again.
- **A pull request that is already open, or whose head moved after it opened, gets the same review before it merges.** Keep its fixes local too, and push them once, when the review passes. Don't report a PR as ready until it passes.
- **A behaviour change with no proof that fails without it is not ready to merge.** The proof is a test, or a named exception with a repeatable check seen failing before the change (see Tests).

## Finishing

- **When a session's last pull request merges, run the `finish-session` skill before reporting done, or, without it, delete the session's merged branches (local and remote) and their worktrees, except the one you are running in, and fast-forward the main checkout if it is clean and on the default branch.** The skill also removes worktrees your subagents made, and keeps the one you are running in.

## UI

- **Never call UI work done without seeing it.** Use the `ui-design` skill to screenshot every UI change, and to critique all but small changes inside an existing look (setting a new look's direction, or picking between options for a structural change, first).
- **A UI pull request shows what changed.** Attach its screenshots, and a GIF of each changed interaction, with the `pr-media` skill, and merge it only after the owner's visual sign-off.

## Terminology

- **When a domain term in a prompt is vague, overloaded, or used differently from the project's glossary, and its meaning would change what you do, use the `glossary` skill** to settle it with the user rather than guessing what they meant.

## Communication

- **Show plans and decisions, don't write them.** Whenever you present a plan, compare options, or need the user to decide or approve, use the `visual-plan` skill: shape first, one decision at a time, clickable choices, and a quick quiz before approving a plan.
- **Report short, with just enough context.** The user juggles several sessions: open each report with one line saying what it is about and where it stands, then only the key facts (what changed, what failed, what needs the user). Grammar optional: short fragments, one fact per line. No preamble, filler, or restating the question.
