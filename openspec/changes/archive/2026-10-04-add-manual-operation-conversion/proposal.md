## Why

Users need to enter an agreed conversion rate for an operation without a rate provider. The accepted rate must remain part of that operation.

## What Changes

- Add a manual rate factory for any distinct supported fiat currencies.
- Add an offline operation conversion API with exact calculation and destination rounding.
- Use the same calculation when the ledger accepts converted movements.
- Test acceptance, correction, replay, and invalid input. Document the API for UI integration.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ledger-models`: manual per-operation conversion rates and consistent preview and acceptance.

## Impact

Core owns the immutable rate basis. Application exposes offline conversion. Existing ledger commands store the accepted basis. No new dependencies, networking, persistence formats, or UI screens are required.
