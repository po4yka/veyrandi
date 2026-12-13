## Why

A failed profile read can erase data on the next action. A debt returned by the agent cannot be read by ID. The app also rebuilds financial projections during rendering and the build graph hides dependencies.

## What Changes

- Protect profile data and use typed entity lookup.
- Declare build inputs, protect retries and isolate restore files.
- Share financial projections, route screens at composition boundaries and separate storage from policy.
- Keep ledger validation, sync and recovery atomic while reducing dependencies.

## Capabilities

### Modified Capabilities

- `life-time-estimate` preserves a profile during temporary unavailability.
- `agent-access` resolves the exact identity of each listed item.
- `ledger-models` binds financial results and retries to a book revision.
- `local-data-services` isolates restore selections.
- `development-workflow` checks shared source routing.

## Impact

Swift package products, app composition, Mac entry, extensions and CI need coordinated checks. No data migration or new production dependency is required.
