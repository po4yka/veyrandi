## Why

A person can want the remaining-time counter and the period work-time total outside the app. This is stage 4 of five. It depends on `add-life-time-estimate` (the day count) and on `add-life-time-display` (the period work-time total and the wording). A system output can show a value on a lock screen or a paired device, so each output needs its own opt-in and a revoke.

## What Changes

- Offer the counter and the period work-time total in a widget and a locally scheduled reminder. Each opt-in explains that the system can show those values on a lock screen or a paired device.
- Publish only display values and their dates to each enabled output. Hide amounts, the app lock, an opt-out, and profile deletion revoke the published values.
- Update the design rules for this reminder and widget.

## Capabilities

### New Capabilities

- `life-time-outputs`: the opt-in widget and reminder, and the revoke of published life-time values.

### Modified Capabilities

None.

## Impact

- **Dependencies on other changes:** `add-life-time-estimate` and `add-life-time-display`.
- **Documents with a changed contract:** the generic notification rule in `docs/design/spec/12-setup-spaces-and-privacy.md` for this opt-in reminder, and the widget privacy rules in `DESIGN.md` section 16.
- **Code:** the widget and the notification services; `NativeNotificationSettings`.
- **Dependencies:** none added.
