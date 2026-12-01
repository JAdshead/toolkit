#!/usr/bin/env bash
# Projects set up with the toolkit write tests first, never write a bad test,
# prove behaviour another way only with before-and-after evidence and a named
# exception, and check the real thing before calling work done. No skill
# softens that, and review-pr blocks behaviour with no proof.
# Usage: test/tdd_test.sh
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
root="$here/.."
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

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
# contains TEXT NEEDLE: like has, but for text already pulled out of a file.
contains() { if grep -qiF -- "$2" <<<"$1"; then echo yes; else echo no; fi; }

mkdir -p "$work/repo"
"$root/bin/toolkit" init "$work/repo" >/dev/null 2>&1
agents="$work/repo/AGENTS.md"

check "an init'd repo's rules require tests first" "yes" "$(has "$agents" "**Test first.**")"
check "an init'd repo's rules make bug fixes start with a reproduction" "yes" \
  "$(has "$agents" "Every bug fix starts with a reproduction")"
check "an init'd repo's rules say a bad test is worse than none" "yes" \
  "$(has "$agents" "A bad test is worse than none")"
check "an init'd repo's rules no longer say TDD is only a default" "no" "$(has "$agents" "TDD by default")"
check "an init'd repo's rules require checking the real thing" "yes" \
  "$(has "$agents" "Check the real thing before calling it done")"
check "an init'd repo's rules block merging unproven behaviour" "yes" \
  "$(has "$agents" "A behaviour change with no proof that fails without it is not ready to merge.")"

softened="$(grep -rliE "where practical|TDD by default|cannot be tested first|test(-| )first where (it|one) applies" "$root/skills" "$root/shared" "$root/rules" || true)"
check "no skill or rule softens test-first" "" "$softened"

# Every place that lets a no-behaviour change skip the test names the same list.
exceptions="docs, comments, formatting, plain config"
check "the rules name the no-behaviour exceptions" "yes" "$(has "$root/rules/AGENTS.md" "$exceptions")"
other_list="$(grep -rniE "no(-| )behaviour" "$root/skills" "$root/shared" "$root/rules" | grep -vF "$exceptions" || true)"
check "every no-behaviour exception names the same list" "" "$other_list"
check "address-review names the no-behaviour exceptions" "yes" \
  "$(has "$root/skills/address-review/SKILL.md" "$exceptions")"
fallback="closest repeatable check"
for f in rules/AGENTS.md skills/implement/SKILL.md skills/tackle-issues/references/subagent-templates.md; do
  check "$f allows the same fallback when no good test can reach the behaviour" "yes" "$(has "$root/$f" "$fallback")"
  check "$f checks the real thing before done" "yes" "$(has "$root/$f" "real thing")"
done

# The fallback is never a free pass: wherever it appears, it needs the check
# seen failing before the change and a named exception.
while IFS= read -r f; do
  check "${f#"$root"/} pairs the fallback with failing-before evidence" "yes" "$(has "$f" "failing before the change")"
  check "${f#"$root"/} pairs the fallback with a named exception" "yes" "$(has "$f" "name the exception")"
done < <(grep -rliF "$fallback" "$root/skills" "$root/shared" "$root/rules")

check "review-pr's Tests lens blocks behaviour with no proof" "yes" \
  "$(has "$root/skills/review-pr/references/lenses.md" "behaviour change with no proof that fails without it is P2")"
check "review-pr's owner blocks behaviour with no proof" "yes" \
  "$(has "$root/skills/review-pr/references/owner-review.md" "behaviour change with no proof that fails without it")"
check "review-pr's owner blocks an exception a good test could have covered" "yes" \
  "$(has "$root/skills/review-pr/references/owner-review.md" "a good test could reach")"
# An owner still malformed after its replacement leaves no finding to fix.
malformed_owner="$(grep -F '**NOT YET with the owner output malformed:**' "$root/skills/review-pr/SKILL.md")"
check "review-pr: a twice-malformed owner gives NOT YET with the owner output malformed" "yes" \
  "$(has "$root/skills/review-pr/SKILL.md" "the result is NOT YET with the owner output malformed")"
check "review-pr: another owner's confirmed findings still go to address-review" "yes" \
  "$(has "$root/skills/review-pr/SKILL.md" "unless another owner has a CONFIRMED or UNCLEAR blocking finding")"
check "review-pr: a twice-malformed owner's output is shown to the user and the review stops" "yes" \
  "$(contains "$malformed_owner" "show it, and stop")"
check "review-pr: a twice-malformed owner is not handed to address-review" "yes" \
  "$(contains "$malformed_owner" "do not hand off to \`address-review\`")"

implement="$root/skills/implement/SKILL.md"
lenses="$root/shared/lenses.md"
check "the Tests lens accepts a named exception with a before-and-after check" "yes" \
  "$(has "$lenses" "an exception the author names with a repeatable check and its output before and after")"
check "the Tests lens blocks an exception a good test could reach" "yes" \
  "$(has "$lenses" "an exception that a good test could reach is P2")"
check "implement gives the lenses the subagent's EXCEPTIONS" "yes" \
  "$(has "$implement" "the subagent's EXCEPTIONS go in \`exceptions.md\`")"

tackle="$root/skills/tackle-issues/references"
check "tackle-issues reviews tests through the shared Tests lens" "yes" \
  "$(has "$root/skills/tackle-issues/SKILL.md" "through the lenses in \`references/lenses.md\`")"
check "tackle-issues gives each Phase 5 reviewer the subagents' named exceptions" "yes" \
  "$(has "$tackle/lens-inputs.md" "every named exception the implementation and fix subagents reported")"
fix_subagent="$work/fix-subagent.md"
awk '/^## Fix subagent/{on=1; next} /^## /{on=0} on' "$tackle/subagent-templates.md" >"$fix_subagent"
check "the tackle-issues fix subagent may use the fallback" "yes" "$(has "$fix_subagent" "$fallback")"
check "the tackle-issues fix subagent shows its check failing before the change" "yes" \
  "$(has "$fix_subagent" "failing before the change")"
check "the tackle-issues fix subagent reports a named exception in NOTES" "yes" \
  "$(has "$fix_subagent" "name the exception, why, and the check in NOTES")"
check "the tackle-issues PR body names exceptions" "yes" "$(has "$tackle/subagent-templates.md" "## Exceptions")"
check "the tackle-issues PR body reports the real-thing check" "yes" \
  "$(has "$tackle/subagent-templates.md" "## Real-thing check")"

# Named exceptions read the same everywhere (#44).
check "the Tests lens takes a named exception's check as a bug fix's proof" "yes" \
  "$(has "$lenses" "(a bug fix needs a reproduction). The proof is a test, or an exception")"
check "tackle-issues' reviewers no longer demand a test for every bug fix" "no" \
  "$(has "$tackle/review-prompts.md" "Each bug fix has a test that fails without the fix.")"
any_fail="$(grep -F -- "- **Any BLOCKING:**" "$implement")"
check "implement adds a review fix's named exception to EXCEPTIONS" "yes" \
  "$(contains "$any_fail" "add it to EXCEPTIONS")"
check "review-pr's owner blocks a bad test" "yes" \
  "$(contains "$(grep -F -- "- **P2:**" "$root/skills/review-pr/references/owner-review.md")" "a bad test")"
check "implement names a behaviour exception in the PR, as the rules do" "yes" \
  "$(has "$implement" "name the exception and why in EXCEPTIONS, for the PR")"
check "implement no longer names a behaviour exception only in the commit" "no" \
  "$(has "$implement" "name the exception and why in the commit")"
# implement and tackle-issues open the implementation prompt with the same test-first sentence.
opener="Write no production code until a failing test, or a named exception's failing check, needs it"
check "implement's subagent opens test-first with the named exception allowed" "yes" \
  "$(contains "$(grep -F "Repeat until every requirement" "$implement")" "$opener")"
check "tackle-issues' subagent opens test-first with the named exception allowed" "yes" \
  "$(has "$tackle/subagent-templates.md" "$opener")"
check "implement no longer opens with a bare failing-test rule" "no" \
  "$(has "$implement" "Never write production code without a failing test first;")"
check "tackle-issues no longer opens with a bare failing-test rule" "no" \
  "$(has "$tackle/subagent-templates.md" "No production code without a failing test that needs it;")"

echo "$passes passed, $failures failed"
[ "$failures" -eq 0 ]
