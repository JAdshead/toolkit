# toolkit

Reusable agent skills and working rules, shared across projects and across agents: Claude Code, Codex and Gemini CLI.

Skills are plain [Agent Skills](https://agentskills.io) folders (`skills/<name>/SKILL.md`), so every agent reads the same files. Claude Code loads them as a plugin from the marketplace in this repo; Codex and Gemini CLI read them through symlinks in `~/.agents/skills/`.

## Setup

There are three ways in. Most people want 1, and 2 in every repo they work on.

| | Who it's for | Skills | Rules |
|---|---|---|---|
| 1. Install on your machine | you, in every repo, in every agent | Claude Code, Codex, Gemini CLI | global for Codex and Gemini; Claude Code's come from the plugin's hook |
| 2. `toolkit init` in a repo | everyone who works in that repo, toolkit installed or not | Claude Code (plugin enabled in the repo) | committed to the repo's `AGENTS.md`, read by all three |
| 3. Claude Code plugin only | trying it out | Claude Code | added at session start by the plugin's hook |

### 1. Install on your machine

```bash
git clone https://github.com/JAdshead/toolkit.git ~/toolkit
```

```bash
~/toolkit/install.sh
```

`install.sh` is safe to re-run. It:

| What | Where |
|------|-------|
| Links each skill | `~/.agents/skills/<name>` (Codex and Gemini CLI both read this folder) |
| Links the shared rules for Codex | `~/.codex/AGENTS.md` → `rules/AGENTS.md` |
| Imports the shared rules for Gemini | adds `@./toolkit-AGENTS.md` to `~/.gemini/GEMINI.md`, with `~/.gemini/toolkit-AGENTS.md` → `rules/AGENTS.md` |
| Links the `toolkit` command | `~/.local/bin/toolkit` |
| Adds this repo as a Claude Code marketplace and installs plugin `toolkit` | skills appear as `toolkit:<name>` |
| Installs [ui-ux-pro-max](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) from its own source | Claude Code: its marketplace. Codex and Gemini: a clone in `vendor/` (gitignored), linked into `~/.agents/skills/` |

Any existing file in the way is moved to `<file>.bak.<timestamp>`, never deleted.

Gemini gets an import rather than a symlink because Gemini's `save_memory` appends to `~/.gemini/GEMINI.md`; through a symlink those private memories would land in this public repo.

Claude Code gets the rules from the plugin's SessionStart hook (see 3), which leaves them out in a repo whose `toolkit init` block already has them, so they load once. `~/.claude/CLAUDE.md` stays yours: install.sh removes the link to `rules/AGENTS.md` that earlier versions made there, and names any backup of the file it replaced.

The rules links work in both directions: editing `~/.codex/AGENTS.md` edits `rules/AGENTS.md` here. Review `git diff` before committing.

Needs `git`. The Claude Code steps are skipped if `claude` isn't on your `PATH`. Restart running agents after installing.

### 2. Set up a repo

The rules installed in step 1 reach only you. To make sure every person and agent working in a repo follows them, and knows when to use skills such as `review-pr`, run this from the repo's root:

```bash
toolkit init
```

It is safe to re-run, and re-running it after `toolkit update` refreshes the rules. It:

| What | Where |
|------|-------|
| Adds the shared rules between `<!-- toolkit:start -->` and `<!-- toolkit:end -->` markers, one heading level down | `AGENTS.md` (created if missing; an existing block is replaced, everything else is kept) |
| Makes Claude Code read `AGENTS.md` | `CLAUDE.md`: created as `@AGENTS.md`, or that line appended. Left alone if it already imports `AGENTS.md` or is a link to it |
| Makes Gemini CLI read `AGENTS.md` | `GEMINI.md`: created as `@./AGENTS.md`, or that line appended. Left alone if it already imports `AGENTS.md` or is a link to it |
| Enables the plugin for everyone who opens the repo in Claude Code | `.claude/settings.json`: adds the `toolkit` marketplace and `toolkit@toolkit`, keeping other keys and any value the repo already set |

Codex reads `AGENTS.md` itself. Needs `jq`. init follows no symlinks (a `CLAUDE.md` or `GEMINI.md` linking to `AGENTS.md` is left as it is) and refuses broken markers or a `.claude/settings.json` that isn't a single JSON object (or whose `enabledPlugins` or `extraKnownMarketplaces` isn't one); if any check fails it changes nothing. It ends by printing the toolkit's settings as they stand, with a warning if the `toolkit` marketplace points anywhere but `JAdshead/toolkit`. Review the changes, then commit them. Edit the rules in this repo's `rules/AGENTS.md`, never inside the markers; the next `toolkit init` overwrites the block.

The `CLAUDE.md` import makes Claude Code read all of `AGENTS.md`, not just the block. When `CLAUDE.md` didn't already import it and `AGENTS.md` has content of its own, init prints the headings Claude Code will read for the first time. Review those sections before committing: written for Codex or Gemini, they may contradict the shared rules, and a project's own instructions win.

Codex and Gemini CLI read both the global rules from step 1 and the repo's block, so in a repo with a block they load the rules twice. Claude Code loads them once.

Without `toolkit init`, add the plugin to `.claude/settings.json` by hand:

```json
{
  "extraKnownMarketplaces": {
    "toolkit": { "source": { "source": "github", "repo": "JAdshead/toolkit" } }
  },
  "enabledPlugins": { "toolkit@toolkit": true }
}
```

### 3. Claude Code plugin only

In Claude Code 2.1.275 or later:

```
/plugin install toolkit --marketplace JAdshead/toolkit
```

On earlier versions, `/plugin marketplace add JAdshead/toolkit`, then `/plugin install toolkit@toolkit`.

The plugin's SessionStart hook ([`hooks/session-start`](hooks/session-start)) adds the shared rules to each session, so plugin-only users get them too. It adds nothing when the rules already reach the session: the repo's `CLAUDE.md` has a `toolkit init` block, or imports (or links to) an `AGENTS.md` that has one, or `~/.claude/CLAUDE.md` is the rules file (a link an earlier install made, or a copy). When the repo's block differs from the plugin's `rules/AGENTS.md`, the hook adds only a note that one of them is out of date, and how to update each: the plugin with `toolkit update` (or, without the toolkit command, `claude plugin marketplace update toolkit` then `claude plugin update toolkit@toolkit`, and a restart), the block with `toolkit init`. It never adds a second copy of the rules.

### Check it worked

- **Claude Code:** start a new session; `/skills` lists `toolkit:review-pr` and the others.
- **Codex and Gemini CLI:** `ls ~/.agents/skills` shows a link per skill.
- **Rules:** ask the agent "what are your rules for reviewing a pull request?" It should say a fresh-context review using `review-pr`.
- **The toolkit itself:** `toolkit validate`.

## Update

```bash
toolkit update
```

This pulls this repo (`git pull --ff-only`), refreshes ui-ux-pro-max (its Claude Code marketplace and plugin, and the `vendor/` clone), and re-runs `install.sh` so new skills get linked and removed ones get unlinked. Then run `toolkit init` again in each repo you set up, to pick up rule changes.

Claude Code reads the `toolkit` plugin in place from this checkout, because the marketplace was added from a local path. Edits to skills take effect at the next session start, or mid-session with `/reload-plugins`, with no version bump.

### Auto-update and `DISABLE_AUTOUPDATER`

Claude Code's plugin auto-update is **off by default** for any marketplace that isn't Anthropic's official one, including this one and ui-ux-pro-max's. Separately, `DISABLE_AUTOUPDATER=1` (in `~/.claude/settings.json` → `env`) turns off the whole plugin auto-update pass and hides its toggle, even for marketplaces where you turned it on. Set `FORCE_AUTOUPDATE_PLUGINS=1` alongside it to keep plugin auto-updates while Claude Code's own updater stays off. See the [env vars](https://code.claude.com/docs/en/env-vars) and [plugin loading](https://code.claude.com/docs/en/plugins/loading) docs.

None of that matters for `toolkit` itself, which is read live from the checkout. It only affects ui-ux-pro-max, which `toolkit update` refreshes explicitly.

## What belongs here

**Here:** skills and rules that work unchanged in any repo: workflows (collecting feedback into issues, working through issues, tech-debt sweeps), testing and review habits.

**In the project instead:** anything that names a specific product, service, deploy target, data model or team convention; project commands and scripts; rules that only make sense with that codebase's stack. A project's own `CLAUDE.md`/`AGENTS.md` overrides the generic rules here.

This repo is public. Nothing private goes in: no customer or product names, credentials, internal URLs, issue numbers or emails.

## Add a skill

1. Create `skills/<name>/SKILL.md` with frontmatter `name: <name>` (lowercase, hyphens, matching the folder) and a `description` that says what it does and when to use it.
2. Run `toolkit validate` (CI also runs it, plus `claude plugin validate .` and shellcheck).
3. Run `toolkit install` to link it for Codex and Gemini. Claude Code picks it up at the next session.
4. If agents should know when to reach for it beyond its `description`, add one line to `rules/AGENTS.md` naming the skill, and keep the how in the skill itself.

## Skills

| Skill | What it does |
|-------|--------------|
| `agent-coach` | Weekly, schedulable audit of your Claude Code and Codex sessions; recommends features, new skills and AGENTS.md additions, grounded in your usage |
| `board-setup` | Creates and links a GitHub Project board, offers the Agent field, Backlog/Ready, In review and Area, and records it in the repo's agent instructions |
| `collect-feedback` | Rapid-fire capture of bugs, ideas and tasks; organizes them and files GitHub issues after you confirm |
| `finish-session` | Cleans up after a session's last merge: removes every branch proven merged (squash merges included) and its worktree, subagent worktrees included, and only those; keeps the current worktree, uncommitted work and live sessions; fast-forwards the main checkout and offers to archive |
| `glossary` | Builds and refines `GLOSSARY.md`: challenges vague or conflicting terms as they come up, settles one word per concept, audits for drift and bloat |
| `implement` | Takes one issue or spec change to a reviewed pull request: worktree, test-first, `ui-design`'s screenshots and critique for a UI change, review through the same lenses `review-pr` uses, then has `review-pr` review the branch, with those lens reports, and fix what it finds before the PR opens, so CI runs once |
| `persona-walk` | Has two to four personas, each a fresh subagent with no source code on its own device and browser context, try the same goals on a change, a mockup or a journey, and reports one table of persona by goal with the friction ranked by cost |
| `place-issues` | Project mode: puts issues on the GitHub Project board with Status, fields and parent issues after you confirm; offers to close finished parents |
| `pr-media` | Puts screenshots and interaction GIFs of a UI change inline in its PR, on a hidden per-PR git ref that stays as private as the repo, so the owner can sign it off by looking |
| `redesign-flow` | Redesigns one area of an app from evidence: an inventory of what it does today, persona subagents trying the same goals on the current app and on two or three prototypes, a mockup on the real CSS for you to walk, decisions one at a time, a sliced build tracker, and persona walks on the real app as the slices land |
| `refine-issues` | Goes through open issues a few at a time: a subagent proposes keep, close, retitle, rewrite or split, a validator confirms or refutes it, and only what you approve is applied |
| `review-pr` | Fresh-context review of a PR, or of a branch before its PR opens: lens reviewers on larger PRs, one or two independent owners who each decide MERGE or NOT YET, and a validator that confirms every blocking finding |
| `address-review` | Turns a `review-pr` NOT YET into a fix: a fresh subagent patches the findings or re-solves the problem from the base, and a re-solve is kept only if it passes and is smaller or simpler |
| `ship-pr` | Takes PRs, open or still a local branch, to merged: loops review-pr and address-review until MERGE (three reviews, then asks), keeps fixes local and pushes once at MERGE, holds UI PRs for the owner's visual sign-off, merges only the reviewed commit, removes the branch and worktree, fast-forwards the default branch |
| `show-me` | Explains the current topic visually with the smallest view that makes the point: pseudocode, call or component trees, file trees, Mermaid, diffs, or one focused HTML page. Invoked by you only (`/show-me`). From [humanlayer/skills](https://github.com/humanlayer/skills) (MIT) |
| `tackle-issues` | Works through a batch of issues: picks the top three when you give no filter, groups them into PRs, each group implemented in its own git worktree, and offers a fresh session per group where the agent can start them, parallel specialist reviews with a finite exit |
| `tech-debt` | Read-only audit for dead code, duplication, architecture smells and weak tests; files ranked issues, once `validate-issues` passes them, after you confirm |
| `ui-design` | Builds, restyles or polishes UI by looking at it: follows `DESIGN.md`, proposes distinct directions for a new look and mocked-up options before reworking an existing screen, applies its refinement rules (distilled from *Refactoring UI*), bans AI-default styles, screenshots every state on desktop and mobile, and, for all but small changes inside an existing look, has a fresh subagent critique them |
| `ux-crawl` | Exploratory crawl of a running web app with browser automation; reports UX, bugs, accessibility and console errors |
| `ux-goal` | Judges a running app against one user goal: a fresh subagent with no source code attempts it in a browser, then the run is scored against an observable success state and the shortest path, with friction ranked by cost to the goal |
| `validate-issues` | Checks findings before they become issues: a fresh validator that didn't find them shows each one is real and worth fixing on the default branch, and only those are offered; the rest are listed with the reason they were dropped |
| `visual-plan` | Shows plans and decisions as visuals and clickable choices instead of walls of text: shape first, progress map, before and after, one decision at a time, and a quick quiz before approving a plan. Built for readers who can't reliably take in long text, such as people with dyslexia |

In Claude Code they appear as `toolkit:<name>`.

## Issue tracking: simple or project

GitHub issues are the way in. Every skill that files work (`collect-feedback`, `tech-debt`, `ux-crawl`) creates plain issues, the same way in every repo. An issue an agent found, rather than one you dictated, is offered only after `validate-issues` shows it is real and worth fixing. What happens next depends on the repo:

- **Simple:** the issue is where it finishes. Labels, assignees and a `wip` label track it. Good for small projects with a flat list of tasks.
- **Project:** one extra step, the `place-issues` skill, puts new issues on the repo's GitHub Project board: Status, Priority/Size fields, and a parent issue with native sub-issues for larger features. The board then tracks state (Todo, In progress, In review, Done). Needs `gh auth refresh -s project`.

A repo declares its mode in an `Issue tracking` section of its `AGENTS.md`/`CLAUDE.md`, with the board and its exact Status names; otherwise one board linked to the repo means project mode and none means simple. The `board-setup` skill moves a repo from simple to project: it creates and links a board, offers the options below, and writes that section.

On a board, a text field named **Agent** is the standard way to claim work: every agent signs in as the same GitHub user, so the Agent field records which run (`<branch>@<host>`) holds an issue, through `scripts/board`. A board without it falls back to assignee claims. With Backlog and Ready columns, only the user moves issues to Ready. The skills that pick up work (`implement`, `tackle-issues`) settle the mode with [`shared/issue-tracking-mode.md`](shared/issue-tracking-mode.md) and claim, move and release issues with [`shared/issue-tracking.md`](shared/issue-tracking.md).

## Shared references

Each skill is linked as its own folder, so a skill can't reach files outside it. Text and scripts several skills need live once in `shared/` and are copied into `skills/<name>/references/` or `skills/<name>/scripts/` for every skill whose `SKILL.md`, or a `references/` file it uses, mentions `references/<file>` or `scripts/<file>`. Tests for shared scripts stay in `shared/test/`. Edit the copy in `shared/`, then run `bin/sync-shared` from the checkout you are editing (`toolkit sync` acts on the installed checkout); `toolkit validate` and CI fail if a copy drifts. `bin/sync-shared` also removes a copy once its skill stops mentioning it, but it can't see copies of a file that is gone from `shared/`: when you delete a shared file, delete its copies too.

Prefer more, smaller skills: when a workflow gains a distinct step, give it its own skill rather than growing an existing one.

## License

MIT

## Credits

The "Attack the premise" and "Fix the root cause" rules come from [pstack](https://github.com/cursor/plugins/tree/main/pstack) (MIT).
