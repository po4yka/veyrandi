# Financial fact calculation rules

The [product baseline](../product-decisions.md) selects EN/RU, EU/US/Russia/Georgia
as target markets, protected local fact/profile snapshots and direct bounded
retrieval without an application backend. The target markets do not prove source
coverage. Source-specific terms, transformations, cadence and retention require
approval before enabling a production series. The [domain model](../domain-model.md)
owns shared exact arithmetic and date defaults.


Status: Pure Core calculation contracts are implemented. The
[runtime inventory](../remaining-financial-calculations.md) lists public APIs,
formulas and limits. This status does not activate a statistical source, provider,
feed, UI or stored fact. The [feature family](README.md) and
[source catalog](data-sources.md) own scope and source eligibility.

## Comparison contract

Every result needs a named metric, personal input snapshot, unit, period, geography,
population, statistical source/vintage, conversion basis, formula, and uncertainty.
`StatisticalMetricContract` requires financial period, gross/net basis, cohort,
covered components, price basis, normalization and typed unit in addition to
metric, geography, population, year, currency and vintage. The smaller
`ComparisonDefinition` record alone does not prove comparability. Vintage, cohort,
components, price basis and normalization are visible text without control
characters; they are stored trimmed, and blank text is rejected. An income contract
has a gross or net basis. A contract for any other metric has the basis not applicable.
Income, consumption, and net wealth are different metrics. Salary is not automatically
compatible with total household income. Individual, adult, household, family, and
person-weighted observations are different populations.

An incomplete balance sheet cannot prove personal net wealth. Keep assets, debt,
valuation dates, jointly owned shares, and exclusions inspectable. Household
composition, per-capita division, and equivalence scales follow the selected
statistical definition; the app must not invent them from missing information.
`StatisticalComparisonEngine.compare` requires complete contract equality or an
explicit approved positive scalar transformation from the source contract to
the target contract of the same metric; a transform never converts one metric into
another. It retains that transformation. A mismatch gives an
unavailable comparison that names the first differing field ("incompatible metric
contract: geography"), checked in this order: metric, geography, population,
reference year, currency, period, vintage, income basis, cohort, components, price
basis, normalization, unit. Language or target market does not repair it.

## Position and people counts

For a compatible distribution, the share **strictly below** the comparison value
is the relevant basis for an "above X%" statement. Ties and grouped quantiles can
make that share an interval. A cumulative share or approved threshold bracket is
required; a mean, median, GDP per capita, or average account balance cannot supply
an arbitrary percentile.
`EmpiricalDistribution.position` uses exact weighted observations: below is the
weight of values `< x`, equal is the weight of values `== x`, and above is the
weight of values `> x`, each divided by total weight. Weights are nonnegative and
the total is positive. Negative wealth values are valid. Preparation sorts values
and builds prefix weights in O(n log n); a query uses two binary searches in
O(log n).
The inclusive CDF uses `<= x`; it differs from the strict-below product claim at
ties. See [NIST distribution definitions](https://www.itl.nist.gov/div898/handbook/eda/section3/eda362.htm).

A synthetic source with a 25th-percentile threshold of 20,000 and a 50th-percentile
threshold of 100,000 only brackets a compatible value of 60,000 between those
percentiles. It does not establish a 37.5th percentile. Do not interpolate or
extrapolate without a validated method and an uncertainty label.
`ThresholdDistribution.position` retains approved strict-below bands. Repeated
thresholds retain the first lower through the last upper bound. Missing tails
are unavailable unless the source explicitly allows one-sided bounds. Both
empirical and threshold inputs have a 100000-row limit.

A population count is `share below × matched population`. The population must
match the source's geography, year, statistical unit, and coverage. A synthetic
80% share among 1,000,000 covered adults gives about 800,000 adults. It cannot
be presented as 800,000 people of all ages worldwide. Country percentiles cannot
be averaged into a world percentile. An upper-group share uses the same distribution
and tie convention as its lower-group counterpart.
`PopulationReachEngine.evaluate` requires the complete population contract to
match the rank contract. With population interval `[N_low, N_high]` and rank
interval `[p_low, p_high]`, exact count bounds are
`[N_low * p_low, N_high * p_high]`. Display lower bounds round down and upper
bounds round up to a positive stated source quantum. Resolution bands do not
become statistical confidence intervals. An unavailable comparison returns its own
gaps; a context mismatch and a population mismatch have separate gaps.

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
measures a change to the length of life, biological age, or a predicted date of
death.

Keep gross/net basis, job mix, irregular pay, coverage, and earning period visible.
`FinancialEquivalentEngine.earning` combines income and hours from the same
explicit financial period. It uses native currency when all inputs share it;
mixed currency needs the retained common FX basis. Missing hours can leave a
known income-period ratio and an unavailable work-hour ratio. The result retains
original job inputs. Jobs with different financial periods give no value and the gap
`unmatched earnings periods`. A job with zero or negative net income, checked on its native
amount before conversion, gives no value and the gap `nonpositive job earnings`. There are at most 4096 earnings entries; more throw.

Do not assume hours, tax rates, paid days, or a constant annual salary. A chosen
work-plus-commute measure needs separate user inputs and a distinct label.
Zero, negative, missing, or incompatible denominators make that result unavailable.

Purchase value, financing cost, actual paid installments, and a full recurring
projection are separate cost bases. Match transfers, repayments, duplicates, fees,
and refunds before aggregation. A net credit is not negative work time.
`FinancialEquivalentEngine.saving` retains the original need, saving amount and
observed saving period. Its ratio does not predict a calendar completion date or
assign money to a goal. A negative need is a credit: zero periods and the credit amount, with no gap.

## Context and projections

A recurring-cost projection states horizon, occurrences, amounts, rate dates,
fees, and price-change assumptions. Twenty per month for twelve occurrences is
240, or 32 work hours at an approved 7.50 hourly basis. A forecast is not paid cost.

For a compatible CPI index, purchasing-power adjustment is `A × CPI_target / CPI_base`.
An index move from 100 to 110 makes 100 base-period units equal 110 target-period
units under that basket. The basket cannot prove the price change of a specific
item. PPP comparison and market FX conversion serve different purposes; do not
substitute one for the other. Source definitions decide the required basis.
`PriceAlignmentEngine.cpi` checks series, base definition, geography, population and
observation frequency (monthly, quarterly or annual) before dividing positive indexes.
A base period after the target period is valid and deflates to earlier prices. `PriceAlignmentEngine.ppp` checks the stated
purpose and positive factor; its international unit retains purpose and benchmark
year.
Identified series, coverage and reference periods follow the requirements in
[BLS CPI escalation guidance](https://www.bls.gov/cpi/factsheets/escalation.htm).
The distinction between PPP purchasing power and market exchange follows the
[World Bank price-comparison explanation](https://datatopics.worldbank.org/world-development-indicators/stories/adjusting-for-price-differences-across-the-world.html).
These mathematical references do not approve a production dataset or its rights.

Retain date and dataset versions when comparing facts over time. Separate changes
in personal inputs from source revisions, conversion changes, and new reference
years. Show a range or unavailable result when coverage does not support the claim.

## Retained values and execution boundary

Application calculation APIs retain `FinancialCalculationContext`, formula
revision, typed inputs/results and explicit coverage. Freshness checks the complete
store/access identity. Direct or inverse FX selection uses observations on or
before the selected cutoff. Missing FX is unavailable rather than parity.
The prepared distribution types are numeric helpers; a prepared distribution
alone is not an authorized application fact.

`FormulaValue.exact` retains an exact typed quantity. `FormulaValue.interval`
retains exact ordered endpoints and a typed unit; a saved band requires this
interval form. Embedded asset references validate the fact's space. Supplied
publication and observation instants must be finite and ordered. If publication
is unknown, `StatisticalProvenance.publishedAt` remains absent.

Binary return solving has a separate
[numerical error contract](../numerical-analytics.md). A solver location interval,
a source rank band and a population resolution band have different meanings.
None can be relabelled as another kind of uncertainty.

These calculations use explicit local inputs. They do not retrieve a release,
approve source rights, infer household composition, activate a provider, rank a
feed, publish a fact, persist a snapshot or send personal values. Source coverage
and transformations still require series-specific approval. Selected current
facts must be recalculated after a basis change; retained snapshots keep their
original basis and must not be silently replaced.
