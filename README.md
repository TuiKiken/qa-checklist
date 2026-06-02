# qa-checklist

A cross-harness skill for LLM agents: analyzes git changes and prepares a manual
testing checklist for the QA team. Supports Claude Code, Codex, and Cursor from a
single shared core.

## Invocation

```
/qa-checklist            # asks for the comparison base
/qa-checklist develop    # directly against the develop branch
/qa-checklist HEAD~3     # against the given ref
/qa-checklist main..feature
```

If the base is not passed as an argument, the skill offers a choice: base branch
(auto-detected `develop → main → master`), last commit, uncommitted changes, or a
custom ref/range.

## How it works

1. `scripts/detect-base.sh` determines the repository state and the base branch.
2. The user chooses the comparison base (via the harness adapter).
3. `scripts/collect-diff.sh` collects the diff for the chosen mode.
4. The **shallow subagent** reads the whole diff, groups changes by "application
   surface", and writes the summary; the orchestrator keeps only the compact map.
5. The **deep subagents** (one per user-facing group) fetch their own diff slice
   and return checklist items.
6. The orchestrator assembles the final markdown in the user's language, prints
   it to the chat, and on request saves it to `docs/qa/<date>-checklist.md`.

## Structure

- `skills/qa-checklist/SKILL.md` — shared workflow core
- `skills/qa-checklist/references/` — subagent instructions (English)
- `skills/qa-checklist/adapters/` — harness specifics (asking the user, spawning subagents)
- `skills/qa-checklist/scripts/` — git logic (bash)

The heavy logic (scripts, references, SKILL.md) is shared across all harnesses;
only the thin adapters differ.

## Installation

First clone the repository:

```bash
git clone https://github.com/TuiKiken/qa-checklist.git
cd qa-checklist
```

### Claude Code

Add the repository as a plugin marketplace and install the plugin:

```
/plugin marketplace add TuiKiken/qa-checklist
/plugin install qa-checklist@qa-checklist-dev
```

`/plugin marketplace add` accepts the `owner/repo` GitHub shorthand, a full
Git URL, or a local path to a clone. Manifest:
`.claude-plugin/marketplace.json` (plugin `qa-checklist`, `source: ./`).
Claude discovers the skill in `skills/qa-checklist/` automatically.

### Codex

Symlink the skill from your clone into Codex's skills directory:

```bash
ln -s "$PWD/skills/qa-checklist" ~/.codex/skills/qa-checklist
# or repo-local:
ln -s "$PWD/skills/qa-checklist" .agents/skills/qa-checklist
```

Subagent registration is not needed — the skill spawns Codex's built-in agents
(`explorer`/`default`) ad-hoc with an inline instruction pointing at the
reference files.

### Cursor

Symlink the skill from your clone into Cursor's skills directory:

```bash
ln -s "$PWD/skills/qa-checklist" ~/.cursor/skills/qa-checklist
# or repo-local:
ln -s "$PWD/skills/qa-checklist" .agents/skills/qa-checklist
```

## Tests

```bash
bash tests/run.sh
```

Unit tests for the deterministic shell layer (`detect-base.sh`, `collect-diff.sh`)
run against temporary git fixture repositories and are bash 3.2 compatible.

## Releasing (version bump)

The plugin version lives in four manifests and must stay in sync:
`.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json`,
`.codex-plugin/plugin.json`, `.cursor-plugin/plugin.json`. Bumping it is what
makes harnesses pick up an update, so every change published to `main` needs a
new version.

Enable the guard hook once per clone:

```bash
git config core.hooksPath .githooks
```

Then bump and push:

```bash
scripts/bump-version.sh patch     # 0.1.0 -> 0.1.1  (also: minor | major | X.Y.Z)
git push --follow-tags
```

`bump-version.sh` rewrites all four manifests, commits `chore: release vX.Y.Z`,
and creates a `vX.Y.Z` tag. You can also raise the version by hand (e.g. a major
bump) — that works too.

The `.githooks/pre-push` hook does **not** auto-bump. It only blocks a push to
`main` when the version was not raised above what is already on the remote, so a
manual bump is never double-bumped and forgetting to bump is caught. Pushes to
other branches are not gated.
