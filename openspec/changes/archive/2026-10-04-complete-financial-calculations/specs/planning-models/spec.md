## ADDED Requirements

### Requirement: Budget periods and spending
Core SHALL generate anchored non-overlapping budget periods and reduce selected components/splits once. Explicit exclusion wins over default inclusion; conflicting equally ranked decisions require review. Refunds reduce spending on their selected date; principal transfers are not consumption. Missing dates and rates remain gaps.

#### Scenario: Budget selection
- **WHEN** expense 100 and refund 20 enter one period with a limit 150
- **THEN** spending is 80 and remaining capacity is 70, with no duplicate split effect.

### Requirement: Budget rollover and thresholds
Core SHALL apply none, positive-only or signed rollover, cap only positive carry, recalculate subsequent periods, and retain historical closed bases with divergence. Expense-limit and cash-assignment modes remain distinct. Thresholds use exact ratios and require a positive stated capacity.

#### Scenario: Signed carry
- **WHEN** one period has limit 100 and consumption 120 under signed rollover
- **THEN** carry is -20; the next limit 100 starts with capacity 80.

### Requirement: Plan estimate and selected variants
Core SHALL roll up selected acyclic plan components and low/target/high ranges, with quantities, explicit tax bases, separate fees and reserves. Included children MUST NOT duplicate a parent amount. Exclusive variants MUST NOT be summed together. Unknown amounts and conversions remain incomplete.

#### Scenario: Estimate total
- **WHEN** two items cost 100 each and separate delivery costs 20
- **THEN** required cash is 220; a missing required price cannot claim complete zero.

### Requirement: Plan actuals and refundable exposure
Core SHALL validate global eligible actual allocation caps and derive gross paid, confirmed refund, net consumption, variance, unpaid cash and refundable exposure. Cash need, consumption and disputed exposure remain separate. Cancellation retains surviving actuals and commitments.

#### Scenario: Refundable plan
- **WHEN** transport 400, service 250 and refundable deposit 600 are selected
- **THEN** cash need is 1250, consumed cost is 650 and exposure is 600; dispute does not subtract exposure twice.

### Requirement: Plan completion and comparison
Core SHALL require explicit fulfillment of required components and paid or waived required stages before completion. Comparisons require aligned horizon, currency and included costs. Forecast assumptions and completed states MUST NOT post actuals.

#### Scenario: Required completion
- **WHEN** a required component remains unfulfilled although its payment is settled
- **THEN** completion is unavailable until fulfillment or explicit waiver is recorded.

### Requirement: Goal progress
Core SHALL derive goal progress from one shared funding target, preserve overfunding and use exact ratios only with a positive goal. Shared goal and plan views MUST NOT duplicate assignment or create income.

#### Scenario: Shared target progress
- **WHEN** a goal and plan share target 500 with one outstanding assignment 300
- **THEN** both show funded 300 and need 200; combined backing remains one assignment.

### Requirement: Subscription costs and discovery
Core SHALL separate actual, dated scheduled and normalized service costs using effective terms, access intervals and real occurrences. Local discovery needs at least three accepted same-merchant/currency charges with a recognizable interval, uncertainty and retained dismissal identity. Templates and access MUST NOT assert payment.

#### Scenario: Annual normalization
- **WHEN** an annual subscription charges 120 once in the selected year
- **THEN** scheduled cost is 120 and normalized monthly cost is 10, without twelve actual charges.
