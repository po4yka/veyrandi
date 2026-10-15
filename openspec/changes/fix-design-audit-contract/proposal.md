# Fix the DESIGN.md contract after the 2026-10-14 design audit

## Why

The design audit of 2026-10-14 found two Blockers and about twenty-five other findings in DESIGN.md (DM-01 to DM-27). Two rules contradict each other (percents, Overview tile scope), several rules cannot be tested, several states and number rules are missing, and the file is long. The owner answered the audit questions on 2026-10-14. Those answers must become dated text in the owning sections.

## What Changes

- Resolve the percent contradiction and the Overview tile scope. Record the owner decisions of 2026-10-14: the selected tab tint, the tile scope, the percent rule, the estimate convention, and the summary sentence connector.
- Add the missing rules: number display, one hidden-mode table, motion tokens, category color reuse, states, iPad, accessibility baseline, localization, fixed English names, and a list of open decisions and unaccepted mockup proposals.
- Make unmeasurable wording testable, fix block names and the header, and split the longest sentences.
- Move the dated changelog and long chart recipes out of the always-read contract into `docs/design/`.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. This change edits the design contract and its mirrored text in the design index. It changes no production behavior; skip_specs applies.

## Impact

`DESIGN.md`, new files under `docs/design/`, the mirrored text in `docs/design/index.html`, and this change. Mockups, skills, and other lanes' files stay unchanged; needed changes there are hand-offs in `evidence.md`.
