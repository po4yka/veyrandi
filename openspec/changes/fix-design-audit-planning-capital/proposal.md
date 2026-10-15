# Fix design audit: Planning and Capital

## Why

The design audit of 2026-10-14 (`plans/design-audit-2026-10-14.md`) found defects on the Planning and Capital root screens and on the pages they open. Record payment prints "due 0 undefined". The scrolled Capital draws its sticky header over the status bar. The renewal calendar truncates cents. One subscription shows three unlabeled yearly figures. Several detail pages repeat one figure or read as parameter tables.

## What Changes

- Fix each finding of the audit section "Root screens: Planning and Capital" (PC-01 to PC-30, and the critic items listed there), with PC-01, PC-25, PC-02, and PC-03 first.
- Fix three shared root components that finished lanes handed off: the white sticker chip edge and one chip baseline (CC-09, CC-19), the lari sign span and font fallback (CC-18), and the hidden summary sentence (CC-12).
- Out of scope: prototype-text strings (AS-5, OT-03), the iPad-only items, and the Analytics and system surfaces. Other lanes own them.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. The change applies DESIGN.md and the owner decisions to one offline artifact. It changes no production or workflow contract; skip_specs applies.

## Impact

`docs/design/mockups/root-screens.html`, its handoff, the root mockup tests in `tools/tests/`, and this change. No Swift behavior, dependency, or stored data changes. The pre-release data policy stays in force.
