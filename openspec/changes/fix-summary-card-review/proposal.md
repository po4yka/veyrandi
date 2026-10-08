# Proposal

## Why

PR #4 review found that valid MGA amounts lose fractional digits and their sign,
same-named chip replacements keep the old transition identity, and the documented
glyph generator cannot execute. Fix these defects before the card is integrated.

## What Changes

- Use the pinned currency precision for the hero, summary, and accessibility text.
- Crossfade a replaced chip even when its name stays the same.
- Make the documented glyph generator executable and test its command boundary.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `summary-card`: specify currency precision and same-name chip replacement cases.

## Impact

VeyrandiUI formatting and text identity, card regression tests, and the glyph
generator file mode and command test. No dependency, storage, or navigation change.
