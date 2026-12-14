#!/usr/bin/env bash
# A batch run neither hangs unnoticed, merges onto a base that moved, runs the
# full suite or the lens reviews twice, nor waits on the user one question at
# a time. Usage: test/batch_flow_test.sh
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
section() { awk -v h="$2" 'index($0, h) == 1 {on=1; print; next} /^## /{on=0} on' "$1"; }
in_section() { if section "$1" "$2" | grep -qiF -- "$3"; then echo yes; else echo no; fi; }

tackle="$root/skills/tackle-issues/SKILL.md"
templates="$root/skills/tackle-issues/references/subagent-templates.md"
ship="$root/skills/ship-pr/SKILL.md"
review="$root/skills/review-pr/SKILL.md"
media="$root/skills/pr-media/SKILL.md"

# Hung background runs.
check "tackle-issues ships run-watched" "yes" "$( [ -x "$root/skills/tackle-issues/scripts/run-watched" ] && echo yes || echo no)"
check "Phase 6 runs the full verify command through run-watched" "yes" "$(in_section "$tackle" "## Phase 6" "scripts/run-watched")"
check "run-watched watches a compound verify command whole" "yes" "$(in_section "$tackle" "## Phase 6" "-- bash -c '<VERIFY_CMD>'")"
check "a background run's log mtime is checked before calling it still running" "yes" "$(has "$tackle" "before reporting a background run as still running")"
check "a run-watched kill is reported as a hang, not a test failure" "yes" "$(has "$tackle" "exit 124")"

# Base drift before merge.
check "ship-pr checks base drift before merging old CI" "yes" "$(has "$ship" "base drift")"
check "ship-pr merges the base into a scratch worktree" "yes" "$(has "$ship" "merge --no-edit origin/<base>")"
# An isolated session refuses git next to $(…), so the base is typed in.
check "ship-pr fetches the base it typed in, not one captured with \$(gh" "yes|no" \
  "$(has "$ship" "\`git fetch origin <base>\`")|$(has "$ship" "base=\$(gh")"
check "ship-pr runs the project's fast affected-tests command" "yes" "$(has "$ship" "fast affected-tests command")"
check "ship-pr can rerun CI on the current base without moving the head" "yes" "$(has "$ship" "closing and reopening the PR")"
check "a reopen counts as a rerun only for checks started after it" "yes" "$(has "$ship" "startedAt")"
check "no rerun after a reopen stops the merge" "yes" "$(has "$ship" "base drift: CI did not rerun")"
check "the drift check comes before gh pr merge" "yes" "$(tr '\n' ' ' <"$ship" | grep -qE 'base drift.*gh pr merge <n>' && echo yes || echo no)"

# Fewer round trips.
check "Phase 6 asks one combined go-ahead" "yes" "$(in_section "$tackle" "## Phase 6" "one combined go-ahead")"
check "the go-ahead covers shipping on visual sign-off" "yes" "$(in_section "$tackle" "## Phase 6" "visual sign-off")"
check "a finished group never waits for its sibling" "yes" "$(has "$tackle" "never hold a finished PR for its sibling")"
check "pr-media runs as each PR opens" "yes" "$(in_section "$tackle" "## Phase 6" "as soon as the PR is open")"
check "tackle-issues re-reads itself after a compaction" "yes" "$(has "$tackle" "After a compaction, re-read this SKILL.md before the next phase")"

# One full test run.
check "subagents run the fast check, not the full suite" "yes" "$(has "$templates" "Check command: <FAST_CMD>")"
check "subagents never run the full verify command" "yes" "$(has "$templates" "never the full \`VERIFY_CMD\`")"
check "the full verify command runs once, in Phase 6, after the review loop" "yes" "$(has "$templates" "runs once, in Phase 6, after the review loop exits")"
check "the full run uses the parallel form when the project has one" "yes" "$(has "$templates" "parallel form")"
check "no subagent prompt still asks for the verify command" "no" "$(has "$templates" "Verify command: <VERIFY_CMD>")"
check "Phase 0 records the fast check command" "yes" "$(in_section "$tackle" "## Phase 0" "FAST_CMD")"

# No duplicate review.
check "review-pr skips Part 1 for supplied lens reports at this sha" "yes" "$(in_section "$review" "## Part 1" "lens reports for this exact \`sha\`")"
check "supplied lens reports reach owners as unverified input" "yes" "$(in_section "$review" "## Part 1" "unverified")"
check "Phase 5 saves each reviewer's report with its sha" "yes" "$(in_section "$tackle" "## Phase 5" "Reviewed: <sha>")"
check "Phase 6 passes the Phase 5 lens reports to review-pr" "yes" "$(in_section "$tackle" "## Phase 6" "Phase 5 lens reports")"

# Screenshot capture.
check "pr-media ships a capture command" "yes" "$(has "$media" "scripts/pr-media capture <spec.json>")"
check "capture runs in a subagent that returns file paths" "yes" "$(has "$media" "subagent that returns")"
check "the capture script never statics every element" "no" "$(grep -qF '*{position:static' "$root/shared/pr-media" && echo yes || echo no)"

# Picking what to work on, and one session per group.
check "with no focus, tackle-issues picks the top three" "yes" "$(in_section "$tackle" "## Arguments" "the top three")"
check "everything open is still one word away" "yes" "$(in_section "$tackle" "## Arguments" "tackle issues all")"
check "the pick ranks by urgency first" "yes" "$(in_section "$tackle" "## Phase 1" "most urgent")"
check "an open pull request or a live session excludes an issue on every run" "yes|yes|no" \
  "$(section "$tackle" "Exclude:" | sed '/^### /,$d' | grep -qiF "open pull request" && echo yes || echo no)|$(section "$tackle" "Exclude:" | sed '/^### /,$d' | grep -qiF "live session" && echo yes || echo no)|$(in_section "$tackle" "### Pick the top three" "open pull request")"
# The plan template's "## Proposed PR grouping" line starts a section of its own here.
check "the plan shows each issue in plain words, not a number and title alone" "yes|yes" \
  "$(in_section "$tackle" "## Phase 2" "never a number and title alone")|$(in_section "$tackle" "## Proposed PR grouping" "  <plain words:")"
check "the user can swap in a runner-up" "yes|yes" \
  "$(in_section "$tackle" "## Phase 2" "next two in line")|$(in_section "$tackle" "## Proposed PR grouping" "Next in line: #<n> (<plain words>), #<n> (<plain words>)")"
check "groups can each run in their own session" "yes" "$(in_section "$tackle" "## One session per group" "start one session per group")"
check "sessions are offered only where the agent can start them" "yes" \
  "$(in_section "$tackle" "## One session per group" "Where your agent can start separate sessions")"
check "a session's brief stands on its own" "yes" "$(in_section "$tackle" "## One session per group" "stands on its own")"
check "a session's brief gives the group's slug" "yes" "$(in_section "$tackle" "## One session per group" "the group's slug and issues")"
check "a one-issue group runs implement in its session" "yes" "$(in_section "$tackle" "## One session per group" "\`implement\` skill")"
check "each session claims its own issues" "yes" "$(in_section "$tackle" "## One session per group" "claims its own issues")"
check "the claim principle covers sessions that claim their own" "yes" "$(in_section "$tackle" "## Principles" "by each session before it builds")"
check "no more than three sessions start, and no queue is promised" "yes|no|no" \
  "$(in_section "$tackle" "## One session per group" "three at most.")|$(in_section "$tackle" "## One session per group" "at a time")|$(in_section "$tackle" "## One session per group" "left waiting")"
check "a group not started is reported for the user to run next" "yes" \
  "$(in_section "$tackle" "## One session per group" "any group not started, for the user to run next")"
check "the orchestrator stops once the sessions have started" "yes" \
  "$(in_section "$tackle" "## One session per group" "Phases 3 to 8 do not run here")"
check "a group handed to a session resumes there, by the skill it ran" "yes|yes" \
  "$(in_section "$tackle" "## Resume" "\`implement <id> --resume\` for a one-issue group")|$(in_section "$tackle" "## Resume" "\`tackle issues --resume\` for a several-issue group")"
check "the description puts each group in a worktree, and in a session where it can" "yes|no" \
  "$(sed -n 3p "$tackle" | grep -qF "in its own git worktree, and offers a fresh session per group where the agent can start them" && echo yes || echo no)|$(sed -n 3p "$tackle" | grep -qF "worktree or" && echo yes || echo no)"
check "the description stays under 1024 characters" "yes" "$([ "$(sed -n 3p "$tackle" | sed 's/^description: //' | wc -c)" -lt 1024 ] && echo yes || echo no)"
check "the README puts each group in a worktree, and in a session where it can" "yes|no" \
  "$(grep -F "| \`tackle-issues\` |" "$root/README.md" | grep -qF "in its own git worktree, and offers a fresh session per group where the agent can start them" && echo yes || echo no)|$(grep -F "| \`tackle-issues\` |" "$root/README.md" | grep -qF "worktree or" && echo yes || echo no)"
check "the description says when to pick the next issues" "yes" "$(sed -n 3p "$tackle" | grep -qiF "what to work on next" && echo yes || echo no)"
check "the README says tackle-issues picks the top three" "yes" "$(grep -F "| \`tackle-issues\` |" "$root/README.md" | grep -qiF "top three" && echo yes || echo no)"

echo "$passes passed, $failures failed"
[ "$failures" -eq 0 ]
