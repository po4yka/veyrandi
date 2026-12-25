---
paths:
  - Sources/VeyrandiCore/Domain/Capital
  - Sources/VeyrandiCore/Domain/Life
  - Sources/VeyrandiApplication/Capital
  - Sources/VeyrandiUI/Capital/NativeDebtDetail.swift
  - Sources/VeyrandiUI/Capital/NativeDebtForm.swift
  - Sources/VeyrandiUI/Capital/NativeDebtLead.swift
  - Sources/VeyrandiUI/Capital/NativeDebtStairsMark.swift
  - Sources/VeyrandiUI/Capital/NativeAllocationBands.swift
  - Sources/VeyrandiUI/Capital/NativePortfolioReviewPage.swift
  - Sources/VeyrandiApplication/Life/NativeWorkRecords.swift
  - Sources/VeyrandiUI/Capital/NativeHoldingLead.swift
  - Sources/VeyrandiUI/Capital/NativeHoldingParts.swift
  - Sources/VeyrandiUI/Capital/NativeHoldingResultMark.swift
  - Sources/VeyrandiUI/Capital/NativeHoldingThreads.swift
  - Sources/VeyrandiUI/Capital/NativeInvestmentDetail.swift
  - Sources/VeyrandiUI/Capital/NativeInvestmentDetail+Sections.swift
---
# capital-life-models Specification

## Purpose
Provide capital and life-tool records whose estimates and valuations remain separate from actual cash.

## Requirements

### Requirement: Complete capital and life record families
The domain SHALL model debt and terms, settlements, statements, installments, assets and positions, movements, trades, cost lots and disposal, corporate actions, quotes, valuation, deposit terms, contexts and places, jobs/pay/shifts, manual tax rules, shared bills, shopping, habits, owned items, warranties and calculation snapshots. References SHALL identify their target type and scope. The domain SHALL have no business records: no business context, client, income allocation, business tax or invoice.

#### Scenario: Unknown inputs stay unknown
- **WHEN** an initial asset position has unknown cost or a quote is absent
- **THEN** the record retains that absence and cannot present zero as the known basis

#### Scenario: No business record family
- **WHEN** the record families of Core and of the life book are listed
- **THEN** no business, client, allocation or invoice type is present, and a counterparty role is merchant, recipient or person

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

### Requirement: Overview capital read with a debt that cannot be evaluated
When the evaluation of one debt fails with a validation error, the Overview capital read SHALL keep the row of that debt without a value and with an unknown sign, and SHALL keep every other row. Net worth and the side totals SHALL be unavailable with a gap. A stale read MUST still fail the whole read.

#### Scenario: Debt beyond the evaluation horizon
- **WHEN** one debt was opened more than 36600 days before the cutoff and another debt owes 50
- **THEN** the read returns both rows, the first without a value, and net worth is unavailable

### Requirement: Partial net worth with its causes
When a price, a rate, an opening balance, or the value of one position is missing, the Overview capital SHALL keep net worth and the side totals unavailable, and SHALL give a separate partial total: the sum of the known positions for assets, liabilities and net worth. The partial total SHALL never take the place of a complete total in a change, a snapshot, a goal or a mood. The capital SHALL list each missing value once, with its cause: the price of a holding, the rate of a currency, the opening balance of an account, or the amount of a named position. A complete total SHALL have no partial total and no missing value. The Overview SHALL offer "Review unavailable values" only when a value is missing; a gap of the month baseline alone is not a missing value.

#### Scenario: A missing price and a missing rate
- **WHEN** a book has 1,000 EUR, 100 USD with no rate, and a fund with no price
- **THEN** net worth is unavailable, the partial net worth is 1,000 EUR, and the missing values are the price of the fund and the rate of USD

#### Scenario: A new book with one account at zero
- **WHEN** a new book has one account opened at 0.00 today
- **THEN** net worth is 0.00 and the Overview has no missing value

### Requirement: One net worth history
A month end of the Overview history SHALL use the net worth that the records give. When the records cannot give it, the month end SHALL use the saved Capital snapshot of that date in the reporting currency, the newest one first, and SHALL mark the point as saved. A saved point SHALL have no change, and no change SHALL be derived across it, so the history and the month change follow one rule. A saved snapshot in another currency SHALL be ignored. The current period SHALL use the records only.

#### Scenario: A saved month end before the first opening
- **WHEN** a book opens in August and has a saved month end of 30 June with net worth 6,950 EUR
- **THEN** the 30 June point shows 6,950 EUR marked as saved, 31 July stays unavailable, and 31 August shows the value of the records
- **AND** the 30 June point has no change, and a saved USD snapshot of 31 July is ignored

### Requirement: Liability change needs an earlier basis
The Overview liability change SHALL compare today with the date on which the last owner of a liability was opened. When that date is today, the capital SHALL give no liability change, so that no tile says "Unchanged since" today.

#### Scenario: A credit account opened today
- **WHEN** the only credit account opens today at −500 EUR
- **THEN** the liabilities are 500 EUR and there is no liability change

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

### Requirement: Work pay and user tax
Core SHALL calculate fixed, hourly and piece pay with explicit unpaid breaks, overtime and user deductions under effective terms. User rate/fixed tax scenarios are recordkeeping estimates, never statutory filing.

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

### Requirement: Historical accepted report account shares
Reports SHALL determine a component's account attribution with accepted conversion observations on or before the event's financial date. Later report cutoffs SHALL not rewrite those shares. Reporting currency conversion remains subject to the separate report cutoff.

#### Scenario: Later inverse observation follows a transfer
- **WHEN** a historical transfer sends USD 10 and receives EUR 8 at an accepted rate of EUR 0.8/USD and a later opposite-direction observation is parity
- **THEN** each account retains half of the original component attribution in the later report.

### Requirement: Bill settlement records
A shared bill SHALL store its reimbursements, forgiveness and disputes as durable BillSettlement records. A received settlement MUST name a repayment actual component. A forgiven settlement MUST carry a reason. A disputed settlement MUST carry no actual. Every settlement amount MUST be positive.

#### Scenario: Received settlement names its actual
- **WHEN** a received settlement for 30 names a debt principal component
- **THEN** the share's received total increases by 30
- **AND** the settlement creates no income

#### Scenario: Forgiven settlement without a reason
- **WHEN** a forgiven settlement has an empty reason
- **THEN** creation fails with an invalid-value error

### Requirement: Future bill actual disclosure
Bill calculation SHALL resolve the bill's actual expense even when its financial date is after the cutoff. A bill whose actual is dated after the cutoff MUST return a result with no value and the gap `bill-future-actual`. It MUST NOT throw. The other bill validations still apply.

#### Scenario: Actual after the cutoff
- **WHEN** a bill's expense actual has financial date 2024-03-10 and the cutoff is 2024-03-01
- **THEN** the result has no value
- **AND** its gaps contain `bill-future-actual`

#### Scenario: Actual on the cutoff
- **WHEN** a bill's expense actual has the cutoff as its financial date
- **THEN** the result has a bill summary and no future-actual gap

### Requirement: Bill portfolio coverage
Core SHALL validate several bills together. For each receivable Debt the effective share amounts of all supplied bills MUST NOT exceed the Debt principal. For each repayment actual component the converted native claims of all supplied received settlements MUST NOT exceed the component's claim limit. A violation fails with an out-of-range error. Single-bill calculation keeps its per-bill checks.

#### Scenario: Two bills over-claim one Debt
- **WHEN** a receivable Debt has principal 100 and two bills each hold an 80 share linked to it
- **THEN** each bill passes alone
- **AND** portfolio validation fails with `outOfRange("bill receivable coverage")`

#### Scenario: Two bills over-claim one repayment
- **WHEN** a repayment component of 100 is claimed by received settlements of 60 in one bill and 60 in another
- **THEN** portfolio validation fails with `outOfRange("bill actual coverage")`

#### Scenario: Claims within the limits
- **WHEN** two bills claim 40 and 60 of a repayment component of 100 and 30 and 50 of a Debt principal of 100
- **THEN** portfolio validation succeeds

### Requirement: Removed bill share scope
Bill validation MUST check the bill identity of every supplied share, including removed shares. A removed share of another bill MUST fail with a missing-reference error. A financially effective settlement that names a removed share MUST fail with `invalidValue("bill settlement share")`. A removed settlement MUST be ignored.

#### Scenario: Removed share of another bill
- **WHEN** a trashed share that belongs to another bill is supplied
- **THEN** bill calculation fails with `missingReference("split bill")`

#### Scenario: Active settlement of a removed share
- **WHEN** an effective settlement names a trashed share of the same bill
- **THEN** bill calculation fails with `invalidValue("bill settlement share")`

#### Scenario: Removed settlement of a removed share
- **WHEN** a trashed settlement names a trashed share of the same bill
- **THEN** bill calculation succeeds and the settlement has no effect

### Requirement: Accepted conversion basis required
When a bill settlement needs the accepted conversion of its event and that event has no eligible rate for the currency pair at the event's financial date, calculation MUST fail with `missingReference("accepted conversion basis")`. It MUST NOT report a currency mismatch. A rate dated after the event's financial date is not eligible.

#### Scenario: No accepted rate
- **WHEN** a foreign-currency bill settlement names an event with no conversion rate
- **THEN** calculation fails with `missingReference("accepted conversion basis")`

#### Scenario: Rate dated after the event
- **WHEN** the only rate for the pair is dated one day after the event's financial date
- **THEN** calculation fails with `missingReference("accepted conversion basis")`

### Requirement: Native claim quantization
Bill cap checks SHALL quantize the aggregate native claim for a component to the component currency's minor units with half-even rounding before they compare it with the component amount. Quantization MUST use the aggregate claim of the component, not each claim alone.

#### Scenario: Rounded-up counterpart
- **WHEN** a EUR component of 32.07 has accepted EUR to USD rate 1.25 and a USD claim of 40.09 is made
- **THEN** the native claim is 32.07 and the claim is valid

#### Scenario: One minor unit over
- **WHEN** the USD claim is 40.10
- **THEN** the native claim is 32.08 and calculation fails with an out-of-range error

### Requirement: Bill summary order and totals
A bill summary SHALL order participant rows by participant ID, then by share ID, whatever the input order. It MUST report `receivedTotal` and `forgivenTotal` for shares that are not personal. For every summary, `personalCost + receivable + receivedTotal + forgivenTotal` MUST equal the sum of the converted share amounts.

#### Scenario: Reordered shares
- **WHEN** the same shares are supplied in two different orders
- **THEN** the participant rows are in the same order in both summaries

#### Scenario: Forgiveness identity
- **WHEN** a bill of 100 has a personal share 60, a share 40 with 10 received and 10 forgiven
- **THEN** personal cost is 60, receivable is 20, received total is 10 and forgiven total is 10

### Requirement: Bill dispute bounds
A bill share's disputes dated on or before the cutoff MUST NOT total more than the share amount. A larger total fails with `outOfRange("bill share dispute")`. The reported disputed amount of a share SHALL be the smaller of the dispute total and its outstanding amount, so a later payment or forgiveness supersedes a dispute and never makes the calculation fail.

#### Scenario: Payment after a dispute
- **WHEN** a share of 100 has a dispute of 100 and a received settlement of 50
- **THEN** outstanding is 50 and disputed is 50

#### Scenario: Disputes over the share
- **WHEN** a share of 100 has two disputes of 60
- **THEN** calculation fails with `outOfRange("bill share dispute")`

### Requirement: Life rate bounds
A manual tax rate and a shopping user tax rate SHALL be fractions from 0 through 1 inclusive. A value outside that range fails with `outOfRange("fraction")`.

#### Scenario: Unit typo
- **WHEN** a manual tax rate of 10 is entered for 0.10
- **THEN** creation fails with `outOfRange("fraction")`

#### Scenario: Full rate
- **WHEN** a shopping tax rate of 1 is entered
- **THEN** creation succeeds

### Requirement: Calculation snapshot and query invariants
A calculation query SHALL order its selection by space, stable type tag and identity. A calculation definition SHALL store source vintages sorted and without duplicates, and each vintage MUST be a valid name. A calculation result with an unavailable value MUST carry an unavailable coverage with the same reason. Snapshot creation MUST require active record metadata at the initial revision.

#### Scenario: Same identity in two spaces
- **WHEN** a selection holds pointers with the same type and UUID in two spaces
- **THEN** their order does not depend on the input order

#### Scenario: Unsorted vintages
- **WHEN** a definition is created with vintages b, a, b
- **THEN** it stores a, b

#### Scenario: Different coverage reason
- **WHEN** a result has an unavailable value with reason "x" and unavailable coverage with reason "y"
- **THEN** creation fails with an invalid-value error

#### Scenario: Trashed snapshot metadata
- **WHEN** a snapshot is made from trashed metadata
- **THEN** creation fails with an invalid-state error

### Requirement: Context link apportionment rules
Effective context links for one target SHALL be unique by context. Two distinct apportioned links MAY share a target. Apportioned shares MUST NOT total more than the available amount. `validateFullyApportioned` additionally requires the total to equal the available amount, for views that claim a fully apportioned total. Partial apportionment is a valid stored state and is scaled by the report allocation.

#### Scenario: Duplicate context
- **WHEN** two effective apportioned links name the same context and target with 60 and 40 for 100
- **THEN** fully apportioned validation fails with an invalid-value error

#### Scenario: Partial shares
- **WHEN** links of two contexts hold 30 and 20 for an available 100
- **THEN** the cap rule holds and fully apportioned validation fails with `invalidValue("context shares total")`

#### Scenario: Full shares
- **WHEN** links of two contexts hold 60 and 40 for an available 100
- **THEN** fully apportioned validation succeeds

### Requirement: Habit occurrence validation
Habit validation SHALL check the space of every occurrence. It MUST check rule identity and slot membership only for occurrences with financial effect. An effective occurrence whose slot is inside the history period and is not a nominal slot MUST fail with `missingReference("habit nominal slot")`. An effective occurrence whose slot is outside the history period MUST be ignored. A consumed outcome that links an actual MUST link an effective event dated on or before the cutoff with at least one effective expense or fee component, else the calculation fails with `invalidValue("habit actual coverage")`.

#### Scenario: Trashed off-slot occurrence
- **WHEN** a trashed occurrence names a date that a later pause removed from the slots
- **THEN** the calculation succeeds and ignores the occurrence

#### Scenario: Occurrence outside the period
- **WHEN** an effective occurrence names a slot after the history period end
- **THEN** the calculation succeeds and ignores it

#### Scenario: Paused slot inside the period
- **WHEN** an effective occurrence names a date inside the period that a pause removed
- **THEN** the calculation fails with `missingReference("habit nominal slot")`

#### Scenario: Income as consumption
- **WHEN** a consumed outcome links an event that has only an income component
- **THEN** the calculation fails with `invalidValue("habit actual coverage")`

### Requirement: Habit future slots and estimate gaps
Slots after the cutoff SHALL be counted as `upcoming`. They MUST NOT change the unknown count, the streaks or the gaps. A missing estimate on an avoided slot MUST add the gap `habit-unknown-estimate`. A missing exchange rate MUST add the gap `habit-rate:<currency code>`. The avoided cost stays an exact quantity, and a non-complete coverage marks it as incomplete. A baseline cost has no effective date. A recalculation SHALL use the current rule, the result captures the rule revision, and an avoided occurrence that states its estimate keeps that estimate.

#### Scenario: Period past the cutoff
- **WHEN** a daily habit has history over March, the cutoff is March 10, and slots 1 through 10 are avoided
- **THEN** longest and current streaks are 10, unknown is 0 and upcoming is 21

#### Scenario: Missing estimate
- **WHEN** an avoided slot has no estimate and the rule has no baseline
- **THEN** the gap is `habit-unknown-estimate`

#### Scenario: Missing rate
- **WHEN** an avoided estimate is in EUR and no rate to the reporting currency exists
- **THEN** the gap is `habit-rate:EUR`

#### Scenario: Stated estimate survives a baseline edit
- **WHEN** a rule baseline changes after an avoided occurrence stated its own estimate
- **THEN** that occurrence still contributes its stated estimate

### Requirement: Shopping list items
A shopping calculation SHALL require every item that the list links. An item that the list does not link MUST be ignored when it has no financial effect, and MUST fail with `missingReference("shopping list items")` when it has effect. More than 10000 items MUST fail with `outOfRange("shopping items")`. Estimated items and gaps SHALL be ordered by item ID.

#### Scenario: Unlinked trashed item
- **WHEN** the supplied items include a trashed item that the list no longer links
- **THEN** the estimate ignores it

#### Scenario: Unlinked effective item
- **WHEN** the supplied items include an effective item that the list does not link
- **THEN** the calculation fails with `missingReference("shopping list items")`

#### Scenario: Item limit
- **WHEN** 10001 items are supplied
- **THEN** the calculation fails with `outOfRange("shopping items")`

### Requirement: Warranty days remaining
A warranty summary SHALL report `daysRemaining` of zero on the last covered day and a positive count before it. An expired warranty MUST report no days remaining. A warranty that has not started, is open ended or is inactive reports none.

#### Scenario: Expiry boundary
- **WHEN** coverage expires on 2024-06-30
- **THEN** the cutoff 2024-06-29 gives status inDateRange with 1 day, 2024-06-30 gives inDateRange with 0 days, and 2024-07-01 gives expired with no days

### Requirement: Work pay duration and quantities
Work pay SHALL derive paid time from whole milliseconds, rounded half-even from the shift timing, and MUST NOT build exact values from `String(Double)`. A shift whose paid time is below half a millisecond pays zero hours. Per pay basis: hourly pay accepts no pieces and no fixed periods; fixed pay requires positive fixed periods and accepts no pieces and no overtime; piece pay requires positive pieces and accepts no fixed periods and no overtime. A violation fails with `invalidValue("fixed pay periods")`, `invalidValue("piece count")` or `invalidValue("unused work quantity")`. Effective shifts of one job MUST NOT overlap. Intervals are half open, so a shift that starts when another ends is valid. Overlapping shifts fail with `invalidValue("overlapping work shifts")`.

#### Scenario: Fractional timestamps
- **WHEN** a shift runs from 800000000.1 to 800028800.3 seconds with no break at 10 per hour
- **THEN** paid time is exactly 28800.2 seconds, so paid hours are exactly 288002/36000
- **AND** gross pay is that value times 10, with no digit from binary noise

#### Scenario: Tiny shift
- **WHEN** a shift lasts 0.00001 seconds
- **THEN** the calculation succeeds with zero paid hours

#### Scenario: Piece pay without pieces
- **WHEN** piece pay has zero pieces
- **THEN** the calculation fails with `invalidValue("piece count")`

#### Scenario: Unused quantity
- **WHEN** hourly pay has 3 pieces
- **THEN** the calculation fails with `invalidValue("unused work quantity")`

#### Scenario: Overlapping shifts
- **WHEN** two effective shifts of one job run 08:00 to 12:00 and 11:00 to 15:00
- **THEN** the calculation fails with `invalidValue("overlapping work shifts")`

#### Scenario: Adjacent shifts
- **WHEN** two effective shifts of one job run 08:00 to 12:00 and 12:00 to 15:00
- **THEN** both are paid

### Requirement: Unconsumed life links
Ledger and plan links on Job income components, OwnedItem purchase and asset position, ShoppingList checkout and WorkEstimate SHALL be scope-checked at creation and SHALL NOT be resolved by any calculation. Existence, effectiveness and purpose of the target belong to the command layer. A calculation that starts to consume such a link MUST first add a validator and capture the linked record.

#### Scenario: Foreign-space checkout
- **WHEN** a shopping list names a checkout event of another space
- **THEN** creation fails with a scope error

### Requirement: Deterministic report order
A report SHALL list rows in one defined order that does not depend on random identifiers or hash seeds. Events SHALL be ordered by the selected date, then financial date, then recording instant, then event id. Rows of one component SHALL follow the component and split order of the event, and the rows of a multi-account component SHALL follow account id. Grouped totals SHALL list groups in a defined key order: day groups by date, currency groups by currency code, purpose groups by the purpose declaration order, and category, counterparty, account and place groups by id, with the absent key first. Identical inputs SHALL give equal reports.

#### Scenario: Rows follow dates, not identifiers
- **WHEN** two events have the same selected date and different financial dates, and a third has an earlier selected date, and their ids sort in the reverse order
- **THEN** the report rows list the earlier selected date first, then the earlier financial date

#### Scenario: Multi-account rows are stable
- **WHEN** one component has movements in three accounts and the report is calculated 50 times
- **THEN** every report has the same row order, sorted by account id, and all reports are equal

#### Scenario: Day groups sort as dates
- **WHEN** rows exist on 9 October and 10 October, and on 9 September and 10 October
- **THEN** day groups list 9 October before 10 October and 9 September before 10 October

#### Scenario: Place groups sort by id
- **WHEN** rows exist at a place with a high id, without a place, and at a place with a low id
- **THEN** place groups list the absent place first, then the low id, then the high id

### Requirement: Report rate coverage and elapsed average
Savings rate SHALL require positive income and no gap that changes an income, expense or refund value. Relative period change SHALL require a positive previous net spending, no such gap in either report, and no report whose period extends past the cutoff. A rate gap for a row that is not income, expense or refund, and a cash-rate gap, SHALL NOT block either percentage. Average daily spending SHALL divide net spending by the days from the period start through the earlier of the period end and the cutoff, and SHALL be absent when no day of the period has elapsed. `FinancialReport.flowTotalsComplete` SHALL state whether every income, expense and refund row has a known value and every selected undated event contributes no such row.

#### Scenario: Unrelated gaps do not hide the savings rate
- **WHEN** income is 1000, net spending is 400, and an unrated transfer principal row in another currency also exists
- **THEN** savings rate is 0.60 and the report keeps its rate gap

#### Scenario: Unknown expense value hides the savings rate
- **WHEN** an expense row has no reporting rate
- **THEN** savings rate is absent and `flowTotalsComplete` is false

#### Scenario: Period in progress
- **WHEN** the period is 1 to 31 October, the cutoff is 10 October and 100 was spent
- **THEN** average daily spending is 10
- **AND** the report keeps the future-period gap

#### Scenario: No elapsed day
- **WHEN** the cutoff is before the period start
- **THEN** average daily spending is absent and no division by zero occurs

#### Scenario: Growth with a complete report
- **WHEN** aligned periods have spending 100 and 120 and no gap changes a flow value
- **THEN** change is 20 and relative change is 0.20

### Requirement: Aligned period comparison
A comparison SHALL require the same selection, date basis and reporting currency, and SHALL require the previous period to end before the current period starts. Unequal period lengths SHALL be allowed and `sameDuration` SHALL state whether the lengths are equal. Comparison gap ids SHALL name their side with the prefix `previous:` or `current:`.

#### Scenario: Swapped or overlapping periods
- **WHEN** the previous report starts after the current report starts, or the periods share a day
- **THEN** the comparison fails with an invalid value and returns no change

#### Scenario: Gap side
- **WHEN** only the previous report has a missing EUR rate
- **THEN** the comparison gap is `previous:report-rate:EUR` and no `current:` gap exists

### Requirement: Report group coverage
A report group SHALL state how many of its rows have an unknown reporting value and how many have an unknown cash side. A group total SHALL NOT be shown as complete when either count is positive.

#### Scenario: Group with an unrated currency
- **WHEN** every row of a Groceries group is in a currency without a reporting rate
- **THEN** the group expenses total is 0 and `unknownValueRows` equals the row count

#### Scenario: Complete group
- **WHEN** every row of a group has known values
- **THEN** both counts are 0

### Requirement: Report drill-down sources
Drill-down SHALL list the selected source of each report row as component, optional split, original amount and the exact selected share. The sum of the selected amounts of the sources SHALL equal the report total in the original currency of the component. A split or a context share SHALL NOT expose the whole component amount.

#### Scenario: Split selection
- **WHEN** a component of 100 has a 40 and a 60 split and the report selects the 40 split category
- **THEN** drill-down lists one source with the split and original amount 40
- **AND** the selected amount equals the report expense in the same currency

#### Scenario: Context share
- **WHEN** a context links half of an event and the report selects that context
- **THEN** each source of the event has share 1/2

### Requirement: Query-scoped report associations
Report validation SHALL check a tag link only when its tag is selected, and a context link only when its context is selected. It SHALL still require unique ids and the report space for all supplied links. A link that the query does not select SHALL NOT make a report fail. A selected link with a missing target event, component or split SHALL fail the report as a missing reference. When several selected links are invalid, the error SHALL come from the link with the lowest event id.

#### Scenario: Unselected broken link
- **WHEN** a context link refers to an event that is not in the ledger and the query selects no context
- **THEN** the report is calculated

#### Scenario: Selected broken link
- **WHEN** the query selects a context whose link refers to a missing event
- **THEN** the report fails with a missing reference

#### Scenario: Deterministic error
- **WHEN** a selected context has one link to a missing event and one apportioned link above its cap, on events with different ids
- **THEN** the error is the same in every run and comes from the lower event id

### Requirement: Trashed report selections
A report SHALL reject a selected tag or context whose own record has no financial effect. It SHALL ignore a context link that has no financial effect.

#### Scenario: Selecting a trashed context
- **WHEN** the query selects a context in the trashed state
- **THEN** the report fails with an invalid state and returns no rows

#### Scenario: Selecting a trashed tag
- **WHEN** the query selects a tag in the trashed state
- **THEN** the report fails with an invalid state

### Requirement: Per-currency context apportionment
An apportioned context share SHALL be capped by the sum of the event components in the currency of the share, and SHALL scale only components in that currency. A component whose currency has no share from the selected contexts SHALL get factor zero unless a full reference selects the event. An event with components in several currencies SHALL NOT fail a report.

#### Scenario: Mixed-currency event
- **WHEN** an event has an EUR expense 100 and a USD fee 10, and a context links an EUR share of 30
- **THEN** the report for that context shows 30 EUR of the expense, and the USD fee has factor zero
- **AND** the report is calculated

#### Scenario: Share above the currency cap
- **WHEN** an EUR share of 120 is linked to that event
- **THEN** the report fails with an out-of-range error for context shares

### Requirement: Bounded report cost
Report validation, row selection and ledger component lookup SHALL use indexes built once per read. Their cost SHALL grow linearly with events, links and rows, and report calculation SHALL stop when its task is cancelled.

#### Scenario: Large report
- **WHEN** a report reads 20000 events with a tag link on each and selects one tag
- **THEN** the report completes within the test time limit

#### Scenario: Cancelled report
- **WHEN** the task is cancelled during a report calculation
- **THEN** the calculation throws cancellation and returns no partial report

### Requirement: Exact report totals fail closed
Report totals SHALL stay exact rationals. When the exact sum of rows exceeds the 4096-digit rational bound, the report SHALL fail with `outOfRange("rational representation")` and SHALL NOT return a partial or rounded report.

#### Scenario: Totals beyond the digit bound
- **WHEN** a report sums rows with so many distinct rational denominators that the exact total exceeds 4096 digits
- **THEN** the report fails with an out-of-range error for the rational representation and returns no value

### Requirement: Same-day cash retention order
Cash retention SHALL process the effective movements of one financial day in a fixed order that does not depend on data-entry time: first every receipt movement of all events of that day, then every principal transfer of that day, then every spending movement of that day. Within one class the order SHALL be the recorded time, then the stable identifier bytes. A same-day receipt is available to a same-day spend with age zero. The result MUST be equal for any entry order of the same financial facts.

#### Scenario: Spend entered before income
- **WHEN** income 100 and expense 60 have the same financial day, the expense has the earlier recorded time, and the unit has an opening of 0 on an earlier day
- **THEN** the expense consumes the income lot with age 0 days
- **AND** the known consumed amount is 60, the unknown consumed amount is 0, the retained amount is 40 and there is no gap

#### Scenario: Entry order does not matter
- **WHEN** the same two events are recorded in the opposite order, or with equal recorded times
- **THEN** the summaries, consumed lots, deficits and gaps are equal to the first case

#### Scenario: Transfer between receipt and spend
- **WHEN** on one day unit A receives income 100, transfers 100 to unit B, and unit B spends 60
- **THEN** the spend on unit B consumes the income lot with age 0 days, whatever the recorded times are

### Requirement: Window-bound cash retention replay
Cash retention SHALL replay events that affect balances up to the end of the requested window. It SHALL exclude imported agent history. The cutoff only bounds the window and the read freshness. Remaining lots, retained amounts, deficits and gaps SHALL describe the balance at the end of the window, and the result MUST retain the window. An opening dated after the window end is not applied and gives the gap "opening after window end".

#### Scenario: Window before the cutoff
- **WHEN** the window is January, the cutoff is in December, and a 30-unit expense is dated in November
- **THEN** the retained amount and the deficits are those at the end of January and do not include the November expense

### Requirement: Participating cash units
Cash retention SHALL replay a unit only when the unit and its account have financial effect and the account is a liquid funding account other than a credit account. A unit of a trashed record, or of an account that is not liquid funding such as a credit account, MUST add no queue, summary, deficit or gap. A movement of such a unit MUST NOT consume or receive a lot. A principal transfer to such a unit leaves the cash system, and a principal transfer from such a unit enters with unknown origin. An archived record keeps its financial effect.

#### Scenario: Credit account spending
- **WHEN** an expense of 40 is recorded on a credit account unit and the ledger has no other unit
- **THEN** the result has no summary, no deficit and no unmatched spending gap

#### Scenario: Trashed unit
- **WHEN** a unit is trashed
- **THEN** it adds no gap, queue or summary

#### Scenario: Archived event
- **WHEN** an archived income event and a trashed income event have the same amount
- **THEN** only the archived event creates a lot

### Requirement: Window-scoped cash retention gaps
Gaps about unknown origin SHALL describe the measured result only. The gap "unknown consumption origin" MUST be added only for a consumption inside the window with a spending purpose. Origin information of an opening, a receipt or a transfer stays typed in the lots and does not add its own gap. The gap "missing opening" MUST be added for a unit that has an eligible consumption, and for a participating unit without an opening anchor that ends the replay with a positive lot or a deficit, because its retained balance lacks the unknown opening balance. Open deficits, opening deficits, openings after the window end and unavailable transfer allocations are balance facts and SHALL stay as gaps whatever the window and purposes are.

#### Scenario: Known February window
- **WHEN** an opening of 100 is followed by a January receipt and a February spend that matches the receipt
- **THEN** the February window result has no gaps

#### Scenario: Unknown consumption outside the window
- **WHEN** an unknown-origin lot is consumed in January and the window is February
- **THEN** there is no gap for that January consumption

### Requirement: Unmatched spending amount
Cash retention SHALL keep spending that finds no lot separate from consumption of lots with unknown origin. A consumption without a matching lot SHALL have the origin unmatched spending, and every currency summary MUST show its eligible amount in a separate unmatched consumed quantity. Unknown consumed SHALL contain only lots with an unknown opening or an unknown receipt origin. The gap "unmatched consumption" with the movement identifier MUST remain when a later receipt clears the deficit.

#### Scenario: Deficit cleared by a later receipt
- **WHEN** a unit has no opening, a spend of 50 on January 3 and a receipt of 200 on January 10
- **THEN** the summary has unmatched consumed 50, unknown consumed 0, no deficit and retained 150
- **AND** the gaps include "unmatched consumption" for the spend movement

#### Scenario: Unknown opening
- **WHEN** an opening of 100 has unknown origin and 60 is spent
- **THEN** unknown consumed is 60 and unmatched consumed is 0

### Requirement: Reviewed transfer allocation
A principal transfer SHALL bridge lot ages automatically only when it has exactly one outgoing and one incoming movement in a currency group. A transfer with more than one outgoing or more than one incoming movement in a group MUST need a complete reviewed allocation, or its ages remain unknown with the gap "unavailable transfer origin allocation". With a complete reviewed allocation, each incoming movement SHALL receive its weight share of every lot taken from the outgoing movements, so the result MUST NOT depend on movement identifiers. A reviewed weight that no replayed transfer uses, because its event is trashed, after the window end or one-sided, MUST add the gap "unused transfer weight" with the movement identifier. A weight for a movement that is not a principal movement MUST still fail as invalid input.

#### Scenario: Two destinations
- **WHEN** one outgoing movement of 100 splits into two incoming movements of 50 and no weights are given
- **THEN** the consumed amounts from the destinations have unknown age and the gap "unavailable transfer origin allocation" is present
- **AND** the same transfer with a complete reviewed allocation has known ages and no such gap

#### Scenario: Unused weight
- **WHEN** a reviewed weight names a principal movement of a trashed transfer event
- **THEN** the result has the gap "unused transfer weight" for that movement

#### Scenario: Single leg
- **WHEN** a transfer has one outgoing and one incoming movement
- **THEN** ages bridge without a reviewed allocation

### Requirement: Cash retention purposes
A cash retention request SHALL contain at least one receipt purpose and at least one spending purpose, and MUST NOT contain transfer principal. A request with an empty purpose set MUST fail as an invalid value named "cash retention policy". A purpose MAY be in both sets, such as interest.

#### Scenario: Empty spending purposes
- **WHEN** a request is built with an empty spending purpose set
- **THEN** it fails as an invalid value named "cash retention policy"

#### Scenario: Empty receipt purposes
- **WHEN** a request is built with an empty receipt purpose set
- **THEN** it fails the same way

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

### Requirement: Deterministic same-day order
Financial dates have no time of day, so Core SHALL define one order for items on the same date. In a holding, corporate actions apply first to the quantity held at the start of the day, then movements apply with increases (acquisition, transfer in) before decreases (disposal, transfer out). In a cost history, buys apply before sells. Record ID MUST be only the last tiebreak inside one group. More than one quantity-changing corporate action (split, conversion or quantity adjustment) for one position on one date MUST fail, because their order changes the result.

#### Scenario: Same-day buy and sell in either ID order
- **WHEN** a position with quantity 0 has an acquisition of 5 and a disposal of 5 on one date
- **THEN** the holding quantity is 0 for both ID orders of the two movements and no oversale fails

#### Scenario: Same-day sell sorts before buy in cost history
- **WHEN** a sell trade of 2 and a buy trade of 3 with lots are dated the same day and the sell ID sorts first
- **THEN** the history succeeds and the sell draws from the lot of the same-day buy

#### Scenario: Action before movement
- **WHEN** a position holds 2 and a 2-for-1 split and an acquisition of 3 share one date
- **THEN** the holding quantity is 7

#### Scenario: Two quantity-changing actions on one date
- **WHEN** a split and a quantity adjustment for one position share one date
- **THEN** evaluation fails as an invalid value and returns no quantity

### Requirement: Position-bound corporate actions and per-unit distributions
A quantity adjustment SHALL name the one position it changes, and a holding or cost history MUST ignore a quantity adjustment for another position. Splits and conversions apply a ratio to every position of the asset. A distribution SHALL be an amount per unit. A holding SHALL report each distribution as a dated exact value equal to the quantity held at the start of that day times ownership times the per-unit amount, and MUST report none when that quantity is zero.

#### Scenario: Two positions of one asset
- **WHEN** positions A and B hold 5 units each and a quantity adjustment names A and decreases 1
- **THEN** A holds 4 and B holds 5

#### Scenario: Distribution scaled by quantity and ownership
- **WHEN** a position with quantity 10 and ownership 0.5 meets a distribution of 0.40 per unit
- **THEN** the holding reports one dated distribution of 2

#### Scenario: Zero quantity and same-day acquisition
- **WHEN** a distribution falls on a date when the position holds 0 at the start of the day and an acquisition of 5 happens that day
- **THEN** the holding reports no distribution

### Requirement: Holding basis through movements
A holding SHALL accept a supplied movement cost only as a non-negative money amount in the single cost currency of the position, and MUST fail with a currency mismatch or invalid value otherwise. A disposal or transfer out that brings the quantity to zero SHALL remove the whole basis and MUST NOT report a missing-cost gap. A supplied cost that differs from the known basis at that point MUST fail. When a decrease has no supplied cost, a position with the average policy SHALL reduce its known basis pro rata. Under another policy the basis stays unknown with a gap, because lot data is not part of the holding. A holding SHALL report its basis at the evaluation date as the current basis.

#### Scenario: Full disposal
- **WHEN** a position with quantity 4 and basis 100 has a disposal of 4 and no supplied cost
- **THEN** the quantity is 0, the current basis is 0 and there is no gap

#### Scenario: Full disposal with a different cost
- **WHEN** the same disposal supplies cost 60
- **THEN** evaluation fails as an invalid value

#### Scenario: Average policy without supplied cost
- **WHEN** a position with the average policy, quantity 4 and basis 100 has a disposal of 1 and no supplied cost
- **THEN** the current basis is 75

#### Scenario: FIFO policy without supplied cost
- **WHEN** a position with the FIFO policy, quantity 4 and basis 100 has a disposal of 1 and no supplied cost
- **THEN** the current basis is unknown and the gap "movement cost not supplied" is reported

#### Scenario: Cost of another currency or unit
- **WHEN** a movement cost is in EUR for a position with USD basis, or has a scalar unit
- **THEN** evaluation fails and returns no holding

### Requirement: Quantity adjustment basis treatment
A quantity adjustment decrease SHALL use an explicit basis treatment (preserve, fraction, replacement or unknown). A missing treatment MUST leave the basis unknown with the gap "unknown adjustment basis". A quantity adjustment increase SHALL add its supplied cost to the known basis, and on an empty position it SHALL adopt that cost as the basis. A movement MUST be an acquisition, disposal, transfer in or transfer out; a quantity change from a corporate event uses a quantity adjustment action.

#### Scenario: Reverse split as adjustment
- **WHEN** a position with quantity 9 and basis 90 has a quantity adjustment decrease of 6 with the preserve treatment
- **THEN** the quantity is 3 and the current basis is 90

#### Scenario: Decrease without treatment
- **WHEN** the same adjustment has no basis treatment
- **THEN** the quantity is 3, the current basis is unknown and the gap "unknown adjustment basis" is reported

#### Scenario: Increase on an empty position
- **WHEN** a position with quantity 0 and unknown basis has a quantity adjustment increase of 2 with cost 30
- **THEN** the quantity is 2 and the current basis is 30

### Requirement: Exact corporate action ratios
A split or conversion ratio SHALL be an exact decimal, and the resulting quantity MUST be exactly representable or the evaluation fails with a precision loss. A reverse split whose ratio is not a finite decimal SHALL be recorded as a quantity adjustment with an explicit basis treatment.

#### Scenario: Ratio that cannot be exact
- **WHEN** a position with quantity 9 meets a split with ratio 0.33333333333333333333333333333333333333 (38 digits)
- **THEN** evaluation fails with a precision loss and returns no rounded quantity

#### Scenario: Terminating ratio
- **WHEN** a position with quantity 3 meets a split with ratio 0.5
- **THEN** the quantity is 1.5 and total basis is unchanged

### Requirement: Validated holding side inputs
Each supplied movement cost, adjustment cost and basis treatment of a holding input MUST match an effective record of the right kind in the same input: a movement for a movement cost, a quantity adjustment increase of the same position for an adjustment cost, and a conversion or a quantity adjustment decrease of the same position for a basis treatment. A key that matches none MUST fail as an invalid value. The supplied values SHALL be part of the captured input evidence. Owner and date checks of movements SHALL apply only to movements with financial effect, so a trashed stray movement does not fail an evaluation.

#### Scenario: Mis-keyed movement cost
- **WHEN** a movement cost is keyed by an ID that is not a movement of the input
- **THEN** evaluation fails as an invalid value

#### Scenario: Changed cost changes evidence
- **WHEN** two evaluations differ only in a supplied movement cost
- **THEN** their captured inputs differ

#### Scenario: Trashed movement before the anchor
- **WHEN** a trashed movement is dated before the position anchor
- **THEN** the holding evaluation succeeds and ignores it

### Requirement: Asset quantity precision
An asset definition SHALL state a quantity precision from 0 through 38 decimal places. A holding input SHALL carry the definition of its position asset. The opening quantity, every movement quantity, every quantity adjustment amount and the final quantity MUST have no more decimal places than that precision, otherwise evaluation fails as out of range. The final quantity is checked only when no conversion changed the asset, because the target asset definition is not part of the input.

#### Scenario: Whole-unit asset
- **WHEN** an asset with precision 0 receives an acquisition of 0.5
- **THEN** evaluation fails as out of range

#### Scenario: Fractional asset
- **WHEN** an asset with precision 2 receives an acquisition of 0.25
- **THEN** the holding quantity includes 0.25

#### Scenario: Split result below the precision
- **WHEN** a position of 3 units with precision 0 meets a split with ratio 1.5
- **THEN** evaluation fails as out of range because the result 4.5 has one decimal place

#### Scenario: Precision above the limit
- **WHEN** an asset definition states precision 39
- **THEN** creation fails as out of range

### Requirement: Validated cash links and reconciliation
When a movement states a cash event, the holding input SHALL contain that event, the event MUST have financial effect and the date of the movement, and its cash movements MUST point outward for an acquisition and inward for a disposal. A transfer MUST NOT state a cash event. When a position states an account, the principal and fee cash movements of its trades and movements MUST belong to that account, found through supplied account units. A reconciliation check SHALL fail with a conflict when a holding and a cost history of the same position at the same date report different quantities.

#### Scenario: Missing cash event
- **WHEN** an acquisition states a cash event that is not in the input
- **THEN** evaluation fails with a missing reference

#### Scenario: Cash on another account
- **WHEN** a position states account A and the principal cash movement of its buy trade belongs to account B
- **THEN** the cost history fails as an invalid value

#### Scenario: Holding and history disagree
- **WHEN** the holding quantity is 3 and the cost history inventory quantity is 2 at the same date
- **THEN** the reconciliation fails with a conflict

### Requirement: Captured account movements
The retained input evidence of an event calculation SHALL include each account movement of the event with its revision and amount, because those movements decide settlement and trade checks.

#### Scenario: Movement revision changes evidence
- **WHEN** an account movement of an event changes revision or amount
- **THEN** the captured inputs of the calculation differ

### Requirement: Cost history record validity
A cost history SHALL use one inventory currency, taken from effective lots, effective trades and the position cost, independent of array order and ignoring trashed records. Records with more than one currency MUST fail with a currency mismatch. A cutoff before the position anchor MUST fail as out of range. Acquisition, trade cash and disposal checks SHALL apply only to records dated on or before the cutoff. An effective lot linked to a trashed buy trade MUST fail as an invalid value. When any lot of a buy trade has a known cost, the sum of known costs MUST NOT exceed gross plus fees, and it MUST equal that total when all lot costs are known. At the anchor, known opening lot costs MUST NOT exceed a known position cost and, when all are known, MUST equal it. Several actual disposal rows for one lot and trade SHALL be summed before they are compared with the policy allocation.

#### Scenario: Trashed lot in another currency
- **WHEN** a trashed EUR lot is listed before live USD lots
- **THEN** the history succeeds in USD for any order of the lots

#### Scenario: Live lots in two currencies
- **WHEN** two effective lots have costs in USD and EUR
- **THEN** the history fails with a currency mismatch

#### Scenario: Future incomplete trade
- **WHEN** a buy trade dated after the cutoff has no lots
- **THEN** an evaluation at the earlier cutoff succeeds

#### Scenario: Cutoff before the anchor
- **WHEN** the cutoff precedes the position anchor
- **THEN** the history fails as out of range, not as a conflict

#### Scenario: Lot of a trashed trade
- **WHEN** an active post-anchor lot is linked to a trashed buy trade
- **THEN** the history fails as an invalid value and does not drop the lot

#### Scenario: Known costs above trade cost
- **WHEN** a buy trade has gross 100 and fee 1, and its two lots have costs 70 and 40 and an unknown cost
- **THEN** the history fails as an invalid value
- **AND** known costs 50 and 20 plus an unknown cost pass and report the gap "unknown retained cost basis"

#### Scenario: Opening cost mismatch
- **WHEN** a position with quantity 3 and cost 100 has an opening lot of quantity 3 with cost 250
- **THEN** the history fails as an invalid value

#### Scenario: Split actual disposal rows
- **WHEN** two actual disposal rows of 2 and 3 name one lot for one FIFO sale of 5
- **THEN** the history succeeds with one allocation of 5

### Requirement: Cost history corporate action chain
Every effective corporate action dated on or before the cutoff MUST lie on the conversion chain that starts at the initial asset of the cost history, otherwise the history fails as an invalid value. A conversion or quantity adjustment applied while the inventory holds no positive quantity SHALL be skipped, and a conversion SHALL still move the tracked asset. A quantity adjustment for another position MUST be ignored. Reviewed replacement lots MUST have an acquisition date on or before the action date, and a replacement lot with the ID of an original lot MUST keep its acquisition date. A reviewed lot adjustment for a split or distribution MUST fail, and so MUST an adjustment for a trashed action.

#### Scenario: Action on an unrelated asset
- **WHEN** an effective split names an asset that is not on the chain of the initial asset
- **THEN** the history fails as an invalid value

#### Scenario: Conversion before any lot
- **WHEN** a conversion from asset A to asset B is dated before any lot exists and a split of B follows after the first lot
- **THEN** the history succeeds, skips the conversion for quantity and applies the split

#### Scenario: Replacement lot with a later acquisition date
- **WHEN** a reviewed replacement lot is acquired after the action date
- **THEN** the history fails as an invalid value

#### Scenario: Reviewed lots for a split
- **WHEN** a reviewed lot adjustment names a split action
- **THEN** the history fails as an invalid value

### Requirement: One disposal per trade
A sell trade MUST NOT be disposed twice against one inventory. A disposal of a trade that the inventory evidence already contains MUST fail as an invalid value.

#### Scenario: Replay of a disposed trade
- **WHEN** the inventory returned by a disposal is used for the same sell trade again
- **THEN** the second disposal fails as an invalid value and the quantity is not removed twice

### Requirement: Average disposal with an unknown lot cost
When an unknown lot cost makes the average cost undefined, a disposal SHALL report an unknown disposed basis and an unknown realized gain. Lots that the disposal did not touch MUST keep their known cost. Lots that the disposal touched have an unknown cost.

#### Scenario: Untouched lot keeps its cost
- **WHEN** lots A (10 units, cost 100), B (5 units, unknown cost) and C (4 units, cost 40) are acquired in that order and 4 units are sold with the average policy
- **THEN** the disposed basis and realized gain are unknown
- **AND** lot C keeps cost 40 and lots A and B have unknown cost

### Requirement: Net worth identity coverage
An economic identity that resolved to a value in any of its representations MUST be part of the known total and MUST NOT be reported as missing.

#### Scenario: Resolved and unresolved representation
- **WHEN** identity "card" has a signed cash position with unknown value and a liability position of 30
- **THEN** the known total is -30
- **AND** no gap names "card"

### Requirement: Allocation coverage
A portfolio allocation SHALL return no weights and a gap when a target asset has no supplied valuation, or when the caller lists a held asset that has no price. The engine MUST NOT report such an asset as a zero-value line.

#### Scenario: Unpriced target asset
- **WHEN** targets X 0.5 and Y 0.5 are set and only X has a valuation of 100
- **THEN** the allocation has no value and a gap names the missing valuation of Y

#### Scenario: Listed unpriced holding
- **WHEN** a priced asset X has target 1 and the caller lists unpriced holding Z
- **THEN** the allocation has no value and a gap names Z

### Requirement: Converted holding follows its new asset
A holding SHALL follow the corporate actions of its asset and, after each effective conversion, the actions of the target asset that are dated after that conversion. After a conversion, the quotes and the quote policy of the target asset SHALL value the holding. When the catalog does not hold the target asset, the chain ends there and the holding reports a missing price. The replay that gives each accepted sale its cost SHALL follow the same chain, so a sale after a conversion uses the actions of the asset that the holding then holds.

#### Scenario: Split of the target after a conversion
- **WHEN** 3 units of A convert to B at ratio 2 on day 2, and B has splits of ratio 5 on day 1 and on day 3
- **THEN** the holding has 30 units of B, the split of day 1 is not applied, and a quote of B values the holding

#### Scenario: Target outside the catalog
- **WHEN** a conversion names a target asset that the catalog does not hold
- **THEN** the quantity follows the conversion ratio and the valuation reports a missing price

### Requirement: Zero-quantity valuation
A holding whose quantity times ownership is zero SHALL value to exactly zero in the reporting currency without a quote and without a price gap. A zero valuation retains no quote.

#### Scenario: Closed position without a quote
- **WHEN** a holding has quantity 0 and no fresh quote exists
- **THEN** the valuation is zero and complete with no gap

#### Scenario: Zero ownership
- **WHEN** a holding has quantity 5 and ownership 0
- **THEN** the valuation is zero and complete with no gap

#### Scenario: Orphan opening cost
- **WHEN** a position has quantity 0 and cost 50 and a later acquisition supplies cost 30
- **THEN** the current basis after the acquisition is 30

### Requirement: Stable entity tags

Every `DomainEntity` type SHALL declare an explicit static `stableTag`. The tag of a type SHALL equal the declared name of the type, and no two types SHALL share a tag. An entity pointer SHALL keep the tag of its target type, and every order over entity pointers SHALL use the tag, never a name that the runtime derives from the module or the type.

#### Scenario: Order follows the tag

- **WHEN** two entity types have tags that sort in the opposite order of their declared names
- **THEN** pointers to them sort by the tag, in every input permutation, in a calculation basis and in the text of missing-record gaps

#### Scenario: Tags are unique and match the type name

- **WHEN** the tags of all domain entity types are listed
- **THEN** each tag equals its type name and no tag appears twice

### Requirement: Cash retention default spending and neutral movements
The default spending purposes of a cash retention request SHALL be expense, fee and interest. The retained deposit purpose MUST NOT be a default spending purpose, because the cash of a retained deposit left the account with its deposit exposure. Cash retention replay SHALL ignore a movement with a zero amount: it consumes no lot, creates no receipt and creates no unmatched spending.

#### Scenario: Retention after exposure
- **WHEN** a deposit exposure of 500 leaves a unit that holds a dated receipt of 1000, and a later retained deposit of 200 has a zero movement on the same unit
- **THEN** the replay consumes 500 once, at the exposure date
- **AND** the retained deposit adds no consumption and no gap
- **AND** the default request does not contain the retained deposit purpose

### Requirement: Debt, bill and manual tax money entry precision
User-entered money in debt, split-bill and manual tax records SHALL have no more fractional digits than its currency allows. This covers the debt principal, each debt settlement principal, interest, fee and actual amount, the debt payoff minimum and dated fees, the debt opening fees, the split-bill total, each bill share amount and a fixed manual tax amount. A higher-precision amount SHALL fail with precision loss when the record is made. Calculated intermediate values keep exact rationals.

#### Scenario: Sub-minor debt principal
- **WHEN** a debt definition with a principal of 1000.005 USD is made
- **THEN** construction fails with precision loss

#### Scenario: Sub-minor bill amounts
- **WHEN** a split bill total, a bill share amount or a fixed manual tax amount has a third fraction digit in USD
- **THEN** construction fails with precision loss

#### Scenario: Sub-minor settlement and payoff amounts
- **WHEN** a debt settlement principal, interest, fee or actual amount, a payoff minimum, a payoff dated fee or the debt opening fees has a third fraction digit in USD
- **THEN** construction fails with precision loss

#### Scenario: Minor-unit amounts
- **WHEN** the same records are made with two fraction digits in USD
- **THEN** all are accepted unchanged

### Requirement: Deposit received interest validation
A deposit calculation input SHALL carry the ledger events that hold the received interest of its agreement. `DepositEngine.evaluate` MUST validate each received interest link of the agreement against these events before it returns a result. A link MUST name a component of a supplied event that is in the agreement space, has the interest purpose and has financial effect. The financial date of the event that holds the component MUST lie inside the deposit dates, from the opening date to the maturity date, both included. A link to a missing component MUST fail with a missing reference. A link to a component of another purpose or without financial effect MUST fail with an invalid value. A link to a component dated outside the deposit dates MUST fail with an out-of-range error. Received interest links MUST NOT change the scenario amounts.

#### Scenario: Interest inside the deposit dates
- **WHEN** the agreement links an active interest component whose event is dated between opening and maturity
- **THEN** the evaluation succeeds with the same amounts as without the link

#### Scenario: Interest outside the deposit dates
- **WHEN** the linked interest event is dated one day after maturity or one day before opening
- **THEN** the evaluation fails with an out-of-range error

#### Scenario: Link to the wrong component
- **WHEN** a link names a principal component, a trashed interest component or a component that no supplied event holds
- **THEN** the evaluation fails with an invalid value for the first two and a missing reference for the third

### Requirement: Deposit input capture
A deposit result SHALL capture every value that changes it: the opening and maturity dates, the principal, the close-early flag, each cash flow with its date and amount, the rate, interest kind, day count, user tax rate and early withdrawal terms of each term record, and each received interest event with its financial date and amounts. Two evaluations that differ in any of these values MUST NOT share captured inputs.

#### Scenario: Different values give different inputs
- **WHEN** two evaluations differ only in the opening date, the rate, the day count, a cash flow date, a cash flow amount, the close-early flag or the early withdrawal fee
- **THEN** their captured inputs differ

### Requirement: Bounded cost history evaluation

A cost history SHALL keep only lots with remaining quantity in its running and final inventory. A disposal SHALL reuse the unchanged value of every lot that it does not draw from, and only the weighted average policy MAY revalue an untouched lot. The history inventory SHALL NOT carry input revisions, because the calculation context captures every input record of the history. The disposal result of a trade MUST still list each lot that the trade closed, with remaining quantity zero. The cost of an evaluation SHALL grow with the trades and the open lots, not with every lot ever acquired, and results MUST NOT change for a lot that stays open.

#### Scenario: Closed lot leaves the history inventory

- **WHEN** a sell trade disposes the whole quantity of the only lot of a position
- **THEN** the history inventory has no lot
- **AND** the disposal result of that trade lists the lot with remaining quantity zero

#### Scenario: Large first-in first-out history

- **WHEN** a history alternates 400 buys of 2 units and 400 sells of 1.5 units on 800 consecutive days and uses the first-in first-out policy
- **THEN** the evaluation finishes within the test time limit
- **AND** 100 lots with a total quantity of 200 stay in the history inventory
- **AND** the retained cost and the disposed basis add up to the acquisition cost of all 400 buys

#### Scenario: Large weighted average history

- **WHEN** the same history uses the weighted average policy
- **THEN** the evaluation finishes within the test time limit
- **AND** every realized gain equals the value recorded before the change

### Requirement: Bounded context report validation

Validation of the context shares of a report SHALL look up each event of a context link in an index built once per read. Its cost SHALL grow linearly with the events and the links.

#### Scenario: Large context report

- **WHEN** a report reads 2000 events and each event has a link to the selected context, half of them full references and half of them shares of 4 out of 10
- **THEN** the report completes within the test time limit
- **AND** its net spending is exactly 14 for every pair of events

### Requirement: Native debt detail read-only text meets contrast floors
Native debt quantities, opening and repayment dates, and read-only captions SHALL use a readable semantic primary text role and SHALL meet the DESIGN.md normal-text contrast floor. Control tint, financial calculations, hidden projection and owner masking SHALL remain unchanged.

#### Scenario: Light debt remaining principal
- **WHEN** the actual native English light detail displays100EUR remaining principal
- **THEN** the regular value glyphs have at least4.5:1 contrast against their rendered background

#### Scenario: Other read-only debt facts
- **WHEN** the native detail shows interest, fees, overpayment, opening date or repayments
- **THEN** its read-only values and captions use primary text without changing tint or money semantics

#### Scenario: Hidden debt facts
- **WHEN** amounts are hidden
- **THEN** neutral amount placeholders remain readable and raw owner names, values and directions stay hidden

### Requirement: Native quote review retains original and proposed valuation facts
A native manual-price correction SHALL retain the exact original investment owner from its captured trusted read in the prepared review. Before confirmation it SHALL show original and proposed quote amount, original currency, financial date and source, plus the original selected quote and the proposed selection. It SHALL not recover original facts from live data or regenerate the command on retry. Hidden mode SHALL mask sensitive values and names before visible and spoken output.

#### Scenario: An existing selected quote is corrected
- **WHEN** a captured selected manual EUR 20 quote is corrected to EUR 25
- **THEN** confirmation shows EUR 20 as original and EUR 25 as proposed with their dates, manual source and selection context
- **AND** the same quote identity and trusted basis remain captured, original owner facts remain unchanged before acceptance, and no cash, quantity or full cost changes

#### Scenario: A new quote replaces a different selected quote
- **WHEN** a new manual quote is reviewed while a different captured quote is selected
- **THEN** it does not invent an original same-identity quote, and explicitly shows the previously selected quote and proposed selection from the retained source and owner

### Requirement: Native quote submission preserves original preparation time
The native price submission SHALL preserve its immutable command, basis, units, quote observation time and digest through retention and retry. A later dispatch SHALL use its own actual time without changing the original review. No financial write SHALL occur if exact review retention or reconstruction fails.

#### Scenario: Delayed failed Save and relaunch
- **WHEN** a price correction is prepared at one instant and Save is attempted at a later instant but financial persistence fails
- **THEN** reopening the real original review reconstructs the original and proposed quote facts with the preparation instant, original IDs and unchanged cash/quantity

#### Scenario: Exact saved receipt or pending original
- **WHEN** explicit retry finds an exact active receipt or reconstructable pending original
- **THEN** existing commit checks refresh actual authority and reconcile the same original without a second financial application

#### Scenario: Retention acknowledgement lost
- **WHEN** review retention saved but acknowledgement fails
- **THEN** checked original lookup resolves that exact review before dispatch and never creates a replacement review

#### Scenario: Blocked retention or mismatched review
- **WHEN** retention fails before save, a different payload/clock/units exists, or current basis/access differs
- **THEN** dispatch is blocked and accepted source records remain unchanged

### Requirement: Hidden repayment confirmation is neutral
When amounts are hidden, native repayment review SHALL show the same neutral explicit confirmation for both ordinary repayment and overpayment. Its control presence, label and Save eligibility SHALL not disclose whether overpayment credit exists. No hidden repayment SHALL dispatch without this affirmation. Visible mode SHALL preserve the existing explicit overpayment-credit confirmation, and Core SHALL reject unconfirmed overpayment regardless of UI state.

#### Scenario: Ordinary and excess principal are reviewed while hidden
- **WHEN** the person reviews either EUR 70 or EUR 120 principal against an original EUR 100 debt while amounts are hidden
- **THEN** both show the same neutral confirmation and disable Save until affirmed, without disclosing which produces credit
- **AND** after affirmation each uses its exact reviewed source and values, and overpayment credit remains explicitly confirmed in the accepted command

#### Scenario: Visible overpayment requires its existing confirmation
- **WHEN** amounts are shown and a reviewed repayment exceeds remaining principal
- **THEN** the overpayment-credit confirmation remains required before acceptance, and an unconfirmed command cannot bypass the Core guard

### Requirement: Retained manual-price reviews recover only from their exact source
After failed Save and restart, a manual-price review SHALL reconstruct original and proposed quote facts only from a read whose full trusted basis matches the retained review. It SHALL preserve the retained command, operation identity, digest and preparation time. Changed authority/generation, compound or mixed owner payloads and unsupported source changes SHALL reject reconstruction instead of substituting current facts. Accepted receipt reconciliation SHALL remain a separate outcome.

#### Scenario: Failed price correction is reopened
- **GIVEN** a selected EUR 20 quote correction to EUR 25 is retained and its real ledger save fails
- **WHEN** the ledger and review stores reopen without accepted financial changes
- **THEN** recovery shows the exact original EUR 20, proposed EUR 25, source dates/origins/selection and original command identity from the same full basis
- **AND** identical execution accepts the quote once without changing cash, holding quantity or cost

#### Scenario: Source authority or intent changed
- **WHEN** a retained price review is paired with changed store, principal, access or generation, or a compound/mixed owner command
- **THEN** reconstruction is unavailable and cannot grant fresh execution authority or claim current data as the original review

### Requirement: Spending by place

Each report row SHALL carry the place reference of its event, or no place. A report grouped by place SHALL give one group for each referenced place and one group for rows without a place. The group expenses, refunds, and net spending SHALL use the same row flags as the report totals. Net spending is expenses minus refunds, so a refund at a place lowers the net spending of that place. An event excluded from reports SHALL add no row to any place group. The sum of the net spending of all place groups SHALL equal the net spending of the report when every flow row has a known value. A place group SHALL identify the place only by its reference. Two places with the same name SHALL stay separate groups.

#### Scenario: Refund at a place

- **WHEN** a report has a 30 expense and a 10 refund at place A, and a 20 expense without a place
- **THEN** the place A group has expenses 30, refunds 10, and net spending 20
- **AND** the group without a place has net spending 20, and the sum of both groups equals the report net spending of 40

#### Scenario: Excluded event at a place

- **WHEN** an expense event of 15 at place A is excluded from reports, and another expense of 25 at place A is not excluded
- **THEN** the place A group has one row and expenses 25

#### Scenario: Two places with one name

- **WHEN** two places have the same name and different ids, and each has one expense of 10
- **THEN** the report has two place groups, each with expenses 10

### Requirement: Executed immutable snapshots
Calculation snapshots SHALL be created from a validated execution and retain its query, consistent read basis, captured input values and revisions, formula version, result, trace, rounding and coverage. Public callers MUST NOT attach an independently supplied result to an executed snapshot. Snapshot metadata and output currency MUST match the execution. Current-format fixtures SHALL use this same boundary.

#### Scenario: Snapshot retains execution evidence
- **WHEN** a EUR 12 plus EUR 8 execution is saved as a snapshot
- **THEN** the snapshot retains EUR 20 and the exact inputs, steps and basis that produced it
- **AND** later record changes cannot rewrite that historical result

#### Scenario: Snapshot scope is checked
- **WHEN** snapshot metadata belongs to another space or its output money conflicts with the query currency
- **THEN** snapshot construction fails without a valid replacement

### Requirement: Native shopping checkout

Shopping checkout SHALL record one reviewed expense with an explicit amount, account, and date, and SHALL keep the list estimate. A retry SHALL NOT create a second expense. Reversal SHALL trash the expense, keep its reason, and reopen the list. An unknown item price SHALL stay unknown.

#### Scenario: Retry after an unknown outcome

- **WHEN** the checkout save outcome is unknown and the person retries
- **THEN** the ledger holds one expense for that checkout

#### Scenario: Hidden checkout account
- **WHEN** the person hides amounts before or during checkout
- **THEN** the selected account and the menu use the full-book account number and currency for display and speech

#### Scenario: Change the checkout account
- **WHEN** a person changes the checkout account from EUR to JPY or back
- **THEN** the actual amount clears even when the list supplied it
- **AND** changing accounts in the same currency keeps the amount exactly as entered

### Requirement: Native weekend windows

A weekend window SHALL show the recorded expense between its dates in its category, and the remaining amount when it has a budget.

#### Scenario: Window spending

- **WHEN** a window from Saturday through Sunday has a 50.00 budget and 32.00 of groceries are recorded on those days
- **THEN** it shows 32.00 recorded and 18.00 remaining

### Requirement: Native plan discovery and wishlist

The Plans page SHALL show All, Purchases, and Expenses views with search, filters, a summary of active and on-hold plans, and empty states. A purchase plan SHALL have wanted, postponed, removed, and bought wishlist states, and bought SHALL need a confirmed record. Only a purchase decision SHALL set the state bought with no record yet.

#### Scenario: Filtered empty state

- **WHEN** no plan matches the search text
- **THEN** the page says "No matching plans" and offers Clear filters

### Requirement: Native plan scenario counts each plan once
A plan scenario SHALL count each unpaid stage that is not waived on its due date, or on the date that the scenario gives it. A plan with no stage SHALL count its amount still to pay as one payment on its target date. The plan of the scenario SHALL use the option of the scenario, else its selected option. A plan with no amount SHALL add nothing. A missing date or an unknown amount SHALL leave the scenario incomplete.

#### Scenario: Two options without stages
- **WHEN** a plan has no stage, a target date, and options of 500 EUR and 5,000 EUR, and two scenarios differ only in the option
- **THEN** the paths differ by 4,500 EUR from the target date

#### Scenario: No target date
- **WHEN** a plan with an estimate has no stage and no target date
- **THEN** the path leaves the plan out and the scenario is incomplete

### Requirement: Native plan scenario floor currency
A scenario SHALL compare its floor in the reporting currency. A floor in another currency SHALL be converted with the rates of the run day. Without a rate the run SHALL fail with `missingReference("scenario floor rate")` and SHALL show no path.

#### Scenario: Open and save after a currency change
- **WHEN** a person opens a saved 22 USD floor after the plan or reporting currency changes to EUR
- **THEN** the editor SHALL show USD and save the floor in USD with or without a rate
- **AND** an invalid edit SHALL produce no path and SHALL prevent saving

#### Scenario: Reporting currency changed after the floor was saved
- **WHEN** a floor of 22 USD runs with EUR as the reporting currency and a rate of 0.5
- **THEN** the shortfall is measured against 11.00 EUR

### Requirement: Hidden scenario floor
Hidden mode SHALL hide the saved floor and the presence of a shortfall in visible and accessible content.

#### Scenario: Edit a hidden floor
- **WHEN** the person opens the scenario, focuses the floor field and types a new amount
- **THEN** only the new digits appear during input and they disappear when the field loses focus

### Requirement: Native plan status transitions
A draft, active or on-hold plan MAY move to each other status, but to completed only through the completion check. A completed or cancelled plan SHALL move only to active or draft, which is a reopen (`docs/domain-model.md`: "Reopening is explicit"). Each other move, and a move to the current status, SHALL be refused with `invalidState("plan transition")`. A status change SHALL keep payments, funding and links.

#### Scenario: Cancelled plan
- **WHEN** a cancelled plan is moved to on hold or to completed
- **THEN** the move is refused and the plan stays cancelled

#### Scenario: Reopen
- **WHEN** a completed plan is moved to active
- **THEN** the plan is active, its history has the new entry, and its payments are the same

### Requirement: Native plan completion counts each stage
A stage that is not paid in full and not waived SHALL block the completion of its plan. This SHALL also hold when each cost of the plan is optional.

#### Scenario: Waived stage due tomorrow
- **WHEN** a priced plan has a waived stage due tomorrow and another unpaid stage due the next day
- **THEN** the next action and the payment form SHALL select the second stage and skip the waived stage
- **AND** the person cannot link a new payment to the waived stage

#### Scenario: Only optional costs
- **WHEN** a plan has one optional cost and one unpaid stage of 100 EUR that is not refundable
- **THEN** the completion check names that stage and the plan cannot be completed

### Requirement: Missing rate for a plan payment
A missing rate for any counted payment SHALL make the paid total, remaining amount and shortage unavailable. The plans summary SHALL indicate a partial result.

#### Scenario: Only one payment can be converted
- **WHEN** a plan of 100 USD has payments of 25 EUR and 10 USD and no EUR rate
- **THEN** the plan shows no payment total, amount still to pay or shortage and makes no payment suggestion

### Requirement: Plans summary leaves drafts out and names them
The totals of the Plans summary (estimated total, paid, assigned, still to pay, shortage and refundable exposure) SHALL count only the active and on-hold plans of the list. When the list holds draft plans, the summary SHALL say how many drafts it does not count and their estimated amount in the reporting currency. A draft without a price or without a rate SHALL make the drafts amount unavailable; the summary SHALL then give only the count. When the list holds only drafts, the summary SHALL show only the drafts line and no zero totals. Hidden mode SHALL hide the drafts amount.

#### Scenario: Wait 30 days
- **WHEN** a person checks a purchase of 1,200 EUR and chooses Wait 30 days, and no other plan exists
- **THEN** Plans lists the draft and its summary says 1 draft not counted with 1,200 EUR, and shows no estimated total of 0

#### Scenario: Draft without a rate
- **WHEN** the list holds drafts of 5 EUR and 5 USD, the reporting currency is EUR, and no USD rate exists
- **THEN** the summary says 2 drafts not counted with no amount

### Requirement: A purchase bought without a record counts as bought
When a person decides a purchase wait as bought with no record, its plan SHALL count as bought: the estimated total SHALL keep its cost, and its amount still to pay and its shortage SHALL be zero. The Plans row SHALL say "Bought, no record yet", and the plan page SHALL offer Add a record. A record that is added or chosen later SHALL link the plan as bought with that record.

#### Scenario: Bought, no record yet
- **WHEN** a person checks a purchase of 240 EUR, chooses Buy now, and then Bought, no record yet
- **THEN** Plans counts 240 EUR in the estimated total and 0 EUR still to pay, and the row says Bought, no record yet

#### Scenario: Record added later
- **WHEN** the person opens that plan, chooses Add a record, and saves a new expense of 240 EUR
- **THEN** the plan is bought with that record, and the page no longer offers Add a record

### Requirement: Save plan payments and releases with their reserve use
The local stores SHALL commit a plan payment and its reserve use together. The same rule SHALL apply to cancellation with a release. A stale plan revision SHALL block the reserve change.

#### Scenario: Interrupted before or after reserve use
- **WHEN** the process stops between preparing the plan and completing the save
- **THEN** on restart the plan change is visible only if the ledger has the exact command receipt
- **AND** retrying the command changes the reserve once and preserves later edits to the plan

### Requirement: Native inactive plan payments and funding uses
A plan payment or a funding use whose record was removed, or was corrected below the linked total, SHALL stay stored and SHALL count for nothing (owner decision 2026-11-18). The plan page, the plan funding sheet and the cash budget page SHALL show each one as a row with its amount, the date of its record and the reason, and SHALL show no identifier. While a plan has such a payment, its amount still to pay and its shortage SHALL be unavailable and its stage SHALL NOT show as paid by it.

#### Scenario: Linked record removed
- **WHEN** a record of 300 EUR that pays a stage of a plan is moved to Trash
- **THEN** the plan shows 0 EUR paid, no amount still to pay, the stage as not paid, and a row "Payment not counted" with 300 EUR, the record date and the reason

#### Scenario: Budget use of a removed record
- **WHEN** a record that a cash budget use names is moved to Trash
- **THEN** the period shows a row "Spending not counted" with the amount of the use, and the money stays assigned

### Requirement: Native investment trade reversal

A trade SHALL be reversible with a reason through one reviewed command that removes its holding effect and its cash record. The reversal SHALL be refused when the holding without the trade is invalid.

#### Scenario: Reverse a buy

- **WHEN** the person reverses a buy of 2 units with the reason "Duplicate entry"
- **THEN** the position quantity drops by 2, the cash record is in Trash, and the trade history shows the trade as reversed with its reason

### Requirement: Debt and Repayment native input completion preserves financial authority

The native Debt and Repayment editors SHALL expose one localized Done confirmation action only while their existing input focus is active. The whole native target SHALL be at least44 by44 points, enabled, hittable and show its complete label. Done SHALL clear only existing focus, dismiss the keyboard and disappear without saving, changing raw values or granting hidden-value access. These editors SHALL NOT contribute a keyboard toolbar host.

#### Scenario: Focus completion keeps the original financial journey

- **WHEN** a person finishes focused input in the selected editor
- **THEN** one native Done activation ends focus while the unfinished editor and exact raw input remain
- **AND** original inline/footer commands, labels, IDs, eligibility, single-dispatch authority, Cancel and failure states remain unchanged
- **AND** Debt raw principal, Repayment review/confirmation and unknown-outcome recovery remain available under their original predicates
- **AND** existing hidden-value projections and typed-permission revocation remain unchanged
- **AND** the complete original financial/relaunch/recovery assertions and empty SDK runtime-warning array are required for qualification

#### Scenario: Inactive focus and retained failure

- **WHEN** input focus is inactive, a review is retained, or an outcome is failed or unknown
- **THEN** no input Done or keyboard toolbar is contributed without active focus
- **AND** the original financial Review, Save, Retry and cancellation restrictions remain authoritative without a new dispatch or discarded intent
- **AND** complete native labels and targets must remain usable without a font cap or warning waiver

#### Scenario: Existing complete journeys explicitly qualify Done

- **WHEN** the original Debt creation or Repayment journey has real focused principal input before its original Save or Review
- **THEN** it captures the original Done bar and synthetic foreground window, checks one complete Done label and a clear enabled44-by44 target, and activates Done exactly once
- **AND** the keyboard and input Done disappear while exact raw100 or70 and the unfinished editor remain, without a review or saved acknowledgement
- **AND** the complete original cash, principal, settlement and relaunch assertions continue without a timeout, route, injection or oracle change
- **AND** this added coverage does not convert the earlier journey pass into observed Done geometry or a new red result

### Requirement: Durable native personal debt owners

The local financial ledger SHALL retain typed personal debt owners with exact
original principal and currency, owed or receivable direction, explicit opened
date, effective terms and accrual policy. Creating or correcting a debt is
noncash and SHALL NOT manufacture account movements.

#### Scenario: Noncash personal debt creation and restart
- **WHEN** a person with cash EUR 500 saves an interest-free owed debt with principal EUR 100 and an explicit opened date
- **THEN** restart shows that original principal, direction and date, the Core debt position is EUR 100, and cash remains EUR 500
- **AND** an identical original command retry returns the original receipt without another owner

#### Scenario: Source correction and changed authority
- **WHEN** a debt correction or repayment review names a stale owner revision or a changed store, principal, access revision or space
- **THEN** acceptance rejects that review without changing debt or cash, and the original entered values remain available for explicit correction

### Requirement: Personal debt records persist atomically and restore safely

The ledger SHALL persist debt and settlement records in the same atomic
financial snapshot, active command journal and revision history as their linked
actuals. Current-format archive and private restore SHALL preserve these records
and remap their typed references without activating original execution
authority.

#### Scenario: Debt records in the snapshot and restore

- **WHEN** a personal debt and its linked actuals are saved, and later archived and restored privately
- **THEN** they share one atomic financial snapshot, active command journal and revision history
- **AND** the restore remaps their typed references without activating original execution authority

### Requirement: Reviewed native personal debt repayments

A personal debt repayment SHALL retain an explicit financial date, current
active account unit, original principal, interest and fee portions and any
accepted conversion evidence. Acceptance SHALL atomically save the linked actual
cash event and dated settlement under one immutable operation identity and
captured full calculation basis.

#### Scenario: Principal repayment and original receipt recovery
- **WHEN** an owed debt with principal EUR 100 is reviewed for a EUR 70 principal repayment from cash EUR 500, and acknowledgement is lost after acceptance
- **THEN** restart shows cash EUR 430, remaining principal EUR 30 and one linked EUR 70 dated settlement, and retry of the original review returns its original receipt
- **AND** a changed payload under that original operation identity is rejected

#### Scenario: Save failure and linked actual correction
- **WHEN** storage fails before saving, or a linked repayment actual is edited or removed without a reviewed matching settlement replacement
- **THEN** the accepted debt and cash remain unchanged, entered repayment fields remain available, and no dangling effective settlement is retained

### Requirement: Personal debt repayment effects come from Core

Core DebtEngine SHALL derive the remaining principal and overpayment credit;
native UI SHALL NOT calculate authoritative financial effects. Principal
payments SHALL NOT become consumed expense. User-entered debt terms SHALL NOT
imply lender payment authority.

#### Scenario: Explicit overpayment credit
- **WHEN** that debt is next reviewed for a EUR 40 principal payment
- **THEN** the review shows remaining principal EUR 0 and credit EUR 10 from the Core calculation and requires explicit overpayment confirmation before acceptance
- **AND** accepted restart shows cash EUR 390 and exactly two linked settlements, while missing confirmation changes neither cash nor debt

### Requirement: Native personal debt routes and private review

Capital SHALL expose New debt, saved debt detail, chronological settlement
history and reviewed repayment commands. Amount fields SHALL use the strict
localized money boundary with explicit original currency. Hidden presentation
SHALL mask retained money and direction facts; active replacement typing may
show only that field's typed digits.

The New debt form SHALL ask for a name, an amount, a date and who owes. It SHALL
start with a debt that the person owes, in the reporting currency, with no
interest. All other terms SHALL be in one closed row, More details. The row SHALL
open by itself when the debt already has such a term or has no currency. A debt
SHALL be the only record of money that the person owes; no form creates a
separate liability. Save SHALL stay at the bottom of the form while the person
types, and it SHALL be off until the entry is complete. Save SHALL NOT cover the
field that has the focus. At an accessibility text size, Save SHALL be the last
row of the form.

Debt detail SHALL have the name of the debt as its title. It SHALL start with the
amount left to repay, and its label SHALL say when another person owes the money.
Below the amount, the detail SHALL show the repaid principal of the borrowed
principal and the course of the debt as stairs: a solid step for each recorded
settlement, a striped step for each planned payment, and a bead on the step of
today. A selected step SHALL show its date and the amount left, and a planned step
SHALL also have the word Planned. The month in which the debt ends SHALL have the
word Planned and its basis, the minimum payment. The course SHALL be one element
for VoiceOver, with an action for each step. A waived amount SHALL lower the stairs and SHALL
NOT count as repaid. The detail SHALL draw planned steps only when the minimum
payments and the dated waivers clear the debt. If they do not, the stairs SHALL
end today, with the date of today below them.
Consecutive monthly payments of one amount SHALL be one row with its dates and
its count. The detail SHALL show the repayments section only when a repayment
exists. The repayment form SHALL show
the amount left to repay today, and the accrued interest of a debt with
interest. Cancel of an unchanged new debt or new
repayment SHALL close the form with no question.

#### Scenario: Debt to a friend
- **WHEN** a person opens New debt, enters a name and an amount, and saves
- **THEN** the debt is owed by the person, has no interest, uses the reporting currency and today, and moves no cash

#### Scenario: First digit of the annual rate
- **WHEN** a person types the first digit of the annual rate in New debt or Edit debt and the entry becomes complete
- **THEN** Save turns on in its place, and the form does not move

#### Scenario: Equal planned payments
- **WHEN** a debt has four monthly payments of EUR 250 and a last payment of EUR 100
- **THEN** the detail shows one row for the four payments and one row for the last payment

#### Scenario: Saved repayment on the course
- **WHEN** the person saves a repayment from debt detail
- **THEN** the stairs go down to the new amount one time after the form closes, and with Reduce Motion they show the new amount with no movement

#### Scenario: Minimum payments that do not clear the debt
- **WHEN** the interest of a debt is more than its minimum payment
- **THEN** the detail shows only the next payment, and the stairs end today with no planned step

#### Scenario: Hidden retained repayment
- **WHEN** a retained repayment form or debt detail is opened while amounts are hidden
- **THEN** raw stored monetary values, principal/interest/fee totals and direction facts are masked in visible and accessible content, while its explicit available commands remain usable

#### Scenario: Correct asset details through its native owner
- **GIVEN** a locally accepted investment holding and current asset owner
- **WHEN** the user opens Edit asset details and reviews the original and proposed name, optional symbol, unit name and quantity precision
- **THEN** the form captures the full current basis, asset revision and original owner, explains that the asset is shared by its holdings, and requires a separate Save asset details action
- **AND** accepted correction and relaunch retain quantity, ownership, full cost, prices and cash without creating another asset
- **AND** incompatible precision preserves input with an explanation; save failure and unknown acknowledgement retain the exact original command, and confirmed discard first abandons its retained review
- **AND** hidden mode shows the retained names with no digit and hides the retained symbols; only actively typed replacement text appears in its focused field

### Requirement: Prepared personal debt repayment cancellation and relaunch

Cancellation of a prepared repayment SHALL use the common guarded
reviewed-command abandonment boundary. Relaunch SHALL reconcile the original
accepted receipt without automatically dispatching a retained review.

#### Scenario: Native debt create repay and relaunch
- **WHEN** a person creates EUR 100 owed debt through Capital, opens its detail and confirms a EUR 70 principal repayment from a real EUR 500 account
- **THEN** the installed application shows exact source account, date and portions before Save, an acknowledged Saved outcome, and after relaunch cash EUR 430, principal EUR 30 and one settlement

### Requirement: Retained investment review facts

The application SHALL reconstruct an investment opening or trade review from its
exact retained command, full trusted calculation basis and original preparation
instant. It SHALL expose the same original owner facts, account, cost policy,
selected lot quantities and Core projection used before interruption.

#### Scenario: Recover original and projected investment facts
- **GIVEN** one retained reviewed opening or trade and its unchanged accepted source
- **WHEN** the person reopens the retained review after interruption
- **THEN** reconstruction preserves the exact command and original preparation instant, displays original and proposed opening facts or projected trade quantity, full basis, gain, cash and explicit selected lots
- **AND** noncash cost and gain retain their exact finite decimal or reduced rational value without cash minor-unit rounding
- **AND** changed authority or generation, incompatible source, extra operations or mismatched unit context rejects the reconstructed review without modifying financial facts

#### Scenario: Recover an exact asset metadata correction separately from valuation
- **GIVEN** one retained asset metadata command and its exact unchanged full source basis
- **WHEN** recovery opens that command
- **THEN** the review retains original and proposed name, symbol, quantity unit and precision and the exact selected price and quote history
- **AND** a price-only correction or new owner remains in its separate review, while a mixed metadata/quote rewrite or changed original source cannot be presented as a metadata correction

### Requirement: Investment review reconstruction keeps original authority

Reconstruction SHALL not mint command, event, movement, trade or lot identities
or grant execution authority. A different current basis, changed source,
compound command or inconsistent retained unit context SHALL not produce a
current review.

#### Scenario: Changed basis does not produce a current review

- **WHEN** the current basis, the source or the retained unit context differs, or the command is compound
- **THEN** no current review is produced
- **AND** reconstruction mints no command, event, movement, trade or lot identity and grants no execution authority

### Requirement: Reviewed corporate actions of a holding

The native boundary SHALL record a stock split, a quantity correction and a received distribution through one reviewed command that keeps the opening, earlier trades and cash as entered. A split SHALL use a finite decimal ratio and keep total basis. A correction SHALL state the quantity at its date, reduce the oldest lots first with exact basis, and make basis unknown when added units have no cost. A distribution SHALL record the exact received cash as income linked to the action, and Trash SHALL NOT remove that cash alone.

#### Scenario: Split with a retained opening

- **WHEN** quantity 10 with basis 100 undergoes a 2-for-1 split
- **THEN** the review and the accepted holding state quantity 20 and basis 100, the opening still states quantity 10, and account balances do not change

#### Scenario: Endless ratio is refused

- **WHEN** the ratio is 1 for 3
- **THEN** the review is refused and no quantity is rounded

#### Scenario: Correction before later trades is refused

- **WHEN** an effective trade is dated after the correction date
- **THEN** the review is refused

### Requirement: Noncash positions and dated valuations

A noncash position is an asset. It SHALL state dated manual valuations with a source, an ownership share, a freshness limit, an inclusion choice and an optional identity of the same economic position. A new valuation SHALL keep every earlier valuation and move no cash. Net worth SHALL count a position from its first valuation, keep a stale value and mark it stale, skip an excluded position, count one economic position once, and become incomplete when two values of one economic position conflict.

#### Scenario: One economic position counts once

- **GIVEN** an account with balance 500 and a noncash position that names that account
- **WHEN** the position states 500
- **THEN** net worth counts 500 once
- **AND** when the position states 501, net worth is unavailable

### Requirement: Portfolio review with allocation targets

Allocation targets SHALL be saved as one command, SHALL NOT total more than 100 percent, and SHALL move no cash. The review SHALL show adjustment estimates only when every held asset has a price, the total is positive and targets total 100 percent.

The review SHALL show the current shares and the target shares as two strips of
the same holdings, in the order of the current shares, and SHALL join the two
segments of each holding. The part of the target strip with no target SHALL have
a dashed outline. A row SHALL show the same ink strength as its segments. The
review SHALL show no strips when amounts are hidden or when no share is known.
When no holding has a target, the review SHALL show the strip of the current
shares only, and a row SHALL show its current share with no target.
With hidden amounts, the holdings SHALL keep the order of the book, because the
order of the shares shows which holding is the largest.

#### Scenario: Complete targets

- **GIVEN** A worth 300 and B worth 100 with targets of 50 percent each
- **WHEN** the review opens
- **THEN** A shows current 75 percent with adjustment minus 100, B shows current 25 percent with adjustment plus 100, and balances stay unchanged

#### Scenario: Missing price

- **WHEN** a held asset has no price
- **THEN** the total, weights and adjustments are unavailable and the page names the next step

#### Scenario: No targets

- **WHEN** each holding has a price and no holding has a target
- **THEN** the page says that no holding has a target share and shows no target total

### Requirement: New holding and its gain

The New holding form SHALL ask for a name, a kind, a currency, a quantity, an optional current price of one unit, an optional purchase cost and a date. The currency SHALL start as the reporting currency and the share of the person SHALL start as 100 percent. The symbol, the quantity unit, the decimal places, the share, the linked account and the inclusion choice SHALL be in one closed row, More details. A price that the person enters SHALL become the selected price of the holding in the same command. Cancel of an unchanged form SHALL close it with no question.

Holding detail SHALL show the gain or loss of the units that the person still holds: the value of the share of the person minus the same share of the purchase cost. It SHALL show no such gain or loss when no unit is left, or when the price or the cost is unknown.

#### Scenario: Gain of an owned share

- **GIVEN** a holding of 10 units with a share of 50 percent, a purchase cost of 100 EUR and a price of 15 EUR
- **WHEN** its detail opens
- **THEN** the value of the share is 75 EUR and the gain is 25 EUR

#### Scenario: Unknown purchase cost

- **WHEN** a holding has a price and no purchase cost
- **THEN** the detail shows its value and no gain or loss

### Requirement: Hidden asset names
With hidden amounts, the list of holdings, the holding detail, the price form and each review of a holding SHALL show and speak the name of the asset. Each digit of the name, each separator inside a number and each adjacent sign SHALL show as "•" (owner decision 2026-12-24). The name field of the asset details form SHALL stay empty until the person types a replacement.

#### Scenario: Name of an asset with a number
- **GIVEN** a holding of the asset "Index fund 500"
- **WHEN** amounts are hidden
- **THEN** the list, the detail and the reviews show "Index fund •••"

### Requirement: Holding result comes first
Holding detail SHALL start with the name of the asset, the value of the share of the person, the date of the price in that value, and the total result with its label, its sign and its percent. The label SHALL say that the result is a total, because the ledger does not know the period of a purchase cost. Each amount of the result SHALL count the share of the person:

- The held part is the gain or loss of the units that the person still holds.
- The sold part is the net proceeds of the sales minus the cost of the sold units.
- The income part is the sum of the distributions.
- The total is the sum of the parts that exist. The percent is the total divided by the cost of the held and the sold units, and is a whole percent.

A quantity correction says that the record was wrong. Thus the cost that it removes is not a loss and is not in the total.

The total and the percent SHALL be absent when one existing part is unknown or has another currency, and when no unit is held or sold. When known amounts of the result have different currencies, one sentence SHALL give the reason in place of the total, and the mark SHALL be absent. The percent SHALL be absent when the cost is zero. The trade fees SHALL be a separate row that says that the result already includes them. The detail SHALL show no period result and no value history, because the ledger has no value for each day.

A mark below the result SHALL show how the paid money became the current value, the proceeds and the income. An unknown price or cost SHALL be an open part of the mark and SHALL NOT be a zero. When the other side is zero, the mark SHALL have only open threads. The mark SHALL be hidden from assistive technology, because the figure and the rows give the same facts. When only the held part exists, one row SHALL give the paid amount. When more parts exist, each part SHALL have a row: the held and the sold parts give the gain, the paid amount and the current or received amount, and the income part gives the income. When the share is less than 100 percent, the facts SHALL also give the cost for the whole holding and say that the value counts the share.

Add unit price, Record purchase and Record sale SHALL be directly below the result. Record distribution, Stock split, Correct quantity, Edit opening and Edit asset details SHALL be in the More menu. The price facts, the facts of the holding, the histories and the picture SHALL follow the result. When the value is unknown, the reason and Add unit price SHALL be next to the value, and Add unit price SHALL NOT be below the result again. With hidden amounts, a tap on a part SHALL do nothing.

#### Scenario: Held, sold and income parts
- **GIVEN** a holding of 10 units with a share of 50 percent, a purchase cost of 100 EUR and a price of 15 EUR
- **WHEN** the person receives a distribution of 5 EUR and sells 4 units for 60 EUR with a fee of 2 EUR
- **THEN** the value is 45 EUR, the held part is 15 EUR, the sold part is 9 EUR and the income is 5 EUR
- **AND** the total is 29 EUR and 58 percent, and the included fees are 1 EUR

#### Scenario: No price
- **WHEN** a holding has units and no selected price
- **THEN** the value is a dash that VoiceOver reads as Unavailable, and the page gives the reason and Add unit price next to it
- **AND** the total and the percent are absent, and the current side of the mark is open

#### Scenario: Price in another currency
- **WHEN** the selected price and the purchase cost have different currencies
- **THEN** the value has the currency of the price, no gain or loss and no mark show, and one sentence gives the reason

#### Scenario: Income in another currency than the price
- **GIVEN** a holding with an unknown purchase cost and a price in USD
- **WHEN** the person receives a distribution in EUR
- **THEN** the value and the income part show, the total and the mark are absent, and one sentence gives the reason

#### Scenario: Hidden amounts
- **WHEN** amounts are hidden
- **THEN** the page shows no amount, sign, percent or direction color, and the mark is the same for each holding

#### Scenario: Correction to zero units
- **WHEN** a holding with a distribution and no sale is corrected to zero units
- **THEN** the income part shows and the total is absent

#### Scenario: Correction to fewer units
- **GIVEN** a holding of 10 units with a share of 50 percent, a purchase cost of 100 EUR and a price of 15 EUR
- **WHEN** the person corrects the quantity to 3 units
- **THEN** the paid amount is 15 EUR and the total is 7.50 EUR and 50 percent

#### Scenario: A saved price changes the result
- **WHEN** the person saves a price and closes the form
- **THEN** the value, the total and the mark change once from the old result to the new result
- **AND** with Reduce Motion the new amounts show with no movement and the old mark fades to the new mark

### Requirement: Linked principal bill settlement actuals
A bill received settlement SHALL accept a repayment actual whose movements are all positive, or a debtPrincipal component whose movements net to zero and include a positive movement. For a share that links a receivable Debt with a linked position account, the claim limit of the balanced shape MUST be the amount on that linked side. Without a linked account the limit MUST be the sum of the positive movements. Other shapes MUST fail with an invalid-value error.

#### Scenario: Balanced linked receipt
- **WHEN** a bill share links a receivable whose linked position decreases by 40 while cash increases by 40, and a received settlement of 40 names that component
- **THEN** the settlement is valid and the share's received total is 40

#### Scenario: Balanced receipt over the linked side
- **WHEN** the same component is claimed with a received settlement of 41
- **THEN** calculation fails with `outOfRange("bill actual coverage")`

#### Scenario: Unbalanced mixed movements
- **WHEN** a debtPrincipal component has movements of -40 and +30
- **THEN** a settlement that names it fails with an invalid-value error

### Requirement: Capital and repayment review
The app SHALL compare debt payoff orderings and capital growth from explicit dated rates, minimums, budget, horizon, contributions, inflation and costs. Infeasible inputs MUST name their cause. Applying a repayment plan MUST stay separate from payment. Retained snapshots MUST expose changed source inputs.

#### Scenario: Payoff and growth
- **WHEN** zero-rate debt 100 uses monthly budget 40, or growth starts at 100 with zero return, inflation, costs and contributions
- **THEN** payoff schedules 40, 40, 20; growth ends at 100; neither creates actual money

#### Scenario: Changed source and infeasible budget
- **WHEN** source holdings change or repayment budget is below minimums
- **THEN** the snapshot is stale or scenario infeasible, with no actual mutation

### Requirement: Debt priority and portfolio targets
Debt editors SHALL expose explicit priority and dated payment pauses. Pauses MUST retain accrual and disclose an unfinished horizon. Portfolio review SHALL compare current and target weights, disclose missing valuation, require target weights to total 100 percent, and refuse weights for a zero total. Job lists SHALL follow the entered order. Older habit occurrence review SHALL remain reachable.

#### Scenario: Reviewed priority and pause
- **WHEN** two zero-rate debts have minimums 10 and a budget 50, with one debt paused for the first month
- **THEN** the active debt receives 50 that month; after the pause, each minimum is preserved and extra follows entered priority; no actual posts

#### Scenario: Allocation targets
- **WHEN** two valued holdings total 100 with values 60 and 40 and targets 50 percent each
- **THEN** current weights are 60 and 40 percent and correction estimates are minus 10 and plus 10

### Requirement: Native goal funding terms
A savings goal SHALL keep an optional linked savings account unit in the goal currency, an optional minimum reserve, and either a deadline or a monthly contribution, never both. An edit SHALL keep these terms. A goal assignment SHALL keep its protection and the month that it accepts.

#### Scenario: Goal terms survive an edit
- **WHEN** a goal of 600 links a savings account, a minimum reserve of 50 and a monthly contribution of 25
- **THEN** the target policy is a monthly contribution of 25, the reserve is 50, and editing the goal shows the same three terms

#### Scenario: Deadline and monthly contribution together
- **WHEN** a goal has both a deadline and a monthly contribution
- **THEN** preparation fails and nothing is saved

### Requirement: Native goal contributions
A goal SHALL list its contributions with their releases. A withdrawal SHALL release part of one contribution without moving cash. A reversal SHALL release all that remains of one contribution and MUST keep its reason. A release above the remaining amount, or a protected or minimum-reserve release without confirmation, MUST be refused. A monthly goal SHALL suggest its amount once for each month until an assignment accepts that month.

#### Scenario: Withdrawal and reversal
- **WHEN** 100 is assigned, 30 is withdrawn, and the rest is reversed with the reason "Assigned twice"
- **THEN** the contribution shows 70 released with the reason, nothing remains, and the reason survives a restart

#### Scenario: Monthly suggestion
- **WHEN** a goal suggests 25 for the current month and an assignment accepts that month
- **THEN** the suggestion is gone for that month

### Requirement: Native linked goal transfer
A contribution to a goal with a linked savings account SHALL be able to move the amount from another unit of the same currency into the savings account and assign it in one command. Only that exact transfer MAY share a command with a received-cash assignment.

#### Scenario: Transfer and assignment together
- **WHEN** the savings account holds 100 and 150 is moved into it from another account for the goal
- **THEN** one command records the transfer of 150 and the assignment of 150

#### Scenario: Assignment above the savings account without a transfer
- **WHEN** 150 is assigned from a savings account that holds 100, with no transfer
- **THEN** the assignment is refused

### Requirement: Weekend window goal and habit links
A weekend window SHALL optionally name one savings goal and one habit of the same life book. A habit that the book does not have MUST be refused. A restore SHALL drop a goal that the restore did not keep.

#### Scenario: Unknown habit
- **WHEN** a window names a habit that is not in the life book
- **THEN** validation fails with `missingReference("weekend habit")`

### Requirement: Trip plan by category
A trip SHALL plan its budget by category, once for each category, in the trip budget currency at entry precision. The trip SHALL show the spending of its linked records in each planned category and the spending outside the plan.

#### Scenario: Spent per category
- **WHEN** Eating out is planned at 100 and the linked records spend 25 in Eating out and 40 in Shopping
- **THEN** Eating out shows 25 spent and 75 remaining, and other categories show 40

### Requirement: Amount available today of an active trip
A trip SHALL give an amount available today only when it is open, has a budget above zero, today is one of its dates, and each linked record has a value in the budget currency. The amount for today SHALL be the budget less the records before today, divided by the days from today to the last day, with today included. The amount available today SHALL be this amount less the records of today, not less than zero and not more than the amount that is left. The amount for each later day SHALL be the amount left less the amount available today, divided by the days after today. The calculation SHALL stay exact and round each shown amount once, half-even, at the minor units of the currency. A refund of today SHALL add to the amount available today.

Owner decision (2026-12-23): today keeps the amount that it had at the start of the day, a day over its amount lowers all later days equally, and a refund of today adds to today.

The trip page and the trip card SHALL show the amount available today as the first amount. Planned, spent and left SHALL follow it. With no amount available today, the page and the card SHALL keep the summary of the plan. Hidden amounts SHALL hide all of these amounts.

#### Scenario: A day inside its amount
- **WHEN** a trip of three days has a budget of 300 and 40 is spent on its first day
- **THEN** 60 is available today and each later day has 100

#### Scenario: A day over its amount
- **WHEN** 160 is spent on the first day of the same trip
- **THEN** 0 is available today, today is over by 60, and each later day has 70

#### Scenario: Repeating division
- **WHEN** a trip of three days has a budget of 100 and no records
- **THEN** 33.33 is available today and each later day has 33.33

#### Scenario: No amount for today
- **WHEN** the trip has not started, has ended, is closed, has a budget of zero, or has a linked record with no rate
- **THEN** the trip gives no amount available today and does not show zero in its place

### Requirement: Large expense of today in an active trip
The trip page SHALL offer a comparison for each expense of today that is above the amount for today, while the two choices give different amounts and an amount is left for the later days. The amount for today of this test SHALL not include the expenses that already count evenly. A refund of today SHALL first lower the expense that it names, when that expense is also of today. "Today only" is the amount available today with no stored choice: the expense uses the amount for today, and each later day gets an equal part of the amount left. "Evenly over the days left" SHALL take the expense from the budget before the division, so today and each later day carry an equal part of it. The comparison SHALL show, as text, the amount available today and the amount for each later day before the expense and after it, for the two choices. It SHALL NOT change the budget, the records, or the purchase checks.

The trip SHALL store only the identifiers of the linked records that count evenly. A choice SHALL have an effect only on the financial date of its record, and only while the even expenses fit in the budget left at the start of the day. The trip SHALL drop the identifier of a record that is no longer linked. The person can change the choice on the same day.

Owner decision (2026-12-23): an expense is large when it is above the amount for today, "Today only" is the start value, today carries a part of an even expense, and the entry form does not ask for the choice.

#### Scenario: Compare the two choices
- **WHEN** a trip of three days has a budget of 300 and an expense of 160 on its first day
- **THEN** before the expense today has 100 and each later day has 100
- **AND** "Today only" gives 0 today and 70 for each later day
- **AND** "Evenly over the days left" gives 46.67 today and 46.67 for each later day

#### Scenario: Other records after an even choice
- **WHEN** the expense of 160 counts evenly and 10 more is spent on the same day
- **THEN** 36.67 is available today and each later day keeps 46.67

#### Scenario: Refund of an even expense
- **WHEN** the expense of 160 counts evenly and 40 of it is refunded on the same day
- **THEN** 60 is available today and each later day has 60

#### Scenario: No choice to make
- **WHEN** today is the last day, or the expense is above all that is left of the budget
- **THEN** the page offers no comparison

### Requirement: Recover due Capital month ends
After its first automatic snapshot, Capital SHALL save all completed missing month ends independently of the chart window.

#### Scenario: Open Capital after a long gap
- **WHEN** the last retained month end was December and Capital next runs in November
- **THEN** it prepares all completed month ends from January through October

### Requirement: Effective asset allocation target limit
Portfolio target validation SHALL apply the 100 percent bound to the assets shown in the allocation report, including assets reached by conversion.

#### Scenario: Asset converted before allocation
- **WHEN** the displayed assets have targets of 70 and 40 percent after a conversion
- **THEN** the save is refused

### Requirement: Current job receipt evidence
A job SHALL count only receipt links that still resolve to qualifying income as of the cutoff.

#### Scenario: Income becomes an expense
- **WHEN** the person corrects linked income to an expense
- **THEN** the received total excludes it and shows the link as unavailable

### Requirement: One job for each income component
An income component SHALL be a receipt of at most one job in the life book. Validation MUST refuse a life book in which two receipt links name the same component. The list of income to link SHALL leave out each component that a job of the life book already links.

#### Scenario: Second job links the same income
- **WHEN** one job links an income component and a second job links the same component
- **THEN** validation fails with `duplicateIdentity`

#### Scenario: Income to link for another job
- **WHEN** one job links one of two income components in its currency and the person opens the list for a second job in that currency
- **THEN** the list shows only the component that no job links

#### Scenario: Move income to another job
- **WHEN** the person unlinks the component from the first job
- **THEN** the second job can link it

### Requirement: Hidden provider price identity
When amounts are hidden, an investment detail SHALL use a neutral localized provider-price label instead of freeform provider identity. Reveal SHALL retain the exact original identifier. The display projection MUST not alter quote values, origin, dates or authority.

#### Scenario: Provider identity contains amount and direction
- **WHEN** a valid provider quote identifier contains money or direction words and amounts are hidden
- **THEN** visible and accessible Detail source text shows the localized neutral provider-price label without the original identifier

#### Scenario: Explicit reveal preserves original facts
- **WHEN** amounts are shown again
- **THEN** Detail shows the exact original provider identifier and leaves the quote unchanged

#### Scenario: Manual source remains localized
- **WHEN** a manual price is displayed in either privacy mode
- **THEN** its existing localized manual-price description is preserved

### Requirement: Investment input completion preserves the active financial editor

New investment holding and investment-opening correction SHALL expose one native Done action while an input is focused, retain the existing explicit review/save authority, and complete the unchanged financial journey without invalid-frame runtime warnings. Done SHALL clear focus without saving, changing raw input or granting hidden-value access.

#### Scenario: Native completion in the two observed forms

- **WHEN** a user edits a field in New investment holding or Edit investment opening
- **THEN** one Done and the unchanged Save or Review command remain available through native form-owned actions
- **AND** focused compact-height input places Done in native topBarLeading beside the existing Cancel, with the unchanged Save or Review as the sole confirmationAction, while focused accessibility-size regular-height input places only Done in the native bar and the original sole Save or Review in the footer
- **AND** placement decisions use the mounted form environment; no unmounted toolbar helper reads its own environment for those decisions
- **AND** ordinary regular-height placement remains unchanged and ending focus hides Done without duplicating Save or Review
- **AND** Done dismisses the keyboard, disappears afterward and retains the exact raw input without saving
- **AND** financial parsing, command eligibility, retained review, unknown outcome and privacy behavior remain unchanged
- **AND** the original SDK runtime-warning array must be empty for qualification

#### Scenario: Largest English input rotates without replacing its responder

- **WHEN** the native Position quantity field is active at the largest accessibility text size and the form rotates between portrait and landscape
- **THEN** its complete caption and raw value remain inside the actual clear viewport with the same focused field and keyboard present before Done
- **AND** Done and Save or Review remain unique, fully in the native navigation bar or clear viewport, at least 44 by 44 points and separate from each other, Cancel, the field, caption and actual keyboard or system input assistant
- **AND** no pose is skipped, no font is capped and no retap, delay or focus rewrite substitutes for responder continuity
- **AND** one ordinary Done tap dismisses the keyboard and preserves raw 10 for creation or raw 12 for correction

#### Scenario: Correction retains the exact accepted financial facts

- **WHEN** a real holding with quantity 10, full cost 100 and ownership 50% is corrected to quantity 12 and full cost 0.0001 then reopened
- **THEN** the same owner retains those exact corrected facts, ownership 50% and unchanged account cash 500
- **AND** the existing real review, Save, acknowledged completion and relaunch assertions remain required
- **AND** failure or unknown states cannot be accepted as success or silently discarded


#### Scenario: Complete native row is arranged before entering input

- **WHEN** the real New Holding field is outside the clear native Form body at largest text
- **THEN** the fixture makes at most four native drags inside the current measured Form viewport until the unique field and its complete same-cell numeric caption are visible and the field is hittable
- **AND** Name and Quantity unit use their native inline TextField label rather than an invented separate caption
- **AND** original window pixels, full hierarchy and observed viewport/target frames are captured before assertions and one ordinary field tap
- **AND** the unique Form, exact modal navigation bar and sole current Review or Save command share one exact native Window; a safe-area footer may be a sibling of the Form
- **AND** matching global and window command identity/frame plus complete finite Form/bar/command bounds and the footer below navigation are required; missing, duplicate, both or foreign-window commands fail without another ownership path
- **AND** only an immediately adjacent outward representable shared edge is coalesced for Window containment; a second neighbor, real subpixel or pixel overflow and invalid geometry remain rejected without changing raw viewport or gesture coordinates
- **AND** failed arrangement fails the method without changing focus, retrying the tap, increasing a timeout or claiming focused-input geometry acceptance


#### Scenario: Complete Known cost row is arranged before its single native action

- **WHEN** the unique Known cost switch and its same-cell caption are not wholly inside the current New Holding Form body
- **THEN** the fixture makes at most four native drags inside that measured Form viewport until the complete unique row and caption are clear, enabled and hittable
- **AND** original window pixels, full hierarchy and measured target/viewport frames are captured before assertions and the existing single trailing-centre switch action
- **AND** its original bounded value readback, exact financial input, retained review and failed-Save assertions remain unchanged
- **AND** invalid, ambiguous or unreachable geometry fails without a tap, retry, new timeout or feedback acceptance claim


#### Scenario: Complete native action labels remain inside their own targets

- **WHEN** the largest English focused quantity is observed in portrait or landscape in either Investment form
- **THEN** the original window and full hierarchy are retained before the existing uniqueness and finite-geometry assertions
- **AND** screenshots of the exact unique native Done and Save or Review targets are both retained before text recognition
- **AND** native text recognition must read all complete ordered lines inside that target's own original pixels and the existing ShellTextReading.reading result must equal the entire expected action phrase, without recognition hints, custom words, altered pixels or discarded observations
- **AND** every original text observation must have finite, nonempty normalized bounds wholly inside the unit capture rectangle through the existing ShellFrameContainment policy before its reading is accepted; only the existing immediate-neighbor edge rule applies, without an added epsilon, crop, filter or fallback
- **AND** a clipped or overflowing label fails even when AX bounds, labels, hittability and 44-point geometry pass
- **AND** all original geometry, focus, raw-input, command, timeout and financial assertions remain required


#### Scenario: Acknowledged holding creation reaches its completion action

- **WHEN** native holding creation has acknowledged Holding saved and its Done is below the current completion Form viewport
- **THEN** the fixture binds the unique native Form containing that acknowledgement and makes at most four native upward movements only inside that same completion Form
- **AND** one exact Done must be unique in that Form and the app, enabled, hittable and wholly inside the finite Form/window viewport below its native modal navigation before one tap
- **AND** original native-window pixels, full AX and observed owner/action frames are retained before the reach assertion and tap
- **AND** ambiguous or unreachable completion fails and stops the journey without a retry tap or increased timeout
- **AND** all original accepted financial facts, single Save, correction/review/relaunch and no-scroll failed-Save feedback assertions remain required


#### Scenario: A complete action label wraps across native lines

- **WHEN** the original action target contains Save and holding on two complete native lines
- **THEN** action-only recognition reads both ordered lines and compares the whole phrase after recognition
- **AND** partial words, missing words, duplicate observations or additional text fail exact phrase equality
- **AND** monetary NativeExactValuePixels recognition, contrast floors and every original financial assertion remain unchanged


#### Scenario: Intrinsic action text participates in native toolbar sizing

- **WHEN** a focused Investment form exposes a native bar action, including Done alone at a regular height
- **THEN** shared toolbar Done uses the existing Goal control pattern: its unchanged Text label has horizontal ideal sizing followed by a minimum44 frame and content shape, and its native Button uses plain style followed by horizontal ideal sizing on that whole control; compact Save or Review keeps its existing automatic native styling and Button-owned minimum44 frame
- **AND** only shared toolbar Done uses that existing plain-style label pattern; no fitted sizing or new sizing policy changes another action
- **AND** creation Save and compact opening correction retain native automatic measurement without an added horizontal fixed-size request
- **AND** the complete Done title and its declared native target must fit together; ideal label sizing must not allow glyphs to escape its actual target
- **AND** no label-level fixed size or frame lets glyphs escape a smaller native Button; no guessed width, font cap or shortened phrase replaces complete target text
- **AND** each action, identifier, disabled state and regular footer remain unchanged; regular-height Done keeps its existing trailing placement
- **AND** the original strict whole-target phrase and complete-geometry checks must pass before qualification

#### Scenario: Compact opening action keeps its complete native title

- **WHEN** focused compact-height opening correction exposes Review opening changes, Save or Check save status
- **THEN** the actual automatic native Button is the sole confirmationAction, without a horizontal fixed-size request or a change to its complete localized title
- **AND** the title remains inside its own native target without drawing into Done, Cancel or another action
- **AND** the minimum44 target, content shape, identifiers, callbacks, eligibility, parsing, retained failure and unknown-outcome authority remain unchanged
- **AND** no label-level sizing, guessed width, font cap, shortened phrase or relaxed OCR/geometry assertion substitutes for the complete original native journey


#### Scenario: Focused row responds to its native visible scroll viewport

- **WHEN** the actual Investment scroll view visible rectangle changes size during keyboard or rotation layout
- **THEN** the existing focused whole-row ID is centered using the unchanged native proxy anchor
- **AND** only visible-rectangle size triggers recentering; content-offset-only changes do not feed back into another recenter
- **AND** the same complete caption, raw value, keyboard continuity, full action phrases and geometry assertions remain mandatory with no postrotation fixture gesture

#### Scenario: Original retained-review Settings reach preserves its failure boundary

- **WHEN** the original retained Investment journey reaches Unfinished changes through Settings
- **THEN** full original window pixels, app hierarchy and exact Form/window/navigation/Close/target counts and frames are retained before reach, before each original at-most-four upward gestures and before its unchanged final assertions
- **AND** the original global gesture receiver, four-movement limit, reach assertions, one target tap and timeouts remain unchanged
- **AND** ambiguous or absent owners are recorded without selecting another owner or claiming that the target was reached


#### Scenario: Compact completion uses the opposite native toolbar side

- **WHEN** focused compact-height input makes saveInToolbar true in either Investment form
- **THEN** the unchanged shared Done uses native topBarLeading beside the existing outer Cancel, and the unchanged Save or Review is the sole confirmationAction
- **AND** only shared Done uses the existing Goal plain-style ideal-label pattern plus whole-Button horizontal ideal sizing; no explicit ToolbarSpacer, fitted style, guessed width, title-role change or font cap is added
- **AND** each action retains its complete original title and at-least44-point native target with content shape; Save or Review keeps its automatic style
- **AND** when saveInToolbar is false, Done keeps its existing regular-height trailing placement and the footer composition remains unchanged
- **AND** every original responder, action, raw-input, financial, whole-target OCR, geometry and native-limit assertion still decides qualification

#### Scenario: Direct opening Review facts use their observed order and viewport

- **WHEN** assertValue reads an original or corrected opening fact in the explicitly identified direct native.investment.opening.form
- **THEN** the fixture binds one current Form, Edit investment opening bar, app window and Save owner, with finite geometry, one positive app PID and no keyboard
- **AND** actual source-backed opening facts and that Save owner establish the pending Review state without a nonexistent reviewed identifier
- **AND** the unchanged existing viewport helper measures the clear native body, including its actual scroll indicators and footer action boundary
- **AND** each realized original/corrected fact identifier is unique globally and in that same Form, and its explicit source order supplies the direction only when a missing target has consistent fully visible anchors
- **AND** missing Original with realized Corrected anchors moves down; the opposite order moves up; a realized target uses only its actual complete-frame relation to the clear viewport
- **AND** absent ordered targets use the existing slow native owner pan between the two44-point internal edges of the actual clear viewport; realized targets retain their current center calculation and half-viewport travel limit
- **AND** both direct Review and holding-detail readout callers use this measured movement policy; no whole-owner swipe, extra movement or guaranteed displacement is added
- **AND** at most the original four native Form gestures are allowed, with no arbitrary fallback direction, extra route, tap, focus change, dismissal, retry or timeout increase; only the separately approved normalized Form comparison has a local physical-edge limit
- **AND** missing or conflicting owners, anchors, frame direction or Review state fail closed with original facts, full AX and full-window pixels
- **AND** the existing ten-second existence and exact expected-value assertions, one actual Review/Save and all financial, retention, cash and relaunch checks remain unchanged
- **AND** the retained generic Review List and unrelated callers keep their existing behavior; the shared holding-detail movement change requires its complete original journey to pass again

#### Scenario: Numeric keyboard keeps native completion reachable on iPad

- **WHEN** a numeric field is active in New investment holding or Edit investment opening on iPhone or iPad
- **THEN** both shared numeric-field builders use the native numbers-and-punctuation keyboard with autocorrection disabled
- **AND** the exact raw input, locale parsing, precision, hidden-value projection and financial calculations remain unchanged
- **AND** the original Done action must remain enabled and hittable without a decimal-pad preview popover blocking the form
- **AND** Done clears focus without Save; the unchanged complete journeys must retain every original keyboard, financial, caption, action, rotation, warning and lifecycle assertion
- **AND** no fixture dismissal, extra overlay tap, retry or weaker assertion can replace a reachable native Done action


#### Scenario: Committed opening failure recovery and current Save title
- **WHEN** the retained opening command fails to save
- **THEN** the existing pinned failure message and known-failure Review again action remain visible above Save, while an unknown outcome retains Check save status and no Review again
- **AND** both regular and compact primary controls use the committed Save title with the same identifier, action and eligibility
- **AND** the existing keyboard completion, measured arrangement, exact original/corrected facts, retained review and financial recovery assertions remain required

#### Scenario: Direct Review Form discovery uses a baseline-bound physical limit

- **WHEN** the approved direct opening Review fixture compares normalized Form stability before reading an original or corrected fact
- **THEN** only positionOpeningReviewFact compares corresponding unrounded Form edges with at most one physical pixel difference at the actual native capture scale
- **AND** a private Investment-only comparison rejects nonfinite raw origins or sizes, nonpositive sizes or scale, nonfinite scale or physical coordinates, and any edge difference greater than one pixel
- **AND** every Form record matches both the original baseline and previous accepted record, so permitted residuals cannot accumulate
- **AND** the native window, navigation bar and Save keep the unchanged shared comparison and current window containment; exact unique owners, unchanged positive PID, no keyboard, Save eligibility and current clear-viewport validation remain required
- **AND** fact geometry and final visibility retain their existing native containment, unique global/scoped identities and exact value gates, with no local pixel allowance
- **AND** absent/realized gesture geometry, native settings, four-total cap, ten-second value gate and every original action-pixel, financial, retention, cash, rotation, warning and relaunch assertion remain unchanged
- **AND** the shared helper, current holding readout, retained generic Review, unrelated callers and production forms remain unchanged
- **AND** actual Swift regressions cover the observed Form, one-pixel and over-bound edges, invalid or negative raw measurements, overflow and excessive baseline drift; arithmetic-model results do not qualify Swift/CoreGraphics or native acceptance


#### Scenario: A clipped native selection action is revealed inside its own popup

- **WHEN** the permitted native page exposes one Select All Button whose complete row is outside its actual popup viewport
- **THEN** the fixture identifies one app window, one CollectionView, its unique direct native Other owner, the same enabled action, one keyboard and the current assistant boundary
- **AND** finite positive raw rectangles and finite derived edges define the actual popup/window intersection above the keyboard and assistant; a virtual collection frame does not replace that viewport
- **AND** at most one measured slow native pan stays inside that popup with44-point internal vertical margins and moves toward the observed action; an oversized, horizontally clipped, ambiguous or unsafe target fails without a gesture
- **AND** the same positive app PID, caller-owned editor, original field frame and raw value remain bound before and after the pan
- **AND** window, physical popup, clear viewport, keyboard, assistant, action identity and size remain unchanged; virtual collection vertical translation is permitted only with measured action progress toward the viewport center
- **AND** the complete resulting action must pass all original enabled, hittable,44-point, window/collection and keyboard-clear containment checks plus actual popup containment before one Select All activation
- **AND** original before/after pixels, AX and geometry are retained; there is no second pan, second page, selection fallback, keyboard dismissal, retry, sleep or timeout increase
- **AND** no Form gesture is added; all original raw, financial, privacy, Done/Save, rotation, warning, lifecycle and relaunch assertions remain required

### Requirement: Native investment opening save feedback remains visible at its action

The investment opening correction SHALL expose its known-failure or unknown-save status once, in the native bottom action area above unchanged Save. A known failed save SHALL keep the exact original reviewed command, original/corrected facts and recovery route; it SHALL NOT claim success, create an extra owner or change cash.

#### Scenario: Real known save failure in ordinary English
- **WHEN** the existing real save-failure journey reviews quantity 12 and exact cost 0.0001 from original quantity 10 and full cost EUR 100, then presses Save
- **THEN** one exact Changes were not saved message is fully visible above the unchanged actionable Save without test scrolling
- **AND** relaunch exposes exactly one retained review with unchanged original and corrected facts
- **AND** reconfirmation and another relaunch retain corrected quantity 12/cost 0.0001, ownership 50% and cash EUR 500

#### Scenario: Unknown status
- **WHEN** the existing form state identifies an unknown save outcome
- **THEN** its same original status appears once above the unchanged original action
- **AND** the outcome retains Check save status semantics and is not reported as known failed or acknowledged success
- **AND** Review again, original facts, privacy and original command identity remain unchanged

### Requirement: Investment opening save feedback keeps the existing form

The status SHALL remain visible without manual scrolling after Save. Existing Save eligibility, action, labels, pending-command semantics, keyboard and the Form's secondary Review again action SHALL remain unchanged.

#### Scenario: The same retained review at accessibility text sizes
- **WHEN** a known failed save occurs at an accessibility text size
- **THEN** the status and Review again appear inline at the top of the form and scroll into view
