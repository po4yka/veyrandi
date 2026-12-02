## Why

The category report and the month review show where the money went. When the person selects the life-time unit, these two places must show where the life went. This is stage 3 of five. It depends on `add-life-time-display`, which provides the display unit, the default earning basis, and the wording.

## What Changes

- Make the category report follow the display unit.
- Add one paragraph with the life time of the month to the month review story.

## Capabilities

### New Capabilities

- `life-time-reports`: the life time by category and the life time in the month review.

### Modified Capabilities

None.

## Impact

- **Dependencies on other changes:** `add-life-time-display`.
- **Code:** `NativeAnalyticsCategoriesPage` and the month review story pages (F-049).
- **Dependencies:** none added.
