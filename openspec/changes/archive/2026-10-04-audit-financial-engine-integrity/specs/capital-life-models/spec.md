## ADDED Requirements

### Requirement: Exact payoff accrual boundaries
Payoff calculations SHALL retain exact accrued interest between boundaries. An intermediate date with no cash or economic effect SHALL not change total interest.

#### Scenario: Sub-minor interest across an intermediate date
- **WHEN** principal 1 accrues at annual rate 0.365 for ten ACT/365 days with a zero-budget date at day five
- **THEN** total interest is exactly 0.01, as it is without the intermediate date.

### Requirement: Accepted bill settlement conversion
Bill settlement claims SHALL verify native actual capacity using the accepted event conversion basis. Later reporting rates SHALL not change the consumed native amount.

#### Scenario: Market rate changes after reimbursement
- **WHEN** an accepted foreign-currency reimbursement has a conversion rate different from the reporting market rate
- **THEN** its native claim limit uses the accepted rate and preserves the valid settlement.

### Requirement: Complete life read scope
Life calculations SHALL reject foreign-space records anywhere in the supplied read, including removed records and recurrence rules. Removed recurrence rules SHALL not create habit occurrences.

#### Scenario: Foreign recurrence clone
- **WHEN** a habit schedule uses the same rule identity with metadata from another space
- **THEN** the calculation fails with a scope error.

#### Scenario: Foreign removed work shift
- **WHEN** a supplied work entry is removed but belongs to another space
- **THEN** the calculation rejects the malformed read before result capture.

### Requirement: Linked credit liability settlement direction
Debt settlement calculations SHALL recognize a balanced principal transfer involving the debt's explicitly linked account. Owed debt uses a positive linked liability movement; a receivable uses a negative linked position movement. Repayment reduces principal without a second expense. A balance on another account SHALL not settle the debt. Local and portfolio native claims SHALL not exceed each linked account's side of a component, even when separate debt identities share that account. The component-wide cap SHALL also apply.

#### Scenario: Balanced linked card repayment
- **WHEN** an owed card debt receives a principal transfer with cash negative 40 and its linked card positive 40
- **THEN** outstanding principal decreases by 40 and the accepted native claim is limited to that repayment.

#### Scenario: Shared liability side is claimed twice
- **WHEN** two debt identities each claim 30 from the same linked account side of 40 within a principal component of 100
- **THEN** portfolio validation rejects the total claim of 60 against that side.

#### Scenario: Distinct liability sides remain separate
- **WHEN** one balanced principal component repays linked account sides of 40 and 60 and each debt claims only its own side
- **THEN** both repayments are valid and component-wide claims sum to 100.

#### Scenario: Linked receivable principal is received
- **WHEN** a receivable's linked position decreases by 40 and cash increases by 40
- **THEN** outstanding receivable principal decreases by 40.

### Requirement: Reproducible user tax result
A user tax result SHALL retain its supplied base, calculation date and full rule method with the computed amount. Equal displayed amounts with different inputs SHALL remain distinguishable in the retained result.

#### Scenario: Equal tax with different bases
- **WHEN** base 100 at rate 0.1 and base 200 at rate 0.05 both produce tax 10
- **THEN** each result retains its own request and calculation rule.

### Requirement: Actual-date business claim conversion
Business allocations SHALL select accepted conversion observations on or before the linked actual's financial date. A later report cutoff SHALL not change native claim capacity. Future actuals SHALL validate their global claims on their own financial dates and remain excluded from earlier profit.

#### Scenario: Later inverse observation follows a historical actual
- **WHEN** a historical expense accepts USD 40 as EUR 32 and the captured event also contains a later opposite-direction observation at parity
- **THEN** native allocation coverage uses the historical direct or inverse rate and the valid claim remains accepted.

### Requirement: Historical accepted report account shares
Reports SHALL determine a component's account attribution with accepted conversion observations on or before the event's financial date. Later report cutoffs SHALL not rewrite those shares. Reporting currency conversion remains subject to the separate report cutoff.

#### Scenario: Later inverse observation follows a transfer
- **WHEN** a historical transfer sends USD 10 and receives EUR 8 at an accepted rate of EUR 0.8/USD and a later opposite-direction observation is parity
- **THEN** each account retains half of the original component attribution in the later report.
