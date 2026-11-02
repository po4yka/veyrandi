# Proposal

## Why

The budget mockup accepts only fixed September expense limits. The requested cycle, rollover, received-cash funding, unassigned pool and multi-period shortage journeys cannot be reviewed.

## What Changes

- Add anchored daily, weekly, biweekly, monthly, yearly and custom cycles, one-cycle or repeating, history and closed-basis review.
- Add none, positive-only and signed limit rollover with positive caps, traceable adjustments and correction replay.
- Keep expense-limit and cash-assignment inputs distinct. Cash assignments reserve received backing without moving account balances.
- Add source/pool disclosure, category targets, reviewed funding proposals, reallocation/release, protected reserves and current/future shortages.
- Share backing with existing plan reservations, preserve failed/stale drafts and enforce active-space/current-role checks.
- Update handoffs, catalog and audit follow-up; validate regressions and rendered states, then commit on main.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `planning-models`: add the concrete budget mockup review boundary while retaining the existing Core financial contracts.

## Impact

Root HTML, design handoff/catalog/index, audit follow-up, Python/Node/browser regressions and this change. The existing EUR reporting fixture remains synthetic and session-only. Native UI, persistence, transport, notifications and unrelated planning features are excluded. No dependency, migration, push or external write is added.
