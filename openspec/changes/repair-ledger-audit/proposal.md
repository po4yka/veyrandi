## Why
The audit found incorrect financial projections, divergent sync receipts and incomplete storage behavior.

## What Changes
Correct deposit links, historical figures and forecast openings. Bind sync receipts to content. Persist incremental writes, purge expired payloads and retain confirmed reconciliations.

## Capabilities

### Modified Capabilities
- `planning-models`
- `local-data-services`
- `ledger-models`

## Impact
Core, Application, Persistence, account reconciliation and their tests. The local schema changes directly during development.
