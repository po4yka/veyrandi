# capital-life-models Specification

## Purpose
Provide capital and life-tool records whose estimates and valuations remain separate from actual cash.

## Requirements

### Requirement: Complete capital and life record families
The domain SHALL model debt and terms, settlements, statements, installments, assets and positions, movements, trades, cost lots and disposal, corporate actions, quotes, valuation, deposit terms, contexts and places, jobs/pay/shifts, business rates, shared bills, shopping, habits, owned items, warranties and calculation snapshots. References SHALL identify their target type and scope.

#### Scenario: Unknown inputs stay unknown
- **WHEN** an initial asset position has unknown cost or a quote is absent
- **THEN** the record retains that absence and cannot present zero as the known basis

### Requirement: Capital and life integrity
Pure validation SHALL reject inconsistent installment totals, bill shares, deposit exposure, ownership ratios, date ranges, negative quantities and invalid shift breaks. Principal, expense, interest, valuation and estimated avoided cost SHALL have separate values. Snapshot records SHALL retain immutable inputs, revisions, basis and coverage.

#### Scenario: Reconciled shares and estimates
- **WHEN** a shared bill 100 has shares 60 and 40
- **THEN** its shares reconcile without another cash effect
- **AND** shares exceeding 100 or a shift break longer than the shift fail validation

### Requirement: Dated debt balance and accrual
Core SHALL derive dated principal, interest, fees, waivers, write-offs and overpayment from effective debt records and validated settlement links. Cash and noncash settlements require dates. Wrong direction, trashed actuals and global overcoverage fail. Accrual uses explicit dated rates and day-count policy.

#### Scenario: Debt partial settlement
- **WHEN** principal 100 has effective principal payments 70 and 40
- **THEN** outstanding principal is zero and overpayment credit is 10; interest and fees remain separate.

### Requirement: Debt payoff and installments
Core SHALL simulate bounded dated minimum and extra payments with explicit rates, fees, pauses and allocation rules. Avalanche, snowball and explicit priority have stable ties. Infeasible budgets and exhausted horizons are disclosed. Installment principal conserves purchase cost with final residual units; cancellation does not waive principal.

#### Scenario: Installment conservation
- **WHEN** 100 is scheduled as three equal principal installments
- **THEN** principal is 33.33, 33.33 and 33.34, with interest and fees separate.

### Requirement: Deposit scenarios
Core SHALL split accrual at cash flow, rate and capitalization boundaries, using ACT/365 Fixed, ACT/360 and named 30/360 policies. Simple/compound interest, user tax and early withdrawal terms are explicit. Missing intervals fail or remain unavailable. Estimates MUST NOT record received interest.

#### Scenario: Simple deposit
- **WHEN** 1000 accrues at annual 0.10 for 365 actual days using ACT/365 Fixed
- **THEN** gross interest is 100 before stated user tax; received cash remains unchanged.

### Requirement: Holdings and corporate actions
Core SHALL reduce dated asset quantities without overselling, retain ownership, and preserve lot basis through transfers and splits. Conversion and quantity adjustment require explicit basis treatment. Distributions are separate from external contributions and sale gains.

#### Scenario: Stock split
- **WHEN** quantity 2 with total basis 100 undergoes a 2-for-1 split
- **THEN** quantity becomes 4 and total basis remains 100.

### Requirement: Cost basis and realized result
Core SHALL execute FIFO, weighted average and explicit-lot disposal with exact proportional costs and stated fee treatment. Disposal allocations MUST conserve quantity and respect global lot limits. Unknown opening cost makes affected gain unknown rather than zero.

#### Scenario: Partial disposal
- **WHEN** one lot has quantity 3 and cost 100, and quantity 1 is disposed
- **THEN** disposed basis is exactly 100/3 and remaining basis is 200/3 until explicit quantization.

### Requirement: Valuation and portfolio allocation
Core SHALL select explicit dated manual/source quotes under per-source freshness policies, value quantity times ownership times quote, and convert only with captured rates. Missing or stale inputs disclose coverage. Allocation compares current weights with stated target weights and handles zero or negative totals explicitly.

#### Scenario: Owned valuation
- **WHEN** quantity 2 at quote 50 has ownership 0.5
- **THEN** owned value is 50, with the selected quote retained.

### Requirement: Economic net worth
Core SHALL reduce signed cash, owned assets, receivables and distinct liabilities once through explicit economic identities. Linked account/debt/deposit/position representations cannot double count. Funding and goals add no wealth. Conflicting duplicate values and incomplete valuation cannot claim a complete total.

#### Scenario: Liability deduplication
- **WHEN** cash 100 and linked liability account/debt both represent owed 30
- **THEN** net worth is 70, not 40; unknown asset value remains a coverage gap.

### Requirement: Card reserve calculation
Core SHALL separate signed card balance, debt and positive credit. Reviewed funded purchases reassign category backing to repayment reserve; repayment consumes reserve without new expense. Refunds, credits, fees, old debt and shortage remain distinct. Atomic acceptance uses common read freshness.

#### Scenario: Funded card purchase
- **WHEN** a funded expense 40 uses category backing and a card repayment target
- **THEN** reserve receives 40 once; paying principal 40 consumes reserve without another expense.

### Requirement: Reports and period comparisons
Core SHALL filter one scoped component/split selection for grouped totals, drill-down and comparisons. Categories, accounts, tags, counterparties, contexts, purposes and date roles have explicit semantics. Overlapping contexts are views. Percentages require meaningful positive denominators; missing data cannot be reported as known zero.

#### Scenario: Period comparison
- **WHEN** aligned periods have spending 100 and 120
- **THEN** change is 20 and relative change 0.20; previous zero has no percentage.

### Requirement: FIFO cash retention
Core SHALL match eligible dated receipts and consumption by FIFO in each currency, preserve lot age on transfers and expose unknown origin/unmatched consumption. Refunds are new receipts unless an explicit reversal preserves origin. Amount-weighted age MUST retain its window and exact basis.

#### Scenario: Receipt age
- **WHEN** receipt 100 is fully consumed seven financial days later
- **THEN** matched weighted age is seven days; unknown opening origin is not zero days.

### Requirement: Work and user business tax
Core SHALL calculate fixed, hourly and piece pay with explicit unpaid breaks, overtime and user deductions under effective terms. Business allocations validate actual caps and distinguish income, expense, reimbursements and assets. User rate/fixed tax scenarios are recordkeeping estimates, never statutory filing.

#### Scenario: Work pay
- **WHEN** eight paid hours at 10 include two overtime hours at multiplier 1.5
- **THEN** gross pay is 90 and a user deduction 0.10 leaves 81.

### Requirement: Bills shopping habits and contexts
Core SHALL reconcile personal consumed bill shares, participant receivables, settlements and forgiveness without new income. Shopping quantities, discounts and tax yield estimates. Habit avoided costs remain estimates. Context attributions validate caps without duplicating global actuals; warranty dates yield informational status only.

#### Scenario: Shopping and reimbursement
- **WHEN** two items cost 10 each with discount 2 and tax 0.10, and a participant reimburses a separate bill share
- **THEN** shopping estimate is 19.80; reimbursement reduces receivable without creating income.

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
