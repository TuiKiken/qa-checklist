#!/usr/bin/env bash
# Test helpers: assertions + builder for a temporary git repository.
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

# Extracts the value of a "key: value" field from the script output.
field() {
  # field <output> <key>
  printf '%s\n' "$1" | sed -n "s/^$2: //p"
}

# Creates an empty git repo in a temp directory, prints its path.
make_repo() {
  local dir
  dir="$(mktemp -d)"
  git -C "$dir" init -q
  git -C "$dir" config user.email "t@t.t"
  git -C "$dir" config user.name "t"
  git -C "$dir" config commit.gpgsign false
  printf '%s' "$dir"
}

# Makes a commit in the repo.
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
