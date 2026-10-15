# Fix design audit: form labels and optional fields

## Why

Two items of the design audit stay open in `docs/design/mockups/root-screens.html`. The label rule `.grp .cell .k` hyphenates and breaks words (for example «Сумма основного долга» at xxL), and the render audit reports `word-break`; DESIGN.md section 11 says text wraps between words and never inside a word. The follow-up lane also chose by hand which life and capital form fields sit under "More options" (`lfOptionalIds()`); nothing checks that choice against what the plan and save functions accept, and DESIGN.md section 6 puts required fields first and keeps optional details editable.

## What Changes

- Form and settings labels wrap between words. One word wider than its row shrinks (down to 0.7, then to the Body size at an accessibility size). No label breaks inside a word or overflows its row in EN and RU at xxL, AX3, and AX5.
- Every field list of the life and capital forms is reviewed against its plan function. A field that is required but hidden under "More options", or optional but shown as required, is fixed. A Node test asserts, for each form, that every field under "More options" is accepted blank by the save path and that every other field is required or always filled by default.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. The change edits a design artifact and applies DESIGN.md sections 6 and 11. It changes no production behavior or contract; skip_specs applies.

## Impact

`docs/design/mockups/root-screens.html`, its handoff, tests under `tools/tests/`, and this change. DESIGN.md is not edited.
