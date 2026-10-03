# J-033 — Review habit savings and a weekend plan

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Compare a habit baseline with recorded behavior, then distinguish avoided-cost estimates from actual saved cash.

[F-001](../../features/records/f-001-manual-transactions.md), [F-002](../../features/records/f-002-transfers-and-fees.md), [F-030](../../features/planning/f-030-budget-cycles-rollover.md), [F-040](../../features/planning/f-040-savings-goals.md), [F-058](../../features/planning/f-058-habit-weekend-savings.md).

## Preconditions

A user-entered baseline assigns five units to one skipped purchase. A weekend budget has 50 available; no habit estimate is posted as income.

## Main path

1. Record one qualifying habit event and inspect estimated avoided cost of five with its baseline.
2. Review the weekend spending plan and record an actual expense of 20.
3. Inspect 30 remaining, the event history, and any streak based on the selected date rule.
4. If desired, transfer five to a goal and link the actual contribution separately from the estimate.

## Result

Income does not rise by five when the event is recorded. The goal changes only after a confirmed transfer. Can the user inspect weekend spending separately from the habit estimate? Yes.

## Recovery and alternatives

A missing baseline shows unavailable avoided cost. Correcting an event updates the streak. A failed transfer leaves goal progress unchanged. Disabled focused activity leaves history and budget views available.

## Decisions

Define qualifying events, local weekend boundaries, streak corrections, optional Live Activity presentation, and baseline edits.
