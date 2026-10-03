# F-037 — Recurrence processing and history

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Turn due occurrences into explicit recorded events under a selected posting policy, with recoverable status and traceable history.

## Scope

- Choose automatic posting or approval before a rule creates a ledger record.
- Catch up missed occurrences after launch or background work without creating the same occurrence twice.
- Approve, skip, postpone, or record payment early from Upcoming.
- Show occurrence status, linked transaction, year-grouped history, and paid-to-date totals.

## Acceptance

- Processing the same due occurrence twice creates only one linked record; an imported matching payment can be reviewed.
- A failed save leaves the occurrence pending with a retry action and does not claim that a real-world bill was paid.

## Dependencies and decisions

Default due processing creates an obligation and review draft. Fully determined automatic posting needs explicit consent. Stable rule/revision/slot and command identity prevent retries from duplicating actuals. Early/partial payments link coverage; backlog remains reviewable and skipped occurrences have explicit state. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
