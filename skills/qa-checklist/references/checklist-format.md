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

Translate everything to the user's language. Use this skeleton (plain text, no
emojis):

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

Rules:
- Keep all items of one surface together under one `###` block, in the order the
  deep agent returned them.
- Surface names are domain names, never code identifiers.
- Use `- [ ]` checkboxes so QA can track progress.
- Items with `how_to_verify: N/A (internal)` go to the low-risk appendix, one
  line each, not as full items.
- Minimal styling — plain text. Absolutely no emojis or decorative symbols in
  any heading, surface name, title, field, or note. Convey severity in words.
