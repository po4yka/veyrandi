# Spec Delta

## ADDED Requirements

### Requirement: Debt accrual across rate terms
Debt accrual SHALL split at every effective rate-term boundary and charge interest on principal only. A missing rate interval MUST fail while interest is accruing on positive principal. A debt with zero principal, or no accrual after its last term, SHALL accrue zero without a rate interval. Overlapping effective terms MUST fail.

#### Scenario: Rate changes in the middle of a period
- **WHEN** principal 1000 has annual rate 0.10 for the first 100 days and 0.20 afterwards, and the cutoff is 200 ACT/365 days after opening
- **THEN** interest is the sum of the two segments, each computed from its own rate and day count
- **AND** interest on earlier interest is not added

#### Scenario: Gap in rate terms
- **WHEN** two terms leave days between them and principal is positive on those days
- **THEN** evaluation fails with a missing rate interval
- **AND** overlapping terms fail with an overlap error

#### Scenario: Repaid debt after the last term
- **WHEN** a debt is fully repaid and the cutoff is after its last term ended
- **THEN** the position has principal zero and interest zero
- **AND** evaluating a portfolio containing it does not fail

### Requirement: Dated debt fee charges
Debt records SHALL accept dated fee charges that are nonnegative, in the debt currency, in entry precision and not before the debt opening. A fee charge dated on or before the cutoff SHALL add to fees before settlements on the same financial day. A fee charge MUST NOT start or split an interest segment. A waiver or payment of a fee charged after opening SHALL be valid.

#### Scenario: Waive a post-opening fee
- **WHEN** a fee of 25 is charged on day 10 and a waiver of 25 fees is dated day 20
- **THEN** fees at day 20 are zero and waived is 25

#### Scenario: Pay a post-opening fee on its charge day
- **WHEN** a fee of 25 and a payment of 25 fees share one financial day
- **THEN** the fee is charged first and fees are zero
- **AND** a fee dated before opening fails validation

### Requirement: Overpayment credit for every portion
A settlement payment that exceeds the owed principal, interest or fees SHALL clamp that portion at zero and add the excess to overpayment credit. A debt position MUST NOT expose negative interest or fees. Waiver and write-off caps SHALL compare with the nonnegative owed amount. Debt evaluation and payoff simulation SHALL report the same credit for the same records.

#### Scenario: Excess interest is credit
- **WHEN** interest owed is 10, a payment pays interest 15, and a later write-off covers principal only
- **THEN** interest is zero, overpayment includes 5, and the write-off is accepted
- **AND** later accrual starts from zero, not from minus 5

#### Scenario: Payoff agrees with the position
- **WHEN** a payoff simulation starts from a debt with overpaid interest
- **THEN** its credit equals the position overpayment and later interest is charged in full

### Requirement: Trashed records have no debt validation effect
A trashed debt settlement SHALL NOT be validated for date, currency or actual links, but its scope and identity checks SHALL remain. A trashed or inactive debt or deposit SHALL return an inactive result before settlement, actual-link or term-detail validation, and its gap SHALL name the record identity. Several inactive records in one portfolio SHALL keep one gap each.

#### Scenario: Trashed settlement before opening
- **WHEN** a trashed settlement is dated before the debt opening
- **THEN** evaluation ignores it and returns the position of the remaining records

#### Scenario: Trashed debt with a broken actual link
- **WHEN** a portfolio contains a trashed debt whose settlement links to a missing event, and an active debt
- **THEN** the active debt is evaluated
- **AND** the gaps contain one "inactive debt" entry that includes the trashed debt identity

### Requirement: Not-yet-open debt and deposit
A debt or deposit that opens after the cutoff SHALL return no value and a gap that names it, not an error. The elapsed-day horizon limit SHALL still fail. A portfolio SHALL keep the values of its other debts.

#### Scenario: Historical cutoff before one debt opens
- **WHEN** a portfolio cutoff is before one debt opening
- **THEN** that debt has no position and a "not yet open" gap with its identity
- **AND** the other debts are evaluated

### Requirement: Foreign payment portion allocation
A foreign-currency payment split into principal, interest and fee portions SHALL convert the actual total once to the debt currency at minor-unit precision. The rounded total SHALL be allocated across portions by largest remainder of the exact portion conversions; equal remainders go to principal, then interest, then fees. Evaluation MUST accept exactly that allocation.

#### Scenario: Three equal portions at rate 0.333
- **WHEN** a payment has USD 1.00 for each of three portions at rate 0.333 and the settlement total is EUR 1.00
- **THEN** the portions are principal 0.34, interest 0.33 and fees 0.33
- **AND** a different split of the same total fails with a converted coverage error

#### Scenario: Individually rounded portions that already add up
- **WHEN** portions convert to 0.333 and 0.667 and the total is 1.00
- **THEN** the accepted allocation is 0.33 and 0.67

### Requirement: Complete captured debt inputs
A debt result SHALL capture the inputs that change its value: opening date, settlement dates, actual parts, accrual policy, day count, initial fees, fee charges and the event movements used for caps. Two evaluations with different values of these inputs MUST NOT capture identical inputs.

#### Scenario: Different opening dates
- **WHEN** two inputs differ only by opening date
- **THEN** their captured inputs differ

### Requirement: Payoff request validation
A payoff request SHALL fail when a loan fee date is on or before the cutoff or after the last request date, when a budget key is not a request date, or when a loan is receivable, inactive or not open at the cutoff. The error for an inactive or unopened loan MUST name the debt. Recorded fee charges dated after the cutoff and scenario fees SHALL both join the timeline.

#### Scenario: Fee outside the horizon
- **WHEN** a loan fee is dated after the last request date
- **THEN** the request fails with a fee date error and no partial outcome

#### Scenario: Trashed loan
- **WHEN** a request contains a trashed debt
- **THEN** the request fails with an error that includes the debt identity

### Requirement: Payoff interest posting quantization
Payoff simulation SHALL keep accrued interest exact between payments. When a positive payment is applied to a loan, accrued interest SHALL first be rounded half-even to the loan currency minor unit, and the payment SHALL be allocated against that amount. A date without payment MUST NOT round. Simulation cost MUST stay practical for 360 monthly payments.

#### Scenario: Long monthly plan completes
- **WHEN** 200000 at annual rate 0.065 is paid monthly for 360 dates
- **THEN** evaluation completes within the test time limit and every payment interest is a whole minor unit

#### Scenario: Zero-effect date keeps exact interest
- **WHEN** a request date has zero budget and no payment
- **THEN** total interest equals the result without that date

### Requirement: Payoff accrual boundaries for 30/360
Payoff accrual SHALL start a new segment only after a payment, an accepted settlement or a rate change for that loan. A request, fee or other date without such an effect SHALL NOT change interest under thirty360ISDA or thirtyU360.

#### Scenario: Zero-effect date under 30/360 ISDA
- **WHEN** a loan accrues from Jan 15 to Feb 28 under thirty360ISDA with and without a zero-effect request date on Jan 31
- **THEN** both results have the same interest

### Requirement: Avalanche order uses effective rates
Avalanche ordering SHALL rank an interest-free loan with rate zero, whatever rate its terms state. Ties SHALL keep stable debt-identity order.

#### Scenario: Interest-free loan with nominal terms
- **WHEN** an interest-free loan has terms at 0.30 and an interest-bearing loan has 0.10
- **THEN** extra payments go to the interest-bearing loan first

### Requirement: Accepted payments consume the payoff budget
On a request date, accepted future cash payments dated that day SHALL reduce the budget for proposals, converted with the captured multiplier. Total accepted and proposed cash MUST NOT exceed the stated budget. Accepted payments above the budget SHALL report infeasible minimum payments.

#### Scenario: Accepted payment shares the budget
- **WHEN** the budget is 100, an accepted payment of 60 is due that day and the minimum is 30
- **THEN** proposals may use at most 40 and total cash is at most 100

### Requirement: Payoff negative amortization signal
A loan SHALL be flagged for negative amortization when, from one request date to the next, its principal plus interest after proposed payments exceeds its value after the previous request date, after adding back accepted settlements. Fee postings and non-request dates MUST NOT hide or cause the flag.

#### Scenario: Minimum below accrued interest
- **WHEN** interest accrued in a cycle is 10 and proposed payment is 4 with a non-request fee date in the cycle
- **THEN** the loan is flagged

#### Scenario: Accepted waiver does not hide growth
- **WHEN** an accepted waiver reduces the balance in a cycle while proposed payments are below accrued interest
- **THEN** the loan is still flagged

### Requirement: Early payoff stop reporting
When simulation stops at a request date for a missing budget or infeasible minimum payments, the outcome SHALL report that specific gap, completed false and state as of that date. It MUST NOT add the horizon-exhausted gap. That gap SHALL appear only when all dates ran and a balance remains.

#### Scenario: Infeasible minimum stop
- **WHEN** minimum payments exceed the budget on the first request date
- **THEN** gaps contain only "infeasible minimum payments"

### Requirement: Statement basis integrity
A statement basis SHALL check that money fields are in entry precision, that the minimum payment does not exceed the statement debt `max(-balance, 0)`, and that a positive balance has minimum zero. Due date, currency and nonnegative checks remain.

#### Scenario: Minimum above debt
- **WHEN** the balance is -50 and the minimum is 60
- **THEN** statement creation fails

### Requirement: Deposit scenario flags and limits
A deposit scenario SHALL report early close only when early-close terms were applied. A deposit input SHALL accept at most 4096 cash flows. An early-close fee larger than balance plus net accrued interest MUST fail. Evaluation cost SHALL be linear in boundaries plus cash flows.

#### Scenario: Close flag at or after maturity
- **WHEN** early close is requested with a cutoff at or after maturity
- **THEN** the scenario reports early close false and applies no fee

#### Scenario: Fee larger than value
- **WHEN** balance is 100 and the early fee is 150
- **THEN** evaluation fails with an out-of-range error

### Requirement: Early withdrawal prohibition covers partial withdrawals
Where the term in force prohibits early withdrawal, a negative cash flow dated before maturity SHALL fail. Fee and replacement-rate terms apply to early close only. A withdrawal larger than the balance MUST fail.

#### Scenario: Prohibited partial withdrawal
- **WHEN** a prohibited term is in force and 100 is withdrawn before maturity
- **THEN** evaluation fails with an invalid-state error

### Requirement: Deposit capitalization quantization
Interest that capitalizes SHALL be rounded half-even to the deposit currency minor unit at the capitalization boundary. The unrounded remainder SHALL carry forward exactly. Gross interest and user tax remain exact. A daily-capitalized deposit over 36600 days MUST complete without a representation failure.

#### Scenario: Daily compounding over two years
- **WHEN** 1000 at annual rate 0.0525 compounds daily for 730 ACT/365 days
- **THEN** evaluation completes and each credited amount is a whole minor unit

### Requirement: Capitalization policy and anchor
A capitalization boundary SHALL use the policy in force over the accrued segment ending at that boundary, in both boundary detection and accrual. Capitalization dates SHALL be counted from the deposit opening date, also when a compound term starts later.

#### Scenario: Term changes on a capitalization date
- **WHEN** a simple term ends the day before a monthly compound term starts on the 15th
- **THEN** the segment ending on the 15th follows the simple term and does not capitalize

### Requirement: Sub-monthly 30U/360 capitalization is rejected
A deposit policy SHALL reject US/SIA 30/360 with daily, weekly or day-interval capitalization. Monthly and yearly capitalization remain valid. Other day counts keep all schedules.

#### Scenario: Daily with 30U/360
- **WHEN** a policy combines daily capitalization with thirtyU360
- **THEN** policy creation fails

### Requirement: Received-interest links
A deposit agreement SHALL validate, against supplied events, that every received-interest link names an active component with interest purpose. A link to another purpose or to a trashed component MUST fail. Links remain outside scenario accrual.

#### Scenario: Link to a non-interest component
- **WHEN** a received-interest link names a principal component
- **THEN** validation fails

### Requirement: Bounded annuity amortization
Annuity amortization SHALL accept a period rate with at most 12 decimal places and compute the regular payment with fixed 60-digit decimal arithmetic whose relative error stays below 1e-40. Schedules of 360 periods at 6, 8 and 12 decimal rates SHALL complete. Principal and the final payment conserve the principal.

#### Scenario: Thirty-year schedule
- **WHEN** 250000 amortizes over 360 periods at period rate 0.004166666667
- **THEN** a schedule is returned whose principal portions sum to 250000
- **AND** a rate with 13 decimal places fails with an out-of-range error

### Requirement: Installment schedule parts
An installment schedule SHALL carry interest and fees as separate nonnegative entry-precision amounts per line. A purchase smaller than one minor unit per installment MUST fail. Principal remains conserved with the residual on the last line.

#### Scenario: Purchase smaller than the count
- **WHEN** 0.02 USD is scheduled over three dates
- **THEN** scheduling fails

#### Scenario: Interest and fees stay separate
- **WHEN** a schedule has interest 1.00 and fees 0.50 on one line
- **THEN** the line reports those two amounts and a total of principal plus 1.50

### Requirement: Installment obligations belong to the agreement
Principal validation SHALL require every selected obligation to be owned by the same installment agreement. Obligations that are independent or owned by a debt, plan, subscription or another agreement MUST fail even when payable, active and summing to the purchase cost.

#### Scenario: Independent obligations
- **WHEN** payable obligations without installment owner sum to the purchase cost
- **THEN** validation fails with an installment principal obligation error

### Requirement: Bounded-cost debt evaluation
Debt portfolio actual-cap validation and payoff date handling SHALL not repeat scans over all events or settlements for each part or date. Results MUST equal those of an unoptimized evaluation.

#### Scenario: Large settlement set
- **WHEN** a loan has 3000 accepted settlements and a request has 4096 dates
- **THEN** evaluation completes within the test time limit with the same outcome as a small equivalent
