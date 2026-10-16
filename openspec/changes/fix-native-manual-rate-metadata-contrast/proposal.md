# Proposal

## Why

The saved manual-rate button shows its Manual label and date in pale tinted caption ink. Each measured glyph core has 2.274:1 contrast on white, below the existing 4.5:1 text floor.

## What Changes

- Keep manual-rate provenance and date captions readable inside the active button.
- Measure both real text leaves after the existing save and relaunch journey.
- Preserve reporting selection, exact rates, original balances, native actions, privacy, and date facts.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `color-system`: apply the existing text floor to both active manual-rate metadata leaves.

## Impact

Only the caption role in `NativeManualRateSummary`, its existing installed UI regression, and this change are in scope. No dependency, token, stored format, or provider behavior changes.
