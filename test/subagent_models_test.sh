#!/usr/bin/env bash
# Skills that fan out subagents name a model per role, from one shared
# statement (shared/subagent-models.md): the lighter model finds (the
# Correctness, Tests, Simplicity and UX lenses, CI-log analysis, refine
# proposers, tech-debt scanners); the session model decides and writes (the
# Security and domain lenses, owners, validators, implementers, fixers,
# per-PR shippers).
# Usage: test/subagent_models_test.sh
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
# The first line of file $1 containing $2.
line() { grep -F -m1 -- "$2" "$1" 2>/dev/null || true; }
# yes when the spawn line $2 in file $1 exists and contains $3.
line_has() {
  local l; l="$(line "$1" "$2")"
  if [ -n "$l" ] && printf '%s' "$l" | grep -qiF -- "$3"; then echo yes; else echo no; fi
}

models="$root/shared/subagent-models.md"
lighter='model: "sonnet"'

# One shared statement of the split.
check "the split lives in shared/" "yes" "$([ -f "$models" ] && echo yes || echo no)"
check "the split names the Claude Code form of the lighter model" "yes" "$(has "$models" "$lighter")"
check "the split says what other agents use" "yes" "$(has "$models" "their lighter tier if they have one, else the session model")"
check "the split keeps the Security and domain lenses on the session model" "yes" "$(has "$models" "| Security and domain lenses;")"
check "the split says verdicts and code come from the session model" "yes" "$(has "$models" "Verdicts and code always come from the session model")"
for skill in review-pr implement tackle-issues refine-issues tech-debt; do
  check "$skill has the shared split" "yes" "$(cmp -s "$models" "$root/skills/$skill/references/subagent-models.md" && echo yes || echo no)"
done

# Lighter-model spawn sites name it.
review="$root/skills/review-pr/SKILL.md"
inputs="$root/shared/lens-inputs.md"
tackle="$root/skills/tackle-issues/SKILL.md"
templates="$root/skills/tackle-issues/references/subagent-templates.md"
refine="$root/skills/refine-issues/SKILL.md"
debt="$root/skills/tech-debt/SKILL.md"
implement="$root/skills/implement/SKILL.md"
address="$root/skills/address-review/SKILL.md"
ship="$root/skills/ship-pr/SKILL.md"
validate="$root/skills/validate-issues/SKILL.md"

review_lens="Otherwise spawn, in parallel, one fresh reviewer per lens"
inputs_lens="Then run one fresh reviewer per lens"
tackle_ci="spawn a **CI analysis subagent**"
refine_propose="For each issue in the batch, spawn a fresh subagent"
debt_scan="give each category its own subagent"

check "review-pr's lenses run on the lighter model" "yes" "$(line_has "$review" "$review_lens" "$lighter")"
check "review-pr's Security lens runs on the session model" "yes" "$(line_has "$review" "$review_lens" "Security lens on the session model")"
check "review-pr names which lenses run on the lighter model" "yes" "$(line_has "$review" "$review_lens" "Correctness, Tests, Simplicity and UX lenses on the lighter model")"
check "implement and tackle-issues' lenses run on the lighter model" "yes" "$(line_has "$inputs" "$inputs_lens" "$lighter")"
check "their Security and domain lenses run on the session model" "yes" "$(line_has "$inputs" "$inputs_lens" "Security lens and any domain lens on the session model")"
check "tackle-issues' CI analysis runs on the lighter model" "yes" "$(line_has "$tackle" "$tackle_ci" "$lighter")"
check "refine-issues' proposers run on the lighter model" "yes" "$(line_has "$refine" "$refine_propose" "$lighter")"
check "tech-debt's category scanners run on the lighter model" "yes" "$(line_has "$debt" "$debt_scan" "$lighter")"
check "the subagent templates no longer leave the model to chance" "no" "$(has "$templates" "Model choice is up to you")"

# Session-model spawn sites say so and never name the lighter model.
session_site() {
  local name="$1" file="$2" pattern="$3"
  check "$name runs on the session model" "yes" "$(line_has "$file" "$pattern" "session model")"
  check "$name never names the lighter model" "no" "$(line_has "$file" "$pattern" "sonnet")"
}
session_site "review-pr's owners" "$review" "Spawn fresh owner reviewers"
session_site "review-pr's validator" "$review" "Otherwise spawn one fresh validator"
session_site "validate-issues' validator" "$validate" "Spawn a fresh validator"
session_site "refine-issues' validator" "$refine" "Spawn one fresh validator per batch"
session_site "implement's implementer" "$implement" "Delegate this to one implementation subagent"
session_site "tackle-issues' implementers" "$tackle" "spawn an **implementation subagent**"
session_site "tackle-issues' fixers" "$tackle" "spawn a **fix subagent**"
session_site "address-review's patcher" "$address" "with the findings verbatim, \`problem.md\`"
session_site "address-review's re-solver" "$address" "with \`problem.md\`, the confirmed findings"
session_site "ship-pr's per-PR orchestrators" "$ship" "Spawn one fresh subagent per PR"

# Nothing else names the lighter model, so no verdict or code moves to it unnoticed.
allowed=("$review_lens" "$inputs_lens" "$tackle_ci" "$refine_propose" "$debt_scan")
stray=""
while IFS= read -r hit; do
  ok=0
  for pattern in "${allowed[@]}"; do
    case "$hit" in *"$pattern"*) ok=1 ;; esac
  done
  [ "$ok" -eq 1 ] || stray="$stray${hit%%:*} "
done < <(grep -rniF sonnet "$root/skills" "$root/shared" --include='*.md' | grep -vF "subagent-models.md:")
check "only the lighter roles' spawn sites name the lighter model" "" "$stray"

echo "$passes passed, $failures failed"
[ "$failures" -eq 0 ]
