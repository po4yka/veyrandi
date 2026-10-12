# Proposal

## Why

Fresh personal and shared spaces accept records but show inert rows. The mockup cannot demonstrate the first create, inspect, correct and review journey in those spaces.

## What Changes

- Reuse current-space record detail and row commands for session records and transfer groups.
- Enable Edit, duplicate, Select/batch actions, attachments, location, and the existing expense Split/undo flow.
- Preserve current-space balances, classifications, hidden values, and recoverable failed writes.
- Enforce current permissions and space isolation at record lookup and commit boundaries, including changed access.
- Update the handoff, catalog, audit follow-up and regression evidence, then commit on main.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: add concrete current-space mockup journey and review scenarios.

## Impact

Root HTML, companion design documentation, Python/Node/browser tests, audit follow-up and this change. The scope is the quoted mockup gap; native UI, durable storage, transport role enforcement and new split kinds remain excluded. No dependency or migration is needed. Main commit is authorized; push is not requested.
