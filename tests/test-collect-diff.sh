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
