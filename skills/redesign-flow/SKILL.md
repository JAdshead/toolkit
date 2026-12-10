---
name: redesign-flow
description: Redesign one area of a web app around what its users are trying to do, from evidence rather than taste. Inventories everything the area does today, has persona subagents with no source code try the same goals on the current app and then on two or three clickable prototypes, turns the winner into a mockup on the app's real CSS for the user to walk, settles the open decisions one at a time, writes a sliced build tracker, and walks the real app with the same personas as the slices land. Use when the user says a screen or flow is confusing, hard to use or not intuitive, asks to redesign or rethink an area (not just restyle it), or wants the same redesign process run on another screen.
license: MIT
metadata:
  tags: ux redesign personas prototype mockup planning
---

# Redesign flow

Redesign one area of an app so its users can do what they came to do, and prove it with the same people and the same goals at every stage: today's app, the prototypes, the mockup, and the built thing.

This is for an area whose structure is the problem: people can't find things, misread what a screen is for, or need a workaround. If only the look is off, use the `ui-design` skill instead. To test one goal on the running app, use `ux-goal`.

Stages 1 to 7 change no app code. Show the user the stage map first, mark where you are as you go (`visual-plan`), and stop for the user wherever a stage says so.

```
1 Frame → 2 Inventory → 3 Baseline walk → 4 Prototypes → 5 Mockup
        → 6 Decisions → 7 Build plan → 8 Build → 9 Final walk
```

## Requirements

- A browser tool, a running app with test data, and test accounts, as in `ux-goal`. Never real credentials or personal data.
- An output folder, `redesign/<area-slug>/` at the repo root, for reports, screenshots, prototypes and the mockup. Do not commit it.

## 1. Frame

Write these down and show the user before anything else. Ask only for what you cannot work out.

- **Area:** the screens in scope, and what is out of scope.
- **Why:** what the user says is wrong, in their words.
- **Personas:** two typical users described by what they know and the device they use, never by job title alone. Then two more, because typical accounts hide the worst problems:
  - **heavy:** an account with far more data than the typical one (ten times the rows, several of whatever the area lists)
  - **old:** an account holding the oldest data shapes that exist in production (records made before a migration, optional fields left empty, states the current UI can no longer create). Read the schema and migrations to find these, and seed them.
- **Journey:** for each screen in the area as it is today, what a user should notice first there and the action that moves them on to the next step. The baseline walk is judged against it.
- **Goals:** four to seven things a user comes to this area to do, each in the user's words with an observable end state, as `ux-goal` step 1 defines one. Include the everyday goal, the rare but important one, and one that changes something made earlier.

The same personas and goals are used at every later stage. Change them only with the user, and rerun the baseline if you do.

## 2. Inventory

Read the area's code before designing anything, and list everything it does today. A redesign loses capabilities silently: the new screen looks complete, and nobody notices the thing it no longer does until after it ships.

| Capability | Where today | Keep / Move / Drop | Where in the new design |
|---|---|---|---|

List:

- every action a user can take in the area, including ones behind a menu, a tab or a state
- every piece of information it shows that isn't shown elsewhere
- the ways in: links from other pages, emails, notifications, redirects and bookmarks that land here
- the ways out: where each action sends the user next

Leave the last two columns empty for now. Only the user drops a capability: propose it in stage 6 with what is lost, and never drop one by leaving it out. Add a goal for any capability the goals in stage 1 miss and users rely on.

## 3. Baseline walk

Run every persona through every goal on the app as it is today (see Persona runs). Write one report: a table of persona by goal with the verdict and an ease score, then the friction ranked by what it cost.

Then decide whether this is a redesign at all, and tell the user:

- Every goal completed with no workaround, and the friction is labels, order or missing links: this is not a redesign. Hand the friction list to `ui-design` or fix it directly, and stop here.
- Goals failed, needed workarounds, or the personas misread what the area is for: carry on.

## 4. Prototypes

Build two or three clickable prototypes that differ in their organising idea (what the area is grouped by, what the first screen answers, where an action lives), not in styling. Keep them rough: one HTML file each, plain styles, sample data that includes the heavy and old personas' shapes. Never real data. Each prototype writes its own journey, in the form stage 1 uses, for its own screens.

Smoke-test every route of each prototype on a fresh load before a persona sees it: a route reached only by clicking can hide a crash on the first screen.

Run every persona through the same goals on each prototype. Then iterate: fix what blocked them, merge the best parts of two prototypes when the evidence points that way, and rerun. Stop when a round has no failure and no workaround, or after three rounds; then show the user the table (baseline against each prototype, per goal) and your pick, and let them choose.

## 5. Mockup

Rebuild the chosen prototype as a mockup on the app's real stylesheet and components, following `DESIGN.md` and the `ui-design` skill, so the user judges the real thing and not a wireframe. It is still a static page with sample data, outside the app's code. It writes its own journey, in the form stage 1 uses; the build and final walks are judged against it too.

- Fill in the inventory's last two columns against the mockup. Every Keep and Move row names where it now lives, and you can click to it.
- Run one more persona round on it, with every persona.
- Give the user a short list of tasks to walk through it themselves, then wait. What they say here is the most valuable input in the whole process: fold each point into the mockup and show it again before moving on.

## 6. Decisions

Settle what the mockup left open, one decision at a time, with the `visual-plan` skill: each capability proposed as Drop, each place the design depends on a rule the app doesn't have yet, and each thing that could ship now or wait.

Check the mockup's wording as its own step. New designs invent words. Compare every label, heading and button with the project's glossary, and where users will see a different word from the one the code uses, settle it with the `glossary` skill. Where a persona misread a word, that word is a decision too.

Record each decision with its date where the build will find it (the tracker in stage 7).

## 7. Build plan

Write one tracker issue: why, the decisions, mockup screenshots (ask the user to drag them into the issue: `pr-media` hosts pictures only for a pull request), the slices as a checklist, and "Done when".

- **Each slice is one pull request that ships on its own** and leaves the app working. Order them: moves that need nothing new, then additive groundwork (new tables and columns, written alongside the old), then the switch-over slices where users first see the new flow, then cleanup, one deploy each where a deploy must be live before the next.
- **Say what each slice removes or moves**, not only what it adds, and which inventory rows it carries. A slice diagram that shows only the new parts reads as if the old ones stay.
- **Mark which slices depend on another slice's code.** Stack only those. Every other slice branches from the default branch, where it gets CI and merges without conflicts from its neighbours.
- **Done when** includes the final walk in stage 9.

Ask the `visual-plan` quiz before asking for approval, then wait for the user's yes.

## 8. Build

Build each slice with the `implement` skill and take it to merge with `ship-pr`, with the user's visual sign-off on each UI slice. Tick the tracker as each merges.

- After each switch-over slice, before its sign-off, walk the real app on that branch with the personas, for the goals the slice makes possible. Fix what blocks a goal in the same pull request.
- Before a slice removes or renames a screen, search the whole test suite, browser-driven tests included, for its paths and copy. A changed-files test run does not reach them.
- For stacked slices: check that CI runs on a pull request whose base isn't the default branch, and if it doesn't, run the full local checks in its place and say so in the PR. Retarget a child to the default branch before its parent merges. After a parent squash-merges, merge the default branch into the child and confirm the child's own diff is unchanged.

## 9. Final walk

When the last switch-over slice is live, run every persona through every goal on the real app, heavy and old included. Report it against the baseline table from stage 3.

A goal that fails or needs a workaround is fixed now, in a follow-up pull request, before the tracker closes. Check the inventory one last time against the real app: every Keep and Move row is reachable. Then close the tracker and tell the user what changed between baseline and final, per goal.

## Persona runs

Every walk in stages 3, 4, 5, 8 and 9 follows the attempt in `ux-goal` step 2, with its give-up rule:

- Each persona is a fresh subagent that gets the persona, the goals with their end states, the start URL, the test account and the output folder, and never the source code, the inventory, the other prototypes or your reasoning. In `ux-goal`'s prompt, put the persona's description in place of "using this app for the first time": a heavy or old-data persona is not a first-time user.
- Each persona gets its own browser context, and personas run one after another unless each has a separate browser. Shared cookies or storage leak one run's state into the next.
- It logs `| Step | Action | Expected | Happened |` for each goal, and ends each goal with the outcome (where it ended up) and an ease score from 1 to 5 with one line of why.
- On each new screen it writes what caught its eye first; compare that with the journey of the design being walked (stage 1's for today's app, the prototype's or the mockup's own after that), and record each screen where they differ as friction.
- You check each end state yourself from the final page or a screenshot, and set the verdict (Completed, Completed with workaround, Failed) as `ux-goal` step 4 does.
- If clicks or keys stop landing partway through a long run, restart the browser and rerun that goal; do not record a tool fault as friction.
- For full-page screenshots, fixed or sticky elements land mid-page and hide content: make them static before capturing, or a reviewer will report bugs that aren't there.

On a prototype or mockup there is no shortest path in code to compare with; compare against the path the design intends.
