## Rescope (2026-11-02)

Owner decision 2026-11-02: this change keeps only its one-shot sheet focus work
(task 9.2, unique transient request identity with an exact consume-once claim)
and its verification (task 9.3). The full-screen Add host contradicts the owner
decision of 2026-10-22 in DESIGN.md: Add opens a native medium chooser. The
full-screen tasks are marked superseded and the MODIFIED "Add sheet host"
requirement is removed. The delivered OCR, system decoration and keyboard
readiness requirements stay. The text below is the history before the rescope.

## Why

The original native Add audits still fail. A controlled Apple-only comparison passes the unchanged audit with full-screen presentation, and the owner approved full-screen Add on iPhone and iPad on 2026-10-19. The real Veyrandi routes must now be implemented and verified; the comparison alone does not qualify them or prove an SDK cause.

## What Changes

- Present toolbar Add as one native full-screen flow with its existing navigation, entry commands and draft ownership.
- Preserve one modal route state, the Settings host defined by fix-native-settings-page-sizing, return focus and the existing record-edit sheet.
- Replace the medium-chooser design default and document the approved native handoff.
- Add a real full-window assertion and retain every original accessibility audit and entry/recovery check.
- Use the approved uniform2x normal OCR measurement; keep original pixels for all pixel assertions and optional diagnostic results outside acceptance.
- Compare the reviewed M5 system decoration against separate exact light and dark fixtures, selected by the original opaque canvas. Preserve the light fixture, zero-deviation threshold and all original negative controls.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `app-shell`: full-screen Add presentation and exclusive modal ownership.

## Impact

The shell presentation host, native UI regression tests, DESIGN.md and the native handoff. No new module, production dependency, data format, financial calculation, permission or provider action.

## Dependency

The existing `app-shell` capability is defined in the active `add-app-navigation-shell` change. Its addition must be consolidated before this change's MODIFIED requirement is archived, as with the existing root-header amendment. This change supersedes only the earlier Add-host requirement, not other active shell contracts.

## First-account fixture readiness

Use one XCTestCase waitForNativeKeyboard(in:) guard for all native first-account opening-input fixtures, after each original opening-field tap and before its one original numeric input. A bounded exact-ID inventory identifies61 input sites in53 test files, including the shared accepted-shell helper. This keeps Add/Settings/privacy validation on the same native first-account route. Production behavior and generic action readiness are unchanged.

## Additional exact dark capture

Apply the separately approved60x25 dark capture as a second finite exact reference, selected only by all1500 original-region RGBA pixels. Preserve both earlier assets, every original pixel threshold and all ten existing checker controls. Add two exact/rejection controls and require all15 complete native methods before acceptance. No production privacy or permission change is part of this correction.


## Initial account-name input readiness

The original A29 Russian largest phone method stopped during shared first-account setup, before Add or Settings. Retain that failure and require the existing bounded native keyboard readiness immediately after the original account-name tap, before typing the unchanged name. Verify the exact typed name before continuing to the original opening-balance path. No tap retry, sleep, timeout increase or production change is included.
