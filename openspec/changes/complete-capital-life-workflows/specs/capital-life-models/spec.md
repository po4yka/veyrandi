# Spec Delta

## ADDED Requirements

### Requirement: Goal mockup funding journeys
The mockup SHALL create and edit named goals with currency, target/date, starting funds, image and optional linked account. Contributions, withdrawals, recurring review and reversal MUST use one received backing pool, preserve linked plan reservations and show history, shortage and overfunding. Suggestions MUST NOT allocate cash.

#### Scenario: Goal funding is one purpose
- **WHEN** cash 1000 funds a pooled goal by 100 and then releases 30
- **THEN** cash remains 1000, goal funding is 70 and unassigned is 930; a linked plan uses this purpose without another reservation

#### Scenario: Failed or missing conversion
- **WHEN** a contribution fails or lacks its target conversion
- **THEN** the goal and cash stay unchanged and the entered data can be corrected or retried

### Requirement: Debt mockup settlement journeys
The mockup SHALL create owed/receivable debts, edit dated terms, record principal/interest/fee settlements and noncash adjustments, retain history and reverse linked actuals. Overpayment MUST show credit and require confirmation. Linked accounts MUST count once in net worth.

#### Scenario: Partial and excess principal
- **WHEN** principal 100 receives principal settlements 70 and 40
- **THEN** principal is zero and credit is 10; cash changes by 110 once and principal is not spending

#### Scenario: Settlement reversal
- **WHEN** a person reverses a settlement
- **THEN** the same linked cash effects reverse and remaining debt recalculates; failed reversal changes nothing

### Requirement: Investment mockup trade journeys
The mockup SHALL create assets with exact quantity precision, unknown opening basis, photos and ownership, then buy/sell with quantities, prices, dated currencies, fees and cash provenance. FIFO, average and selected-lot disposal and corrections MUST preserve quantities and basis. Overselling and failed commands MUST leave holdings unchanged.

#### Scenario: Buy then sell
- **WHEN** cash 1000 buys quantity 2 at 50 with fee 1, then sells 1 at 60 with fee 1
- **THEN** cash is 958, quantity is 1, remaining FIFO basis is 50.50 and realized result is 8.50; only fees count as spending

#### Scenario: Unknown basis
- **WHEN** an opening position has no cost
- **THEN** its affected realized result remains unavailable, not zero

### Requirement: Valuation mockup editing and economic identity
The mockup SHALL edit dated asset quotes, provenance, freshness, ownership, inclusion and allocation targets. Named noncash assets/liabilities and linked representations MUST have one economic identity. Missing price/rate or inconsistent linked values MUST show incomplete coverage. Valuation MUST NOT rewrite trades or cash.

#### Scenario: Price changes only valuation
- **WHEN** quantity 2 with ownership 0.5 receives quote 50
- **THEN** owned valuation is 50; a quote edit changes valuation only

#### Scenario: Missing or stale basis
- **WHEN** a selected price is missing or older than its freshness policy
- **THEN** the screen names the gap and allows correction; a retained snapshot stays unchanged

### Requirement: Work mockup journeys
The mockup SHALL create ordered jobs with dated hourly/fixed/piece pay, record and correct shifts, unpaid breaks, overtime and deductions, and inspect receipts separately. Purchase-hour estimates MUST name their selected pay basis. Invalid spans, overlap or missing/zero pay MUST prevent the affected estimate.

#### Scenario: Work and receipts are separate
- **WHEN** eight paid hours at 10 include two overtime hours at 1.5 with deduction 10 percent
- **THEN** gross estimate is 90, net is 81 and cash stays unchanged until a receipt is confirmed

#### Scenario: Corrected or overlapping shift
- **WHEN** a shift changes or overlaps another shift of the same job
- **THEN** a valid correction recalculates estimates without changing receipts; overlap is refused

### Requirement: Business mockup records and summaries
The mockup SHALL create business contexts and clients, record or link capped actual allocations, keep invoices separate from receipts, and show period/client cash flow and user-entered tax scenarios with source links. Unknown classification/rates MUST remain unresolved. Summaries and export MUST claim no filing authority.

#### Scenario: Explicit business scope
- **WHEN** income 100 and expense 20 are allocated to one business, beside an unallocated personal expense
- **THEN** that business shows profit 80 and user tax 8 at 10 percent; the personal expense stays outside

#### Scenario: Allocation cap
- **WHEN** two clients attempt claims above one actual
- **THEN** the second command is refused and the original record is unchanged

### Requirement: Shopping mockup checkout journeys
The mockup SHALL create/edit lists and quantity/unit/price/discount/tax items, distinguish unknown from zero, preserve checks and show running estimates. Checkout MUST be reviewed and link one accepted expense. Completion alone MUST NOT create cash. Activity denial MUST retain the usable list.

#### Scenario: Basket and checkout
- **WHEN** two items at 10 have discount 2 and tax 10 percent
- **THEN** estimate is 19.80; one confirmed checkout posts one expense and retry cannot duplicate it

#### Scenario: Unknown basket price
- **WHEN** one checked item has no price
- **THEN** the estimate is incomplete and checkout needs an explicit actual amount

### Requirement: Habit and weekend mockup journeys
The mockup SHALL create and edit baseline/frequency/date rules, nominal avoided/consumed/unknown occurrences, pause/resume and weekend windows. Corrections MUST recalculate streak and estimates. Future/unknown slots MUST NOT imply saving. Only a separately confirmed funding command may increase a goal.

#### Scenario: Avoided cost is not received money
- **WHEN** three nominal slots at baseline 5 are avoided, then one changes to consumed
- **THEN** avoided estimate falls from 15 to 10; cash and goal funding remain unchanged

#### Scenario: Unavailable activity or baseline
- **WHEN** the system activity is denied or a baseline is absent
- **THEN** the in-app window remains usable and an unsupported avoided-cost claim stays unavailable

### Requirement: Owned item and warranty mockup journeys
The mockup SHALL reuse purchase plans as wishlists, link bought status to confirmed actuals, select work/goal bases and retain item images, proof, terms, dates and reminders. Postponed/removed/expired states MUST remain reviewable. Reminder state MUST imply no legal coverage or purchase/claim execution.

#### Scenario: Warranty date boundary
- **WHEN** a warranty ends on 24 September 2026
- **THEN** it has zero days left on that day and is expired with no days left the next day; missing terms stay unresolved

#### Scenario: Bought links a source
- **WHEN** a wishlist item is marked bought
- **THEN** a confirmed purchase is required; editing a planned price does not change the linked actual

### Requirement: Capital and repayment mockup scenarios
The mockup SHALL compare debt payoff orderings and capital growth from explicit dated rates, minimums, budget, horizon, contributions, inflation and costs. Infeasible inputs MUST name their cause. Applying a repayment plan MUST stay separate from payment. Retained snapshots MUST expose changed source inputs.

Debt editors SHALL expose explicit priority and dated payment pauses. Pauses MUST retain accrual and disclose an unfinished horizon. Portfolio review SHALL compare current and target weights, disclose missing valuation, require target weights to total 100 percent, and refuse weights for a zero total. Job lists SHALL follow the entered order. Business tax classification SHALL exclude excluded allocations from the tax base while retaining them in cash flow. Client editing and older habit occurrence review SHALL remain reachable.

#### Scenario: Reviewed priority and pause
- **WHEN** two zero-rate debts have minimums 10 and a budget 50, with one debt paused for the first month
- **THEN** the active debt receives 50 that month; after the pause, each minimum is preserved and extra follows entered priority; no actual posts

#### Scenario: Allocation and excluded tax
- **WHEN** two valued holdings total 100 with values 60 and 40 and targets 50 percent each
- **THEN** current weights are 60 and 40 percent and correction estimates are minus 10 and plus 10; an excluded business receipt remains cash flow but contributes zero to the tax base

#### Scenario: Payoff and growth
- **WHEN** zero-rate debt 100 uses monthly budget 40, or growth starts at 100 with zero return, inflation, costs and contributions
- **THEN** payoff schedules 40, 40, 20; growth ends at 100; neither creates actual money

#### Scenario: Changed source and infeasible budget
- **WHEN** source holdings change or repayment budget is below minimums
- **THEN** the snapshot is stale or scenario infeasible, with no actual mutation

### Requirement: Capital life mockup command and presentation integrity
Every command MUST recheck active space, current write role and reviewed generation. Failure/cancel/conflict MUST preserve accepted state and recoverable input; retry MUST be idempotent. Hidden values, EN/RU, compact/larger/iPad routes MUST remain usable. All evidence SHALL remain distinct from native, durable and remote acceptance.

#### Scenario: Denied or stale command
- **WHEN** a source changes, role is lost or a foreign-space draft confirms
- **THEN** no command applies; entered data stays with a neutral access or refresh-review route

#### Scenario: Privacy and recovery
- **WHEN** amounts are hidden or a save fails
- **THEN** financial values and derived signs stay hidden; a failed save offers retry without an extra cash effect
