# Proposal

## Why

The numerical foundation has no executable ledger, obligation calendar, forecast or funding workflow. Implement these deterministic Core boundaries so that the application can use one set of financial rules.

## What Changes

- Add atomic value-based ledger commands, revision checks, replay, correction, grouped trash and restore, balances and period activity.
- Expand anchored recurrence schedules with effective terms, pauses, missing-day and local-time policies. Prepare obligations and reviewed draft intents without implicit payments.
- Run dated cash-flow forecasts with actual/obligation/assumption replacement, scenario inputs, exact currency conversion and explicit missing coverage.
- Calculate received cash backing, outstanding assignments, shortages, target contributions, daily allowance and deterministic funding proposals.
- Add public-boundary tests, integration examples, formula documentation and observed validation evidence.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ledger-models`: executable atomic accounting rules and report reductions.
- `planning-models`: executable calendar, forecast and funding rules.

## Impact

Core Swift source, Core tests, generated Xcode test inventory and documentation. No new dependencies. Results and commands are value transformations; this stage does not provide durable storage, UI screens, network authority or cloud sync. No migration or compatibility code is added.
