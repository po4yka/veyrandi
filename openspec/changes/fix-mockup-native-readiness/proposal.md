# Proposal

## Why

The 2026-10-11 audit found eleven mockup defects that would mislead native implementation. Correct their simulated behavior and layouts against the existing product and design contracts.

## What Changes

- Correct opening-day balances, eligible funding, refundable deposits, cumulative refunds, and subscription candidate states.
- Preserve AI result snapshots, generic Live Activity privacy, twelve-month comparisons, and per-destination navigation.
- Repair iPad tile sizing and calendar caption spacing.
- Update each affected handoff and add observed red/green regressions and browser evidence.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: add concrete mockup conformance scenarios to the existing exact-example and native-handoff requirements.

## Impact

Only HTML mockups, their handoffs, Python/Node/browser regression tests, and this change are in scope. No Swift, native graph, dependency, persistence, migration, or provider work. The user authorizes one commit per fix on main and a remote push. The eleven numbered audit findings are the completion boundary; missing future specimens and unaccepted visual proposals are not added.
