# Checklist format contract

This file is the single source of truth for how QA checklist items are
structured. Both the deep-analysis agents (which PRODUCE items) and the
orchestrator (which RENDERS them) follow it.

This file is written in English. The final document is rendered by the
orchestrator in the USER'S language — translate field labels and content at
render time. Do not localize this contract file.

**No emojis or decorative symbols anywhere.** This is a serious engineering
report. Do not put emojis (✨ 💥 🐛 ⚠️ ✅ etc.) in headings, surface names, item
titles, field values, or notes. No severity icons — if a change is risky, say so
in plain words. Plain text only.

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

Translate the content to the user's language, but reproduce this skeleton
EXACTLY — same sections, same heading levels, same nesting. Translate the text
inside headings and labels; never change their markdown level or replace them
with other markup.

```
# QA checklist: <comparison base>

## Summary of changes
<summary from the shallow agent, translated>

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

### Heading levels are fixed — do not change them

- `#` (H1) — the document title, once.
- `##` (H2) — ONLY the three top-level sections: "Summary of changes",
  "Checklist", "Low risk / internal". No other `##` headings.
- `###` (H3) — one per surface, nested under "Checklist". Surfaces are NEVER
  `##`. If there are many surfaces, they still stay at `###`.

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
- Minimal styling — plain text. Absolutely no emojis or decorative symbols in
  any heading, surface name, title, field, or note. Convey severity in words.
