# Design

## Context

See proposal.md. Pure Core code only: no store, network, UI or concurrency change. All types stay immutable and `Sendable`. The pre-release policy applies: the `ForecastRecords` contract changes directly and every call site and test is updated.

Public test boundaries: `FinancialEngineRead.forecastRead`, `ForecastRead.init`, `ForecastRun.evaluate` and `FinancialEngineRead.validatePlanning`.

## Goals / Non-Goals

- Goal: one coverage link gets the same direction verdict in the planning read and in the forecast run.
- Non-goal: a liquid-cash forecast. The forecast basis stays the net position of every unit; account types serve only the coverage direction rule.

## Decisions

### Account types, not payer-side units

Two shapes can give the forecast the credit side: the accounts, or a precomputed set of payer-side units. Decision: `ForecastRecords` gains `accounts: [Account]`, as `FundingRecords` has. The ledger already owns accounts, `forecastRead` copies them like units and events, and a direct caller supplies a plain record instead of a derived set that it could compute wrongly.

### One rule in one place

The private `CoverageSides` helper in `FinancialPlanningRead.swift` moves to an internal type in `Planning/CoverageSides.swift`. Its initializer takes the space, accounts, units and events, so the planning read passes the ledger values and the forecast run passes its records. The helper returns the full verdict, not only the payer-side movements: `direction(of:component:)` gives `.payable` when the payer side is not empty and all negative, `.receivable` when it is not empty and all positive, and nil otherwise. Both engines compare that verdict with the obligation direction. A shared movement selection with two sign tests is not sufficient: the old forecast test read a zero movement as an inflow, so a retained deposit could cover a receivable in the forecast while planning validation rejected it.

### Validation of the read

`ForecastRecords.validate` checks unique account identities, the space of each account and that every unit's account is in the read (`missingReference("forecast unit account")`). Without this check a missing credit account would silently turn a valid card repayment into a direction error. It also requires unique component identities across all events, as `LedgerBook` does, so a trashed copy of a component cannot give the helper the wrong purpose. A ledger read always passes these checks.

## Risks / Trade-offs

- Direct `ForecastRead` callers must now supply accounts. All callers are tests; they are updated.
