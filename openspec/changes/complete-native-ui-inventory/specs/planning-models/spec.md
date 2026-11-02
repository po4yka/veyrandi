## ADDED Requirements

### Requirement: Durable native expense-limit budgets

The native application SHALL create and correct expense-limit budgets through
the same atomic, scoped financial command and receipt boundary as accepted
ledger records. Each budget SHALL retain its exact currency, limit, original
anchor, daily/weekly/monthly/yearly interval, explicit bounded planning horizon
and none/positive-only/signed rollover with optional positive cap. Period
identities and generated non-overlapping date ranges SHALL survive restart.

#### Scenario: Anchored custom budget survives restart
- **WHEN** a user creates a two-week EUR 150 expense limit from an explicit anchor through an explicit horizon with signed rollover
- **THEN** restart restores the same budget, cycle, currency, anchor, period identities and rollover policy
- **AND** accepted expense EUR 100 and refund EUR 20 produce spending EUR 80 and remaining EUR 70 in their period without any planning cash movement

#### Scenario: Visible current budget source
- **WHEN** a user opens a saved budget in Planning
- **THEN** its cycle, original currency, dates, limit, carry and source-backed spending can be reviewed and edited
- **AND** hidden presentation does not disclose accepted monetary values through text or accessibility labels

### Requirement: Expense-limit budget correction and calculation

Editing SHALL retain the budget identity and unchanged period identities; stale
revisions and save failures SHALL preserve the accepted budget and entered
values. Calculations SHALL use Core BudgetEngine and ledger records from one
accepted store generation. An expense limit SHALL NOT be presented as available
cash or assigned funding.

#### Scenario: Correct budget and recover receipt
- **WHEN** a user corrects the limit on a retained budget and acknowledgement is interrupted after the atomic save
- **THEN** restart and identical retry return the original result without another budget or period
- **AND** unchanged periods keep their identities and changing the same operation payload conflicts

#### Scenario: Failed or stale budget correction
- **WHEN** storage fails, a foreign scope is selected, a period overlaps, or the expected budget or store revision is stale
- **THEN** no accepted subset changes and the draft remains available for review
- **AND** missing conversion evidence remains a calculation gap rather than complete zero

### Requirement: Durable native savings goals and explicit cash assignment

The native application SHALL save and correct savings goals and shared funding
targets in the accepted financial snapshot. A goal SHALL reference one target
identity, retain explicit original currency and target money, and optionally
retain an amount-by-date deadline. Saving a goal SHALL NOT create a cash
movement or an inferred assignment.

#### Scenario: Goal and corrected target survive restart
- **WHEN** a user saves a EUR 300 goal and later corrects its target to EUR 400
- **THEN** relaunch restores the same goal and shared target identities and exact original currency
- **AND** the accepted account balance and ledger movements are unchanged

#### Scenario: Shared target identity is not copied
- **WHEN** two goal views refer to the same retained funding target
- **THEN** each reads the same assignment identity and the pool deducts it once
- **AND** a target correction retains that identity and its assignments

### Requirement: Explicit cash assignment to savings goals

The user SHALL review and explicitly accept a cash-backed assignment from the
unassigned pool or an eligible active owned account unit. Assignment SHALL use
Core funding acceptance with the current store, principal, access and ledger
generation. Failed, stale or unbacked assignments SHALL preserve the accepted
snapshot and review; replay SHALL return the original receipt without duplicate
assignment.

#### Scenario: Explicit received-cash assignment produces goal progress
- **WHEN** eligible accepted cash is EUR 500 and a user explicitly reviews and assigns EUR 100 to a EUR 300 goal
- **THEN** relaunch reports EUR 100 funded, EUR 200 needed and EUR 400 unassigned through the Core engines
- **AND** no cash movement is created and an identical lost-acknowledgement replay restores the original receipt and one allocation

#### Scenario: Assignment authority and backing are current
- **WHEN** the store, principal, access revision, ledger generation or reviewed source is stale, storage fails, or an assignment exceeds its current received-cash backing
- **THEN** no accepted subset changes and the original review remains available
- **AND** credit and investment accounts are not eligible funding sources

#### Scenario: Received-cash review date remains current
- **WHEN** an assignment review captures the current local Gregorian financial day and explicit financial timezone, but its commit instant resolves to a different day in that zone
- **THEN** a new command requires fresh review instead of assigning against an old day's backing
- **AND** a retained accepted receipt still replays before date or authority freshness checks
- **AND** this bounded native flow uses the validated local timezone captured at review; it does not imply a persisted book financial-clock preference

### Requirement: Savings goal progress and hidden presentation

Goal detail SHALL calculate funded, needed and overfunded values from Core
GoalProgress and FundingEngine using one trusted accepted read. Hidden
presentation SHALL conceal retained monetary values and financial ratios in
visible and accessibility text.

#### Scenario: Goal progress and hidden values

- **WHEN** goal detail opens
- **THEN** funded, needed and overfunded values come from Core GoalProgress and FundingEngine using one trusted accepted read
- **AND** hidden presentation conceals retained monetary values and financial ratios in visible and accessibility text

### Requirement: Native category budgets reserve accepted cash across explicit periods

The native application SHALL create and correct a cash-assignment category
budget through the accepted ledger command boundary. The budget SHALL retain an
explicit original currency, anchored cycle and horizon, one current category
inclusion rule and one envelope funding target. Creation SHALL NOT seed category
records, assign cash, infer expected income, or create a cash movement.

#### Scenario: Explicit category budget and period funding survive restart
- **WHEN** accepted eligible cash is EUR 500, the user creates a named expense category and a cash budget with two anchored weekly periods, then assigns EUR 100 to each exact period
- **THEN** relaunch restores the category, target, budget, period and allocation identities in one scoped accepted snapshot
- **AND** each period has EUR 100 capacity and the unassigned pool is EUR 300
- **AND** cash movements and balances are unchanged by owner creation or assignment

#### Scenario: Cash-budget reviews retain current authority and exact inputs
- **WHEN** the accepted generation, store, principal, access revision, category, period, source, original component, financial day or timezone is stale, or storage fails
- **THEN** a new command rejects without an accepted subset and retains the review for correction
- **AND** an already accepted unchanged command replays before freshness checks
- **AND** hidden presentation conceals retained money and financial ratios while permitting newly typed digits only in the active amount field

### Requirement: Category budget category choice and periods

A user SHALL choose an existing active expense-compatible category or explicitly
create a named category in the same owner command. Cash-assignment periods SHALL
have no expense limit or rollover. Each reviewed assignment SHALL name one exact
retained period.

#### Scenario: Choose a category and fund a period

- **WHEN** a person creates a category budget and assigns cash
- **THEN** they choose an existing active expense-compatible category or explicitly create a named category in the same owner command
- **AND** its periods have no expense limit or rollover, and each reviewed assignment names one exact retained period

### Requirement: Category budget capacity comes from Core

Core BudgetEngine SHALL receive the same accepted FundingRun for that target and
calculate per-period assigned capacity, actual spending and outstanding
remaining funding. Native presentation SHALL distinguish known amounts,
incomplete inputs, exhausted capacity, global backing shortage and zero.

#### Scenario: A classified actual is linked to reserved funding once
- **WHEN** the user saves an EUR 30 expense with the current accepted category and explicitly reviews its accepted component against the first period's allocation
- **THEN** a separate reviewed consumed use reduces that allocation's outstanding money once, and the first period reports EUR 30 spending and EUR 70 remaining through Core
- **AND** the second period retains EUR 100 and the original EUR currency is unchanged
- **AND** replay, duplicate coverage, wrong category, wrong period, an inactive component and changed original payload cannot consume the actual twice

#### Scenario: Multi-period shortage has a real recovery command
- **WHEN** accepted accounting correction lowers current eligible cash below the outstanding reservations across the two periods
- **THEN** the accounting correction remains accepted and the current funding view shows the exact backing shortage and period reservations instead of inventing credit or available income
- **WHEN** the user explicitly reviews and releases unused money from a retained allocation
- **THEN** Core funding acceptance permits the release only when it does not worsen shortage or account-source capacity, and a partial release may leave a visible remaining shortage
- **AND** no allocation is silently moved, repriced or removed, and relaunch retains the release and one receipt

### Requirement: Native planning inputs and reviewed-command references survive interruption
The native application SHALL retain scoped typed planning drafts in a local draft repository. Budget, cash-budget, goal, assignment and funding-use drafts SHALL preserve incomplete raw text, explicit currencies and entity choices, civil dates, cycle and rollover choices, input locale, original owner snapshots, and original operation identities. Draft persistence SHALL use a required revision comparison. Drafts SHALL not grant execution authority or contain a second accepted-command journal.

#### Scenario: Incomplete planning inputs can be paused and reopened
- **WHEN** a user pauses an incomplete planning form with an unselected currency and raw amount text such as `12,`
- **THEN** reopening the local store restores the exact input text, original input locale, owner and operation identities, and explicit unselected choice
- **AND** no accepted financial record, allocation or funding use is created by draft persistence

#### Scenario: A prepared pointer refers to one immutable common review
- **WHEN** a planning form prepares an exact command
- **THEN** the application first retains and reads back that command through the common reviewed-command boundary without dispatch
- **AND** only after that result does it retain the matching operation identity and payload digest in the raw draft
- **AND** retry or relaunch resolves that exact common review or an exact active accepted receipt, instead of rebuilding a changed payload under the retained identity

#### Scenario: Draft write failure and stale editors retain the accepted prior draft
- **WHEN** draft storage denies saving or a second editor writes from a stale draft revision
- **THEN** the previously accepted complete draft remains unchanged and the current editor keeps its unsaved inputs
- **AND** a future draft revision or foreign scope is rejected without an accepted subset or financial dispatch

#### Scenario: Discard does not erase an unresolved financial outcome
- **WHEN** a user discards an unprepared raw draft
- **THEN** the local draft is removed without a financial command
- **WHEN** the draft refers to a retained common review
- **THEN** abandonment requires the exact review and a current authoritative receipt check
- **AND** a known accepted receipt remains accepted, and an unresolved outcome cannot silently become a discarded or changed command

#### Scenario: Old review context cannot authorize a new owner scope
- **WHEN** the store, principal, access revision or book scope changes after a planning draft is retained
- **THEN** the draft remains input provenance and cannot execute in the new context
- **AND** explicit fresh review uses the current trusted read and a new operation identity
