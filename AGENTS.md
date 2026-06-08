# AGENTS.md

This repository ships a cross-harness skill **`qa-checklist`**: it analyzes git
changes and prepares a manual testing checklist for the QA team. It works on
Claude Code, Codex, and Cursor from a single shared core.

## Architecture (Approach B)

Shared core + thin per-harness adapters. All the heavy logic is shared; only the
adapters differ (how to ask the user and how to spawn a subagent).

- `skills/qa-checklist/SKILL.md` — workflow core (harness-neutral).
- `skills/qa-checklist/references/` — subagent instructions, **English only**:
  `shallow-analysis.md`, `deep-analysis.md`, `checklist-format.md`. The
  orchestrator writes the final checklist in English by default, translating only
  if the user explicitly requested a specific language.
- `skills/qa-checklist/adapters/{claude,codex,cursor}.md` — harness specifics.
- `skills/qa-checklist/scripts/` — git logic in bash (`detect-base.sh`,
  `collect-diff.sh`), bash 3.2 compatible.

Execution is map-reduce: the shallow subagent groups changes by "application
surface" and writes the summary → the orchestrator coordinates (never holds the
raw diff) → the deep subagents fill the checklist per group.

## Documents

- Design: `docs/superpowers/specs/2026-05-29-qa-checklist-design.md`
- Implementation plan: `docs/superpowers/plans/2026-05-29-qa-checklist.md`

## Tests

```bash
bash tests/run.sh
```

## Releasing

The version is duplicated across four manifests (`.claude-plugin/plugin.json`,
`.claude-plugin/marketplace.json`, `.codex-plugin/plugin.json`,
`.cursor-plugin/plugin.json`). Use `scripts/bump-version.sh <patch|minor|major>`
to bump them in sync, commit, and tag. A `.githooks/pre-push` guard blocks pushes
to `main` that do not raise the version (enable once: `git config core.hooksPath
.githooks`). See README "Releasing" for details.
