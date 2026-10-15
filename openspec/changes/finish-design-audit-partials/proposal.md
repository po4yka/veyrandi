# Finish the partly fixed design audit findings

## Why

Round 1 of the design audit fix left seven findings partly fixed or with a hand-off: the Planning Add chooser has no budget route (PC-26), the seeded account names stay in English in Russian (PC-21), a possible duplicate Waiting heading (PC-12), a Customize drag handle that does not drag (OT-02), the Settings sheet that closes when a connection page opens (AS-21), hand-written dotted captions that can end a line with a dot (AS-19), and a currency control with a hit target under 44 pt.

## What Changes

- Planning Add gets a budget entry in the Plan ahead group: New budget when the space has none, Edit budget when it has one.
- Seeded account names follow the app language through `tr()`; a name that a person types stays as typed.
- Re-check the Waiting page of the purchase decision in every state and record the result.
- The Customize Overview drag handle reorders rows with pointer events and the existing settle motion; the row menu moves stay.
- A connection page opens inside the Settings sheet, and Back returns to Settings.
- Hand-written dotted captions of the root mockup and the widgets mockup use the clipped-margin separator, so no line starts or ends with a dot.
- The shared currency control of the amount block has a 44 pt hit target with the same visual size.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. The change applies DESIGN.md and the owner decisions of 2026-10-14 and 2026-10-15 to HTML mockups, their tests, and their handoffs. It changes no production or workflow contract; skip_specs applies.

## Impact

`docs/design/mockups/root-screens.html`, `upcoming-calendar.html`, `widgets.html`, their handoffs, tests under `tools/tests/`, and this change. No Swift code, dependency, or owner rule changes. Another lane edits the root and calendar mockups for owner decisions 8 to 13; this change keeps away from those parts.
