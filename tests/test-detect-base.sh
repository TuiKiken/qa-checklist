#!/usr/bin/env bash
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/lib.sh"
SCRIPT="$HERE/../skills/qa-checklist/scripts/detect-base.sh"

# 1. Not a git repository
nogit="$(mktemp -d)"
out="$(cd "$nogit" && bash "$SCRIPT")"
assert_eq "$(field "$out" is_git)" "false" "non-git: is_git=false"

# 2. Fresh repo with no commits
repo="$(make_repo)"
out="$(cd "$repo" && bash "$SCRIPT")"
assert_eq "$(field "$out" is_git)" "true" "fresh: is_git=true"
assert_eq "$(field "$out" has_commits)" "false" "fresh: has_commits=false"

# 3. Repo with main and a commit
repo="$(make_repo)"
git -C "$repo" checkout -q -b main
commit_file "$repo" a.txt "v1" "init"
out="$(cd "$repo" && bash "$SCRIPT")"
assert_eq "$(field "$out" has_commits)" "true" "main: has_commits=true"
assert_eq "$(field "$out" base_branch)" "main" "main: base_branch=main"
assert_eq "$(field "$out" current_branch)" "main" "main: current_branch=main"
assert_eq "$(field "$out" has_uncommitted)" "false" "main: clean"

# 4. develop takes priority over main
git -C "$repo" branch develop
out="$(cd "$repo" && bash "$SCRIPT")"
assert_eq "$(field "$out" base_branch)" "develop" "develop preferred over main"

# 5. Uncommitted changes
printf 'v2' > "$repo/a.txt"
out="$(cd "$repo" && bash "$SCRIPT")"
assert_eq "$(field "$out" has_uncommitted)" "true" "dirty: has_uncommitted=true"

finish
