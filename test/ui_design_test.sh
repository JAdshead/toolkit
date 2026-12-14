#!/usr/bin/env bash
# The ui-design skill makes agents look at UI before calling it done: an
# init'd repo's rules point to it, and the skill keeps its DESIGN.md template,
# its directions step, one banned-defaults list (the template and the critic
# both use it, nothing copies it), desktop and mobile screenshots, and a
# bounded fresh critique.
# Usage: test/ui_design_test.sh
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
has() { if [ -f "$1" ] && grep -qiF -- "$2" "$1"; then echo yes; else echo no; fi; }
# section FILE HEADING-PREFIX: the lines under a "## " heading, up to the next one.
section() {
  [ -f "$1" ] || return 0
  awk -v h="## $2" 'index($0, h) == 1 { on = 1; next } /^## / { on = 0 } on' "$1"
}

skill="$root/skills/ui-design/SKILL.md"
template="$root/skills/ui-design/references/DESIGN.md"

mkdir -p "$work/repo"
"$root/bin/toolkit" init "$work/repo" >/dev/null 2>&1
agents="$work/repo/AGENTS.md"

check "an init'd repo's rules say never call UI done unseen" "yes" \
  "$(has "$agents" "Never call UI work done without seeing it")"
check "an init'd repo's rules point to the ui-design skill" "yes" "$(has "$agents" "\`ui-design\` skill")"
check "an init'd repo's rules critique all but small changes inside an existing look, as the skill does" "yes" \
  "$(has "$agents" "critique all but small changes inside an existing look")"
check "an init'd repo's rules name both things settled first: a direction, or options" "yes" \
  "$(has "$agents" "(setting a new look's direction, or picking between options for a structural change, first)")"

check "the skill ships a DESIGN.md template" "yes" "$([ -f "$template" ] && echo yes || echo no)"
check "the skill copies in the template when there is no DESIGN.md" "yes" \
  "$(has "$skill" "references/DESIGN.md")"
check "the skill proposes two or three directions before building" "yes" \
  "$(has "$skill" "two or three genuinely different directions")"
options="$(section "$skill" "2.")"
in_options() { printf '%s' "$options" | grep -qiF -- "$1" && echo yes || echo no; }
check "a structural change inside an existing look gets mocked-up options before building" "yes|yes" \
  "$(in_options "A structural change inside an existing look")|$(in_options "two or three options")"
check "the options differ in structure, not styling" "yes" "$(in_options "differ in structure, not styling")"
check "the options stay inside the project's design system" "yes" \
  "$(in_options "only \`DESIGN.md\`'s scales and tokens, and its components where one exists")"
check "the user picks an option before anything is built" "yes" \
  "$(in_options "Let the user pick one, or a mix, before building")"
check "a design already picked is built, not put to the user again" "yes" "$(in_options "If the design is already picked")"
check "an option is mocked up on a static page, not built on the real screen" "yes|no" \
  "$(in_options "Each is a screenshot of a static page on the app's real stylesheet")|$(in_options "of the real screen or")"
check "mock-ups avoid the banned defaults too" "yes" "$(in_options "Banned defaults")"
check "the scope is said back before mocking" "yes" \
  "$(in_options "whether the design system itself changes")"
check "a small change still skips directions and options" "yes" "$(in_options "A small change")"
check "changes inside an existing look no longer skip the step wholesale" "no" \
  "$(in_options "Skip this for changes inside an existing look")"
check "the description names the options, for a structural change" "yes" \
  "$(sed -n 3p "$skill" | grep -qiF "mocked-up options before a structural change to an existing screen" && echo yes || echo no)"
look="$(section "$skill" "4.")"
check "the look step screenshots at desktop width" "yes" \
  "$(printf '%s' "$look" | grep -qF "1280" && echo yes || echo no)"
check "the look step screenshots at mobile width" "yes" \
  "$(printf '%s' "$look" | grep -qF "375" && echo yes || echo no)"
check "a small change inside an existing look skips the design source step" "yes" \
  "$(section "$skill" "1." | grep -qiF "small change inside an existing look" && echo yes || echo no)"

# One banned list, in the skill. Each item leads with a bold name.
banned="$(section "$skill" "Banned defaults" | grep -oE '^- \*\*[^*]+\*\*' | sed -E 's/^- \*\*//; s/\*\*$//')"
check "the skill lists at least five banned defaults" "yes" \
  "$([ "$(printf '%s' "$banned" | grep -c .)" -ge 5 ] && echo yes || echo no)"
check "the template points to the skill's Banned defaults" "yes" "$(has "$template" "Banned defaults")"
copied=""
while IFS= read -r item; do
  [ -n "$item" ] && grep -qiF -- "$item" "$template" 2>/dev/null && copied="$copied$item; "
done <<< "$banned"
check "the template copies no banned default (it points to the list)" "" "$copied"

critique="$(section "$skill" "5.")"
check "a fresh subagent critiques, not a fork" "yes" \
  "$(printf '%s' "$critique" | grep -qiF "fresh subagent" && printf '%s' "$critique" | grep -qiF "no fork" && echo yes || echo no)"
check "the critic is given the Banned defaults" "yes" \
  "$(printf '%s' "$critique" | grep -qiF "Banned defaults" && echo yes || echo no)"
check "a headless critic gets the screenshots as file paths" "yes" \
  "$(printf '%s' "$critique" | grep -qiF "absolute file paths" && echo yes || echo no)"
check "the look step never screenshots real credentials or personal data" "yes" \
  "$(printf '%s' "$look" | grep -qiF "never real credentials or personal data" && echo yes || echo no)"
check "the small-change exemption holds with or without a DESIGN.md" "yes" \
  "$(section "$skill" "1." | grep -qiF "with or without a \`DESIGN.md\`" && echo yes || echo no)"
check "the description says small changes skip the critique" "yes" \
  "$(sed -n 3p "$skill" | grep -qiF "unless the change is small and inside an existing look" && echo yes || echo no)"
check "the critique stops after two rounds" "yes" \
  "$(printf '%s' "$critique" | grep -qiF "two rounds" && echo yes || echo no)"
check "the critique falls back to a headless process without subagents" "yes" \
  "$(printf '%s' "$critique" | grep -qiF "If your agent has no subagents, start a new headless process with the same prompt" && echo yes || echo no)"

# implement runs the Look and Critique steps on a UI change before the PR
# opens, and hands the screenshots on so nothing captures them twice (#73).
implement="$root/skills/implement/SKILL.md"
review="$root/skills/review-pr/SKILL.md"
media="$root/skills/pr-media/SKILL.md"
lenses="$root/shared/lenses.md"
inputs="$root/shared/lens-inputs.md"
build="$(section "$implement" "Phase 2")"
in_build() { printf '%s' "$build" | grep -qiF -- "$1" && echo yes || echo no; }
check "implement runs ui-design's Look and Critique steps when the diff touches UI" "yes|yes" \
  "$(in_build "If the diff touches UI")|$(in_build "\`ui-design\` skill's Look and Critique steps")"
check "implement screenshots the base as well as the head" "yes|yes" "$(in_build "at the head")|$(in_build "the base's")"
check "implement keeps the screenshots with the commit they show" "yes|yes" \
  "$(in_build "<scratch>/implement-<id>-screens/")|$(in_build "head.txt")"
check "implement names the head's screenshots as pr-media does, and keeps the base's apart" "yes|yes" \
  "$(in_build "stay-card-1280.png")|$(in_build "the base's into its \`base/\` folder")"
# ui-design owns the widths, when to skip the critique and its fix-and-retake
# loop; implement defers to it rather than keeping a second copy (#96).
check "implement leaves the widths, the critique's exemption and its loop to ui-design" "yes|no|no|no|no" \
  "$(in_build "following that skill for the widths, when to skip the critique and when to stop")|$(in_build "375")|$(in_build "small change inside an existing look")|$(in_build "fresh subagent")|$(in_build "take the screenshots again")"
check "implement makes ui-design's fixes under its own test rules" "yes" "$(in_build "making its fixes under the same test rules")"
check "implement reuses the screenshots only while they show the head" "yes" "$(in_build "while \`head.txt\` is still the head")"
check "implement gives pr-media the screenshots" "yes" \
  "$(section "$implement" "Phase 4" | grep -qiF "give it Phase 2's screenshots" && echo yes || echo no)"
check "implement gives review-pr the screenshots" "yes" \
  "$(section "$implement" "Phase 3" | grep -qiF "Phase 2's screenshots" && echo yes || echo no)"
check "the pre-PR lens inputs carry the screenshots only when they show the commit reviewed" "yes" \
  "$(has "$inputs" "= \"<sha>\" ] && cp -R \"\$screens\" \"\$in/screenshots\"")"
check "the lens brief points the UX lens at the screenshots" "yes" "$(has "$lenses" "\`screenshots/\`: the changed screens at the base and at this commit, for the UX lens")"
check "review-pr copies a caller's screenshots of the reviewed commit for the UX lens" "yes" \
  "$(has "$review" "whose \`head.txt\` is \`sha\`, copy them to \`\$in/screenshots/\`")"
check "pr-media attaches a caller's screenshots of the PR's head instead of capturing them again" "yes|yes" \
  "$(has "$media" "whose \`head.txt\` is the PR's head")|$(has "$media" "instead of capturing them again")"
check "the README says implement runs ui-design on a UI change" "yes" \
  "$(grep -F "| \`implement\` |" "$root/README.md" | grep -qF "\`ui-design\`" && echo yes || echo no)"

check "the README lists the skill" "yes" "$(has "$root/README.md" "| \`ui-design\` |")"

# Refinement rules: one reference the builder, the look step and the critic
# all use, which never overrides the project's DESIGN.md.
rules="$root/skills/ui-design/references/refinement.md"
check "the skill ships refinement rules" "yes" "$([ -f "$rules" ] && echo yes || echo no)"
check "the build step applies the refinement rules" "yes" \
  "$(section "$skill" "3." | grep -qF "references/refinement.md" && echo yes || echo no)"
check "the look step checks screenshots against the refinement rules" "yes" \
  "$(printf '%s' "$look" | grep -qF "references/refinement.md" && echo yes || echo no)"
check "the critic is given the refinement rules as an absolute path, like the screenshots" "yes" \
  "$(printf '%s' "$critique" | grep -qF "the absolute path to \`references/refinement.md\`" && echo yes || echo no)"
check "the refinement rules never override DESIGN.md" "yes" "$(has "$rules" "\`DESIGN.md\` wins")"
check "the refinement rules add no tokens of their own" "yes" "$(has "$rules" "never a reason to add a colour, font, size or shadow")"
check "the refinement rules run in a fixed order: systems, then hierarchy" "Systems|Hierarchy" \
  "$(grep -E '^## [0-9]+\. ' "$rules" 2>/dev/null | head -2 | sed -E 's/^## [0-9]+\. //' | paste -sd '|' -)"
check "the refinement rules call inline styles and one-off values a smell" "yes" \
  "$(has "$rules" "Inline styles and one-off values are a smell")"
check "the refinement rules send many breaches back to the system" "yes" \
  "$(has "$rules" "Many breaches mean the system needs work")"
# Run the documented S4 count on a sample view: a value behind a breakpoint or
# state prefix is the same one-off and must count with the bare one.
count_cmd="$(awk '/^# S4:/ { on = 1; next } on && !/^#/ { print; exit }' "$rules" 2>/dev/null)"
mkdir -p "$work/views"
printf '%s\n' '<p class="text-[10px] md:text-[10px] hover:text-[10px] p-[13px]">x</p>' > "$work/views/sample.html.erb"
top=""
[ -n "$count_cmd" ] && top="$(cd "$work" && bash -c "${count_cmd//app\/views/views}" 2>/dev/null | head -1 | tr -s ' ' | sed 's/^ //')"
check "the refinement checks count repeated one-off values, prefixes and all" "3 text-[10px]" "$top"
# Run the documented C1 and C2 checks on a sample view: each line holds one
# breach the check must catch.
doc_cmd() { awk -v h="# $1:" 'index($0, h) == 1 { on = 1; next } on && !/^#/ { print; exit }' "$rules" 2>/dev/null; }
hits() {
  local cmd; cmd="$(doc_cmd "$1")"
  [ -n "$cmd" ] || return 0
  (cd "$work" && bash -c "${cmd//app\/views/$2}" 2>/dev/null | wc -l | tr -d ' ')
}
mkdir -p "$work/hex" "$work/faded"
printf '%s\n' '<p class="bg-[#fff]">x</p>' '<p class="text-[#1a2b3c]">x</p>' '<button data-action="click->list#add">x</button>' > "$work/hex/sample.html.erb"
printf '%s\n' '<p class="text-white/70">x</p>' '<p class="text-gray-500/60">x</p>' '<p class="opacity-60">x</p>' > "$work/faded/sample.html.erb"
check "the raw hex check catches 3- and 6-digit hex, not a Stimulus action" "2" "$(hits C1 hex)"
check "the faded text check catches named and numbered colours and opacity" "3" "$(hits C2 faded)"
check "the build step names every refinement section, systems first" "yes" \
  "$(section "$skill" "3." | grep -qF "(systems, hierarchy, spacing, type, colour, depth, images, finishing)" && echo yes || echo no)"
check "the design source step fixes a missing or thin system before polishing screens" "yes" \
  "$(section "$skill" "1." | grep -qF "fix \`DESIGN.md\` first" && echo yes || echo no)"
check "the template says every value comes from its systems" "yes" \
  "$(has "$template" "inline styles and one-off values")"
check "the README says ui-design refines against its rules" "yes" \
  "$(grep -F "| \`ui-design\` |" "$root/README.md" | grep -qiF "refinement rules" && echo yes || echo no)"
check "the build step writes the screen's journey down before building" "yes" \
  "$(section "$skill" "3." | grep -qF "what they should notice first" && echo yes || echo no)"
check "the build step builds the states that change what matters most" "yes" \
  "$(section "$skill" "3." | grep -qF "states that change what matters most" && echo yes || echo no)"
check "the look step compares those states side by side in greyscale" "yes" \
  "$(section "$skill" "4." | grep -qF "side by side in greyscale" && echo yes || echo no)"
check "the critic gets no journey and reports a five-second read" "yes" \
  "$(section "$skill" "5." | grep -qF "five seconds" && section "$skill" "5." | grep -qF "Do not give it the journey" && echo yes || echo no)"
check "the orchestrator compares the five-second read with the journey" "yes" \
  "$(section "$skill" "5." | grep -qF "Compare its five-second read with the journey yourself" && echo yes || echo no)"

echo "$passes passed, $failures failed"
[ "$failures" -eq 0 ]
