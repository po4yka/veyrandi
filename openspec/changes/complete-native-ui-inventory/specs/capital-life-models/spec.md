## ADDED Requirements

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

#### Scenario: Hidden retained repayment
- **WHEN** a retained repayment form or debt detail is opened while amounts are hidden
- **THEN** raw stored monetary values, principal/interest/fee totals and direction facts are masked in visible and accessible content, while its explicit available commands remain usable

#### Scenario: Correct asset details through its native owner
- **GIVEN** a locally accepted investment holding and current asset owner
- **WHEN** the user opens Edit asset details and reviews the original and proposed name, optional symbol, unit name and quantity precision
- **THEN** the form captures the full current basis, asset revision and original owner, explains that the asset is shared by its holdings, and requires a separate Save asset details action
- **AND** accepted correction and relaunch retain quantity, ownership, full cost, prices and cash without creating another asset
- **AND** incompatible precision preserves input with an explanation; save failure and unknown acknowledgement retain the exact original command, and confirmed discard first abandons its retained review
- **AND** hidden mode masks retained names and symbols; only actively typed replacement text appears in its focused field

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

A noncash asset or liability SHALL state dated manual valuations with a source, an ownership share, a freshness limit, an inclusion choice and an optional identity of the same economic position. A new valuation SHALL keep every earlier valuation and move no cash. Net worth SHALL count a position from its first valuation, keep a stale value and mark it stale, skip an excluded position, count one economic position once, and become incomplete when two values of one economic position conflict.

#### Scenario: One economic position counts once

- **GIVEN** an account with balance 500 and a noncash position that names that account
- **WHEN** the position states 500
- **THEN** net worth counts 500 once
- **AND** when the position states 501, net worth is unavailable

### Requirement: Portfolio review with allocation targets

Allocation targets SHALL be saved as one command, SHALL NOT total more than 100 percent, and SHALL move no cash. The review SHALL show adjustment estimates only when every held asset has a price, the total is positive and targets total 100 percent.

#### Scenario: Complete targets

- **GIVEN** A worth 300 and B worth 100 with targets of 50 percent each
- **WHEN** the review opens
- **THEN** A shows current 75 percent with adjustment minus 100, B shows current 25 percent with adjustment plus 100, and balances stay unchanged

#### Scenario: Missing price

- **WHEN** a held asset has no price
- **THEN** the total, weights and adjustments are unavailable and the page names the next step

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

### Requirement: Capital and repayment mockup review
The mockup SHALL compare debt payoff orderings and capital growth from explicit dated rates, minimums, budget, horizon, contributions, inflation and costs. Infeasible inputs MUST name their cause. Applying a repayment plan MUST stay separate from payment. Retained snapshots MUST expose changed source inputs.

#### Scenario: Payoff and growth
- **WHEN** zero-rate debt 100 uses monthly budget 40, or growth starts at 100 with zero return, inflation, costs and contributions
- **THEN** payoff schedules 40, 40, 20; growth ends at 100; neither creates actual money

#### Scenario: Changed source and infeasible budget
- **WHEN** source holdings change or repayment budget is below minimums
- **THEN** the snapshot is stale or scenario infeasible, with no actual mutation

### Requirement: Debt priority and portfolio targets in the mockup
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

## RENAMED Requirements

- FROM: `### Requirement: Work and user business tax`
- TO: `### Requirement: Work pay and user tax`
- FROM: `### Requirement: Debt, bill and business money entry precision`
- TO: `### Requirement: Debt, bill and manual tax money entry precision`

## MODIFIED Requirements

### Requirement: Complete capital and life record families
The domain SHALL model debt and terms, settlements, statements, installments, assets and positions, movements, trades, cost lots and disposal, corporate actions, quotes, valuation, deposit terms, contexts and places, jobs/pay/shifts, manual tax rules, shared bills, shopping, habits, owned items, warranties and calculation snapshots. References SHALL identify their target type and scope. The domain SHALL have no business records: no business context, client, income allocation, business tax or invoice.

#### Scenario: Unknown inputs stay unknown
- **WHEN** an initial asset position has unknown cost or a quote is absent
- **THEN** the record retains that absence and cannot present zero as the known basis

#### Scenario: No business record family
- **WHEN** the record families of Core and of the life book are listed
- **THEN** no business, client, allocation or invoice type is present, and a counterparty role is merchant, recipient or person

### Requirement: Work pay and user tax
Core SHALL calculate fixed, hourly and piece pay with explicit unpaid breaks, overtime and user deductions under effective terms. User rate/fixed tax scenarios are recordkeeping estimates, never statutory filing.

#### Scenario: Work pay
- **WHEN** eight paid hours at 10 include two overtime hours at multiplier 1.5
- **THEN** gross pay is 90 and a user deduction 0.10 leaves 81.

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

## REMOVED Requirements

### Requirement: Linked principal repayment actuals
**Reason**: It also accepted a business reimbursement; business tools are removed (2026-11-11).
**Migration**: Replaced by "Linked principal bill settlement actuals".

### Requirement: Capital and repayment mockup scenarios
**Reason**: It required business tax classification and client editing; business tools are removed (2026-11-11).
**Migration**: Replaced by "Capital and repayment mockup review".

### Requirement: Actual-date business claim conversion
**Reason**: The owner removed business tools on 2026-11-11; business allocations no longer exist.
**Migration**: None. The app is unreleased; the stored business records are removed directly.

### Requirement: Business client eligibility
**Reason**: The owner removed business tools and clients on 2026-11-11.
**Migration**: None. The client counterparty role is removed directly.

### Requirement: Business refunds and tax rule coverage
**Reason**: The owner removed business tax and business summaries on 2026-11-11.
**Migration**: None. Manual tax rules stay for other user tax estimates.

### Requirement: Business mockup records and summaries
**Reason**: The owner removed business tools, clients and invoices from the app and the mockups on 2026-11-11.
**Migration**: None.
