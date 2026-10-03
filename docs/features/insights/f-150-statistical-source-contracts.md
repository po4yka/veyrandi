# F-150 — Statistical source catalog and metric contracts

Status: Planned.

## Purpose

Define which public statistical series can support a financial fact and what each series actually measures.

## Scope

- Maintain candidate and approved source states with official access, methodology, terms, attribution, and allowed reuse.
- Bind approval to a dataset, metric, release, geography, cohort, period, unit, and estimation method.
- Distinguish income, consumption, earnings, net wealth, price indices, population, and conversion factors.
- Record household or adult basis, equivalization, tax basis, percentile meaning, and coverage limits where applicable.
- Define required fields and validation rules before a series enters the fact feed.

## Acceptance

- A synthetic approved metric resolves to its definition and permitted use; another metric from the same institution remains unapproved until reviewed.
- Missing rights, ambiguous units, or an unsupported cohort blocks the affected fact without substituting GDP per capita for median income.

## Dependencies and decisions

Depends on F-140, F-148, and F-152. Exact series, source precedence, approval responsibility, redistribution scope, and re-review triggers remain open. Candidate research does not enable a production data provider or prove complete country coverage.
