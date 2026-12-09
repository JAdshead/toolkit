#!/usr/bin/env bash
# The owner review runs on the local branch before its pull request opens, and
# review fixes stay local until a review returns MERGE, so CI runs once on the
# reviewed commit instead of once per fix push.
# Usage: test/pre_pr_review_test.sh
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

rules="$root/rules/AGENTS.md"
review="$root/skills/review-pr/SKILL.md"
owner="$root/skills/review-pr/references/owner-review.md"
address="$root/skills/address-review/SKILL.md"
ship="$root/skills/ship-pr/SKILL.md"
implement="$root/skills/implement/SKILL.md"
tackle="$root/skills/tackle-issues/SKILL.md"
before="## Before the pull request opens"

# The rule.
check "the rule reviews the branch before the PR opens" "yes" "$(has "$rules" "Before opening a pull request, review the branch with the \`review-pr\` skill")"
check "the rule opens the PR only once it passes" "yes" "$(has "$rules" "open it only once it passes")"
check "the rule says why fixes stay local" "yes" "$(has "$rules" "every push to an open pull request runs its CI again")"
check "the rule no longer puts the review after opening" "no" "$(has "$rules" "After opening or updating a pull request")"
check "the rule still covers a PR whose head moved" "yes" "$(has "$rules" "whose head moved after it opened")"

# review-pr reviews a branch with no PR.
check "review-pr has a section for the review before the PR opens" "yes" "$(has "$review" "$before")"
check "review-pr step 1 sends a branch with no PR to that section" "yes" "$(in_section "$review" "## Part 0" "is a branch round")"
check "a branch round reads no CI" "yes" "$(in_section "$review" "$before" "CI is not read")"
check "a branch round tells reviewers CI has not run" "yes" "$(in_section "$review" "$before" "No pull request yet: CI has not run")"
check "a branch round reviews the drafted title and body" "yes" "$(in_section "$review" "$before" "the drafted title and body")"
check "a branch round gives reviewers the commit messages" "yes|yes" "$(in_section "$review" "$before" "commits.txt")|$(has "$owner" "commits.txt")"
check "a pre-open MERGE stands once the PR opens at the same commit" "yes" "$(in_section "$review" "$before" "the verdict stands")"
check "a head that moves after opening is reviewed again" "yes" "$(in_section "$review" "$before" "If the head moves after that")"
check "a branch round keeps an open PR's number and text" "yes" "$(in_section "$review" "$before" "keep \`<pr>\` as its number")"

# Fixes stay local.
check "address-review never pushes" "yes|no" "$(has "$address" "Don't push")|$(has "$address" "ask the user before pushing")"
check "address-review goes back to a branch round" "yes" "$(has "$address" "as a branch round on your worktree")"
check "ship-pr keeps a fix local" "yes|no" "$(has "$ship" "don't push its commit")|$(has "$ship" "push its commit, and go back to step 1")"
check "ship-pr pushes once, at MERGE" "yes" "$(has "$ship" "push it now, once")"
check "ship-pr opens a branch's PR with the reviewed text" "yes" "$(has "$ship" "open the PR with the reviewed title and body")"
check "ship-pr skips its review for a verdict the caller already has" "yes" "$(has "$ship" "a MERGE verdict from \`review-pr\` for the PR's current head")"

# implement and tackle-issues review before they open.
check "implement's owner review runs before the PR" "yes" "$(in_section "$implement" "## Phase 3" "branch round")"
check "implement opens the PR with the reviewed text" "yes" "$(in_section "$implement" "## Phase 4" "the reviewed title and body")"
check "implement does not review the PR again when its head is the reviewed commit" "yes" "$(in_section "$implement" "## Phase 5" "is not reviewed again")"
check "tackle-issues' owner review runs before the go-ahead" "yes" "$(in_section "$tackle" "## Phase 6" "branch round")"
check "tackle-issues does not review the PR again when its head is the reviewed commit" "yes" "$(in_section "$tackle" "## Phase 7" "is not reviewed again")"
check "neither hands off to review-pr after opening" "no|no" "$(has "$implement" "Once the PR is open, hand off to the \`review-pr\` skill")|$(has "$tackle" "Once the PR is open, hand off to the \`review-pr\` skill")"
check "the lens reports go to review-pr before the PR opens" "no" "$(has "$root/shared/lens-inputs.md" "Once the PR is open, give the folder")"

# Follow-ups from the review of this change.
check "the lens brief names a branch round's drafted PR text and commit messages" "yes|yes" "$(has "$root/shared/lenses.md" "the drafted title and body in \`pr.json\`")|$(has "$root/shared/lenses.md" "commits.txt")"
check "a branch round on an open PR leaves out step 5's GitHub head check" "yes" "$(in_section "$review" "$before" "leave out its \`headRefOid\` check")"
check "a resumed open PR has no verdict, so it is reviewed" "yes" "$(in_section "$tackle" "## Resume" "has no MERGE verdict for the PR's current head")"

check "a branch round says what its base is" "yes" "$(in_section "$review" "$before" "\`<base>\` is the base the caller names, else the repo's default branch")"
check "ship-pr's 3-review ask covers a branch with no PR yet" "yes" "$(has "$ship" "For a branch with no PR yet, that merge opens the PR with the open findings listed in its body")"
check "ship-pr reports a branch with no PR by its branch name" "yes" "$(has "$ship" "A branch whose PR never opened has no number: report it by its branch name")"
check "review-pr's 3-round ask covers a branch with no PR yet" "yes" "$(has "$review" "For a branch with no PR yet, that merge opens the PR with the open findings listed in its body")"

check "CI runs this test" "yes" "$(has "$root/.github/workflows/validate.yml" "test/pre_pr_review_test.sh")"

echo "$passes passed, $failures failed"
[ "$failures" -eq 0 ]
