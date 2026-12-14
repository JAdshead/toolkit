---
name: persona-walk
description: Have two to four personas try a change or a journey in a running web app, to learn whether it makes sense to people who know nothing about why it was built. Each persona is a fresh subagent with no source code and none of your reasoning, on its own device and browser context, attempting the same goals. The orchestrator checks each end state and reports one table of persona by goal, with the friction ranked by what it cost. Use when the user asks for a persona walk, wants personas to try or review a change, a pull request, a mockup or a journey, wants something tested from several users' points of view, or when another skill needs personas to walk a design.
license: MIT
metadata:
  tags: ux testing personas usability browser
---

# Persona walk

Find out whether different users can do what they came to do here, from people who know nothing about why it was built.

For one persona and one goal, scored against the shortest path in the code, use the `ux-goal` skill instead. For a sweep with no goals, use `ux-crawl`. To redesign a whole area, use `redesign-flow`, which runs these walks at every stage.

## Requirements

A browser tool, a running app with test data, and test accounts, as in `ux-goal`. Never real credentials or personal data.

## 1. Frame

Write these down and show the user before the walk. Ask only for what you cannot work out.

- **What is walked:** today's app, a branch or pull request running locally, a prototype or a mockup, and the URL each persona starts at.
- **Personas:** two to four. Use the project's own: `PERSONAS.md` at the repo root, or wherever its agent instructions say they are. If it has none, propose them from the project's docs, each described by what they know and the device they use, never by job title alone, and offer to save them as `PERSONAS.md` so the next walk meets the same people. Include a phone or a tablet when the app is used on one.
- **Goals:** one to three, unless the caller brings its own: things a user comes here to do, each in the user's words with an observable end state, as `ux-goal` step 1 defines one. For a change, pick the goals it touches, and never tell a persona what changed or why.
- **Output folder:** `persona-walk/<slug>/` at the repo root, for logs, screenshots and the report. Do not commit it.

To compare two versions (before and after a change, or two prototypes), walk the same personas through the same goals on each.

## 2. Walk

Every walk follows the attempt in `ux-goal` step 2, with its give-up rule:

- Each persona is a fresh subagent that gets the persona, the goals with their end states, the start URL, the test account and the output folder, and never the source code, the diff, the pull request's text or your reasoning. In `ux-goal`'s prompt, put the persona's description in place of "using this app for the first time": someone who has used the app for years is not a first-time user.
- Each persona gets its own browser context, sized to the persona's device, and personas run one after another unless each has a separate browser. Shared cookies or storage leak one run's state into the next.
- It logs `| Step | Action | Expected | Happened |` for each goal, and ends each goal with the outcome (where it ended up) and an ease score from 1 to 5 with one line of why.
- On each new screen it writes what caught its eye first.
- If clicks or keys stop landing partway through a long run, restart the browser and rerun that goal; do not record a tool fault as friction.
- For full-page screenshots, fixed or sticky elements land mid-page and hide content: make them static before capturing, or a reviewer will report bugs that aren't there.

## 3. Report

Check each end state yourself from the final page or a screenshot, and set the verdict (Completed, Completed with workaround, Failed) as `ux-goal` step 4 does. A workaround is anything off the path the design intends; no shortest path is read from the code.

Write `persona-walk-report.md` in the output folder:

- one table of persona by goal, each cell the verdict and the ease score, with a column per version when two are compared
- the friction ranked by what it cost, rated HIGH, MEDIUM or LOW as `ux-goal` step 4 does, each with who hit it and the smallest fix. What every persona hit comes first. Where a persona looked past what the goal needed next, that is friction too.

Tell the user the table and the top three friction points, one line each.

Then offer the fixes. Friction in a change that is still open is fixed in that change. Anything else is offered as issues the way `ux-goal` step 6 does, and filed only on the user's yes.
