# Proposal

## Why

The skill review of 2026-10-12 found no project guidance for six native areas
that the mockups and feature documents already define: charts (DESIGN.md
sections 4 and 5), money amounts, String Catalog localization, maps and places
(the Places report and the record Location level), voice entry (F-014), and
receipt and document capture (F-015, F-016). Native work in these areas would
start from generic advice that does not know the exact-value rules, the copy
rules, or the privacy and review rules of Veyrandi.

## What Changes

- Add six project-authored skills: `ios-charts`, `ios-amount-display`,
  `ios-localization`, `ios-mapkit`, `ios-speech`, and `ios-visionkit`. Each names
  the documents that own its decisions and links to them.
- Add their lock entries and their inventory, route, and ownership lines in
  `docs/skills.md`.
- Make `test_skill_integrity.py` copy each repository document that a skill links
  to, so the link check runs in its temporary tree.

## Capabilities

No app or canonical specification behavior changes. Use `skip_specs: true`.

## Impact

Six new local skills, the skill lock, `docs/skills.md`, and one test fixture.
No app code, capability, entitlement, usage description, privacy manifest entry,
or catalog changes. The map, speech, and capture skills state that these are
added only in the change that adds the feature.
