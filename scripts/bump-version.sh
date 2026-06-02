#!/usr/bin/env bash
# bump-version.sh — raise the plugin version across all manifests in sync,
# commit the change, and create a matching git tag.
#
# Usage: scripts/bump-version.sh <patch|minor|major|X.Y.Z>
#
# The version lives in four manifests (Claude plugin + marketplace, Codex,
# Cursor); this keeps them identical. The pre-push guard (.githooks/pre-push)
# blocks pushes to main that do not raise the version, so run this — or edit the
# version by hand — before pushing a release.
set -uo pipefail

root="$(git rev-parse --show-toplevel)" || exit 1
cd "$root" || exit 1

files="\
.claude-plugin/plugin.json
.claude-plugin/marketplace.json
.codex-plugin/plugin.json
.cursor-plugin/plugin.json"

read_version() {
  # read_version <file> → prints the first semver version field
  sed -n 's/.*"version": *"\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\)".*/\1/p' "$1" | head -1
}

arg="${1:-}"
if [ -z "$arg" ]; then
  echo "usage: scripts/bump-version.sh <patch|minor|major|X.Y.Z>" >&2
  exit 1
fi

current="$(read_version .claude-plugin/plugin.json)"
if [ -z "$current" ]; then
  echo "error: could not read current version from .claude-plugin/plugin.json" >&2
  exit 1
fi

# all manifests must currently agree, otherwise a bump would desync them further
while IFS= read -r f; do
  v="$(read_version "$f")"
  if [ "$v" != "$current" ]; then
    echo "error: $f is at '$v', expected '$current' — fix the mismatch first" >&2
    exit 1
  fi
done <<EOF
$files
EOF

major="${current%%.*}"; rest="${current#*.}"; minor="${rest%%.*}"; patch="${rest##*.}"

case "$arg" in
  patch) patch=$((patch + 1)) ;;
  minor) minor=$((minor + 1)); patch=0 ;;
  major) major=$((major + 1)); minor=0; patch=0 ;;
  [0-9]*.[0-9]*.[0-9]*)
    major="${arg%%.*}"; rest="${arg#*.}"; minor="${rest%%.*}"; patch="${rest##*.}"
    ;;
  *)
    echo "error: unknown bump '$arg' (use patch|minor|major|X.Y.Z)" >&2
    exit 1
    ;;
esac

new="$major.$minor.$patch"

if [ "$new" = "$current" ]; then
  echo "error: new version equals current ($current) — nothing to bump" >&2
  exit 1
fi

if git rev-parse -q --verify "refs/tags/v$new" >/dev/null 2>&1; then
  echo "error: tag v$new already exists" >&2
  exit 1
fi

# rewrite the version field in each manifest (portable: temp file + mv, no sed -i)
while IFS= read -r f; do
  sed "s/\"version\": *\"$current\"/\"version\": \"$new\"/" "$f" > "$f.tmp"
  mv "$f.tmp" "$f"
done <<EOF
$files
EOF

echo "$current -> $new"
while IFS= read -r f; do
  echo "  $f"
done <<EOF
$files
EOF

# stage exactly the manifests, commit, tag
git add .claude-plugin/plugin.json .claude-plugin/marketplace.json \
        .codex-plugin/plugin.json .cursor-plugin/plugin.json
git commit -q -m "chore: release v$new"
git tag -a "v$new" -m "Release v$new"
echo "committed + tagged v$new"
echo "push with: git push --follow-tags"
