## Why

Budget, cash budget, goal and debt Edit forms reveal the accepted saved owner name while amounts are hidden. Those user-entered names can contain exact money or direction.

## What Changes

- Use one shared focused/typed name-input projection in these four owner forms.
- Preserve exact raw names until explicit replacement typing; hide original text even after focus alone.
- Mask again on blur, Hide and review; retain amount behavior and durable draft/command identities.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `planning-models`: Retained native owner name input follows hidden display privacy.

## Impact

Four UI forms, one shared UI projection and focused public/native tests only. Debt FocusState changes directly from Bool to typed string IDs for name/principal, with every callsite updated. No App, catalog, financial schema, calculation, persistence or authority change.
