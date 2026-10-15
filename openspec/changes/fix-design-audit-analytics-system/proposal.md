# Fix design audit: Analytics, Ask AI, and system surfaces

## Why

The design audit of 2026-10-14 (`plans/design-audit-2026-10-14.md`, section "Root screens: Analytics, Ask AI, and system surfaces") found that prototype and review text leaks into the app layer, that two Analytics reports are not reports, that Ask AI opens on configuration, and that several system surfaces (Settings, setup, lock, backup and restore, connections, personal facts, places, trips, insights, stories) have defects of copy, state, and composition.

## What Changes

- Move every prototype and review sentence out of the root app layer (AS-5, OT-03), in EN and RU.
- Fix findings AS-2 to AS-27 and the critic items of that section in `docs/design/mockups/root-screens.html`, with a dated section in `root-screens.handoff.md`. AS-1 and AS-24 were fixed by the Overview and Transactions change; AS-22 was fixed by the Planning and Capital change and is verified here.
- Add template tests in `tools/tests/test_root_mockup_audit_oct14_as.py` and adjust the older tests that asserted the old text.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. The change applies DESIGN.md and its owner decisions of 2026-10-14. It changes no production or workflow contract; skip_specs applies.

## Impact

Only the root HTML artifact, its handoff, its tests, and this change. No Swift behavior, provider, database, or dependency changes. The pre-release data policy is unchanged. Hand-offs to other lanes (`DESIGN.md`, `mockups/README.md`, `docs/design/index.html`, skills) are listed in `evidence.md`.
