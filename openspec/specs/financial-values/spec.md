# financial-values Specification

## Purpose
Provide exact monetary values, financial days and typed identity for all shared business records.

## Requirements

### Requirement: Checked exact monetary values
The domain SHALL preserve exact decimal values and reject malformed, nonfinite or unrepresentable input and arithmetic. Fiat currency metadata SHALL define entry precision. Currency mismatches MUST fail rather than combine unlike money. Calculated fiat conversion SHALL use half-even rounding and proportional shares SHALL reconcile by largest remainder with stable-ID ties.

#### Scenario: Exact values and finite limits
- **WHEN** a caller parses 0.10 and 0.20 and adds them
- **THEN** the result is exactly 0.30
- **AND** malformed, out-of-range and precision-losing values fail explicitly

#### Scenario: Conversion and allocation
- **WHEN** 1.005 and 1.015 are rounded to two places and EUR 10 is split equally three ways
- **THEN** results are 1.00 and 1.02, and stable recipients receive 3.34, 3.33 and 3.33

### Requirement: Date-only and scoped identity
The domain SHALL use validated Gregorian financial days, independent captured date roles, typed IDs, one-space references and checked revisions. A device-zone change MUST NOT change an existing financial day. Lifecycle metadata SHALL distinguish active, archived and recoverable trash records.

#### Scenario: Invalid day or stale scope
- **WHEN** a caller supplies February 30, a reference from another space, or an overflowing revision
- **THEN** the operation fails without a valid replacement value

### Requirement: Common financial result read
Every new financial calculation SHALL retain common store/access identity, cutoff, currency, formula version and input basis. Stale read equality fails before acceptance. Exact rationals and typed units survive intermediates. Coverage and numerical failures remain explicit; bounded requests fail rather than silently truncate.

#### Scenario: Stale result
- **WHEN** store generation or access revision differs from the captured calculation read
- **THEN** the result fails freshness validation and cannot be accepted as current.

### Requirement: Dated exchange selection
Core SHALL select explicit direct or inverse rate observations on or before the financial cutoff under a stated freshness/manual policy. Inversion remains exact rational. Duplicate/conflicting selected inputs fail or require review. Missing or stale conversion is unavailable rather than parity.

#### Scenario: Inverse rate
- **WHEN** USD/EUR is 0.8 and EUR 10 is converted to USD using that inverse basis
- **THEN** the exact amount is 12.5 USD and the selected source/date remain available.

### Requirement: Portfolio returns
Core SHALL compute time-weighted return from valuations around external flows and money-weighted return from dated investor-signed cash flows. Exact simple ratios remain rational. Numerical solving retains bracket, evaluation error, convergence and assumptions. Missing valuations, ambiguous sign patterns or no verified bracket cannot claim unique return.

#### Scenario: Returns with contributions
- **WHEN** subperiod growth factors are 1.10 and 1.20 separated by a contribution
- **THEN** time-weighted return is 0.32, without counting contribution as gain.

### Requirement: Capital growth scenarios
Core SHALL simulate dated contributions/withdrawals and explicit periodic return, fees, user tax and inflation with retained timing. Nominal and real paths stay separate from actuals. Scenario comparison requires aligned horizons and units. Nonfinite or unrepresentable analytic inputs fail explicitly.

#### Scenario: Nominal and real capital
- **WHEN** 100 grows by 0.10 with inflation 0.10 and no flows or fees
- **THEN** nominal terminal is 110 and real terminal is 100 under the stated period factors.

### Requirement: Financial equivalents and price alignment
Core SHALL compute cost/income, cost times hours/income and cost/positive saving pace exactly. Missing/nonpositive denominators are unavailable. Compatible CPI adjustment uses target/base; PPP uses its stated local-per-international factor and MUST NOT substitute market FX.

#### Scenario: Earning and CPI equivalents
- **WHEN** cost 2400 has net monthly earnings 1200 and matched hours 160, and amount 80 uses CPI 100 to 110
- **THEN** cost equals two income periods and 320 hours; CPI-adjusted amount is 88.

### Requirement: Return exchange policy preservation
Portfolio return calculations SHALL apply the exchange selection policy retained in their common context, including allowed source, maximum age and manual precedence, at each requested conversion date. A disallowed observation SHALL not provide a complete result.

#### Scenario: Stale foreign return observation
- **WHEN** a portfolio return needs a foreign conversion and the only observation exceeds the context maximum age
- **THEN** the result exposes missing conversion coverage instead of using the stale observation.

### Requirement: Aligned allocation provenance
Portfolio allocation SHALL require matching exchange policies in all supplied valuation contexts and retain their merged input basis in the returned result, including unavailable results.

#### Scenario: Different valuation exchange policy
- **WHEN** a valuation's exchange policy differs from the allocation context
- **THEN** allocation fails alignment rather than accepting an incompatible value.

#### Scenario: Valuation inputs retained
- **WHEN** allocation uses valuations with captured position and quote revisions
- **THEN** its returned context retains those revisions.
