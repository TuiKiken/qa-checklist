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
