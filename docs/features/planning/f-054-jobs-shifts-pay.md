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

Needs dated records, income plans, and wishlists. Decide overtime, breaks, pay frequency, tax inputs, currency conversion, effective rate changes, and timezone behavior. Employment rules remain outside the estimate unless specified. Reuse this pay basis for actual purchase equivalents in F-144 and separate saving-period equivalents in F-145.
