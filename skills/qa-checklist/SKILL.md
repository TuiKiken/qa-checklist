---
name: qa-checklist
description: Analyze git changes and produce a manual-testing checklist for the QA team. Activates on "qa checklist", "qa-checklist", "what to test", "prepare a QA checklist", "check what needs testing". Asks which base to compare against (base branch / last commit / uncommitted / custom), analyzes the diff with subagents, and returns a checklist grouped by application surface.
argument-hint: 'optional: branch, ref, or range (e.g. develop, HEAD~3, main..feature)'
allowed-tools: [Bash, Read, Grep, Glob, Task, AskUserQuestion, Write]
---

# qa-checklist — QA testing checklist from git changes

Analyze git changes and produce a checklist of what the QA team should test
manually, grouped by where changes appear in the application.

`SKILL_DIR` below = the directory this SKILL.md was loaded from. Run scripts as
`bash "$SKILL_DIR/scripts/<name>.sh"` and read sibling files from
`$SKILL_DIR/adapters/` and `$SKILL_DIR/references/`.

## Step 0: Load your harness adapter

You are running under one of: Claude Code, Codex, or Cursor. Read the matching
adapter and follow it wherever this skill says "(adapter)":

- Claude Code → `$SKILL_DIR/adapters/claude.md`
- Codex → `$SKILL_DIR/adapters/codex.md`
- Cursor → `$SKILL_DIR/adapters/cursor.md`

The adapter defines exactly two things: how to ask the user a choice, and how to
spawn subagents on this harness.

## Step 1: Determine the comparison base

Run the detector:

```
bash "$SKILL_DIR/scripts/detect-base.sh"
```

Handle its fields:
- `is_git: false` → tell the user this is not a git repository and stop.
- `has_commits: false` → tell the user there are no commits yet and stop.

If the user passed an argument (e.g. `/qa-checklist develop`, `/qa-checklist
HEAD~3`, `/qa-checklist main..feature`), skip the question: set `mode=custom` and
`ref=<argument>` (if the argument is exactly the detected `base_branch`, you may
use `mode=base`).

**Inspiration flag (on by default).** Set `inspiration = on` unless the user
explicitly opted out. Scan the user's request for an opt-out trigger —
case-insensitive `without inspiration`, `no inspiration`, or `-inspiration`. If
present, set `inspiration = off` and REMOVE that phrase from the text before
parsing the rest as a ref (so `/qa-checklist develop without inspiration` still
means `ref=develop`). If no opt-out trigger is present, leave `inspiration = on`.

Otherwise you MUST ask the user before doing anything else. This is a blocking
gate: do NOT run `collect-diff.sh`, read files, or spawn any subagent until the
user has answered. Picking `base_branch` (or any other base) on your own is a
defect — the detected `base_branch` is only the *default option* in the question,
never a reason to skip the question.

Ask the user (adapter), offering four options with the detected `base_branch` as
the default first option:
1. base branch (`base_branch`) — default
2. last commit
3. uncommitted changes
4. custom ref/range

The adapter tells you how to map the answer to `(mode, ref)`. If
`base_branch` is empty and the user picks option 1, fall back to asking for a
custom ref. Only after the user answers do you proceed to Step 2.

## Step 2: Shallow analysis (one subagent)

Spawn the shallow-analysis subagent (adapter). Tell it to follow
`references/shallow-analysis.md` and pass:
- `scripts_dir` = `$SKILL_DIR/scripts`
- `mode`, `ref` from Step 1.

It returns a `## SUMMARY` block and a `## GROUPS` block. Keep both. You now hold
only this compact map — never fetch or hold the raw diff yourself.

If `## GROUPS` is empty (no changes), tell the user there is nothing to test and
stop.

## Step 3: Deep analysis (fan-out)

For each group with `user_facing: yes`, spawn a deep-analysis subagent (adapter)
in parallel. Tell each to follow `references/deep-analysis.md` and pass:
- `scripts_dir` = `$SKILL_DIR/scripts`
- `mode`, `ref` from Step 1
- `surface` = the group's surface name
- `files` = the group's file list

Respect the harness concurrency cap (see adapter). If there are more groups than
the cap, run in batches and note in the final output that work was batched.

If a deep agent fails for a group, keep that group in the output marked
"needs manual analysis" — never drop it silently.

Groups with `user_facing: no` are not analyzed deeply; collect their one-line
descriptions for the low-risk appendix.

## Step 4: Assemble and render

Render the final document by reproducing the skeleton in
`references/checklist-format.md` ("How the orchestrator renders the final
document") EXACTLY — same sections, same heading levels, same item structure.
Write the content in English by default. Only if the user explicitly requested a
specific language (e.g. "in German", "in French") render the content in that
language; never infer a language from the user's own phrasing. Do not redesign
the layout:
- `#` title naming what is tested vs. what it is compared against (use
  `current_branch` from Step 1 plus the mode/ref) — see "Document title" in
  `references/checklist-format.md`. E.g. base mode: `QA checklist:
  <current_branch> compared to <base_branch>`.
- `## Summary of changes` from the shallow summary, as a plain paragraph (not a
  blockquote).
- `## Inspiration` — ONLY if `inspiration = on` (Step 1). Place it directly after
  `## Summary of changes` and before `## Checklist`. Omit the section entirely
  when the flag is off. See "Optional Inspiration section" in
  `references/checklist-format.md`.
- `## Checklist`, then one `###` block per user-facing surface (surfaces are
  `###`, never `##`), items in returned order, surfaces kept together.
- Each item is a `- [ ]` checkbox with exactly three sub-bullets: Before / after,
  Expected behavior, How to verify. Do not drop, rename, or merge them.
- `## Low risk / internal` appendix from `user_facing: no` groups and any
  items returned with `how_to_verify: N/A (internal)`.
- Output only those `##` sections (the three required ones, plus `## Inspiration`
  when the flag is on) — no extra "Notes for QA" trailer.

### No emojis unless the user explicitly asked for them

Default to plain text. Do NOT add emojis, severity badges, icons, or decorative
symbols anywhere — headings, surface names, item titles, field labels, field
values, notes, the summary, a legend, or a sign-off block. This is a serious
engineering report: convey severity and change type in words ("breaking change,
regression-risk area"), NEVER with icons (no 🔴 🟡 🟢 ✨ 💥 🐛 ⚠️ ✅).

The wish to make severity "scannable at a glance" or the document "friendlier"
is NOT a reason to add emojis — that exact urge is what this rule exists to stop.

The ONLY exception: the user, in their request, explicitly asked for emojis (e.g.
"add emojis", "use icons for severity"). Absent such an explicit ask, add none.

## Step 5: Output

Before printing, re-read your assembled document and delete every emoji or
decorative symbol that slipped in — including any a subagent returned — unless
the user explicitly asked for emojis (see Step 4). Do this even if the document
looks "nicer" with them.

Print the checklist in the chat. Then offer to save it to a file; only if the
user agrees, write it to `docs/qa/<YYYY-MM-DD>-checklist.md` (create the
directory if needed) and report the path.
