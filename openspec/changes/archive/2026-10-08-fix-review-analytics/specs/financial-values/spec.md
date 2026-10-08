## ADDED Requirements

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
