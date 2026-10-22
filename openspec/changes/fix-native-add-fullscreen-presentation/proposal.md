## Why

The original native Add audits still fail. A controlled Apple-only comparison passes the unchanged audit with full-screen presentation, and the owner approved full-screen Add on iPhone and iPad on 2026-10-19. The real Veyrandi routes must now be implemented and verified; the comparison alone does not qualify them or prove an SDK cause.

## What Changes

- Present toolbar Add as one native full-screen flow with its existing navigation, entry commands and draft ownership.
- Preserve one modal route state, the Settings sheet, return focus and the existing record-edit sheet.
- Replace the medium-chooser design default and document the approved native handoff.
- Add a real full-window assertion and retain every original accessibility audit and entry/recovery check.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `app-shell`: full-screen Add presentation and exclusive modal ownership.

## Impact

The shell presentation host, native UI regression tests, DESIGN.md and the native handoff. No new module, production dependency, data format, financial calculation, permission or provider action.

## Dependency

The existing `app-shell` capability is defined in the active `add-app-navigation-shell` change. Its addition must be consolidated before this change's MODIFIED requirement is archived, as with the existing root-header amendment. This change supersedes only the earlier Add-host requirement, not other active shell contracts.
