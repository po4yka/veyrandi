## Why

The change `add-life-time-display` was archived on 2026-11-28. After the archive, 20 commits of the same pull request changed the life-time behavior: refunds on the purchase basis, costs with parts in several currencies, time on account lists, validation of the earning basis, the unit switch as two buttons, and the conditions of the cross-fade. No commit updated `openspec/specs/life-time-display/spec.md`. A read of each requirement against the code found two statements that are not exact and 15 behaviors that the specification does not state.

## What Changes

- No production code changes. The specification states the behavior that the code has on main.
- The display unit scope no longer lists the purchase check and the converter as surfaces of the selected unit: each shows the time of the entered amount in each unit.
- The cross-fade applies with Reduce Motion, in Low Power Mode, and when the device cannot draw the effect. A hidden figure keeps the currency mask in each unit.
- The specification states: the validation of the entered rate, the date and amount of a refund with no purchase link, the share of a partial refund, the time totals for each side of a period, a cost with parts in several currencies, the rounding rule and the zero value, the switch as two buttons that show on Overview only in the money unit, the reflection question as a section footer, and the minutes of the rate page.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `life-time-display`: eleven requirements get the text of the implemented behavior and 17 new scenarios.

## Impact

- `openspec/specs/life-time-display/spec.md` after the archive.
- No code, test, storage, or interface change.
