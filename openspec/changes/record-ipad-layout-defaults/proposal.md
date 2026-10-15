# Record the iPad layout defaults of the design audit

## Why

The iPad lane of the design audit (`fix-design-audit-ipad`) changed the root screens mockup and handed off several layout decisions. DESIGN.md section 11, the sidebar text of section 3, the mockup catalog, and the design index still describe the earlier iPad layout. The contract must state the new prototype defaults so native work follows them.

## What Changes

- DESIGN.md section 11: dashboard column minimum, tile strip, reading order, tiles at xxL, readable column widths, lead measure, newest record in landscape Transactions, one column for the account page, the keyboard shortcut overlay.
- DESIGN.md section 3: the inset glass sidebar, the capsule rows, the scrim of the overlay sidebar, and the Settings sheet navigation stack.
- `docs/design/mockups/README.md` and `docs/design/index.html`: name the new states.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. This change records prototype design defaults. It changes no owner decision, no production behavior, and no workflow contract; skip_specs applies. TDD is not applicable: contract text only.

## Impact

`DESIGN.md`, `docs/design/mockups/README.md`, `docs/design/index.html`, and this change. No Swift, mockup, or handoff file changes.
