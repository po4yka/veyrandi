# F-034 — Forecast and daily allowance

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Estimate future spending capacity from stated assumptions so the user can adjust before the period ends.

## Scope

- Project spending and remaining budget from recorded history and planned obligations.
- Show total and per-category forecasts, plus a remaining daily allowance.
- Explain deductions for bills, debt payments, and savings contributions; count linked obligations once.
- Name the input period, remaining days, excluded records, and rate assumptions.
- Distinguish an estimate from confirmed balances and allow the user to inspect its inputs.

## Acceptance

- Changing a planned bill updates the forecast while confirmed transaction totals stay unchanged.
- Insufficient history, stale rates, or a period with no remaining days shows an unavailable or qualified result, not an invented prediction.

## Dependencies and decisions

Needs budgets, recurrence, and historical reports. Show estimated income separately from actual cash funding (F-100). Decide forecasting method, minimum evidence, uncertainty display, partial-day treatment, and whether a manual forecast is supported.
