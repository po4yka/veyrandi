# Analytics and evidence formulas

These pure Core kernels retain the common store and access read, cutoff, reporting
currency, formula revision and typed inputs. They do not create ledger movements.
Prepared distribution lookup is a numeric helper; application calculation entry
points return `FinancialCalculationResult` and reject stale reads.

## Portfolio returns

A TWR period has an opening valuation, a closing valuation before the external
flow, and the external flow after the period. Consecutive periods must meet at
one financial date and `next opening = previous closing + external flow` in the
native currency. Valuations must be positive at opening and nonnegative at close.

`factor_i = reporting closing_i / reporting opening_i`

`TWR = product(factor_i) - 1`

Dated explicit direct or inverse observations convert foreign valuations and
investor flows on their own dates. A future foreign valuation without a retained
rate basis is unavailable. A missing valuation or exchange basis is not zero.
There is a 4096-period ceiling. The result retains all periods and exact factors.

MWR uses investor signs: contributions are negative; withdrawals and the terminal
liquidation valuation are positive. Aggregate flows on each financial date before
checking signs. With `t_i = financial days from the first date / 365`:

`NPV(r) = sum(c_i / (1+r)^t_i)`, with `r > -1`.

Amounts and aggregation remain exact. Normalize by the largest absolute daily
flow before the analytic boundary. Coefficients use explicit half-even scale 15
quantization and finite binary conversion only for analytic evaluation. No result
has an implicit conversion to accepted money.

The caller supplies a positive absolute normalized evaluation error. The caller
asserts that this bound covers coefficient quantization, binary conversion, libm
power evaluation, and accumulation. The bound is not a confidence interval and
Core does not certify libm accuracy. Bisection retains the supplied bracket,
tolerance, iteration count, residual, method and failure evidence.

An initial flow followed only by flows of the opposite sign has a conditionally
unique monotone root on `r > -1`. Other sign patterns report ambiguity. No opposite
signs, no verified bracket, uncertain evaluation and nonconvergence are explicit
outcomes. At an uncertain interior residual, an optional caller-asserted positive
lower bound on the absolute derivative over the bracket permits:

`location radius <= (abs(estimated NPV) + evaluation error) / derivative lower bound`.

Accept this interval only when it fits the location tolerance. The interval is
clipped to the verified bracket and rounded outward. The residual stays tied to
the evaluated point. The original policy, including the derivative assertion,
remains in the result. Requests and iterations have a 4096 ceiling.

## Capital growth scenarios

Each explicit dated period has beginning and ending signed flows, a return rate,
an inflation rate, fixed fee, fee fraction and user tax fraction. Dates increase.
Rates are periodic assumptions; Core does not infer annualization or jurisdiction.

`opening = prior capital + beginning flow`

`gross = opening * (1 + return rate)`

`fee = fixed fee + gross * fee fraction`

`tax = max(0, gross - opening - fee) * user tax fraction`

`nominal closing = gross - fee - tax + ending flow`

`inflation factor = product(1 + inflation rate)`

`real closing = nominal closing / inflation factor`

The selected fee base is gross capital after return. Tax uses positive net gain
only. Contributions are not taxable gains in this scenario. Negative unfinanced
capital, costs above resources, unordered dates, negative fees, invalid fractions,
and nonpositive inflation factors fail. A -100% return is allowed. At most 4096
periods can be evaluated. Comparison requires the same read, starting date,
currency and complete dated path. Results retain both original scenarios.

## Work and saving equivalents

Earnings entries must cover the same explicit period. Combine jobs by total net
income and total matched positive hours, rather than averaging hourly rates.
Use native currency when all amounts share it. Otherwise use the common explicit
exchange read. Missing hours keep a known income equivalent and a work-time gap.

`income periods = selected cost / total selected income`

`work hours = selected cost * total matched hours / total selected income`

`saving periods = remaining need / positive selected saving pace`

Saving pace retains its observed financial period. A ratio is not a completion
date. Nonpositive income or saving pace is unavailable. A refund surplus is a
credit and does not create negative work time. Inputs and original currencies
remain available. Earnings have a 4096-entry ceiling.

## CPI and PPP

CPI requires the same series, base definition, geography and population, with
positive indexes and explicit periods:

`target amount = base amount * target index / base index`.

This is basket context, not a measured price change of an individual item. PPP
retains currency, geography, benchmark year and declared purpose:

`international amount = local amount / local-per-international factor`.

The factor must be positive and its purpose must match the request. The typed
international unit retains purpose and benchmark. Market FX cannot replace PPP.

## Statistical comparison

`StatisticalMetricContract` is required. It retains metric, geography, population,
year, currency, financial period, vintage, gross/net basis, cohort, covered
components, price basis, normalization and typed unit. Monetary metrics require
money units; work and saving metrics require duration units. Exact contract
inequality produces an unavailable comparison unless an explicit approved
source-to-target positive scalar transformation is supplied and retained.

For nonnegative weights with positive total:

`below(x) = sum(weights where value < x) / total`

`equal(x) = sum(weights where value == x) / total`

`above(x) = sum(weights where value > x) / total`.

Preparation sorts exact values and creates prefix weights. Two binary searches
separate strict and inclusive boundaries. Preparation is O(n log n); each query
is O(log n). Zero weights are allowed. Negative values, including wealth, work
without a positive-only assumption. Each distribution has a 100000-row ceiling.

Threshold inputs contain source-approved bounds for strictly below. They are not
an inclusive CDF and cannot be created from a mean or median. At repeated values,
keep the first lower bound through the last upper bound. Between thresholds,
retain the adjacent source-supported band. Do not interpolate. Outside covered
tails, return unavailable unless the source explicitly permits one-sided bounds.

A population reference must match the complete statistical contract:

`count bounds = [population lower * rank lower, population upper * rank upper]`.

Round the lower display count down and upper count up to the stated positive
source resolution quantum. Preserve exact endpoints. These are resolution bounds,
not statistical confidence intervals. Typed `FormulaValue.exact` and `.interval`
preserve saved outputs. A band requires an interval. Asset-valued saved inputs
and facts validate their embedded space reference. Unknown publication instants
remain optional; supplied publication and observation dates remain finite and
ordered.

## Local evidence candidates

Stable identity groups use source, source account and external ID. External
revision does not split the observation history. Different amounts within one
identity require review. Fingerprints use exact original amount, selected
financial date and an optional whitespace-normalized lower-case merchant label.
They suggest review only. Pending observations cannot become an actual.

Explicit match and separate decisions, plus correction links, suppress new
suggestions involving their evidence. Trash does not contribute candidates;
retained inputs and decisions remain in the result. Scope, duplicate references,
merchant references and finite observation/review instants are validated. At most
4096 observations and 100000 requested candidates are allowed. The default
candidate ceiling is 10000. Exceeding it fails instead of truncating.

## Cash retention

Replay effective events by financial date, recorded instant and stable event ID.
Use one FIFO queue per account-currency unit. Replay receipts before the selected
report window so they can fund spending within it. A unit's opening is an anchor;
ignore earlier movements already included in that opening. Positive opening
origins are unknown. Missing openings and negative opening deficits remain gaps.

Known receipt purposes default to income, refund and interest. Eligible spending
purposes default to expense, fee, outgoing interest and retained deposit. The
request retains explicit purpose sets and the financial window. Other inflows
have unknown origin. Other outflows reduce queues without entering this measure.
A later refund is a new receipt; it does not restore an earlier receipt clock.

Within a native currency:

`weighted age = sum(consumed fragment amount * financial elapsed days) / known consumed amount`.

Unknown consumed amount is separate. No known consumption produces no age.
Per-unit queues cannot use a receipt from another account without a transfer.
A receipt first clears an existing unit deficit. Unmatched spending retains an
unknown fragment and a deficit; negative balances do not create known receipts.

Local transfer debits take source fragments and credit destination queues with
the same origins. A one-source-currency and one-destination-currency transfer
scales fragments by the exact accepted incoming/outgoing amount ratio. Balanced
same-currency groups preserve their own origins. Mixed exchange allocation that
is not determined by accepted amounts is unavailable. An optional complete set
of reviewed positive movement weights can state this allocation; outgoing and
incoming total weights must match. Partial, unknown or unbalanced weights fail.
Bilateral transfer origin is unknown. Transfers do not become eligible spending.

Receipt age is preserved through a transfer; arrival in the destination enters
its local FIFO queue. Summaries use native currency and retain exact fractions.
This descriptive history is separate from future funding. A 100000-event and
100000-movement ceiling prevents silent truncation. Queue cursors avoid removing
the first array element for each fragment. Results retain the ledger read, policy,
remaining lots, consumption fragments, deficits and explicit coverage gaps.
