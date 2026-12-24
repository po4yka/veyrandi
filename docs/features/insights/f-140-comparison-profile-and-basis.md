# F-140 — Comparison profile and basis

Status: In the app.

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

## Dependencies, defaults and gates

Collect only components needed by the selected income/consumption/net-wealth metric. Support explicit person/household allocation and ownership shares; retain the profile locally until changed/deleted. Incomplete components produce a warning or unavailable rank, never salary-as-total-income substitution.

Use the [fact family](../../insights/README.md),
[product baseline](../../product-decisions.md), and
[domain calculation rules](../../domain-model.md).
