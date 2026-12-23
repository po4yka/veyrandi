# Financial fact calculation rules

The [product baseline](../product-decisions.md) selects the languages of F-083, EU/US/Russia/Georgia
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
death. The [life-time estimate](#life-time-estimate) is a separate, opt-in group
estimate; it also gives no date of death.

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

## Life-time estimate

The [life-time estimate](../features/insights/f-270-life-time-estimate.md) is opt-in. It is the average of a group of similar people. It is not a forecast for one person, not a date of death, and not medical advice. No value says that a purchase changes the length of life.

Let `q_a` be the probability of death at age `a` from the bundled single-age life table of the profile country and life-table choice, `x` the current age, and `m_a` the multiplier at age `a`:

- Adjusted probability: `q'_a = 1 - (1 - q_a)^m_a`. The multiplier is the ratio of group to population cumulative hazard from a model that is calibrated to that table, limited to 0.5 to 5. With no stated factor or no matching model, `m_a = 1`.
- Survival from the current age: `S(x + t) = Π (1 - q'_a)` for `a` from `x` to `x + t - 1`.
- The median and the 10th and 90th percentiles of remaining time are the first whole `t` where `S` falls to 0.5, 0.9, and 0.1.
- Open class: from its start age the table has one death rate `M`, and `q_a = 1 - exp(-M)` at each later age. Survival after `k` more years with a constant multiplier `m` is `S_start × exp(-k × M × m)`, so the first whole year that reaches a threshold `p` is `ceil(ln(S_start / p) / (M × m))`.
- Life-time share of a cost: `work hours / (remaining years × 8,766)`. The lower bound uses the 90th percentile years and the upper bound uses the 10th percentile years. When the upper bound is below 0.01%, show the work time and no percent.
- Day count: `round(median years × 365.25)` with halves up, minus the elapsed calendar days since the saved calculation date in the saved time zone, with zero as the lower bound. The birthday is 1 July of the birth year. The count restarts only when an estimate input or the data version changes.

Synthetic example: an open class from age 100 with `M = 0.30` gives `q = 1 - exp(-0.30) = 0.2592` at each age from 100. A group that starts at age 109 with `m = 1` has survival `exp(-0.30 × k)`: the 10th percentile is `ceil(ln(1 / 0.9) / 0.30) = 1` year, the median is `ceil(ln 2 / 0.30) = 3` years, and the 90th percentile is `ceil(ln 10 / 0.30) = 8` years. A baseline probability of 0.010 with `m = 2` gives `1 - 0.99^2 = 0.0199`.

Synthetic example: survival of 0.9 after 30 years, 0.5 after 40 years, and 0.1 after 50 years gives a median of 40 years and a range of 30 to 50 years. A cost of 87,660 at 20 per eligible hour is 4,383 work hours. Its share is `4,383 / (50 × 8,766) = 1.0%` to `4,383 / (30 × 8,766) = 1.7%`. A cost of 120 is 6 hours; its upper bound is `6 / (30 × 8,766) = 0.002%`, so the result is 6 hours with no percent. The day count starts at `40 × 365.25 = 14,610` days and is 14,609 on the next calendar day; a median of 20 years starts at 7,305 days.

A published hazard ratio against a reference group does not scale a whole-population table. A model is enabled only with a primary citation, a study population, a reference group, the matching table version, and evidence that its limited multipliers reproduce the observed absolute risk of the target groups. The bundled tables are period tables from the United Nations World Population Prospects 2024 (estimate year 2023, CC BY 3.0 IGO); a period table does not include future mortality improvement.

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
