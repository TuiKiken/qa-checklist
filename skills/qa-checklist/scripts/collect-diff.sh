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

echo "=== FILES ==="
git diff --name-status "${diff_args[@]+"${diff_args[@]}"}" "${pathspec[@]+"${pathspec[@]}"}"
echo "=== STAT ==="
git diff --stat "${diff_args[@]+"${diff_args[@]}"}" "${pathspec[@]+"${pathspec[@]}"}"
echo "=== DIFF ==="
git diff "${diff_args[@]+"${diff_args[@]}"}" "${pathspec[@]+"${pathspec[@]}"}"
