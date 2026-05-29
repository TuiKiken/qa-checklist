# Cursor adapter

## Ask the user for the comparison base

Cursor has no `AskUserQuestion` tool. Print a numbered list and wait for the
user's choice:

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

Cursor launches subagents concurrently in a single message. Spawn the shallow
agent first, then one deep agent per user-facing group in parallel. Each
subagent runs in an isolated context, so pass everything it needs in the prompt:
the reference file to follow (`references/shallow-analysis.md` or
`references/deep-analysis.md`) and its inputs (`scripts_dir`, `mode`, `ref`, plus
`surface` and `files` for deep agents). Collect each subagent's returned text.
