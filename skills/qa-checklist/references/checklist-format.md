# Checklist format contract

This file is the single source of truth for how QA checklist items are
structured. Both the deep-analysis agents (which PRODUCE items) and the
orchestrator (which RENDERS them) follow it.

This file is written in English. The final document is rendered in English by
default. Only when the user explicitly requested a specific language does the
orchestrator translate field labels and content into that language at render
time. Do not localize this contract file.

**No emojis unless the user explicitly asked for them.** This is a serious
engineering report. By default, do NOT put emojis, severity badges, or
decorative symbols (🔴 🟡 🟢 ✨ 💥 🐛 ⚠️ ✅ etc.) in headings, surface names, item
titles, field values, notes, a legend, or a sign-off block. No severity icons —
if a change is risky, say so in plain words. Wanting severity to be "scannable
at a glance" is not a reason to add them. The only exception is when the user
explicitly requested emojis in their request; absent that, use plain text only.

## What a single item is

Each item describes one user-observable change and has exactly four fields:

- **title** — one short line naming the change in domain terms (not code terms).
- **before_after** — how it behaved before vs. after the change.
- **expected** — the expected behavior a tester should observe.
- **how_to_verify** — concrete way to reach and check it: UI path
  (section + element), an API request, or a sequence of user actions.

## How a deep agent must return items

Return a markdown list. Each item is a `- title:` line followed by the three
other fields, indented two spaces. Group membership is implied by the spawn (one
deep agent handles one surface), so do NOT repeat the surface name per item.

```
- title: <short change name in domain terms>
  before_after: <before vs after>
  expected: <expected behavior>
  how_to_verify: <UI path / API request / user action sequence>
- title: <next change on the same surface>
  before_after: ...
  expected: ...
  how_to_verify: ...
```

If a change cannot be verified manually (pure internal change that still ended up
here), set `how_to_verify: N/A (internal)` so the orchestrator can move it to the
low-risk appendix.

## How the orchestrator renders the final document

Write the content in English by default (translate to another language only when
the user explicitly requested one), but reproduce this skeleton EXACTLY — same
sections, same heading levels, same nesting. Never change a heading's markdown
level or replace it with other markup.

```
# QA checklist: <title — see "Document title" below>

## Summary of changes
<summary from the shallow agent>

## Inspiration            <-- on by default; omit ONLY when the user opted out
<a short haiku or quatrain, in English by default; each line ends with two spaces>

## Checklist

### <Surface name 1>
- [ ] **<title>**
  - **Before / after:** <before_after>
  - **Expected behavior:** <expected>
  - **How to verify:** <how_to_verify>
- [ ] **<title 2>**
  - ...

### <Surface name 2>
- [ ] ...

## Low risk / internal (manual testing not required)
- <one line per internal change>
```

### Document title

The H1 names what is being tested and what it is compared against, using
`current_branch` and `base_branch` from `detect-base.sh` and the chosen
`mode`/`ref`. Pick the form that matches the mode:

- `base` → `# QA checklist: <current_branch> compared to <base_branch>`
- `custom` with a single ref (no `..`) →
  `# QA checklist: <current_branch> compared to <ref>`
- `custom` with a range (contains `..` or `...`) → `# QA checklist: <ref>`
  (the range already names both sides; do not prepend the current branch)
- `last-commit` → `# QA checklist: <current_branch> — latest commit`
- `uncommitted` → `# QA checklist: <current_branch> — uncommitted changes`

If `current_branch` is empty or `HEAD` (detached HEAD), drop the
"`<current_branch>` compared to" prefix and title by the base/ref alone.

### Heading levels are fixed — do not change them

- `#` (H1) — the document title, once.
- `##` (H2) — ONLY the three top-level sections: "Summary of changes",
  "Checklist", "Low risk / internal", plus the optional "Inspiration" section
  when the inspiration flag is on. No other `##` headings.
- `###` (H3) — one per surface, nested under "Checklist". Surfaces are NEVER
  `##`. If there are many surfaces, they still stay at `###`.

### Optional Inspiration section

Render this section by default. Omit it ONLY when the orchestrator set the
inspiration flag off (the user opted out with "without inspiration" or a similar
trigger). When off, the section does not exist at all — do not add it, do not
leave a placeholder.

When on, place a `## Inspiration` heading directly after `## Summary of changes`
and before `## Checklist`, containing a single short haiku (3 lines) or quatrain
(4 lines), in English by default (or the language the user explicitly requested):

- It captures the essence of this change set in imagery, then reassures the team:
  the work is in good hands, it will turn out well, may fortune (or a higher
  power) favor the feature. Warm, uplifting, lightly poetic.
- Keep it to one verse — no title, no commentary, no attribution.
- End every line of the verse with two trailing spaces so Markdown viewers render
  a hard line break between lines (otherwise the lines collapse into one).
- The no-emoji rule still applies here unless the user separately asked for
  emojis: convey the mood in words, not symbols.

Example shape (render it in English by default, or the user's requested
language, and tie it to the actual changes — the `··` marks two required
trailing spaces, do not print the dots):

```
## Inspiration

New gates guard the door,··
hands steady through every test —··
all shall be made well.··
```

### Item structure is fixed

Every item is a `- [ ]` checkbox with the title in bold, followed by EXACTLY
three sub-bullets in this order, each label bold:

```
- [ ] **<title>**
  - **Before / after:** <before_after>
  - **Expected behavior:** <expected>
  - **How to verify:** <how_to_verify>
```

- Do not drop any of the three sub-bullets, rename them, merge two into one, or
  fold `before_after` into the title.
- The title is a short name only. Put paths/locations inside "How to verify",
  not in the title.

Rules:
- Render the Summary as a normal paragraph under the `## Summary of changes`
  heading — NOT as a blockquote (`>`), callout, or code block.
- Keep all items of one surface together under one `###` block, in the order the
  deep agent returned them.
- Surface names are domain names, never code identifiers.
- Use `- [ ]` checkboxes so QA can track progress.
- Items with `how_to_verify: N/A (internal)` go to the low-risk appendix, one
  line each, not as full items.
- Output ONLY these three sections. Do not add extra top-level sections such as
  a free-form "Notes for QA" trailer — anything important goes inside an item's
  sub-bullets or the summary.
- Minimal styling — plain text. No emojis, severity badges, or decorative
  symbols in any heading, surface name, title, field, or note, unless the user
  explicitly asked for emojis. Convey severity in words.
