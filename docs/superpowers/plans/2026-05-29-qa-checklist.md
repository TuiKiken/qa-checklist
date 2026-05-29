# QA-checklist Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Кросс-харнес скилл `qa-checklist`, который анализирует git-изменения и готовит для QA-команды чеклист ручного тестирования, с поддержкой Claude Code / Codex / Cursor без дублирования логики.

**Architecture:** Approach B — общее ядро (один `SKILL.md`, общие `references/*` на английском, общие bash-скрипты) + тонкие харнес-адаптеры (`adapters/{claude,codex,cursor}.md`), несущие только две расходящиеся вещи: как спросить пользователя и как заспавнить субагента. Выполнение — map-reduce: shallow-субагент группирует изменения и пишет суть, оркестратор координирует (не держит сырой дифф), deep-субагенты наполняют чеклист по группам.

**Tech Stack:** Bash (POSIX-ish, `set -euo pipefail`), Markdown (SKILL.md / references / adapters), JSON (манифесты плагинов). Тесты — plain bash на временных git-fixture-репозиториях (без внешних зависимостей вроде bats).

**Spec:** `docs/superpowers/specs/2026-05-29-qa-checklist-design.md`

---

## File Structure

Создаётся в корне репозитория (репозиторий = плагин):

```
.claude-plugin/plugin.json          # манифест Claude Code, skills → ../skills/
.claude-plugin/marketplace.json     # дев-маркетплейс
.codex-plugin/plugin.json           # манифест Codex
.cursor-plugin/plugin.json          # манифест Cursor
skills/qa-checklist/SKILL.md        # ядро воркфлоу (харнес-нейтрально)
skills/qa-checklist/adapters/claude.md
skills/qa-checklist/adapters/codex.md
skills/qa-checklist/adapters/cursor.md
skills/qa-checklist/references/checklist-format.md   # English, контракт формата item'ов
skills/qa-checklist/references/shallow-analysis.md   # English, промпт shallow-агента
skills/qa-checklist/references/deep-analysis.md      # English, промпт deep-агента
skills/qa-checklist/scripts/detect-base.sh           # автодетект базы + состояние репо
skills/qa-checklist/scripts/collect-diff.sh          # сбор диффа по режиму (+ срез по путям)
agents/codex/qa-shallow.toml        # СОЗДАЁТСЯ ТОЛЬКО ЕСЛИ Codex требует регистрации (Task 9)
agents/codex/qa-deep.toml           # СОЗДАЁТСЯ ТОЛЬКО ЕСЛИ Codex требует регистрации (Task 9)
tests/lib.sh                        # assert-хелперы + билдер fixture-репо
tests/test-detect-base.sh
tests/test-collect-diff.sh
tests/run.sh                        # запускает все тесты
README.md                           # как установить/использовать на 3 харнесах
```

Каждый файл — одна ответственность. Скрипты детерминированы и тестируемы изолированно. Markdown-файлы (SKILL/references/adapters) — сами по себе деливерабл (это инструкции для агентов), поэтому их содержимое в плане приведено полностью.

**Соглашение о путях:** в `SKILL.md` директория скилла обозначается как `SKILL_DIR` — это папка, из которой агент загрузил `SKILL.md` (агент знает абсолютный путь, т.к. только что читал оттуда файлы). Все скрипты запускаются как `bash "$SKILL_DIR/scripts/<name>.sh"`.

---

## Task 1: Скелет репозитория и манифесты плагинов

**Files:**
- Create: `.claude-plugin/plugin.json`
- Create: `.claude-plugin/marketplace.json`
- Create: `.codex-plugin/plugin.json`
- Create: `.cursor-plugin/plugin.json`
- Create: `README.md`

- [ ] **Step 1: Создать манифест Claude Code**

`.claude-plugin/plugin.json`:

```json
{
  "name": "qa-checklist",
  "description": "Analyzes git changes and produces a manual-testing checklist for the QA team",
  "version": "0.1.0",
  "author": {
    "name": "Valiantsin",
    "email": "tuikiken@gmail.com"
  },
  "license": "MIT",
  "keywords": [
    "qa",
    "testing",
    "checklist",
    "git",
    "diff",
    "code-review"
  ]
}
```

- [ ] **Step 2: Создать дев-маркетплейс Claude**

`.claude-plugin/marketplace.json`:

```json
{
  "name": "qa-checklist-dev",
  "description": "Development marketplace for the qa-checklist skill",
  "owner": {
    "name": "Valiantsin",
    "email": "tuikiken@gmail.com"
  },
  "plugins": [
    {
      "name": "qa-checklist",
      "description": "Analyzes git changes and produces a manual-testing checklist for the QA team",
      "version": "0.1.0",
      "source": "./",
      "author": {
        "name": "Valiantsin",
        "email": "tuikiken@gmail.com"
      }
    }
  ]
}
```

- [ ] **Step 3: Создать манифест Codex**

`.codex-plugin/plugin.json`:

```json
{
  "name": "qa-checklist",
  "version": "0.1.0",
  "description": "Analyzes git changes and produces a manual-testing checklist for the QA team",
  "author": {
    "name": "Valiantsin",
    "email": "tuikiken@gmail.com"
  },
  "license": "MIT",
  "keywords": [
    "qa",
    "testing",
    "checklist",
    "git",
    "diff"
  ],
  "skills": "../skills/"
}
```

- [ ] **Step 4: Создать манифест Cursor**

`.cursor-plugin/plugin.json`:

```json
{
  "name": "qa-checklist",
  "displayName": "QA Checklist",
  "version": "0.1.0",
  "description": "Analyzes git changes and produces a manual-testing checklist for the QA team",
  "author": {
    "name": "Valiantsin",
    "email": "tuikiken@gmail.com"
  },
  "license": "MIT",
  "keywords": [
    "qa",
    "testing",
    "checklist",
    "git",
    "diff"
  ],
  "skills": "../skills/"
}
```

- [ ] **Step 5: Создать README со скелетом установки**

`README.md`:

```markdown
# qa-checklist

Кросс-харнес скилл для LLM-агентов: анализирует изменения в git и готовит
чеклист ручного тестирования для QA-команды. Поддерживает Claude Code, Codex и
Cursor из одного общего ядра.

## Вызов

```
/qa-checklist            # спросит базу сравнения
/qa-checklist develop    # сразу против ветки develop
/qa-checklist HEAD~3     # против указанного ref
/qa-checklist main..feature
```

## Установка

Подробности по каждому харнесу — ниже (заполняется в Task 10).

## Структура

- `skills/qa-checklist/SKILL.md` — общее ядро воркфлоу
- `skills/qa-checklist/references/` — инструкции субагентов (English)
- `skills/qa-checklist/adapters/` — харнес-специфика (запрос к юзеру, спавн субагентов)
- `skills/qa-checklist/scripts/` — git-логика (bash)
```

- [ ] **Step 6: Проверить, что все JSON валидны**

Run:
```bash
for f in .claude-plugin/plugin.json .claude-plugin/marketplace.json .codex-plugin/plugin.json .cursor-plugin/plugin.json; do
  python3 -c "import json,sys; json.load(open(sys.argv[1])); print('OK', sys.argv[1])" "$f"
done
```
Expected: четыре строки `OK <path>`, без ошибок.

- [ ] **Step 7: Commit**

```bash
git add .claude-plugin .codex-plugin .cursor-plugin README.md
git commit -m "feat: scaffold qa-checklist plugin manifests and README"
```

---

## Task 2: Скрипт detect-base.sh (TDD)

**Files:**
- Create: `tests/lib.sh`
- Create: `tests/test-detect-base.sh`
- Create: `skills/qa-checklist/scripts/detect-base.sh`
- Create: `tests/run.sh`

`detect-base.sh` печатает состояние репозитория, чтобы скилл мог построить меню
выбора базы. Поля вывода (по одному в строке, `key: value`):
`is_git`, `has_commits`, `current_branch`, `base_branch`, `has_uncommitted`.
`base_branch` — первая существующая из `develop`, `main`, `master` (локальная
ветка или `origin/<name>`); пустая, если ни одной нет.

- [ ] **Step 1: Написать тест-хелперы**

`tests/lib.sh`:

```bash
#!/usr/bin/env bash
# Тест-хелперы: ассерты + билдер временного git-репозитория.
set -uo pipefail

TESTS_PASS=0
TESTS_FAIL=0

assert_eq() {
  # assert_eq <actual> <expected> <message>
  if [ "$1" = "$2" ]; then
    TESTS_PASS=$((TESTS_PASS + 1))
  else
    TESTS_FAIL=$((TESTS_FAIL + 1))
    echo "FAIL: $3"
    echo "  expected: [$2]"
    echo "  actual:   [$1]"
  fi
}

assert_contains() {
  # assert_contains <haystack> <needle> <message>
  if printf '%s' "$1" | grep -qF -- "$2"; then
    TESTS_PASS=$((TESTS_PASS + 1))
  else
    TESTS_FAIL=$((TESTS_FAIL + 1))
    echo "FAIL: $3"
    echo "  expected to contain: [$2]"
    echo "  actual: [$1]"
  fi
}

# Достаёт значение поля "key: value" из вывода скрипта.
field() {
  # field <output> <key>
  printf '%s\n' "$1" | sed -n "s/^$2: //p"
}

# Создаёт пустой git-репо во временной папке, печатает её путь.
make_repo() {
  local dir
  dir="$(mktemp -d)"
  git -C "$dir" init -q
  git -C "$dir" config user.email "t@t.t"
  git -C "$dir" config user.name "t"
  git -C "$dir" config commit.gpgsign false
  printf '%s' "$dir"
}

# Делает коммит в репо.
commit_file() {
  # commit_file <dir> <path> <content> <message>
  printf '%s' "$3" > "$1/$2"
  git -C "$1" add "$2"
  git -C "$1" commit -q -m "$4"
}

finish() {
  echo "---"
  echo "pass: $TESTS_PASS  fail: $TESTS_FAIL"
  [ "$TESTS_FAIL" -eq 0 ]
}
```

- [ ] **Step 2: Написать падающий тест detect-base**

`tests/test-detect-base.sh`:

```bash
#!/usr/bin/env bash
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/lib.sh"
SCRIPT="$HERE/../skills/qa-checklist/scripts/detect-base.sh"

# 1. Не git-репозиторий
nogit="$(mktemp -d)"
out="$(cd "$nogit" && bash "$SCRIPT")"
assert_eq "$(field "$out" is_git)" "false" "non-git: is_git=false"

# 2. Свежий репо без коммитов
repo="$(make_repo)"
out="$(cd "$repo" && bash "$SCRIPT")"
assert_eq "$(field "$out" is_git)" "true" "fresh: is_git=true"
assert_eq "$(field "$out" has_commits)" "false" "fresh: has_commits=false"

# 3. Репо с main и коммитом
repo="$(make_repo)"
git -C "$repo" checkout -q -b main
commit_file "$repo" a.txt "v1" "init"
out="$(cd "$repo" && bash "$SCRIPT")"
assert_eq "$(field "$out" has_commits)" "true" "main: has_commits=true"
assert_eq "$(field "$out" base_branch)" "main" "main: base_branch=main"
assert_eq "$(field "$out" current_branch)" "main" "main: current_branch=main"
assert_eq "$(field "$out" has_uncommitted)" "false" "main: clean"

# 4. develop имеет приоритет над main
git -C "$repo" branch develop
out="$(cd "$repo" && bash "$SCRIPT")"
assert_eq "$(field "$out" base_branch)" "develop" "develop preferred over main"

# 5. Незакоммиченные изменения
printf 'v2' > "$repo/a.txt"
out="$(cd "$repo" && bash "$SCRIPT")"
assert_eq "$(field "$out" has_uncommitted)" "true" "dirty: has_uncommitted=true"

finish
```

- [ ] **Step 3: Запустить тест — убедиться, что падает**

Run: `bash tests/test-detect-base.sh`
Expected: FAIL — скрипт `detect-base.sh` ещё не существует (`No such file or directory`), либо ассерты падают.

- [ ] **Step 4: Реализовать detect-base.sh**

`skills/qa-checklist/scripts/detect-base.sh`:

```bash
#!/usr/bin/env bash
# detect-base.sh — печатает состояние репозитория для выбора базы сравнения.
# Поля вывода (key: value, по строке):
#   is_git, has_commits, current_branch, base_branch, has_uncommitted
# base_branch: первая существующая из develop, main, master (локальная или origin/<name>); иначе пусто.
set -uo pipefail

is_git="false"
has_commits="false"
current_branch=""
base_branch=""
has_uncommitted="false"

if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  is_git="true"

  if git rev-parse HEAD >/dev/null 2>&1; then
    has_commits="true"
  fi

  current_branch="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "")"

  for cand in develop main master; do
    if git show-ref --verify --quiet "refs/heads/$cand" 2>/dev/null \
       || git show-ref --verify --quiet "refs/remotes/origin/$cand" 2>/dev/null; then
      base_branch="$cand"
      break
    fi
  done

  if [ -n "$(git status --porcelain 2>/dev/null)" ]; then
    has_uncommitted="true"
  fi
fi

echo "is_git: $is_git"
echo "has_commits: $has_commits"
echo "current_branch: $current_branch"
echo "base_branch: $base_branch"
echo "has_uncommitted: $has_uncommitted"
```

- [ ] **Step 5: Сделать скрипт исполняемым и запустить тест**

Run:
```bash
chmod +x skills/qa-checklist/scripts/detect-base.sh
bash tests/test-detect-base.sh
```
Expected: `pass: 8  fail: 0` (последняя строка), процесс завершается с кодом 0.

- [ ] **Step 6: Создать раннер тестов**

`tests/run.sh`:

```bash
#!/usr/bin/env bash
# Запускает все tests/test-*.sh, возвращает ненулевой код при любом падении.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
rc=0
for t in "$HERE"/test-*.sh; do
  echo "=== $(basename "$t") ==="
  bash "$t" || rc=1
done
exit "$rc"
```

Run: `chmod +x tests/run.sh && bash tests/run.sh`
Expected: блок `test-detect-base.sh` с `pass: 8  fail: 0`, общий код выхода 0.

- [ ] **Step 7: Commit**

```bash
git add tests skills/qa-checklist/scripts/detect-base.sh
git commit -m "feat: add detect-base.sh with tests"
```

---

## Task 3: Скрипт collect-diff.sh (TDD)

**Files:**
- Create: `tests/test-collect-diff.sh`
- Create: `skills/qa-checklist/scripts/collect-diff.sh`

`collect-diff.sh` выдаёт детерминированный дифф по режиму. Использование:
`collect-diff.sh <mode> [ref] [-- <path>...]`, где `mode` ∈
`base|last-commit|uncommitted|custom`. Опциональные пути после `--` ограничивают
вывод (для срезов deep-агентов). Вывод — три секции с маркерами `=== FILES ===`
(`git diff --name-status`), `=== STAT ===` (`git diff --stat`), `=== DIFF ===`
(полный `git diff`).

Соответствие режима и git-команды:
- `base <ref>` → `git diff <ref>` (рабочее дерево против базовой ветки)
- `last-commit` → `git diff HEAD~1 HEAD`
- `uncommitted` → `git diff HEAD`
- `custom <ref|range>` → `git diff <ref>` (принимает `a`, `a..b`, `a...b`)

- [ ] **Step 1: Написать падающий тест collect-diff**

`tests/test-collect-diff.sh`:

```bash
#!/usr/bin/env bash
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/lib.sh"
SCRIPT="$HERE/../skills/qa-checklist/scripts/collect-diff.sh"

# Репо: main с двумя файлами, затем правки
repo="$(make_repo)"
git -C "$repo" checkout -q -b main
commit_file "$repo" foo.txt "foo-v1" "init foo"
commit_file "$repo" bar.txt "bar-v1" "init bar"

# uncommitted: меняем foo.txt без коммита
printf 'foo-v2' > "$repo/foo.txt"
out="$(cd "$repo" && bash "$SCRIPT" uncommitted)"
assert_contains "$out" "=== FILES ===" "uncommitted: has FILES section"
assert_contains "$out" "=== DIFF ===" "uncommitted: has DIFF section"
assert_contains "$out" "foo.txt" "uncommitted: mentions foo.txt"
assert_contains "$out" "foo-v2" "uncommitted: shows new content"

# last-commit: diff последнего коммита (init bar)
out="$(cd "$repo" && bash "$SCRIPT" last-commit)"
assert_contains "$out" "bar.txt" "last-commit: mentions bar.txt"

# срез по путям: только bar.txt при правках в обоих
printf 'bar-v2' > "$repo/bar.txt"
out="$(cd "$repo" && bash "$SCRIPT" uncommitted -- bar.txt)"
assert_contains "$out" "bar.txt" "slice: mentions bar.txt"
if printf '%s' "$out" | grep -qF "foo.txt"; then
  assert_eq "leaked" "no-leak" "slice: must NOT mention foo.txt"
else
  assert_eq "no-leak" "no-leak" "slice: foo.txt excluded"
fi

# custom range
out="$(cd "$repo" && bash "$SCRIPT" custom main)"
assert_contains "$out" "=== STAT ===" "custom: has STAT section"

finish
```

- [ ] **Step 2: Запустить тест — убедиться, что падает**

Run: `bash tests/test-collect-diff.sh`
Expected: FAIL — `collect-diff.sh` ещё не существует.

- [ ] **Step 3: Реализовать collect-diff.sh**

`skills/qa-checklist/scripts/collect-diff.sh`:

```bash
#!/usr/bin/env bash
# collect-diff.sh — детерминированный сбор диффа для скилла qa-checklist.
# Usage: collect-diff.sh <mode> [ref] [-- <path>...]
#   mode: base | last-commit | uncommitted | custom
# Вывод: секции === FILES ===, === STAT ===, === DIFF ===.
set -uo pipefail

mode="${1:-}"
if [ -z "$mode" ]; then
  echo "error: usage: collect-diff.sh <mode> [ref] [-- <path>...]" >&2
  exit 1
fi
shift

# ref — необязательный позиционный аргумент до "--"
ref=""
if [ "$#" -gt 0 ] && [ "$1" != "--" ]; then
  ref="$1"
  shift
fi

# пути после "--"
paths=()
if [ "${1:-}" = "--" ]; then
  shift
  paths=("$@")
fi

# собираем аргументы git diff в зависимости от режима
diff_args=()
case "$mode" in
  base)
    if [ -z "$ref" ]; then
      echo "error: mode 'base' requires a ref" >&2
      exit 1
    fi
    diff_args=("$ref")
    ;;
  last-commit)
    diff_args=("HEAD~1" "HEAD")
    ;;
  uncommitted)
    diff_args=("HEAD")
    ;;
  custom)
    if [ -z "$ref" ]; then
      echo "error: mode 'custom' requires a ref or range" >&2
      exit 1
    fi
    diff_args=("$ref")
    ;;
  *)
    echo "error: unknown mode: $mode" >&2
    exit 1
    ;;
esac

# суффикс ограничения по путям
pathspec=()
if [ "${#paths[@]}" -gt 0 ]; then
  pathspec=("--" "${paths[@]}")
fi

# empty-array expansion guarded for bash 3.2 (macOS default) under set -u
echo "=== FILES ==="
git diff --name-status "${diff_args[@]+"${diff_args[@]}"}" "${pathspec[@]+"${pathspec[@]}"}"
echo "=== STAT ==="
git diff --stat "${diff_args[@]+"${diff_args[@]}"}" "${pathspec[@]+"${pathspec[@]}"}"
echo "=== DIFF ==="
git diff "${diff_args[@]+"${diff_args[@]}"}" "${pathspec[@]+"${pathspec[@]}"}"
```

- [ ] **Step 4: Сделать исполняемым и запустить тесты**

Run:
```bash
chmod +x skills/qa-checklist/scripts/collect-diff.sh
bash tests/run.sh
```
Expected: оба блока тестов, итог без падений (`fail: 0` в каждом), код выхода 0.

- [ ] **Step 5: Commit**

```bash
git add tests/test-collect-diff.sh skills/qa-checklist/scripts/collect-diff.sh
git commit -m "feat: add collect-diff.sh with tests"
```

---

## Task 4: references/checklist-format.md (контракт формата)

**Files:**
- Create: `skills/qa-checklist/references/checklist-format.md`

Канонический контракт того, что возвращают deep-агенты и как оркестратор рендерит
финал. English (это инструкция для агентов). Перевод на язык пользователя — на
оркестраторе.

- [ ] **Step 1: Создать файл**

`skills/qa-checklist/references/checklist-format.md`:

```markdown
# Checklist format contract

This file is the single source of truth for how QA checklist items are
structured. Both the deep-analysis agents (which PRODUCE items) and the
orchestrator (which RENDERS them) follow it.

This file is written in English. The final document is rendered by the
orchestrator in the USER'S language — translate field labels and content at
render time. Do not localize this contract file.

## What a single item is

Each item describes one user-observable change and has exactly four fields:

- **title** — one short line naming the change in domain terms (not code terms).
- **before_after** — how it behaved before vs. after the change.
- **expected** — the expected behavior a tester should observe.
- **how_to_verify** — concrete way to reach and check it: UI path
  (section + element), an API request, or a sequence of user actions.

## How a deep agent must return items

Return a markdown list. Each item is a `- title:` line followed by the three
other fields, indented two spaces. Group membership is implied by the spawn (one
deep agent handles one surface), so do NOT repeat the surface name per item.

```
- title: <short change name in domain terms>
  before_after: <before vs after>
  expected: <expected behavior>
  how_to_verify: <UI path / API request / user action sequence>
- title: <next change on the same surface>
  before_after: ...
  expected: ...
  how_to_verify: ...
```

If a change cannot be verified manually (pure internal change that still ended up
here), set `how_to_verify: N/A (internal)` so the orchestrator can move it to the
low-risk appendix.

## How the orchestrator renders the final document

Translate everything to the user's language. Use this skeleton (plain text, no
emojis):

```
# QA-чеклист: <база сравнения>

## Суть изменений
<summary from the shallow agent, translated>

## Чеклист

### <Surface name 1>
- [ ] **<title>**
  - **Было / стало:** <before_after>
  - **Ожидаемое поведение:** <expected>
  - **Как проверить:** <how_to_verify>
- [ ] **<title 2>**
  - ...

### <Surface name 2>
- [ ] ...

## Низкий риск / внутреннее (можно не тестировать вручную)
- <one line per internal change>
```

Rules:
- Keep all items of one surface together under one `###` block, in the order the
  deep agent returned them.
- Surface names are domain names, never code identifiers.
- Use `- [ ]` checkboxes so QA can track progress.
- Items with `how_to_verify: N/A (internal)` go to the low-risk appendix, one
  line each, not as full items.
- Minimal styling — plain text, no decorative emojis.
```

- [ ] **Step 2: Проверить структуру файла**

Run:
```bash
test -f skills/qa-checklist/references/checklist-format.md && \
grep -q "how_to_verify" skills/qa-checklist/references/checklist-format.md && \
echo OK
```
Expected: `OK`.

- [ ] **Step 3: Commit**

```bash
git add skills/qa-checklist/references/checklist-format.md
git commit -m "docs: add checklist-format reference contract"
```

---

## Task 5: references/shallow-analysis.md (промпт shallow-агента)

**Files:**
- Create: `skills/qa-checklist/references/shallow-analysis.md`

- [ ] **Step 1: Создать файл**

`skills/qa-checklist/references/shallow-analysis.md`:

```markdown
# Shallow analysis agent

You are the shallow-analysis subagent for the qa-checklist skill. Your job is to
read the WHOLE diff once and return a compact map of change groups plus a
high-level summary. You are the only actor that sees the entire diff, so you also
write the overall summary.

This file is written in English. Produce your output in English; the orchestrator
translates the final document into the user's language.

## Inputs you are given

- `scripts_dir` — absolute path to the skill's `scripts/` directory.
- `mode` and `ref` — the diff selection chosen by the user
  (`base|last-commit|uncommitted|custom` and an optional ref).

## What to do

1. Run the diff collector yourself (do NOT expect the diff to be passed in):

   ```
   bash "<scripts_dir>/collect-diff.sh" <mode> <ref>
   ```

   Read all three sections (FILES, STAT, DIFF).

2. Group the changes by **surface in the application** — where a tester would
   encounter them (a modal, a page section, an API endpoint, a feature flow), NOT
   by file or by code component. Several files can belong to one surface; one file
   can contribute to several surfaces.

3. For each group decide `user_facing: yes|no`. Internal-only changes
   (refactors, tests, build config, type-only edits) are `user_facing: no`.

4. List the file paths that belong to each group (the deep agent will re-fetch
   its own slice using these paths).

5. Write a 2–5 sentence overall summary of what the change set does and why.

## Output format (return exactly this, in English)

```
## SUMMARY
<2-5 sentences>

## GROUPS
### group: <surface name in domain terms>
user_facing: yes
files:
- path/one
- path/two
description: <one line>

### group: <next surface>
user_facing: no
files:
- path/three
description: <one line>
```

Rules:
- Surface names are domain names ("Order creation modal"), never code identifiers
  ("OrderCreateModal.tsx").
- Every changed file must appear in at least one group.
- Do NOT include diff hunks in your output — only paths. Keeping the raw diff out
  of the orchestrator's context is the whole point of this step.
- If the diff is empty, return `## SUMMARY` saying there are no changes and an
  empty `## GROUPS` section.
```

- [ ] **Step 2: Проверить структуру файла**

Run:
```bash
grep -q "## GROUPS" skills/qa-checklist/references/shallow-analysis.md && \
grep -q "user_facing" skills/qa-checklist/references/shallow-analysis.md && echo OK
```
Expected: `OK`.

- [ ] **Step 3: Commit**

```bash
git add skills/qa-checklist/references/shallow-analysis.md
git commit -m "docs: add shallow-analysis agent reference"
```

---

## Task 6: references/deep-analysis.md (промпт deep-агента)

**Files:**
- Create: `skills/qa-checklist/references/deep-analysis.md`

- [ ] **Step 1: Создать файл**

`skills/qa-checklist/references/deep-analysis.md`:

```markdown
# Deep analysis agent

You are a deep-analysis subagent for the qa-checklist skill. You analyze ONE
surface (group of changes) and return QA checklist items for it.

This file is written in English. Produce your output in English; the orchestrator
translates the final document into the user's language.

## Inputs you are given

- `scripts_dir` — absolute path to the skill's `scripts/` directory.
- `mode` and `ref` — the same diff selection the shallow agent used.
- `surface` — the surface name this group represents.
- `files` — the list of file paths in this group.

## What to do

1. Fetch only your slice of the diff:

   ```
   bash "<scripts_dir>/collect-diff.sh" <mode> <ref> -- <file1> <file2> ...
   ```

2. Explore the wider codebase as needed for full context — you are NOT limited to
   the changed files. Read callers, related components, routing, API handlers,
   labels/strings, anything that helps you describe the user-visible effect and a
   concrete way to verify it.

3. Produce checklist items following `references/checklist-format.md` exactly.
   Focus on user-observable / API behavior. If a change in your slice turns out
   to be purely internal, still return it but set
   `how_to_verify: N/A (internal)` so the orchestrator routes it to the low-risk
   appendix.

## Output

Return only the markdown item list defined in `references/checklist-format.md`
("How a deep agent must return items"). No preamble, no surface heading — the
orchestrator places your items under the correct surface block.
```

- [ ] **Step 2: Проверить структуру файла**

Run:
```bash
grep -q "checklist-format.md" skills/qa-checklist/references/deep-analysis.md && \
grep -q "scripts_dir" skills/qa-checklist/references/deep-analysis.md && echo OK
```
Expected: `OK`.

- [ ] **Step 3: Commit**

```bash
git add skills/qa-checklist/references/deep-analysis.md
git commit -m "docs: add deep-analysis agent reference"
```

---

## Task 7: Харнес-адаптеры

**Files:**
- Create: `skills/qa-checklist/adapters/claude.md`
- Create: `skills/qa-checklist/adapters/codex.md`
- Create: `skills/qa-checklist/adapters/cursor.md`

Каждый адаптер описывает ровно две расходящиеся вещи: (1) как задать пользователю
выбор базы, (2) как заспавнить субагента. Всё остальное — в `SKILL.md`.

- [ ] **Step 1: Адаптер Claude**

`skills/qa-checklist/adapters/claude.md`:

```markdown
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
```

- [ ] **Step 2: Адаптер Codex**

`skills/qa-checklist/adapters/codex.md`:

```markdown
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
```

- [ ] **Step 3: Адаптер Cursor**

`skills/qa-checklist/adapters/cursor.md`:

```markdown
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
```

- [ ] **Step 4: Проверить наличие трёх адаптеров**

Run:
```bash
for h in claude codex cursor; do
  test -f "skills/qa-checklist/adapters/$h.md" && echo "OK $h"
done
```
Expected: `OK claude`, `OK codex`, `OK cursor`.

- [ ] **Step 5: Commit**

```bash
git add skills/qa-checklist/adapters
git commit -m "feat: add per-harness adapters (claude/codex/cursor)"
```

---

## Task 8: SKILL.md (ядро воркфлоу)

**Files:**
- Create: `skills/qa-checklist/SKILL.md`

Связывает всё: разбор аргумента, выбор базы через адаптер, сбор/анализ через
map-reduce, сборка финала. Харнес-нейтрально; расходящиеся шаги делегируются в
`adapters/`.

- [ ] **Step 1: Создать SKILL.md**

`skills/qa-checklist/SKILL.md`:

```markdown
---
name: qa-checklist
description: Analyze git changes and produce a manual-testing checklist for the QA team. Activates on "qa checklist", "QA чеклист", "что тестировать", "подготовь чеклист для QA", "qa-checklist", "проверь что нужно протестировать". Asks which base to compare against (base branch / last commit / uncommitted / custom), analyzes the diff with subagents, and returns a checklist grouped by application surface.
argument-hint: 'optional: branch, ref, or range (e.g. develop, HEAD~3, main..feature)'
allowed-tools: [Bash, Read, Grep, Glob, Task, AskUserQuestion, Write]
---

# qa-checklist — QA testing checklist from git changes

Analyze git changes and produce a checklist of what the QA team should test
manually, grouped by where changes appear in the application.

`SKILL_DIR` below = the directory this SKILL.md was loaded from. Run scripts as
`bash "$SKILL_DIR/scripts/<name>.sh"` and read sibling files from
`$SKILL_DIR/adapters/` and `$SKILL_DIR/references/`.

## Step 0: Load your harness adapter

You are running under one of: Claude Code, Codex, or Cursor. Read the matching
adapter and follow it wherever this skill says "(adapter)":

- Claude Code → `$SKILL_DIR/adapters/claude.md`
- Codex → `$SKILL_DIR/adapters/codex.md`
- Cursor → `$SKILL_DIR/adapters/cursor.md`

The adapter defines exactly two things: how to ask the user a choice, and how to
spawn subagents on this harness.

## Step 1: Determine the comparison base

Run the detector:

```
bash "$SKILL_DIR/scripts/detect-base.sh"
```

Handle its fields:
- `is_git: false` → tell the user this is not a git repository and stop.
- `has_commits: false` → tell the user there are no commits yet and stop.

If the user passed an argument (e.g. `/qa-checklist develop`, `/qa-checklist
HEAD~3`, `/qa-checklist main..feature`), skip the question: set `mode=custom` and
`ref=<argument>` (if the argument is exactly the detected `base_branch`, you may
use `mode=base`).

Otherwise ask the user (adapter), offering four options with the detected
`base_branch` as the default first option:
1. base branch (`base_branch`) — default
2. last commit
3. uncommitted changes
4. custom ref/range

The adapter tells you how to map the answer to `(mode, ref)`. If
`base_branch` is empty and the user picks option 1, fall back to asking for a
custom ref.

## Step 2: Shallow analysis (one subagent)

Spawn the shallow-analysis subagent (adapter). Tell it to follow
`references/shallow-analysis.md` and pass:
- `scripts_dir` = `$SKILL_DIR/scripts`
- `mode`, `ref` from Step 1.

It returns a `## SUMMARY` block and a `## GROUPS` block. Keep both. You now hold
only this compact map — never fetch or hold the raw diff yourself.

If `## GROUPS` is empty (no changes), tell the user there is nothing to test and
stop.

## Step 3: Deep analysis (fan-out)

For each group with `user_facing: yes`, spawn a deep-analysis subagent (adapter)
in parallel. Tell each to follow `references/deep-analysis.md` and pass:
- `scripts_dir` = `$SKILL_DIR/scripts`
- `mode`, `ref` from Step 1
- `surface` = the group's surface name
- `files` = the group's file list

Respect the harness concurrency cap (see adapter). If there are more groups than
the cap, run in batches and note in the final output that work was batched.

If a deep agent fails for a group, keep that group in the output marked
"требует ручного анализа" — never drop it silently.

Groups with `user_facing: no` are not analyzed deeply; collect their one-line
descriptions for the low-risk appendix.

## Step 4: Assemble and render

Render the final document following `references/checklist-format.md`
("How the orchestrator renders the final document"), translated into the user's
language:
- Title with the comparison base.
- "Суть изменений" from the shallow summary.
- One `###` block per user-facing surface, items in returned order, surfaces
  kept together.
- "Низкий риск / внутреннее" appendix from `user_facing: no` groups and any
  items returned with `how_to_verify: N/A (internal)`.

Plain text, no decorative emojis.

## Step 5: Output

Print the checklist in the chat. Then offer to save it to a file; only if the
user agrees, write it to `docs/qa/<YYYY-MM-DD>-checklist.md` (create the
directory if needed) and report the path.
```

- [ ] **Step 2: Проверить frontmatter и ключевые шаги**

Run:
```bash
head -1 skills/qa-checklist/SKILL.md | grep -q '^---$' && \
grep -q "name: qa-checklist" skills/qa-checklist/SKILL.md && \
grep -q "Step 0: Load your harness adapter" skills/qa-checklist/SKILL.md && \
grep -q "Step 4: Assemble and render" skills/qa-checklist/SKILL.md && echo OK
```
Expected: `OK`.

- [ ] **Step 3: Commit**

```bash
git add skills/qa-checklist/SKILL.md
git commit -m "feat: add qa-checklist SKILL.md core workflow"
```

---

## Task 9: Проверка спавна субагентов в Codex (+ условные TOML-обёртки)

**Files:**
- Create (conditional): `agents/codex/qa-shallow.toml`
- Create (conditional): `agents/codex/qa-deep.toml`
- Modify (conditional): `skills/qa-checklist/adapters/codex.md`

Открытый вопрос из спеки: умеет ли Codex спавнить ad-hoc воркера с inline-промптом,
или требует зарегистрированного TOML-агента.

- [ ] **Step 1: Выяснить требование Codex**

Проверить актуальную документацию Codex по субагентам
(https://developers.openai.com/codex/subagents): можно ли спавнить агента только
inline-инструкцией, или нужен файл-определение в `~/.codex/agents/` или
`.codex/agents/`.

- [ ] **Step 2 (только если требуется регистрация): создать TOML-обёртки**

`agents/codex/qa-shallow.toml`:

```toml
name = "qa-shallow"
description = "Shallow analysis for qa-checklist: group git changes by application surface and write a summary."
developer_instructions = """
Follow the instructions in the skill file references/shallow-analysis.md of the
qa-checklist skill. The orchestrator passes scripts_dir, mode, and ref in the
spawn prompt. Read that reference file and produce its exact output contract.
"""
```

`agents/codex/qa-deep.toml`:

```toml
name = "qa-deep"
description = "Deep analysis for qa-checklist: produce QA checklist items for one application surface."
developer_instructions = """
Follow the instructions in the skill file references/deep-analysis.md of the
qa-checklist skill. The orchestrator passes scripts_dir, mode, ref, surface, and
files in the spawn prompt. Read that reference file and produce its exact output
contract from references/checklist-format.md.
"""
```

- [ ] **Step 3 (только если создавали обёртки): обновить адаптер Codex**

В `skills/qa-checklist/adapters/codex.md` в разделе "Spawn a subagent" указать,
что нужно спавнить зарегистрированные агенты `qa-shallow` и `qa-deep` из
`agents/codex/`, и описать, как Codex их обнаруживает (путь установки).

- [ ] **Step 4: Зафиксировать вывод проверки**

Если регистрация НЕ нужна — добавить одну строку в `adapters/codex.md`,
подтверждающую ad-hoc спавн, и записать это в README (Task 10). Если нужна —
закоммитить обёртки.

- [ ] **Step 5: Commit (если были изменения)**

```bash
git add agents skills/qa-checklist/adapters/codex.md
git commit -m "feat: resolve Codex subagent spawning (registered wrappers or ad-hoc)"
```

---

## Task 10: Финализация README, AGENTS.md и приёмочная проверка

**Files:**
- Modify: `README.md`
- Modify: `AGENTS.md`
- Create: `tests/fixtures/` (временный fixture-репо создаётся в шаге приёмки, не коммитится)

- [ ] **Step 1: Дописать инструкции установки в README**

Добавить в `README.md` секции установки для каждого харнеса:
- Claude Code: добавить как плагин/маркетплейс из `.claude-plugin/marketplace.json`.
- Codex: скопировать/симлинкнуть `skills/qa-checklist` в `~/.codex/skills/` (или
  `.agents/skills/`), и `agents/codex/*` в `~/.codex/agents/`, если Task 9 их создал.
- Cursor: скопировать/симлинкнуть `skills/qa-checklist` в `~/.cursor/skills/` (или
  `.agents/skills/`).

- [ ] **Step 2: Отразить скилл в AGENTS.md**

Добавить в `AGENTS.md` короткую секцию о том, что репозиторий поставляет скилл
`qa-checklist` (общее ядро + адаптеры), и сослаться на
`docs/superpowers/specs/2026-05-29-qa-checklist-design.md`.

- [ ] **Step 3: Прогнать весь автотест-набор**

Run: `bash tests/run.sh`
Expected: оба блока (`test-detect-base.sh`, `test-collect-diff.sh`) с `fail: 0`,
код выхода 0.

- [ ] **Step 4: Приёмочная проверка на fixture-репозитории (Claude)**

Создать временный git-репо с заведомо известным user-facing изменением
(например, переименовать кнопку в HTML/JSX-файле и поменять текст ошибки в
API-обработчике). Из этого репо вызвать скилл `qa-checklist` под Claude Code
относительно `uncommitted`. Проверить вручную:
- задаётся выбор базы (4 варианта, дефолт — base branch);
- финал содержит "Суть изменений";
- есть `###`-блок(и) по поверхностям, item'ы с полями Было/стало, Ожидаемое
  поведение, Как проверить;
- внутренние изменения попали в приложение "Низкий риск / внутреннее";
- предложено сохранить в файл, и при согласии файл создаётся в `docs/qa/`.

- [ ] **Step 5: Commit**

```bash
git add README.md AGENTS.md
git commit -m "docs: finalize install/usage docs and acceptance notes"
```

---

## Self-Review

**Spec coverage:**
- Кросс-харнес (claude/codex/cursor) без дублирования → Tasks 1, 7, 8, 9 (общее ядро + адаптеры).
- Выбор базы (4 варианта, дефолт base branch, аргумент-обход) → Task 2 (detect-base) + Task 8 (Step 1) + адаптеры (Task 7).
- Автодетект develop→main→master → Task 2.
- Сбор диффа + срезы → Task 3.
- Map-reduce (shallow/orchestrator/deep, дифф не в оркестраторе) → Tasks 5, 6, 8.
- Формат item'а (4 поля) + группировка по поверхности → Task 4.
- references только English, перевод оркестратором → Tasks 4–6 + Task 8 Step 4.
- Фокус на поведении + приложение "низкий риск" → Tasks 5, 6, 8.
- Обработка ошибок (не git / нет коммитов / пустой дифф / падение агента / батчи) → Task 8 (Steps 1–3) + детекторы Task 2.
- Вывод в чат + файл по запросу → Task 8 Step 5.
- Язык как у пользователя → Task 8 Step 4.
- Тестирование (shell-юниты + приёмка) → Tasks 2, 3, 10.

**Placeholder scan:** код скриптов и содержимое markdown приведены полностью; единственное условное место (Codex TOML) явно помечено как зависящее от результата проверки в Task 9.

**Type/contract consistency:** поля detect-base (`is_git`, `has_commits`, `current_branch`, `base_branch`, `has_uncommitted`) одинаковы в Task 2 (скрипт + тест) и Task 8 (использование). Режимы collect-diff (`base|last-commit|uncommitted|custom`) совпадают в Task 3, адаптерах (Task 7) и SKILL.md (Task 8). Контракт item'ов (`title/before_after/expected/how_to_verify`) согласован между Task 4, 6 и рендером в Task 8.
