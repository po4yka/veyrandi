## ADDED Requirements

### Requirement: Durable native expense-limit budgets
The native application SHALL create and correct expense-limit budgets through the same atomic, scoped financial command and receipt boundary as accepted ledger records. Each budget SHALL retain its exact currency, limit, original anchor, daily/weekly/monthly/yearly interval, explicit bounded planning horizon and none/positive-only/signed rollover with optional positive cap. Period identities and generated non-overlapping date ranges SHALL survive restart. Editing SHALL retain the budget identity and unchanged period identities; stale revisions and save failures SHALL preserve the accepted budget and entered values. Calculations SHALL use Core BudgetEngine and ledger records from one accepted store generation. An expense limit SHALL NOT be presented as available cash or assigned funding.

#### Scenario: Anchored custom budget survives restart
- **WHEN** a user creates a two-week EUR 150 expense limit from an explicit anchor through an explicit horizon with signed rollover
- **THEN** restart restores the same budget, cycle, currency, anchor, period identities and rollover policy
- **AND** accepted expense EUR 100 and refund EUR 20 produce spending EUR 80 and remaining EUR 70 in their period without any planning cash movement

#### Scenario: Correct budget and recover receipt
- **WHEN** a user corrects the limit on a retained budget and acknowledgement is interrupted after the atomic save
- **THEN** restart and identical retry return the original result without another budget or period
- **AND** unchanged periods keep their identities and changing the same operation payload conflicts

#### Scenario: Failed or stale budget correction
- **WHEN** storage fails, a foreign scope is selected, a period overlaps, or the expected budget or store revision is stale
- **THEN** no accepted subset changes and the draft remains available for review
- **AND** missing conversion evidence remains a calculation gap rather than complete zero

#### Scenario: Visible current budget source
- **WHEN** a user opens a saved budget in Planning
- **THEN** its cycle, original currency, dates, limit, carry and source-backed spending can be reviewed and edited
- **AND** hidden presentation does not disclose accepted monetary values through text or accessibility labels

### Requirement: Durable native savings goals and explicit cash assignment
The native application SHALL save and correct savings goals and shared funding targets in the accepted financial snapshot. A goal SHALL reference one target identity, retain explicit original currency and target money, and optionally retain an amount-by-date deadline. Saving a goal SHALL NOT create a cash movement or an inferred assignment. Goal detail SHALL calculate funded, needed and overfunded values from Core GoalProgress and FundingEngine using one trusted accepted read. The user SHALL review and explicitly accept a cash-backed assignment from the unassigned pool or an eligible active owned account unit. Assignment SHALL use Core funding acceptance with the current store, principal, access and ledger generation. Failed, stale or unbacked assignments SHALL preserve the accepted snapshot and review; replay SHALL return the original receipt without duplicate assignment. Hidden presentation SHALL conceal retained monetary values and financial ratios in visible and accessibility text.

#### Scenario: Goal and corrected target survive restart
- **WHEN** a user saves a EUR 300 goal and later corrects its target to EUR 400
- **THEN** relaunch restores the same goal and shared target identities and exact original currency
- **AND** the accepted account balance and ledger movements are unchanged

#### Scenario: Explicit received-cash assignment produces goal progress
- **WHEN** eligible accepted cash is EUR 500 and a user explicitly reviews and assigns EUR 100 to a EUR 300 goal
- **THEN** relaunch reports EUR 100 funded, EUR 200 needed and EUR 400 unassigned through the Core engines
- **AND** no cash movement is created and an identical lost-acknowledgement replay restores the original receipt and one allocation

#### Scenario: Assignment authority and backing are current
- **WHEN** the store, principal, access revision, ledger generation or reviewed source is stale, storage fails, or an assignment exceeds its current received-cash backing
- **THEN** no accepted subset changes and the original review remains available
- **AND** credit and investment accounts are not eligible funding sources

#### Scenario: Shared target identity is not copied
- **WHEN** two goal views refer to the same retained funding target
- **THEN** each reads the same assignment identity and the pool deducts it once
- **AND** a target correction retains that identity and its assignments

#### Scenario: Received-cash review date remains current
- **WHEN** an assignment review captures the current local Gregorian financial day and explicit financial timezone, but its commit instant resolves to a different day in that zone
- **THEN** a new command requires fresh review instead of assigning against an old day's backing
- **AND** a retained accepted receipt still replays before date or authority freshness checks
- **AND** this bounded native flow uses the validated local timezone captured at review; it does not imply a persisted book financial-clock preference
