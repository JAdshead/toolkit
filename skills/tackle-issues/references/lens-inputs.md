# Lens review before a pull request

How `implement` and `tackle-issues` run the lenses in `lenses.md`, beside this file, on a branch before it is pushed. Each report is tagged with the commit it reviewed, so `review-pr` can use it in place of its own lens review of that commit.

## Inputs

Build the inputs directory the lens brief reads, for the commit under review. `<slug>` names the work (`implement/<id>` → `implement-<id>`, or the PR group's slug). Run each block as its own call and type in the values earlier ones print, such as `<sha>`: a worktree-isolated session refuses git in a call that also uses `$(…)` or a loop variable.

First the commit under review; `<sha>` below is what this prints:

```bash
git -C "<worktree>" rev-parse HEAD
```

```bash
in="<scratch>/<slug>-lens-inputs"; rm -rf "$in"; mkdir -p "$in/base-rules"
echo "<sha>" > "$in/head.txt"
git -C "<worktree>" diff "origin/<default-branch>...<sha>" > "$in/diff.patch"
"<this skill's folder>/scripts/base-rules" "<worktree>" "origin/<default-branch>" "$in/base-rules"
```

`scripts/base-rules` copies the project's rules files (`AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `CONTRIBUTING.md` and `.github/workflows`) as they stand on the default branch.

For a UI change, copy in `implement`'s screenshots (`<scratch>/<slug>-screens/`, from `ui-design`) when their `head.txt` is this commit, for the UX lens:

```bash
in="<scratch>/<slug>-lens-inputs"; screens="<scratch>/<slug>-screens"
[ "$(cat "$screens/head.txt" 2>/dev/null)" = "<sha>" ] && cp -R "$screens" "$in/screenshots"
```

Then write two files with your file-write tool:

- `problem.md`: the title and full text of each issue (or the spec change) this work solves, as you read them.
- `exceptions.md`: every named exception the implementation and fix subagents reported so far (what was proved by a check instead of a test, why, the check, its output before and after), or `none`.

Build it again for each round, since the head moves.

## Reviewers

Before starting a lens, make the report folder and delete the lens's last report, so the new reviewer reads no earlier output and a missing file means it wrote none:

```bash
mkdir -p "<scratch>/<slug>-lens"; rm -f "<scratch>/<slug>-lens/<lens>.md"
```

Then run one fresh reviewer per lens, in parallel: a new subagent that saw none of this work (in Claude Code, a new `general-purpose` agent, never a fork), with the Correctness, Tests, Simplicity and UX lenses on the lighter model (in Claude Code, `model: "sonnet"`) and the Security lens and any domain lens on the session model, as `references/subagent-models.md` says. If your agent has no subagents, run each lens in a context that did not write the code where you can (a new headless process, for example `codex exec` or `gemini -p`), else review it yourself, reading the brief as written (acceptable because `review-pr`'s fresh owners still review the PR before it merges); either way one lens at a time, and never merge the lenses into one pass, or the narrower checks get skipped. Prompt each with only:

```
Review the change on branch <branch> through the <lens> lens. Its head is checked out at <worktree>. Its inputs are in <inputs>.
Read <absolute path to this skill>/references/lenses.md and follow it. Write your output to <scratch>/<slug>-lens/<lens>.md.
```

`<lens>` is `correctness`, `security`, `tests`, `simplicity`, `ux` (only when UI files changed) or `domain-<name>`. For a domain lens, add the project's rules for that area, quoted from its docs. Add nothing else: no summary of the change and nothing about what it is meant to do. The one exception is a large diff (roughly 30k characters or more): add one line naming the files that matter most for that lens, to read first (security-sensitive files for Security, test files for Tests; new files and those with the most change first). The reviewer still has the whole diff in `diff.patch`.

## Reports

If a lens replies with its whole output instead of only its verdict line, save the reply to its file unchanged, with your file-write tool, never through a shell command. Then check each file exists; run a lens whose file is missing again, once. If it is still missing, go on without that lens and tell the user which lens is missing. Finally make `Reviewed: <sha>` the first line of each report this round wrote, with the `sha` from `head.txt`:

```bash
f="<scratch>/<slug>-lens/<lens>.md"; { echo "Reviewed: $(cat "<inputs>/head.txt")"; cat "$f"; } > "$f.tmp" && mv "$f.tmp" "$f"
```

Give the folder to `review-pr` when it reviews the branch: a report whose `Reviewed:` line is the commit under review stands in for its lens review of that commit.
