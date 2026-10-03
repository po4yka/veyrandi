# F-145 — Savings and disposable-income time equivalents

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Explain how many stated saving periods a cost represents, separately from the work needed to earn its full price.

## Scope

- Select a historical or entered saving or disposable-income rate, its period, currency, and obligations.
- Divide the cost or remaining goal amount by that rate; show saving periods and any assumed calendar conversion.
- Distinguish net cash surplus, assigned savings, and observed account contributions; exclude internal transfers from new income.
- Keep unchanged-rate scenarios separate from progress, work-hour equivalents, actual cash funding, and expected receipts.
- Explain variable-rate history, averaging, and future schedules.

## Acceptance

- A remaining goal amount of 120 at 30 saved per month represents four monthly saving periods; changing a wage alone does not change this result.
- A zero, negative, missing, or incomplete rate shows an unavailable estimate or shortfall. No goal contribution or cash allocation is created.

## Dependencies, defaults and gates

Separate observed saving capacity, planned contributions and disposable surplus after selected obligations. Use explicit periods and positive capacity; forecasts state variable rates and remaining need. Refunds affect accepted periods. Retained estimates are snapshots and become stale when their inputs change.

Use the [fact family](../../insights/README.md),
[product baseline](../../product-decisions.md), and
[domain calculation rules](../../domain-model.md).
