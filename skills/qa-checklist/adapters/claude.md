# Claude Code adapter

## Ask the user for the comparison base

Use the `AskUserQuestion` tool with a single question and these options, in this
order:

1. base branch — label it with the detected `base_branch` (e.g. "Ветка develop").
   This is the default/first option.
2. "Последний коммит"
3. "Незакоммиченные изменения"
4. "Свой вариант" — user types a ref or range.

Map the answer to `(mode, ref)`:
- base branch  → `mode=base`, `ref=<base_branch>`
- last commit  → `mode=last-commit`, `ref=` (none)
- uncommitted  → `mode=uncommitted`, `ref=` (none)
- custom       → `mode=custom`, `ref=<what the user typed>`

## Spawn a subagent

Use the `Task` tool. Spawn the shallow agent once, then spawn deep agents — one
per user-facing group — in parallel (multiple `Task` calls in one message).

For each subagent, pass a prompt that:
- points to the relevant reference file (`references/shallow-analysis.md` or
  `references/deep-analysis.md`) and tells the agent to follow it;
- supplies the inputs that reference lists (`scripts_dir`, `mode`, `ref`, and for
  deep agents also `surface` and `files`).

Collect each subagent's returned text — that text is the agent's output contract.
