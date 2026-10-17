## Why

The installed iPad accessibility audit rejects Overview's standalone `€0.00` label as not human-readable. The spoken amount currently repeats its symbol-only display text.

## What Changes

- Name the currency in full in Overview's accessible amounts, using the selected locale and the same exact value and pinned precision as the display.
- Keep signed, estimated, unavailable and hidden states distinct. Keep visible formatting unchanged.
- Retain the native semantic audit and add formatter boundary regressions.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `service-models`: accessible native Overview amounts.

## Impact

The existing UI localizer and Overview presentation helper, shared formatter tests and installed-app accessibility checks. No financial arithmetic, storage, permissions or dependency changes.
