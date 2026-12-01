#!/usr/bin/env bash
# The review loop (review-pr, address-review, ship-pr) keeps what it needs
# across rounds, the Fixes rules stop fixes built on a wrong premise, and the
# Finishing rule cleans up only what is safe to touch.
# Usage: test/review_loop_test.sh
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
has() { if grep -qiF -- "$2" "$1"; then echo yes; else echo no; fi; }

review="$root/skills/review-pr/SKILL.md"
ship="$root/skills/ship-pr/SKILL.md"
rules="$root/rules/AGENTS.md"
findings="pr-<pr>-findings.md"

# address-review needs every round's findings; both callers must keep and pass them.
check "review-pr keeps confirmed findings beside problem.md" "yes" "$(has "$review" "$findings")"
check "review-pr passes every round's findings to address-review" "yes" \
  "$(grep -F "address-review" "$review" | grep -qiF "every round so far" && echo yes || echo no)"
check "ship-pr passes every round's findings to address-review" "yes" \
  "$(grep -F "address-review" "$ship" | grep -qiF "every round so far" && echo yes || echo no)"
check "ship-pr names the same findings file" "yes" "$(has "$ship" "$findings")"

address="$root/skills/address-review/SKILL.md"
check "address-review stops on a patch that still fails" "yes" \
  "$(has "$address" "If a patch fails the checks or leaves a finding in place, stop")"
check "address-review never rewrites history for an untrue commit message" "yes" \
  "$(has "$address" "A finding about a commit message goes to the user")"

check "ship-pr keeps the local branch of a dirty worktree it leaves" "yes" \
  "$(has "$ship" "leave it and its local branch")"
check "finish-session keeps a dirty worktree and its branch" "yes|yes" \
  "$(has "$root/skills/finish-session/SKILL.md" "A worktree with uncommitted or untracked changes")|$(has "$root/skills/finish-session/SKILL.md" "any branch checked out in a worktree that stays")"
check "ship-pr detects a PR from a fork" "yes" "$(has "$ship" "isCrossRepository")"
check "ship-pr checks a fork PR allows maintainer edits" "yes" "$(has "$ship" "maintainerCanModify")"
check "ship-pr names a fork PR's local branch itself" "yes" "$(has "$ship" "gh pr checkout <n> --branch pr-<n>")"
check "ship-pr cleans up only its own fork branch" "yes" "$(has "$ship" "delete only \`pr-<n>\`")"
check "ship-pr asks before running a fork's code" "yes" "$(has "$ship" "runs the contributor's code")"
check "ship-pr checks a fork PR out in a detached worktree" "yes" "$(has "$ship" "git worktree add --detach <path>")"
check "ship-pr fetches a fork's new head fast-forward only" "yes" "$(has "$ship" "\`git pull --ff-only\`")"
check "ship-pr stops when a fork's pull can't fast-forward" "yes" "$(has "$ship" "If it fails, stop and report: never rebase, reset or force-push")"
check "ship-pr asks once per fork PR" "yes" "$(has "$ship" "Ask once per PR")"
check "review-pr doesn't ask again once the user answered for this PR" "yes" "$(has "$review" "unless the user already answered for this PR")"
check "ship-pr cleans up a fork PR before the general case" "yes" \
  "$(awk '{t = t $0 "\n"} END{f = index(t, "delete only `pr-<n>`"); g = index(t, "git push origin --delete"); print (f && g && f < g) ? "yes" : "no"}' "$ship")"
check "address-review re-solves a fork PR from pr-<n>" "yes" "$(has "$address" "\`pr-<n>\` for a PR from a fork")"
check "address-review says a commit message stays unless squash-merged" "yes" "$(has "$address" "unless the PR is squash-merged")"
check "ship-pr asks about a fork PR before the first review, and stops on no maintainer edits only to push a fix" "yes|yes" \
  "$(awk '{t = t $0 "\n"} END{r = index(t, "1. **Review.**"); f = index(t, "2. **Fix and re-review.**"); m = index(t, "if `maintainerCanModify` is false"); a = index(t, "Ask once per PR"); print (m && f && m > f) ? "yes" : "no", (a && r && a < r) ? "yes" : "no"}' OFS='|' "$ship")"
check "ship-pr's fork question says the yes covers later commits" "yes" \
  "$(has "$ship" "runs the contributor's code, including commits they push later, with your local credentials")"
check "ship-pr pushes a fork fix to its upstream, never a typed refspec" "yes" "$(has "$ship" "git -c push.default=upstream push")"
check "ship-pr says it adds only P3 rounds to the findings file" "yes" "$(has "$ship" "you add only P3 rounds")"
check "review-pr deletes the loop's files however the loop ends, unless it waits on the user" "yes" "$(has "$review" "when the loop ends, merged or stopped, unless it waits on the user")"
check "review-pr leaves both loop files to ship-pr, where it deletes them" "2" \
  "$(grep -cF "when \`ship-pr\` called you, leave both files; it deletes them after its report (step 5)" "$review")"
check "ship-pr deletes the loop's files after the report, however the PR ended" "yes" \
  "$(awk '{t = t $0 "\n"} END{r = index(t, "5. **Report**"); d = index(t, "delete `problem.md` and the findings file, however the PR ended"); print (r && d && r < d) ? "yes" : "no"}' "$ship")"
check "the review loop never reads FETCH_HEAD, which parallel reviews share" "" \
  "$(grep -nE "rev-parse FETCH_HEAD|FETCH_HEAD\)" "$review" "$ship" "$address" || true)"
check "review-pr fetches the PR head into a ref named for the PR" "yes|yes" \
  "$(has "$review" "git fetch origin \"+pull/<pr>/head:refs/review/pr-<pr>\"")|$(has "$review" "git rev-parse refs/review/pr-<pr>")"
check "review-pr deletes the PR's review ref when the round ends" "yes" "$(has "$review" "git update-ref -d refs/review/pr-<pr>")"
check "ship-pr stops on a malformed-owner result" "yes" "$(has "$ship" "NOT YET with the owner output malformed")"
check "review-pr owns the findings file's lifecycle" "yes" "$(has "$review" "or \`ship-pr\` called you, append them to \`<scratch>/pr-<pr>-findings.md\`, beside")"
check "ship-pr points to review-pr for the findings file" "yes" "$(has "$ship" "\`review-pr\` keeps them in \`<scratch>/pr-<pr>-findings.md\`")"
check "ship-pr no longer appends a round's findings itself" "no" "$(has "$ship" "under a \`## Round <n> at <sha>\` heading")"
check "ship-pr passes a no on fork code to review-pr as no-run rounds" "yes" "$(has "$ship" "On a no, every round is no-run")"
check "ship-pr stops on a no only when a blocking fix must be pushed, leaving P3s" "yes|no" \
  "$(has "$ship" "stop and report only when a blocking fix would have to be pushed; P3s are left")|$(has "$ship" "On a no, stop and report.")"
check "ship-pr treats a repo with no checks as green" "yes" "$(has "$ship" "no checks reported")"
check "ship-pr and review-pr say keep going the same way" "yes|yes" \
  "$(has "$ship" "Keep going allows three more reviews")|$(has "$review" "Keep going allows three more reviews")"
check "review-pr no longer says keep going until it passes" "no" "$(has "$review" "until it passes")"
check "ship-pr's merge template takes the flag whole" "yes" "$(has "$ship" "gh pr merge <n> --<method>")"
check "ship-pr maps each repo setting to a method" "yes|yes|yes" \
  "$(has "$ship" "allow_squash_merge\` → \`squash\`")|$(has "$ship" "allow_merge_commit\` → \`merge\`")|$(has "$ship" "allow_rebase_merge\` → \`rebase\`")"
check "ship-pr's parallel run checks reports against GitHub" "yes|yes" \
  "$(has "$ship" "Do not trust the reports.")|$(has "$ship" "Where a report and GitHub disagree, GitHub wins.")"
check "ship-pr no longer says it updates main" "" "$(grep -niE "main updated|local main" "$ship" "$root/README.md" || true)"

fixes="$(awk '/^## Fixes/{on=1; next} /^## /{on=0} on' "$rules")"
check "the Fixes rules say to attack the premise" "yes" \
  "$(grep -qF "**Attack the premise.**" <<<"$fixes" && echo yes || echo no)"
check "the Fixes rules say to fix the root cause" "yes" \
  "$(grep -qF "**Fix the root cause.**" <<<"$fixes" && echo yes || echo no)"

check "finish-session pulls only on a clean default branch" "yes" \
  "$(has "$root/skills/finish-session/SKILL.md" "prints nothing and \`git -C <repo> branch --show-current\` is the default branch, run \`git -C <repo> pull --ff-only\`")"

review_loops="$(awk '/^## Review loops/{on=1; next} /^## /{on=0} on' "$rules")"
check "the Review loops rules say findings are done now or dropped" "yes" \
  "$(grep -qF "**Review findings are done now or dropped.**" <<<"$review_loops" && echo yes || echo no)"
check "no skill or rule files minor findings as a follow-up issue" "" \
  "$(grep -rniE "follow-up issue|follow-up note or issue" "$root/skills" "$root/rules" "$root/shared" || true)"
check "the lens brief's P3 drops what isn't worth doing now" "yes" \
  "$(has "$root/shared/lenses.md" "If it isn't worth doing now, don't report it.")"
check "the owner brief's P3 drops what wouldn't be fixed soon" "yes" \
  "$(has "$root/skills/review-pr/references/owner-review.md" "If you wouldn't fix it soon, don't report it.")"
check "tackle-issues files an issue only for an ELSEWHERE finding" "yes" \
  "$(has "$root/skills/tackle-issues/SKILL.md" "The only issue this loop files is for an ELSEWHERE finding")"
check "review-pr never offers P3s as an issue" "yes" "$(has "$review" "Never offer them as an issue.")"
check "ship-pr fixes a MERGE's P3s once before merging" "yes" "$(has "$ship" "**P3s first.** If the MERGE lists follow-ups (P3)")"
check "ship-pr lists P3s it doesn't fix" "yes" "$(has "$ship" "are left: list them in the report (step 5).")"
check "ship-pr offers a follow-up PR for left P3s without starting it" "yes" "$(has "$ship" "Don't start it yourself.")"
check "ship-pr no longer opens a P3 follow-up PR itself" "" "$(grep -nF "gh pr create" "$ship" || true)"
check "review-pr reaches MERGE when findings are lowered to ELSEWHERE" "yes" "$(has "$review" "REFUTED or lowered to P3 or ELSEWHERE")"
check "review-pr offers kept ELSEWHERE findings however the loop ends" "yes" "$(has "$review" "However the loop ends, offer the ELSEWHERE findings it kept as issues")"
check "ship-pr's stopped and waiting lines carry both lists" "yes" \
  "$(grep -F "stopped after 3 reviews" "$ship" | grep -qF "left: <list>, or none; ELSEWHERE: <list>, or none" && grep -F "waiting for visual sign-off at <sha>;" "$ship" | grep -qF "left: <list>, or none; ELSEWHERE: <list>, or none" && echo yes || echo no)"
check "a Several PRs subagent returns both lists however it stops" "yes" "$(has "$ship" "with its left P3s and ELSEWHERE findings in whatever it returns, however it stops")"
check "ship-pr's follow-up route needs no issue" "" "$(grep -nF "with the \`implement\` skill" "$ship" || true)"
check "review-pr keeps a NOT YET round's follow-ups" "yes" "$(has "$review" "in a NOT YET round its follow-ups too")"
check "review-pr sizes a full round with no Round heading" "yes" "$(has "$review" "or it has no \`## Round <n> at <sha>\` heading")"
check "the validator refutes an old problem that is neither P3 nor ELSEWHERE" "yes" "$(has "$root/skills/review-pr/references/validate-findings.md" "Anything else that was already there is REFUTED")"
check "ship-pr records its P3 round in the findings file" "yes" "$(has "$ship" "## P3 round <n> at <sha>")"
check "ship-pr runs a P3 round only while the review cap has room" "yes" "$(has "$ship" "the review cap in step 1 leaves room for one more review")"
check "ship-pr offers ELSEWHERE findings as issues" "yes" "$(has "$ship" "then offer to file each it marks FILE as an issue")"
check "address-review takes a MERGE's P3s" "yes" "$(has "$address" "only the MERGE's follow-ups (P3)")"
check "address-review never re-solves for P3s" "yes" "$(has "$address" "**A P3 round always patches.**")"
check "review-pr keeps ELSEWHERE findings whatever the verdict" "yes" "$(has "$review" "Whatever the verdict, keep this round's ELSEWHERE findings")"
check "the validator no longer lowers fix-later problems to P3" "" \
  "$(grep -niF "merge and fix later" "$root/skills/review-pr/references/validate-findings.md" || true)"
for brief in skills/review-pr/references/lenses.md skills/review-pr/references/owner-review.md \
  skills/review-pr/references/validate-findings.md shared/lenses.md skills/implement/references/lenses.md \
  skills/tackle-issues/references/lenses.md; do
  check "$brief has a place for a bug in unrelated code" "yes" \
    "$(grep -qF -- "ELSEWHERE" "$root/$brief" && echo yes || echo no)"
done
check "implement reruns the gate after fixing minor findings" "yes" \
  "$(has "$root/skills/implement/SKILL.md" "fix the worthwhile ones in this change, rerun the full local gate")"

echo "$passes passed, $failures failed"
[ "$failures" -eq 0 ]
