# Financial fact calculation rules

The [product baseline](../product-decisions.md) selects EN/RU, EU/US/Russia/Georgia
as target markets, protected local fact/profile snapshots and direct bounded
retrieval without an application backend. The target markets do not prove source
coverage. Source-specific terms, transformations, cadence and retention require
approval before enabling a production series. The [domain model](../domain-model.md)
owns shared exact arithmetic and date defaults.


Status: Planned. These rules define acceptance examples, not implemented calculations.
The [feature family](README.md) and [source catalog](data-sources.md) own scope and
eligibility. Implementation must select compatible data and test public boundaries.

## Comparison contract

Every result needs a named metric, personal input snapshot, unit, period, geography,
population, statistical source/vintage, conversion basis, formula, and uncertainty.
Income, consumption, and net wealth are different metrics. Salary is not automatically
compatible with total household income. Individual, adult, household, family, and
person-weighted observations are different populations.

An incomplete balance sheet cannot prove personal net wealth. Keep assets, debt,
valuation dates, jointly owned shares, and exclusions inspectable. Household
composition, per-capita division, and equivalence scales follow the selected
statistical definition; the app must not invent them from missing information.

## Position and people counts

For a compatible distribution, the share **strictly below** the comparison value
is the relevant basis for an "above X%" statement. Ties and grouped quantiles can
make that share an interval. A cumulative share or approved threshold bracket is
required; a mean, median, GDP per capita, or average account balance cannot supply
an arbitrary percentile.

A synthetic source with a 25th-percentile threshold of 20,000 and a 50th-percentile
threshold of 100,000 only brackets a compatible value of 60,000 between those
percentiles. It does not establish a 37.5th percentile. Do not interpolate or
extrapolate without a validated method and an uncertainty label.

A population count is `share below × matched population`. The population must
match the source's geography, year, statistical unit, and coverage. A synthetic
80% share among 1,000,000 covered adults gives about 800,000 adults. It cannot
be presented as 800,000 people of all ages worldwide. Country percentiles cannot
be averaged into a world percentile. An upper-group share uses the same distribution
and tie convention as its lower-group counterpart.

## Purchase and earning equivalents

Let `C` be the selected net cost, `I` the selected income per named period,
and `H` the matched paid/working hours in that period:

- Income-period equivalent: `C / I`, in months, years, or the actual named period.
- Effective hourly income: `I / H`.
- Working-hour equivalent: `C / (I / H)`.
- Saving-period equivalent: `C / S`, where `S` is a positive, explicitly selected
  saving pace for the named period.

Synthetic example: a 2,400 purchase, 1,200 net monthly earnings, and 160 matched
hours equal two salary months, 320 work hours, or one sixth of a 14,400 annual
salary. A 240 monthly saving pace gives ten saving months. None of these values
measures actual life lost, biological age, or a predicted date of death.

Keep gross/net basis, job mix, irregular pay, coverage, and earning period visible.
Do not assume hours, tax rates, paid days, or a constant annual salary. A chosen
work-plus-commute measure needs separate user inputs and a distinct label.
Zero, negative, missing, or incompatible denominators make that result unavailable.

Purchase value, financing cost, actual paid installments, and a full recurring
projection are separate cost bases. Match transfers, repayments, duplicates, fees,
and refunds before aggregation. A net credit is not negative work time.

## Context and projections

A recurring-cost projection states horizon, occurrences, amounts, rate dates,
fees, and price-change assumptions. Twenty per month for twelve occurrences is
240, or 32 work hours at an approved 7.50 hourly basis. A forecast is not paid cost.

For a compatible CPI index, purchasing-power adjustment is `A × CPI_target / CPI_base`.
An index move from 100 to 110 makes 100 base-period units equal 110 target-period
units under that basket. The basket cannot prove the price change of a specific
item. PPP comparison and market FX conversion serve different purposes; do not
substitute one for the other. Source definitions decide the required basis.

Retain date and dataset versions when comparing facts over time. Separate changes
in personal inputs from source revisions, conversion changes, and new reference
years. Show a range or unavailable result when coverage does not support the claim.
