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

# last-commit на репо с ОДНИМ коммитом не должен падать и должен показать файл
single="$(make_repo)"
git -C "$single" checkout -q -b main
commit_file "$single" only.txt "only-v1" "first and only"
out="$(cd "$single" && bash "$SCRIPT" last-commit 2>&1)"
rc=$?
assert_eq "$rc" "0" "last-commit single-commit: exit 0 (no HEAD~1 crash)"
assert_contains "$out" "only.txt" "last-commit single-commit: mentions only.txt"

# untracked: новый (неотслеживаемый) файл виден в uncommitted
repo2="$(make_repo)"
git -C "$repo2" checkout -q -b main
commit_file "$repo2" tracked.txt "t-v1" "init"
printf 'brand-new-content' > "$repo2/brand_new.txt"
out="$(cd "$repo2" && bash "$SCRIPT" uncommitted)"
assert_contains "$out" "brand_new.txt" "uncommitted: untracked file listed"
assert_contains "$out" "brand-new-content" "uncommitted: untracked content shown"

# untracked: виден и в режиме base (рабочее дерево против ветки)
out="$(cd "$repo2" && bash "$SCRIPT" base main)"
assert_contains "$out" "brand_new.txt" "base: untracked file listed"

# untracked: срез по путям не протекает на другой untracked
printf 'second-new' > "$repo2/second_new.txt"
out="$(cd "$repo2" && bash "$SCRIPT" uncommitted -- brand_new.txt)"
assert_contains "$out" "brand_new.txt" "untracked slice: mentions brand_new.txt"
if printf '%s' "$out" | grep -qF "second_new.txt"; then
  assert_eq "leaked" "no-leak" "untracked slice: must NOT mention second_new.txt"
else
  assert_eq "no-leak" "no-leak" "untracked slice: second_new.txt excluded"
fi

finish
