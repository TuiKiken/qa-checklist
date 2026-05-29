#!/usr/bin/env bash
# collect-diff.sh — детерминированный сбор диффа для скилла qa-checklist.
# Usage: collect-diff.sh <mode> [ref] [-- <path>...]
#   mode: base | last-commit | uncommitted | custom
# Вывод: секции === FILES ===, === STAT ===, === DIFF ===.
# Для режимов base и uncommitted (сравнение с рабочим деревом) в вывод также
# попадают неотслеживаемые (untracked) файлы — для QA новый файл это изменение.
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
include_untracked="false"
case "$mode" in
  base)
    if [ -z "$ref" ]; then
      echo "error: mode 'base' requires a ref" >&2
      exit 1
    fi
    diff_args=("$ref")
    include_untracked="true"
    ;;
  last-commit)
    if git rev-parse --verify -q "HEAD~1" >/dev/null 2>&1; then
      diff_args=("HEAD~1" "HEAD")
    else
      # единственный коммит: дифф против пустого дерева (показать весь первый коммит)
      empty_tree="$(git hash-object -t tree /dev/null)"
      diff_args=("$empty_tree" "HEAD")
    fi
    ;;
  uncommitted)
    diff_args=("HEAD")
    include_untracked="true"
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

# список неотслеживаемых файлов (с учётом ограничения по путям)
untracked=()
if [ "$include_untracked" = "true" ]; then
  while IFS= read -r -d '' f; do
    untracked+=("$f")
  done < <(git ls-files --others --exclude-standard -z "${pathspec[@]+"${pathspec[@]}"}" 2>/dev/null)
fi

echo "=== FILES ==="
git diff --name-status "${diff_args[@]+"${diff_args[@]}"}" "${pathspec[@]+"${pathspec[@]}"}"
if [ "${#untracked[@]}" -gt 0 ]; then
  for f in "${untracked[@]}"; do
    printf 'A\t%s\n' "$f"
  done
fi
echo "=== STAT ==="
git diff --stat "${diff_args[@]+"${diff_args[@]}"}" "${pathspec[@]+"${pathspec[@]}"}"
echo "=== DIFF ==="
git diff "${diff_args[@]+"${diff_args[@]}"}" "${pathspec[@]+"${pathspec[@]}"}"
if [ "${#untracked[@]}" -gt 0 ]; then
  for f in "${untracked[@]}"; do
    # --no-index выдаёт exit 1 при наличии различий — это норма
    git diff --no-index -- /dev/null "$f" 2>/dev/null || true
  done
fi
