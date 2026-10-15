# Fix design audit round 2: entry, import, export, and AI preview flows

## Why

Round 2 of the design audit (plans/design-audit-2026-10-15.md, prefix R2F) found defects in the AI change preview, the import and export flows, voice and receipt entry, and the height of short sheets. The AI preview cannot edit a proposed change (DESIGN.md section 7 item 4), the export result shows prototype text, and several labels and layouts do not read as native iOS.

## What Changes

- AI change preview: a row opens a category choice to edit the proposed change, the Result line names its totals, the sentence stays outside its chip with a period, the text follows the state (past tense after Apply, hidden when nothing applies), and the Russian sentence reads naturally (R2F-05, R2F-06, R2F-12, R2F-17, R2F-18).
- Import and export: no prototype text, one command name and one format list, failure fixtures leave the file lists, the balance line names its account, the Russian Map columns title fits, and the Map columns page is shorter (R2F-10, R2F-13, R2F-14, R2F-15, R2F-16, R2F-25).
- Voice and receipt: native buttons in place of web-style links, a labeled crop, one explanation of several totals, and a Settings button for a denied microphone (R2F-19).
- Short sheets use a fitted height (R2F-27).

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. The change applies DESIGN.md sections 2, 4, 6, 7, and 13 to the root HTML artifact. It changes no production or workflow contract; skip_specs applies.

## Impact

Only `docs/design/mockups/root-screens.html`, its handoff, regression tests, and this change. No Swift, provider, database, or dependency change. Hand-offs to other owners are listed in evidence.md.
