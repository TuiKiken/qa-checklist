#!/usr/bin/env bash
# detect-base.sh — prints the repository state for choosing the comparison base.
# Output fields (key: value, one per line):
#   is_git, has_commits, current_branch, base_branch, has_uncommitted
# base_branch: first existing of develop, main, master (local or origin/<name>); otherwise empty.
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
