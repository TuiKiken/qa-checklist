# Claude Code adapter

## Ask the user for the comparison base

This question is mandatory whenever no argument was passed (see SKILL.md Step 1).
Do not start the analysis with a self-chosen base — call `AskUserQuestion` first
and wait for the answer.

Use the `AskUserQuestion` tool with a single question and these options, in this
order:

1. base branch — label it with the detected `base_branch` (e.g. "Branch develop").
   This is the default/first option.
2. "Last commit"
3. "Uncommitted changes"
4. "Custom" — user types a ref or range.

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
