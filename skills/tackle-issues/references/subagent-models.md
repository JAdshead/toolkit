# Subagent models

<!-- This file's source is shared/subagent-models.md; edit it there and run bin/sync-shared. -->

The lighter model finds; the session model decides and writes.

| Role | Model |
|---|---|
| Correctness, Tests, Simplicity and UX lenses; CI-log analysis; per-issue refine proposers; tech-debt category scanners; read-only lookups | lighter |
| Security and domain lenses; owner reviewers; every validator; implementers; fix, patch and re-solve subagents; per-PR orchestrators | session |

- **Lighter:** in Claude Code, pass `model: "sonnet"` to the Agent tool. Other agents: their lighter tier if they have one, else the session model.
- **Session:** pass no model override.

The merge bar does not move. Nothing a lighter model finds is merged, filed or applied until a session-model step checks it: a validator refutes false findings, and an owner reading the whole diff can still catch what a lens missed. The Security and domain lenses stay on the session model because they guard the costliest misses. Verdicts and code always come from the session model.
