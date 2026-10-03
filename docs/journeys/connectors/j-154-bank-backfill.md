# J-154 — Import and resume a bank history range

Status: Planned.

## Goal and linked features

Progress, accepted records and unavailable history are distinct visible states. Features: F-024, F-091, F-244, F-246, F-248.

## Preconditions

A selected account has a declared supported history range.

## Main path

1. Read a bounded page and normalize exact amounts and dates.
2. Persist staging plus checkpoint; inspect warnings and coverage.
3. Resume after interruption or a rate limit without skipping an unpersisted page.
4. Review and accept valid records through the import owner.

## Result

Progress, accepted records and unavailable history are distinct visible states.

## Recovery and alternatives

Invalid records produce failed/partial outcomes; expired cursors use a bounded rescan with identity reconciliation, preserving prior records.

## Decisions

Choose the exact adapter, supported fields, account/range scope, and source-specific acceptance evidence. See [implementation tasks](../../connectors/implementation-plan.md).
