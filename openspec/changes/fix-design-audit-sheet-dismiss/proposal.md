# Fix design audit: sheet dismissal and caption separators

## Why

The design audit of 2026-10-14 (`plans/design-audit-2026-10-14.md`) finding AS-17 found a form sheet with both Cancel and a close button. The Analytics change fixed only the Review request sheet and listed 18 other form sheets that show the same pair. Finding AS-19 found a dangling " ·" at a line end; the Analytics change moved one qualifier to its own line and left the general `capLine` builder open.

## What Changes

- The sheet shell drops the close button when the sheet navigation has a leading action (Cancel). The shell option `nav.noClose` is removed. Tests that clicked `close` on these sheets click Cancel or use the Escape key.
- `capLine` draws its separators so that no caption line ends with a separator and none starts with one, in EN and RU at every text size.
- Both changes are in `docs/design/mockups/root-screens.html`, with a dated section in `root-screens.handoff.md`.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. The change applies DESIGN.md and native iOS sheet conventions. It changes no production or workflow contract; skip_specs applies.

## Impact

Only the root HTML artifact, its handoff, its tests, and this change. No Swift behavior, provider, database, or dependency changes. The pre-release data policy is unchanged. Hand-offs to other lanes are listed in `evidence.md`.
