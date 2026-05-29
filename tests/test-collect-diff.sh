#!/usr/bin/env bash
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/lib.sh"
SCRIPT="$HERE/../skills/qa-checklist/scripts/collect-diff.sh"

# Repo: main with two files, then edits
repo="$(make_repo)"
git -C "$repo" checkout -q -b main
commit_file "$repo" foo.txt "foo-v1" "init foo"
commit_file "$repo" bar.txt "bar-v1" "init bar"

# uncommitted: change foo.txt without committing
printf 'foo-v2' > "$repo/foo.txt"
out="$(cd "$repo" && bash "$SCRIPT" uncommitted)"
assert_contains "$out" "=== FILES ===" "uncommitted: has FILES section"
assert_contains "$out" "=== DIFF ===" "uncommitted: has DIFF section"
assert_contains "$out" "foo.txt" "uncommitted: mentions foo.txt"
assert_contains "$out" "foo-v2" "uncommitted: shows new content"

# last-commit: diff of the last commit (init bar)
out="$(cd "$repo" && bash "$SCRIPT" last-commit)"
assert_contains "$out" "bar.txt" "last-commit: mentions bar.txt"

# path slice: only bar.txt when both are edited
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

# last-commit on a repo with a SINGLE commit must not crash and must show the file
single="$(make_repo)"
git -C "$single" checkout -q -b main
commit_file "$single" only.txt "only-v1" "first and only"
out="$(cd "$single" && bash "$SCRIPT" last-commit 2>&1)"
rc=$?
assert_eq "$rc" "0" "last-commit single-commit: exit 0 (no HEAD~1 crash)"
assert_contains "$out" "only.txt" "last-commit single-commit: mentions only.txt"

# untracked: a new (untracked) file is visible in uncommitted
repo2="$(make_repo)"
git -C "$repo2" checkout -q -b main
commit_file "$repo2" tracked.txt "t-v1" "init"
printf 'brand-new-content' > "$repo2/brand_new.txt"
out="$(cd "$repo2" && bash "$SCRIPT" uncommitted)"
assert_contains "$out" "brand_new.txt" "uncommitted: untracked file listed"
assert_contains "$out" "brand-new-content" "uncommitted: untracked content shown"

# untracked: also visible in base mode (working tree against the branch)
out="$(cd "$repo2" && bash "$SCRIPT" base main)"
assert_contains "$out" "brand_new.txt" "base: untracked file listed"

# untracked: a path slice does not leak to another untracked file
printf 'second-new' > "$repo2/second_new.txt"
out="$(cd "$repo2" && bash "$SCRIPT" uncommitted -- brand_new.txt)"
assert_contains "$out" "brand_new.txt" "untracked slice: mentions brand_new.txt"
if printf '%s' "$out" | grep -qF "second_new.txt"; then
  assert_eq "leaked" "no-leak" "untracked slice: must NOT mention second_new.txt"
else
  assert_eq "no-leak" "no-leak" "untracked slice: second_new.txt excluded"
fi

finish
