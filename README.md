# qa-checklist

A cross-harness skill for LLM agents: analyzes git changes and prepares a manual
testing checklist for the QA team. Supports Claude Code, Codex, and Cursor from a
single shared core.

## Invocation

```
/qa-checklist            # asks for the comparison base
/qa-checklist develop    # directly against the develop branch
/qa-checklist HEAD~3     # against the given ref
/qa-checklist main..feature
```

## Installation

Per-harness details below (filled in Task 10).

## Structure

- `skills/qa-checklist/SKILL.md` — shared workflow core
- `skills/qa-checklist/references/` — subagent instructions (English)
- `skills/qa-checklist/adapters/` — harness specifics (asking the user, spawning subagents)
- `skills/qa-checklist/scripts/` — git logic (bash)
