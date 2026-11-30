## Why

The requirement "Chip light contrast" of `color-system` names three stored peak values of the chip light: the trail, the focus spot, and the flat fill. The production chip has no focus spot (owner finding of 2026-11-29, recorded in `docs/design/lumen-elements-chip.md`), and the token source `docs/design/color-tokens.json` stores only `chipLight.trail` and `chipLight.flat`. The owner asked for the correction on 2026-11-30.

## What Changes

- The requirement "Chip light contrast" names the two stored values: the trail and the flat fill.
- No code, token value, or gate changes.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `color-system`: the list of the stored peak values of the chip light.

## Impact

- `openspec/specs/color-system/spec.md` only.
- No data, storage, privacy, or dependency change.
