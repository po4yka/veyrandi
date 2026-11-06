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
