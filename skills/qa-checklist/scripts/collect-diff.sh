#!/usr/bin/env bash
# collect-diff.sh — deterministic diff collection for the qa-checklist skill.
# Usage: collect-diff.sh <mode> [ref] [-- <path>...]
#   mode: base | last-commit | uncommitted | custom
# Output: sections === FILES ===, === STAT ===, === DIFF ===.
# For the base and uncommitted modes (comparison against the working tree) the
# output also includes untracked files — for QA a new file is a change.
set -uo pipefail

mode="${1:-}"
if [ -z "$mode" ]; then
  echo "error: usage: collect-diff.sh <mode> [ref] [-- <path>...]" >&2
  exit 1
fi
shift

# ref — optional positional argument before "--"
ref=""
if [ "$#" -gt 0 ] && [ "$1" != "--" ]; then
  ref="$1"
  shift
fi

# paths after "--"
paths=()
if [ "${1:-}" = "--" ]; then
  shift
  paths=("$@")
fi

# assemble git diff arguments depending on the mode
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
      # single commit: diff against the empty tree (show the entire first commit)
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

# pathspec suffix
pathspec=()
if [ "${#paths[@]}" -gt 0 ]; then
  pathspec=("--" "${paths[@]}")
fi

# list of untracked files (respecting the pathspec restriction)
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
    # --no-index returns exit 1 when there are differences — this is expected
    git diff --no-index -- /dev/null "$f" 2>/dev/null || true
  done
fi
