---
paths:
  - Sources/VeyrandiCore/Domain/Primitives
  - Sources/VeyrandiCore/Domain/Numerics
  - Sources/VeyrandiCore/Domain/Analytics
  - Sources/VeyrandiCore/Domain/Calculation/ExchangeSelection.swift
  - Sources/VeyrandiCore/Domain/Calculation/PriceBasis.swift
---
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

### Requirement: Bounded exact decimal arithmetic
The domain SHALL accept a decimal only when it has at most 38 significant digits and its power-of-ten exponent is from -128 through 127. Addition, subtraction and multiplication SHALL return the exact result or fail explicitly. They MUST NOT round, wrap an exponent or drop a digit. Division by zero SHALL fail as an invalid value named "division by zero". Equal decimals SHALL have equal hash values, and the hash SHALL use the full value, not an approximation.

#### Scenario: Subtraction that needs more than 38 digits
- **WHEN** a caller subtracts 0.001 from 1000000000000000000000000000000000000000
- **THEN** the operation fails with a precision loss
- **AND** adding 0.001 to the same value fails the same way

#### Scenario: Multiplication that needs more than 38 digits
- **WHEN** a caller multiplies 12345678901234567890123 by 1234567890123456789
- **THEN** the operation fails with a precision loss and returns no rounded value

#### Scenario: Exponent below the supported range
- **WHEN** a caller multiplies 1e-65 (written with 65 fractional digits) by itself
- **THEN** the operation fails with a range error and returns no value
- **AND** multiplying that value by 1e65 returns exactly 1

#### Scenario: Input above the significant digit limit
- **WHEN** a caller parses 340282366920938463463374607431768211455
- **THEN** parsing fails with a precision loss
- **AND** the 38-digit value 99999999999999999999999999999999999999 parses and equals itself after a round trip

#### Scenario: Division by zero
- **WHEN** a caller divides 1 by 0
- **THEN** the operation fails as an invalid value named "division by zero"

#### Scenario: Hash uses the full value
- **WHEN** two 38-digit values differ only in the last digit
- **THEN** they are not equal and their hash values differ
- **AND** 1.50 and 1.5 are equal and have equal hash values

### Requirement: Pinned fiat currency catalog
The domain SHALL accept a currency only from a fiat code catalog pinned in the product, and SHALL derive its minor-unit precision from that catalog. The catalog SHALL contain circulating fiat codes with their ISO 4217 minor-unit exponent and withdrawn fiat codes that dated records can use. Metal, fund, test, composite and unit-of-account codes MUST be rejected, including XFO, XFU, XRE and XEU. A currency created from a code alone SHALL carry the catalog precision. A currency created from a code and a precision that differs from the catalog MUST fail. Acceptance MUST NOT depend on the operating system release.

#### Scenario: Catalog precision
- **WHEN** a caller creates currencies from the codes EUR, JPY, KWD and BHD
- **THEN** their minor units are 2, 0, 3 and 3

#### Scenario: Precision that differs from the catalog
- **WHEN** a caller creates EUR with 3 minor units or JPY with 2 minor units
- **THEN** creation fails as an invalid value named "currency precision"

#### Scenario: Excluded and historical codes
- **WHEN** a caller creates XAU, XDR, XXX, XFO, XFU, XRE, XEU, CLF or BTC
- **THEN** creation fails
- **AND** creating the withdrawn code DEM succeeds with 2 minor units

### Requirement: Exact proportional allocation
The domain SHALL allocate a money amount by weights with exact integer arithmetic, whole minor units and largest-remainder reconciliation. Ties between equal remainders SHALL resolve by ascending recipient ID byte order. A negative amount SHALL use the absolute allocation and then restore the sign. The parts SHALL sum to the whole. Allocation MUST NOT fail because the weight total or the product of units and weight has more than 38 digits, and SHALL fail only when a share cannot be represented.

#### Scenario: Extreme weights
- **WHEN** EUR 10 is allocated to three recipients with weights 1, 0.000000000000000000001 and 1000000000000000000
- **THEN** the parts are EUR 0, EUR 0 and EUR 10 for those recipients, in that order
- **AND** the parts sum to EUR 10

#### Scenario: Negative amount and zero-precision currency
- **WHEN** EUR -10 is split equally three ways, and JPY 100 is split equally three ways
- **THEN** the EUR parts are -3.34, -3.33 and -3.33 and the JPY parts are 34, 33 and 33, ordered by recipient ID
- **AND** each set of parts sums to its whole

#### Scenario: Three-digit currency and weighted tie
- **WHEN** KWD 1 is split equally three ways, and EUR 0.05 is split with weights 1 and 2
- **THEN** the KWD parts are 0.334, 0.333 and 0.333 and the EUR parts are 0.02 and 0.03

### Requirement: Consistent captured local events
The domain SHALL reject a captured local event when its instant disagrees with its stated local date in its time zone. When a local time is also present, the hour, minute and second of the instant in that zone MUST equal the local time. A captured event without an instant SHALL keep the local date and time as entered.

#### Scenario: Instant matches the local time
- **WHEN** a capture states 2026-10-03, 23:30:00, zone Asia/Tokyo and the instant 2026-10-03T14:30:00Z
- **THEN** the capture is accepted

#### Scenario: Instant crosses the local day
- **WHEN** the same capture states the instant 2026-10-03T15:30:00Z
- **THEN** the capture fails as an invalid value named "captured event time"

#### Scenario: Instant without local time
- **WHEN** a capture states 2026-10-03, zone Asia/Tokyo and the instant 2026-10-03T14:30:00Z, with no local time
- **THEN** the capture is accepted
- **AND** the same date with an instant that falls on 2026-10-04 in that zone fails

### Requirement: Bounded visible labels
The domain SHALL store a Space name and a count-unit identifier trimmed of surrounding whitespace and newlines. It MUST reject an empty result, any control or format character such as U+200B, a Space name longer than 100 characters and a count-unit identifier longer than 256 characters. Two identifiers that differ only by surrounding whitespace SHALL be the same unit.

#### Scenario: Space name
- **WHEN** a caller creates a Space named "  Home  "
- **THEN** its name is "Home"
- **AND** names made only of U+200B, only of whitespace, or longer than 100 characters fail as an invalid value named "space name"

#### Scenario: Count unit
- **WHEN** a caller creates count units "item " and "item", and a unit from U+200B only
- **THEN** the first two are equal and the third fails as an invalid value named "count unit"

### Requirement: One trash recovery window
The domain SHALL define the trash recovery window once, as 30 days. Every purge deadline SHALL derive from that value.

#### Scenario: Purge deadline
- **WHEN** a trash group records a removal instant
- **THEN** its purge deadline is that instant plus 30 days
- **AND** the lifecycle model exposes the same 30-day window

### Requirement: Fixed fiat conversion rounding
The domain SHALL round a calculated fiat conversion with half-even at the minor units of the destination currency, and SHALL retain the accepted exchange rate. A caller that needs another rounding boundary MUST quantize the exact conversion explicitly, and that result SHALL carry the explicit policy as evidence.

#### Scenario: Default conversion
- **WHEN** EUR 2 converts to USD with the accepted rate 1.005
- **THEN** the result is USD 2.01 under half-even at scale 2 and retains the rate

#### Scenario: Explicit boundary
- **WHEN** a caller converts EUR 2 at 1.005 exactly and quantizes the result toward zero at scale 0
- **THEN** the result is USD 2 and its evidence names the toward-zero scale-0 policy

### Requirement: Quantization resource bound
Quantization SHALL succeed whenever the numerator and the denominator each fit the 4,096-digit magnitude limit and the rounded decimal fits the decimal limits. The digit count of the numerator alone, scaled by the requested decimal places, MUST NOT cause failure.

#### Scenario: Large numerator with a representable result
- **WHEN** a caller quantizes (10^4064 + 1) / 10^4064 at scale 127 with half-even
- **THEN** the result is 1 and reports that a nonzero remainder was discarded

#### Scenario: Limit still explicit
- **WHEN** an operation needs a magnitude above 4,096 digits
- **THEN** it fails with a range error named "rational representation" and leaves its inputs unchanged

### Requirement: Money interval scale
An outward interval on a money quantity SHALL accept a scale from 0 through the minor units of its currency. A scale above the minor units MUST fail as a range error. Intervals on other units SHALL keep the scale range 0 through 127.

#### Scenario: Money interval scale
- **WHEN** a EUR interval is quantized outward at scale 2 and at scale 3, and a JPY interval at scale 0 and at scale 2
- **THEN** scale 2 for EUR and scale 0 for JPY succeed
- **AND** scale 3 for EUR and scale 2 for JPY fail as a range error named "interval scale"

### Requirement: Canonical rational results
Every rational result SHALL have a positive denominator, a numerator and denominator with no common factor, and zero as 0/1. Rationals with equal values SHALL be equal and have equal hash values.

#### Scenario: Canonical form after arithmetic
- **WHEN** 6/8 is built, then 1/4 is added to it, then the sum is multiplied by -2/3
- **THEN** the numerator is -2 and the denominator is 3
- **AND** the same value built another way is equal and has an equal hash value

### Requirement: Large-operand rational arithmetic
Exact rational addition, multiplication, division, greatest common divisor and comparison SHALL return the exact result for operands of up to 2,000 digits without cubic cost growth in the operand length.

#### Scenario: Fibonacci greatest common divisor
- **WHEN** the greatest common divisor of the Fibonacci numbers F(9000) and F(6000) is computed
- **THEN** it equals F(3000)
- **AND** the computation finishes within the test time limit

### Requirement: Operand checks independent of data completeness
The calculation executor SHALL check the kind and the declared unit of every present operand of an operation before it returns a missing result for another operand. A program that is invalid for its present operands MUST fail in the same way whether or not other data is missing. A conversion whose amount is not money or whose rate operand is not a rate SHALL fail as an invalid value. It SHALL fail as a currency mismatch only when the amount currency differs from the rate source currency.

#### Scenario: Invalid operand beside a missing input
- **WHEN** a program adds a label literal to an input field that is missing
- **THEN** execution fails with an invalid value for the quantity operand
- **AND** the same program fails the same way when the input field is present

#### Scenario: Declared sum unit with a missing sibling
- **WHEN** a strict sum declares unit USD, one operand is EUR 5 and another operand is missing
- **THEN** execution fails with a currency mismatch and returns no unavailable result

#### Scenario: Conversion operand of the wrong kind
- **WHEN** a conversion receives a scalar amount, or a label as the rate
- **THEN** execution fails as an invalid value, not as a currency mismatch
- **AND** EUR 10 with a USD to GBP rate still fails as a currency mismatch

#### Scenario: Valid program with a missing operand
- **WHEN** a valid addition has one known EUR operand and one missing operand
- **THEN** the result is unavailable and names the missing gap

### Requirement: Missing data never becomes known data
A missing input field SHALL resolve to a missing result. Core MUST NOT expose a missing input field as a known label or any other known value. A `.missing` literal in a program SHALL be accepted only when every gap it names is a gap recorded in the calculation basis. A literal gap outside the basis MUST fail as an invalid value after the space scope check.

#### Scenario: Declared missing field
- **WHEN** a program reads a field that the input declares as missing with a reason
- **THEN** the result is unavailable with that field gap
- **AND** no step receives a label that contains the reason text

#### Scenario: Literal gap that the basis does not record
- **WHEN** a program outputs a missing literal whose gap is not in the basis
- **THEN** execution fails as an invalid value
- **AND** a literal gap that the basis records still gives an unavailable result

#### Scenario: Literal gap from another space
- **WHEN** a missing literal names a record of another space
- **THEN** execution fails with a scope mismatch

### Requirement: Stable program error precedence
Program graph validation SHALL report a reference to an unknown step as a missing reference before it checks that every instruction is reachable from the output. The reported error MUST NOT depend on how many instructions are unreachable.

#### Scenario: Unknown step with an unreachable instruction
- **WHEN** instructions a and b exist, the output is step a, and a reads an unknown step z
- **THEN** validation fails with a missing reference for z
- **AND** adding a third unreachable instruction gives the same missing reference

#### Scenario: Unreachable instruction without a dangling reference
- **WHEN** instruction b is not used by the output and no step reference is unknown
- **THEN** validation fails with an invalid value for an unreachable step

### Requirement: Bounded calculation failure text
The unavailable reason and the partial coverage list of a calculation result SHALL show at most ten gap descriptions in stable sorted order, followed by one entry that gives the number of further gaps. The complete gap set MUST stay in the calculation basis and in the trace of each step.

#### Scenario: Many gaps
- **WHEN** a strict sum has 25 missing inputs
- **THEN** the unavailable reason lists ten sorted descriptions and states that 15 more gaps exist
- **AND** the basis still holds all 25 gaps

#### Scenario: Few gaps
- **WHEN** a partial sum omits three inputs
- **THEN** the coverage lists all three descriptions in sorted order and no count entry

### Requirement: Direct exchange quote precedence
When observations remain after the freshness, source and manual rules, selection SHALL prefer the latest date, then a direct quote over an inverted quote of the same date and manual status, then the lowest observation ID. Observations of the same date, manual status and orientation whose multipliers differ MUST still fail as a conflict. An inverted observation MUST NOT conflict with the selected direct observation of the same date.

#### Scenario: Rounded reciprocal quote on the same date
- **WHEN** USD to EUR is 0.92 and EUR to USD is 1.087, both dated on the cutoff, and USD is converted to EUR
- **THEN** the direct 0.92 observation is selected and its multiplier is exactly 0.92
- **AND** no conflict is reported

#### Scenario: Newer inverted quote
- **WHEN** a direct quote is dated one day before an inverted quote
- **THEN** the newer inverted quote is selected

#### Scenario: Disagreeing quotes of one orientation
- **WHEN** two direct quotes on the same date have the rates 0.8 and 0.9
- **THEN** selection fails as a conflict
- **AND** two equal quotes select the one with the lower observation ID

### Requirement: Exchange selection policy boundaries
The exchange policy SHALL accept an observation that is exactly the maximum age old and SHALL reject an older one, a future-dated one, and one whose source differs from the allowed source. The allowed source is a hard filter: it applies to manual overrides in the same way as to automatic quotes. With manual preference on, a manual override SHALL win over a newer automatic quote that the policy accepts. Currencies with the same code SHALL be the same currency for selection.

#### Scenario: Age at the limit
- **WHEN** the maximum age is 3 days and observations are 3 and 4 days old
- **THEN** the 3-day observation is eligible and the 4-day observation is not

#### Scenario: Future observation
- **WHEN** the only observation is dated after the cutoff
- **THEN** selection returns no rate and conversion is unavailable

#### Scenario: Allowed source excludes a manual override
- **WHEN** the allowed source is "ECB" and the only observation is a manual override with source "Manual"
- **THEN** selection returns no rate
- **AND** a manual override whose source is "ECB" is eligible

#### Scenario: Manual precedence
- **WHEN** a manual override is older than an automatic quote and manual preference is on
- **THEN** the manual override is selected
- **AND** with manual preference off the newer automatic quote is selected

#### Scenario: Same currency code
- **WHEN** a rate pair is built with the USD currency from its code and the money uses the USD constant
- **THEN** the rate matches and EUR 10 converts to the exact destination amount

### Requirement: Order-independent calculation context
A financial calculation context SHALL hold rates sorted by observation ID and each captured input with its fields sorted by field name. Two contexts built from the same facts in any order SHALL be equal and have equal hash values. Capturing the same record twice SHALL give the same context as capturing it once.

#### Scenario: Rates in a different order
- **WHEN** two contexts receive the same two rates in opposite order
- **THEN** the contexts are equal
- **AND** merging engine captures of the two contexts does not fail

#### Scenario: Unsorted fields
- **WHEN** a record with fields b and a is captured once and then again
- **THEN** both contexts are equal and hold the fields in the order a, b

### Requirement: Checked input capture and result projection
Input capture SHALL fail with a scope mismatch when the record metadata space differs from the reference space. Projecting an exact kernel result into an input field SHALL require the current read basis and SHALL fail with a conflict when the result was computed on another read.

#### Scenario: Metadata of another space
- **WHEN** a capture pairs a reference of space A with metadata of space B
- **THEN** capture fails with a scope mismatch

#### Scenario: Stale kernel result
- **WHEN** a result from store generation 5 is projected with a current basis of generation 7
- **THEN** projection fails with a conflict and creates no input field
- **AND** a result from the current basis projects as before

### Requirement: Ledger authority in engine reads
A funding or forecast read built from a ledger SHALL take accounts, units, events and balances from the ledger. A caller-supplied value for those collections is replaced. The read MUST keep every other caller-supplied record. A forecast read MUST hold the account of every unit it holds, so that the forecast run knows each account type. A forecast read MUST reject a repeated account identity and a component identity that is in more than one event.

#### Scenario: Caller balance and events
- **WHEN** a caller supplies a balance of 999 and an unrelated event for a ledger whose balance is 100
- **THEN** the funding read holds the ledger balance of 100 and the ledger events
- **AND** a forecast read replaces supplied accounts, units, events and starting balances in the same way and keeps supplied obligations and assumptions

#### Scenario: Forecast unit without its account
- **WHEN** a caller builds a forecast read directly with a unit whose account is not in the read
- **THEN** the read fails with a missing reference for the forecast unit account
- **AND** a repeated account or a component in two events fails with a duplicate identity

### Requirement: Scalable calculation resolution
Input and gap lookup during execution, rate selection for one conversion, and planning validation SHALL do work that grows at most near-linearly with the number of records, and not with the product of operands and records. Results MUST equal those of a small input set under the same rules.

#### Scenario: Large input set
- **WHEN** a sum has 2,000 operands over 2,000 captured inputs and 500 gaps
- **THEN** execution returns the same total and gap set as a direct count of the inputs
- **AND** it completes within the suite time limit

#### Scenario: Many rates
- **WHEN** a context holds 5,000 rates for 50 pairs and converts 5,000 amounts
- **THEN** each conversion uses the latest accepted rate of its pair
- **AND** the run completes within the suite time limit

#### Scenario: Many obligations and components
- **WHEN** planning validation receives 300 obligations, 2,000 components and 1,000 active coverage links
- **THEN** it returns one calendar item per obligation with the same values as a per-obligation check
- **AND** it completes within the suite time limit

### Requirement: Single-direction coverage components
An active paid coverage link SHALL reference an actual component whose movements all have the sign that matches the obligation direction: outflow for a payable obligation and inflow for a receivable obligation. A balanced `debtPrincipal` or `transferPrincipal` component, whose movements net to zero in every currency, SHALL be judged on its movements outside credit accounts. The movements on credit accounts are the counter side of such a component and MUST NOT count for the direction. After this exclusion at least one movement MUST remain, and all remaining movements MUST have the sign of the obligation direction. Any other component with movements of both signs, such as an own-account transfer without a credit account or an unbalanced mixed component, MUST be rejected as an invalid coverage direction. Planning validation and the forecast run SHALL apply this same rule, so one coverage link has the same direction verdict in both.

#### Scenario: Balanced debt principal component
- **WHEN** an active coverage link references a `debtPrincipal` component with cash -40 and credit card +40 for a payable obligation
- **THEN** planning validation accepts it

#### Scenario: Card repayment does not cover a receivable
- **WHEN** the same component backs a receivable obligation
- **THEN** planning validation fails with an invalid value for the coverage actual direction

#### Scenario: Balanced receipt covers a receivable
- **WHEN** a `debtPrincipal` component has cash +40 and a credit account -40 and backs a receivable obligation
- **THEN** planning validation accepts it, and it fails for a payable obligation

#### Scenario: Own-account transfer
- **WHEN** a `transferPrincipal` component moves 40 between two cash accounts and backs a payable obligation
- **THEN** planning validation fails with an invalid value for the coverage actual direction

#### Scenario: Matching direction
- **WHEN** an active coverage link references an outflow component for a payable obligation
- **THEN** planning validation accepts it

#### Scenario: Forecast run uses the planning rule
- **WHEN** a forecast read built from a ledger holds a `debtPrincipal` or `transferPrincipal` card repayment (cash -40, credit card +40) that backs a payable obligation
- **THEN** the forecast run accepts the coverage, and it fails with an invalid value for the coverage actual direction when the component backs a receivable obligation
- **AND** a balanced receipt (cash +40, credit account -40) is accepted for a receivable and rejected for a payable
- **AND** an own-account transfer between two cash accounts, an unbalanced mixed principal (cash -50, credit card +40) and a retained deposit with a zero movement are rejected for both directions
- **AND** for each of these shapes and directions the forecast run accepts the link exactly when planning validation accepts it

### Requirement: Bounded chained growth
Capital growth and time-weighted return SHALL reach their documented limit of 4096 periods for ordinary decimal inputs. Each chained value, the capital and the inflation factor of a growth path and the cumulative growth product of a time-weighted return, SHALL be quantized half-even to 20 decimal places after every period. The result MUST retain this policy and MUST say for each period whether a nonzero remainder was discarded. Per-period growth factors of a time-weighted return, fees and tax of one period SHALL stay exact. A value that does not fit the decimal limits after quantization MUST fail explicitly.

#### Scenario: Long growth horizon
- **WHEN** capital 10000 grows for 480 monthly periods with return 0.00417, fee rate 0.001, tax rate 0.15 and a beginning contribution of 100
- **THEN** the simulation returns 480 path points and does not fail
- **AND** the result retains the 20-decimal half-even policy and marks the periods that discarded a remainder

#### Scenario: Maximum horizon
- **WHEN** a growth scenario has 4096 periods with return 0.00417
- **THEN** the simulation returns 4096 path points

#### Scenario: Long time-weighted return
- **WHEN** a time-weighted return has 1500 periods, each with an external flow and 2-decimal valuations
- **THEN** the return is calculated and does not fail
- **AND** the result retains the policy and its per-period growth factors stay exact

#### Scenario: Terminating products stay exact
- **WHEN** subperiod growth factors are 1.10 and 1.20 separated by a contribution
- **THEN** the return is 0.32 and no period reports a discarded remainder

### Requirement: Capital depletion outcome
A growth scenario SHALL treat a period whose opening or closing capital would be negative as a result, not as a failure. The simulation MUST stop at that period, return the path of the earlier periods, retain a typed depletion with the period number and its cause, and add a gap that names the period. The cause SHALL be a withdrawal when the opening capital after the beginning flow is negative, and costs when the closing capital after fees, tax and the ending flow is negative. A negative initial amount, a currency mismatch and a non-increasing date MUST still fail as invalid input. A comparison of a depleted scenario with another scenario MUST return no value and the gap "depleted scenario", even when the dates of the partial path match the other scenario.

#### Scenario: Withdrawal exceeds capital
- **WHEN** capital 100 has a first-period beginning flow of -150
- **THEN** the result has an empty path, a depletion at period 1 with cause withdrawal, and the gap "withdrawal exceeds capital: period 1"

#### Scenario: Costs exceed capital after earlier periods
- **WHEN** capital 100 earns 0 and pays a fixed fee of 30 in each period
- **THEN** the path contains periods 1 to 3 with capital 70, 40 and 10
- **AND** period 4 is a depletion with cause costs and the gap "costs exceed capital: period 4"

#### Scenario: Invalid date order
- **WHEN** two periods have the same date
- **THEN** the simulation fails as an invalid value named "growth date order"

### Requirement: Analytics as-of cutoff
Every dated input of a portfolio return, CPI alignment and PPP alignment SHALL be on or before the calculation cutoff, in the reporting currency and in a foreign currency. A time-weighted return period whose range ends after the cutoff, a money-weighted flow dated after the cutoff, a CPI observation whose period ends after the cutoff and a PPP benchmark year after the cutoff year MUST make the result unavailable with a gap that names the cutoff, not an exchange gap. An unavailable result MUST NOT carry a partial value.

#### Scenario: Future same-currency flow
- **WHEN** a money-weighted return has USD flows -100 on the cutoff and +110 one year later, and the reporting currency is USD
- **THEN** the value is nil and the gap is "cash flow after cutoff"

#### Scenario: Future valuation
- **WHEN** a time-weighted return period ends one day after the cutoff and its valuations are in the reporting currency
- **THEN** the value is nil and the gap is "valuation after cutoff"

#### Scenario: Future CPI and PPP
- **WHEN** the target CPI period ends after the cutoff, or the PPP benchmark year is after the cutoff year
- **THEN** the value is nil and the gaps are "CPI after cutoff" and "PPP after cutoff"

#### Scenario: Data on the cutoff
- **WHEN** every dated input is on or before the cutoff
- **THEN** the result is available as before

### Requirement: Single sign change money-weighted return
Money-weighted return SHALL aggregate exact flows by date, order them by date and count sign changes between successive nonzero aggregates. Exactly one sign change SHALL be the conditionally unique pattern for `r > -1`, because the first and the last flow then have opposite signs and the generalized rule of signs allows at most one positive discount root. More than one sign change MUST return an ambiguous sign pattern. A pattern without both signs MUST return no opposite cash flows. A found root keeps the conditional uniqueness statement and never asserts a root outside the verified bracket.

#### Scenario: Contributions then withdrawal
- **WHEN** flows are -100 on day 0, -50 on day 180 and +160 on day 365
- **THEN** the outcome is conditionally unique and carries a root estimate

#### Scenario: Withdrawal first
- **WHEN** flows are +100 on day 0, -50 on day 180 and -60 on day 365
- **THEN** the outcome is conditionally unique

#### Scenario: Two sign changes
- **WHEN** flows are -100, +230 and -132 on three dates one year apart
- **THEN** the outcome is an ambiguous sign pattern and carries no rate

### Requirement: Money-weighted policy validation
A money-weighted policy SHALL name each violated precondition with its own error. A bracket lower bound at or below -1 MUST fail as an invalid interval, an iteration count outside 1 through 4096 as an invalid iteration limit, a normalized evaluation error that is not finite and positive as an invalid error bound, and a derivative magnitude bound that is not positive as an invalid derivative bound. The tolerance MUST have a positive absolute budget, because a relative-only tolerance cannot converge on a root at zero. The derivative bound SHALL be a lower bound on the absolute value of the derivative of the normalized evaluator over the bracket. If a normalized coefficient quantizes to zero and removes the only flow of one sign, the outcome MUST be a numerical failure named coefficient underflow, not a missing sign bracket. A failure of the derivative-bounded residual estimate MUST become the solver's numerical failure.

#### Scenario: Separate errors
- **WHEN** a policy is built with lower bound -1, with 0 iterations, with evaluation error 0, and with derivative bound 0
- **THEN** the errors are invalid interval, invalid iteration limit, invalid error bound and invalid derivative bound

#### Scenario: Relative-only tolerance
- **WHEN** a policy is built with absolute tolerance 0 and relative tolerance 1e-8
- **THEN** construction fails as an invalid tolerance

#### Scenario: Root at zero
- **WHEN** flows are -100 and +100 one year apart and the absolute tolerance is 1e-8
- **THEN** the outcome is conditionally unique and the root is within 1e-8 of 0

#### Scenario: Flow that quantizes away
- **WHEN** flows are -10000000000000000 and +1 one year apart
- **THEN** the outcome is a numerical failure named coefficient underflow

### Requirement: Root failure cause
When the caller's evaluator fails, the root solver SHALL keep the cause in the failure evidence. A nonfinite result MUST be reported as the cause nonfinite value, a bound that cannot be represented as unrepresentable bounds, an invalid error bound as invalid error bound, and any other error as other. The money-weighted caller SHALL report a power term that underflows or overflows as the cause nonfinite value.

#### Scenario: Nonfinite evaluation
- **WHEN** an evaluator throws a nonfinite value error at the lower bracket endpoint
- **THEN** the solver fails with an evaluation failure whose evidence cause is nonfinite value and whose evaluation count is 1

#### Scenario: Foreign evaluator error
- **WHEN** an evaluator throws an error that is not an analytic error
- **THEN** the evidence cause is other

#### Scenario: Power underflow
- **WHEN** a money-weighted return spans 160 years with bracket lower bound -0.999
- **THEN** the outcome is a numerical failure whose evidence cause is nonfinite value

### Requirement: Equivalent unavailability
Earning and saving equivalents SHALL return an unavailable result with a named gap for every non-programmer input problem, and SHALL throw only for a count limit or a currency mismatch that the caller controls. Earnings entries with different periods MUST give the gap "unmatched earnings periods". A job with zero or negative net income MUST give the gap "nonpositive job earnings", checked before any currency conversion. A negative need in a saving equivalent SHALL be a credit with zero periods, like a negative cost in an earning equivalent, even when the saving pace is not positive. A nonnegative need with a nonpositive saving pace MUST give the gap "positive saving pace".

#### Scenario: Different earnings periods
- **WHEN** two jobs have net income for different periods
- **THEN** the value is nil and the gap is "unmatched earnings periods"

#### Scenario: Loss-making job
- **WHEN** one job has net income 600 for 150 hours and another has net income -600 for 150 hours
- **THEN** the value is nil and the gap is "nonpositive job earnings"

#### Scenario: Negative need
- **WHEN** a saving need is -50 and the pace is 0
- **THEN** the value has zero periods and a credit of 50, and there are no gaps

#### Scenario: Zero pace
- **WHEN** a saving need is 50 and the pace is 0
- **THEN** the value is nil and the gap is "positive saving pace"

### Requirement: CPI observation frequency
A consumer price index observation SHALL declare its frequency as monthly, quarterly or annual. CPI alignment SHALL compare only observations with equal series, base definition, geography, population and frequency. A frequency mismatch MUST give the gap "incompatible CPI". A target observation before the base observation is valid, because it expresses an amount in earlier prices.

#### Scenario: Monthly against annual
- **WHEN** a monthly and an annual observation share series, base, geography and population
- **THEN** the value is nil and the gap is "incompatible CPI"

#### Scenario: Earlier target
- **WHEN** the base index is 110 for a later period, the target index is 100 for an earlier period, and the amount is 88
- **THEN** the aligned amount is 80

### Requirement: Canonical time zone identifiers

Every record that stores a time zone identifier SHALL accept only a canonical identifier from the known identifier list of the platform, or `UTC`. This covers calendar preferences, reminder schedules, schedule clocks and captured local events. A legacy abbreviation such as EST, PST or IST MUST be rejected, because it names a different offset in different places. One shared check SHALL decide this for all records.

#### Scenario: Schedule clock with a legacy abbreviation

- **WHEN** a schedule clock is built with the identifier EST
- **THEN** construction fails with an invalid value error
- **AND** the identifiers America/New_York and UTC are accepted

#### Scenario: Captured event with a legacy abbreviation

- **WHEN** a captured local event is built with the identifier PST
- **THEN** construction fails with an invalid value error
- **AND** the identifier America/Los_Angeles is accepted

### Requirement: Trashed record timestamps
A trashed record SHALL have a finite removal time that is not before its creation time. Its update time SHALL NOT be before its removal time, because removal is an update of the record.

#### Scenario: Update before removal
- **WHEN** record metadata is made with a removal time later than its update time
- **THEN** construction fails with an invalid value error

#### Scenario: Update at removal
- **WHEN** record metadata is made with an update time equal to its removal time
- **THEN** the metadata is accepted

### Requirement: Exact rational calculations
The domain SHALL retain finite decimal operands as exact rational values with a positive denominator, canonical sign and reduced representation. Arithmetic and comparisons MUST preserve exactness or fail explicitly. Zero denominators and division by zero MUST fail. Computational limits MUST NOT silently truncate values or impose a monetary product ceiling.

#### Scenario: Recurring fractions remain exact
- **WHEN** one third is added to one sixth
- **THEN** the reduced result is one half
- **AND** equivalent representations compare equally without decimal approximation

#### Scenario: Arithmetic limits fail explicitly
- **WHEN** a caller divides by zero or exceeds the documented internal representation limit
- **THEN** a typed failure is returned and accepted inputs remain unchanged

### Requirement: Explicit single-boundary quantization
Calculated division SHALL require an explicit scale and rounding policy. Quantization SHALL derive its result from the exact rational basis in one rounding step and retain the policy and whether rounding occurred. Fiat conversion SHALL default to half-even at target currency precision. Directed rounding and outward interval quantization MUST preserve their stated direction.

#### Scenario: Half-even quotient and signed ties
- **WHEN** 10/3, 1/8, 3/8 and -1/8 are quantized to two places using half-even
- **THEN** results are 3.33, 0.12, 0.38 and -0.12 respectively

#### Scenario: Near ties are not rounded twice
- **WHEN** an exact rational lies immediately below or above a half-unit boundary
- **THEN** quantization follows its exact side of that boundary
- **AND** a nonterminating intermediate decimal cannot change the accepted result

### Requirement: Units and exact intervals
The domain SHALL distinguish scalar, currency, duration, count and asset quantities. Addition and interval bounds MUST use compatible units. Ratios SHALL retain numerator and denominator units and may cancel only matching units. Ordered exact intervals SHALL retain their basis and produce outward rounded bounds, not statistical confidence claims.

#### Scenario: Units and interval bounds
- **WHEN** a caller adds EUR to USD or applies an hours-per-EUR ratio to USD
- **THEN** the operation fails with a unit or currency mismatch
- **AND** quantizing an interval from 1/3 to 2/3 outward to two places yields 0.33 to 0.67

### Requirement: Bounded analytic estimates
Analytic values SHALL reject nonfinite input and remain distinct from exact accepted money. Numerical estimates SHALL retain error or uncertainty metadata. A bracketed solver SHALL terminate under explicit iteration and tolerance limits, retain its final bracket, residual and method, and report invalid brackets, uncertain evaluations, stagnation and nonconvergence. It MUST NOT infer global uniqueness from a found root.

#### Scenario: Converged and unavailable roots
- **WHEN** a continuous function x squared minus 2 is solved on 1 to 2 under a valid tolerance
- **THEN** the solver returns a bounded estimate near 1.41421356237 with its numerical basis
- **AND** x squared plus 1 on the same bracket fails without a root result

#### Scenario: Uncertain and incomplete searches
- **WHEN** the evaluation uncertainty prevents selecting a sign, or the iteration limit is exhausted
- **THEN** the solver reports that failure with its final bracket
- **AND** a tangent root without a sign bracket is not claimed absent globally

### Requirement: Review clocks use canonical zones

Reviewed investment, debt repayment and funding commands SHALL accept and check their review time zone with the canonical time zone check. The financial day of an instant SHALL come from one shared conversion that returns no day for a non-canonical zone or a non-finite instant.

#### Scenario: Day of an instant in two zones

- **WHEN** the instant 2026-11-02 22:00 UTC is converted
- **THEN** the day is 2026-11-02 in UTC and 2026-11-03 in Asia/Tbilisi

#### Scenario: Legacy abbreviation in a review clock

- **WHEN** a review clock or day conversion uses EST or IST
- **THEN** no day is returned and the review is rejected

### Requirement: Exact bounded power-of-ten scaling
Core SHALL provide exact scaling of a retained decimal by a power of ten. The requested shift SHALL be between -255 and 255, and the resulting value SHALL still satisfy the existing 38-significant-digit and -128 through 127 exponent bounds. The operation SHALL use exact coefficient and scale arithmetic, without rounding, binary conversion or a decimal-division fallback. Application ownership percent conversion SHALL use this operation for the exact two-place shift in both directions.

#### Scenario: Retain the smallest supported ownership fraction
- **GIVEN** the exact supported ownership fraction 10 raised to -128
- **WHEN** Application projects it into editable percent and accepts that unchanged percent
- **THEN** the percent is exactly 10 raised to -126 and the original fraction is reproduced exactly

#### Scenario: Keep existing exact decimal bounds
- **WHEN** a caller shifts a 38-significant-digit value, a negative value or zero within supported bounds
- **THEN** the result remains exact
- **AND** a nonzero result below exponent -128, above exponent 127 or an unbounded requested shift fails explicitly
