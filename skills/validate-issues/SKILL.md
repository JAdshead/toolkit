---
name: validate-issues
description: Check findings before they are filed as GitHub issues. A fresh validator that did not find them checks each one on the default branch, for two things. Real means reproduced, or traced with no gap, and not intended, fixed or already tracked. Worth fixing means it hurts someone named, in a case that happens, and the owner would merge a fix. Returns FILE, DUPLICATE or DROP for each, with the evidence; it never files anything itself. Run by every skill that offers its findings as issues (review-pr, ship-pr, implement, tackle-issues, tech-debt, ux-crawl, ux-goal), and before filing any issue you found yourself. Use when the user asks to check, vet or validate issues before they are filed.
license: MIT
metadata:
  tags: github issues triage validation
---

# Validate Issues

An issue costs its readers time and takes a place in a backlog someone has to work through. File one only when it is real and worth fixing. Anything else is noise that buries the issues that matter.

The finder is the worst judge of its own finding: it has already decided. So a fresh validator with no stake in the findings checks each one, and only what it passes is offered.

This skill never files, edits or comments on an issue. The caller does that, on the user's yes.

## What it covers

Every issue you found: a review's ELSEWHERE findings, audit and crawl results (`tech-debt`, `ux-crawl`, `ux-goal`), and a bug you noticed during other work. Not issues the user asked for (`collect-feedback`, or "file an issue for X"): those are the user's call, so file them as asked.

## 1. Write the candidates

Deduplicate against open issues first, as the caller does. Then write the rest to `<scratch>/validate-issues-<run>/candidates.md`, labelled `I1`, `I2` and so on, each with:

- the title it would be filed under;
- the finding as recorded: where (`file:line`, or URL and element), the case or steps that trigger it, what goes wrong, and its evidence (a code quote, console line, failing request or screenshot path);
- where it came from (the skill, and what it ran on) and the severity the finder gave it.

Write each finding as found. Leave out how sure you are and why you think it matters: the validator judges both for itself.

## 2. Check out the default branch

Issues are filed against the default branch, so the validator reads that, not the branch a finding came from. Print its name, then type it in as `<default>`, since a worktree-isolated session refuses git beside `$(…)`:

```bash
gh repo view --json defaultBranchRef -q .defaultBranchRef.name
```

```bash
git fetch origin <default>
git worktree add --detach "<scratch>/validate-issues-<run>/repo" "origin/<default>"
```

## 3. Validate

Spawn a fresh validator, on the session model, one that has not seen the work that produced the findings: in Claude Code, a new `general-purpose` agent through the Agent tool, never a fork. Elsewhere, a fresh subagent, or a new headless process (for example `codex exec` or `gemini -p`) started in an empty directory outside the worktree. With more than 10 candidates, run one per 10, in parallel. Prompt each with only:

```
Validate issue candidates I<a> to I<b> in <scratch>/validate-issues-<run>/candidates.md before they are filed. The default branch is checked out at <scratch>/validate-issues-<run>/repo.
Read <absolute path to this skill>/references/validator.md and follow it. Write your output to <scratch>/validate-issues-<run>/out-<n>.md.
```

For findings in a running app (`ux-crawl`, `ux-goal`), add the base URL and the test account and role to use, and run the validators one after another, never in parallel in the same browser.

**No fresh validator.** If your agent has no subagents and this session did not find the candidates, validate them yourself, reading the brief as written. If this session did find them, still do it yourself, one candidate at a time, re-deriving each from the code and the app rather than from the finding's own evidence, and tell the user the check was not independent.

Check the output covers every label. Run a new validator once for the labels that have no verdict; a label still missing after that is DROP (not validated).

Remove the worktree and the run's folder when you are done (`git worktree remove --force <scratch>/validate-issues-<run>/repo`).

## 4. Return

Hand back three lists, to the calling skill, or to the user when they ran this skill themselves:

- **File:** each FILE candidate, with the validator's Real and Worth fixing lines, and its severity if the validator changed it. The issue body gets both lines under a `Why file it` heading, in the style of the caller's other headings, so a reader sees what was shown and who it hurts.
- **Duplicates:** each DUPLICATE, with the open issue it duplicates. Not filed.
- **Dropped:** each DROP, one line each with its reason. Not filed.

The caller offers only the FILE candidates as issues, then shows the dropped ones, one line each with its reason, an unverified possible security hole or data loss first. A dropped candidate is filed only if the user asks for it by name, having seen why it was dropped. A candidate the user changes so that it claims something new is validated again before it is filed.
