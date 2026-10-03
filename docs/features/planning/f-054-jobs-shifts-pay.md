# F-054 — Jobs, shifts, and pay estimates

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Connect recorded work to estimated earnings without implying that a shift proves an actual income payment.

## Scope

- Create multiple jobs with names, pay inputs, and user-selected ordering.
- Record dated shifts, hours, breaks, and notes.
- Show estimated earnings, recorded receipts, and their difference by job or period.
- Convert a planned purchase price into estimated work hours using a chosen pay basis.

## Acceptance

- A corrected shift updates the earnings estimate and purchase-hours view without changing confirmed income.
- Invalid time spans, missing pay inputs, or a zero pay basis block the affected estimate and identify the correction needed.

## Dependencies and decisions

Support fixed/hourly/piece pay, effective rate changes, captured zones, unpaid breaks, optional overtime multipliers and user-entered deductions. No employment-law calculation is implied. Work estimates stay separate from actual income. F-144 uses a selected pay basis; F-145 uses a distinct savings basis. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
