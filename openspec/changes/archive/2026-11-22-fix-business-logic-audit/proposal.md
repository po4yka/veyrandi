# Proposal

## Why

The audit found duplicate and misdirected ledger entries and incorrect results in planning, Capital, jobs, and subscriptions.

## What Changes

- Preserve bank import identity through deletion and recovery, require an explicit account for an ambiguous name, and validate amount grouping.
- Apply financial dates and effective rule terms to planning reads. Keep challenge states and commitment changes consistent with their rules.
- Recover due Capital snapshots, validate portfolio targets against effective holdings, and count receipts only while their links qualify.

## Capabilities

### Modified Capabilities

- `ledger-models` covers bank import and recovery.
- `planning-models` covers planned payments, budget pace, challenges, commitments, and subscriptions.
- `capital-life-models` covers snapshots, portfolio targets, and job receipts.

## Impact

Core rules, Application projections and commands, stored ledger records, the native import and subscription flows, and host tests.
