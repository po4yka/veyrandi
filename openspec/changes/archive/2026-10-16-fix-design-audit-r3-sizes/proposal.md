# Fix design audit round 3: text sizes and contrast

## Why

Round 3 of the design audit (`plans/design-audit-2026-10-15-round3.md`, section R3A) rendered the root mockup at the accessibility sizes AX3 and AX5 and found 21 defects: a primary action under the tab bar, words broken inside a word, a sheet navigation bar that breaks, an import stepper that breaks every word, grids that scroll sideways, chart text that does not scale, and controls that wrap. DESIGN.md section 11 (the text rule of 2026-10-15) and section 4 already state the target, so the mockup has the defect.

## What Changes

- Root mockup at AX3 and AX5: words wrap between words and never inside a word, and a word that does not fit shrinks; trailing figures and the Cover action stack under the row text; chevrons keep a trailing slot; chip names and chart callouts scale; separators and signs stay with their facts.
- Sheets at AX: a two-row navigation bar, a current-step stepper, one-column grids and tiles, one primary-action rule for forms.
- Ask AI page keeps its primary action above the tab bar.
- Update the root mockup handoff (one dated 2026-10-15 section) and the template tests.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. This change applies accepted DESIGN.md sections 4, 5, 9, and 11 to an offline mockup. It changes no production or workflow contract; skip_specs applies.

## Impact

`docs/design/mockups/root-screens.html`, its handoff, and tests under `tools/tests/`. DESIGN.md, the tab bar, form labels, shared space, and purchase and jobs pages belong to other lanes.
