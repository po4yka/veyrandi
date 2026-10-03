# F-140 — Comparison profile and basis

Status: Planned.

## Purpose

Prepare a compatible value before comparison with a population distribution. Keep income, consumption, and net wealth as separate measures.

## Scope

- Select country or region manually, comparison measure, reference period, currency, and population unit.
- Explain individual, adult, household, and household-per-person bases, including required member counts and source age rules.
- Review ledger-derived proposals and supplement missing income, asset, or debt fields without changing ledger records.
- Record whether income is before or after tax and which benefits, capital income, or imputed components the selected definition requires.
- Show original inputs, accepted adjustments, completeness, and the resulting comparison value.

## Acceptance

- A household value is divided only under the selected source's documented allocation rule; children are not silently counted as adults.
- Unknown components remain missing rather than zero, and incompatible or incomplete inputs block a personal rank.
- Cancelling profile review changes no ledger data and needs no location permission.

## Dependencies and decisions

Uses F-043, F-047, F-069, F-149, F-150, and F-152. Decide eligible measures, required components, profile retention, and supported allocation rules. Bank income, balances, and salary alone are not complete income or wealth measures.
