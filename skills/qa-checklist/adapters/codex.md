# Codex adapter

## Ask the user for the comparison base

Codex has no `AskUserQuestion` tool. Print a numbered list and wait for the user
to pick a number:

```
Относительно чего сделать анализ?
1. Ветка <base_branch> (по умолчанию)
2. Последний коммит
3. Незакоммиченные изменения
4. Свой вариант (укажите ref или диапазон)
```

Map the answer to `(mode, ref)`:
- 1 → `mode=base`, `ref=<base_branch>`
- 2 → `mode=last-commit`, `ref=`
- 3 → `mode=uncommitted`, `ref=`
- 4 → `mode=custom`, `ref=<what the user typed>`

## Spawn a subagent

Codex spawns subagents when explicitly asked ("spawn one agent per group").
Concurrency is capped by `agents.max_threads` (default 6) — if there are more
user-facing groups than the cap, spawn deep agents in batches and tell the user
the work was batched.

Each subagent must follow the relevant reference file
(`references/shallow-analysis.md` or `references/deep-analysis.md`) and receive
its inputs (`scripts_dir`, `mode`, `ref`, plus `surface` and `files` for deep
agents).

If this harness requires a registered agent definition to spawn (see Task 9 of
the implementation plan), the definitions live in `agents/codex/` and simply load
the corresponding reference file.
