---
name: ui-design
description: Build or restyle UI by looking at it. Follows the project's DESIGN.md (or starts one from a template), proposes two or three distinct directions with screenshots before a new look and two or three mocked-up options before a structural change to an existing screen, builds one screen at a time with every state, avoids banned AI-default styles, screenshots each state on desktop and mobile, and, unless the change is small and inside an existing look, has a fresh subagent critique the screenshots. Use when building, restyling or polishing a page, screen or component, or when the user says the UI looks generic or off.
license: MIT
metadata:
  tags: ui design frontend screenshots visual-review
---

# UI Design

Never call UI work done without seeing it. Plausible CSS read as code produces generic UI; the screenshot is the evidence.

## 1. Design source

Follow the project's `DESIGN.md`. If it has none, copy [references/DESIGN.md](references/DESIGN.md) to the repo root and fill it in with the user before building. Every value on a screen comes from its systems: its scales, tokens and components. If the Systems checks in [references/refinement.md](references/refinement.md) find many one-off values, or the same one repeated, the system is missing a step or doesn't exist: fix `DESIGN.md` first, with the user, then move the screens onto it.

For a small change inside an existing look (a spacing, colour or copy fix), with or without a `DESIGN.md`, skip this step and the critique (step 5); still screenshot it (step 4).

## 2. Directions and options

Show the user what it could look like before you build it, and build only what they pick. First say in one line what you take the work to cover: which screens, and whether the design system itself changes or only the screens that use it.

- **A new look or a restyle:** propose two or three genuinely different directions (type, colour, density, layout), each with a screenshot of one key screen. Use the `ui-ux-pro-max` skill for palettes, font pairings and styles when it is available. Record the chosen direction in `DESIGN.md`.
- **A structural change inside an existing look** (a screen's layout, what it leads with, how an interaction works, a new component): mock up two or three options that differ in structure, not styling, using only `DESIGN.md`'s scales and tokens, and its components where one exists. Each is a screenshot of a static page on the app's real stylesheet, with one line on what it leads with and what it gives up. Mock-ups avoid the Banned defaults below, as built screens do.
- **A small change** (a spacing, colour or copy fix): skip this step.

Let the user pick one, or a mix, before building. If the design is already picked (an issue, spec, chosen prototype or approved mock-up fixes it, as in and after `redesign-flow`), build that.

## 3. Build

Build one screen at a time. First write its journey in a few lines: what the user comes to the screen to do, what they should notice first, the action that moves them on, and where that leads. Hierarchy serves that journey: the most important element is the one that leads the user to their next step. Give the screen every state: empty, loading, error, long text, many items, and the states that change what matters most, such as something that needs the user's attention or a step already done. Apply [references/refinement.md](references/refinement.md) (systems, hierarchy, spacing, type, colour, depth, images, finishing) using only `DESIGN.md`'s tokens. Avoid every item in Banned defaults below unless `DESIGN.md` asks for it.

## 4. Look

Screenshot each state at 1280 and 375 px wide (the browser or Playwright tooling this session has), signed in as a test account with test data: never real credentials or personal data. Look at the states that change what matters most side by side in greyscale: what catches the eye first should follow the journey, and move when the state moves. If two such states read the same, the hierarchy is not doing its job. Look at every screenshot and fix what is off (alignment, spacing, overflow, contrast, a banned default, a breach of `references/refinement.md`) before moving on. To polish a screen that already exists, run that file's pass on it first. When the work goes into a pull request, attach the final screenshots, the new ones only, with the `pr-media` skill.

## 5. Critique

Spawn a fresh subagent: no fork, no code, nothing of your reasoning. If your agent has no subagents, start a new headless process with the same prompt (for example `codex exec` or `gemini -p`) in an empty directory outside the repo. Give it the screenshots (as absolute file paths, so a headless process can open them), `DESIGN.md`, this skill's Banned defaults section verbatim, the absolute path to `references/refinement.md` (for the same reason), and who the user is and what the screen is for. Do not give it the journey. Ask it first to look at each screenshot for five seconds and say what it noticed first, second and third, and what it would do next. Then ask it to list what looks generic, broken or off-brand, any banned default it sees, and any refinement rule broken (by its number), each marked serious or minor. Compare its five-second read with the journey yourself: where they differ, that is a serious problem.

Fix the serious problems and take new screenshots. Stop when a round finds nothing serious, or after two rounds; hand the remaining minor findings to the user.

## Banned defaults

- **Purple-to-blue gradients** as backgrounds, buttons or headline text.
- **Emoji as icons** in headings, buttons or lists.
- **Glassmorphism** (frosted, blurred translucent cards) without a reason in `DESIGN.md`.
- **Everything centred**: centred hero, centred text blocks, symmetric card grids by default.
- **Three identical feature cards** with an icon, a title and two lines each.
- **Uniform large radius and soft shadow** on every element.
- **Inter or system font everywhere** with no type scale or contrast between levels.
- **Grey-on-grey low-contrast text** below WCAG AA.
- **Placeholder copy** (lorem ipsum, "Welcome to our platform", "Get started today").
