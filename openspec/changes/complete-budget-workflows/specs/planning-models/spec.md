# Spec Delta

## ADDED Requirements

### Requirement: Budget mockup cycles and historical review
The budget mockup SHALL support anchored day, week, biweekly, month, year and custom-date cycles, repeating or one-cycle. It MUST show non-overlapping inclusive periods, the month-end clamp rule, selected history and an optional retained closed basis. Reports SHALL retain calendar months. Invalid dates and incomplete inputs MUST keep the last accepted state.

#### Scenario: Anchored and custom cycles
- **WHEN** a monthly cycle starts on 31 January 2026
- **THEN** its next starts are 28 February and 31 March, with no overlapping day
- **AND** a repeating custom cycle from 1 to 10 September next runs from 11 to 20 September
- **AND** one-cycle stops after its stated end

#### Scenario: Historical correction and closed basis
- **WHEN** a closed limit period has allocation 100 and spending 120, and a correction changes spending to 110
- **THEN** its current spending is 110, retained spending is 120, divergence is -10, and subsequent signed carry recalculates

### Requirement: Budget mockup limit rollover
Expense-limit periods SHALL support none, positive-only and signed rollover, with an optional cap on positive carry. Starting limits, incoming adjustment, spending and remaining MUST be traceable per category and period. Carry from an unfinished period and its descendants SHALL be marked provisional. Cash-assignment periods MUST have no period limit or rollover.

#### Scenario: Signed and capped carry
- **WHEN** a limit 100 has spending 120 and signed rollover
- **THEN** the next limit 100 has capacity 80
- **AND** positive-only carries zero from that deficit, while a positive remainder 40 with cap 25 carries 25

### Requirement: Budget mockup received funding
Cash-assignment category capacity SHALL derive from accepted allocations. The unassigned pool MUST net signed eligible cash and subtract each outstanding purpose once across current and future periods, including plan and goal reservations. Credit, asset value and expected receipts MUST stay excluded. Missing backing SHALL block dependent new allocations; backing loss SHALL expose shortage without changing the ledger.

#### Scenario: Shared current and future backing
- **WHEN** eligible received cash is 500 and accepted current/future assignments reserve 300
- **THEN** assigning 200 leaves zero unassigned, with unchanged account balances
- **AND** a request above 200 changes nothing and explains its shortage
- **AND** a later backing reduction to 400 exposes shortage 100 across retained assignments

#### Scenario: Signed cash and missing rate
- **WHEN** eligible accounts hold 100 and -30
- **THEN** available backing is 70
- **AND** a nonzero eligible unit without a conversion basis reports incomplete backing and blocks dependent assignments

### Requirement: Budget mockup targets and reallocation
Category targets SHALL support fixed, top-up, recurring and amount-by-date contributions, explicit priority/order and minimum/protected reserves. Local selected-category proposals MUST remain previews until accepted. Reallocation and release MUST name both periods and targets, preserve cash/spending, show resulting future shortfalls and require explicit protected release.

#### Scenario: Target contribution and priority
- **WHEN** a top-up target is 100 with 40 held
- **THEN** its suggestion is 60, while a fixed add-100 contribution still requests 100
- **AND** a by-date gap 100 with three slots distributes 33.34, 33.33 and 33.33
- **AND** limited cash follows higher priority, explicit order and stable identity with visible partial shortfalls

#### Scenario: Reviewed move and protected release
- **WHEN** 30 moves from a category with 50 available to one overspent by 30
- **THEN** their available amounts become 20 and zero, with unchanged cash and spending
- **AND** a future-period source displays its new shortage and a protected source requires explicit release confirmation

### Requirement: Budget mockup commit and privacy boundaries
Budget configuration and funding commands SHALL recheck the active space, current write role and reviewed generation. Failure, conflict or cancellation MUST preserve prior state and recoverable input; retry MUST not duplicate an allocation. Hidden values, EN/RU, larger text and iPad MUST retain usable review controls. HTML evidence SHALL remain distinct from native, durable and remote acceptance.

#### Scenario: Failed or stale confirmation
- **WHEN** saving fails or a reviewed source changes before confirmation
- **THEN** no configuration or allocation changes, the draft stays, and retry or refresh review is available
- **AND** Viewer, removed-member and foreign-space mutation attempts change nothing

#### Scenario: Escape keeps a dirty budget draft
- **WHEN** a person edits an envelope and opens the discard alert
- **THEN** Tab stays within the alert, and Escape runs Keep editing
- **AND** the edited amount stays while the accepted budget remains unchanged

#### Scenario: Confirmed limit changes survive an empty corrected period
- **WHEN** a confirmed category limit change remains after its period's only expense is trashed
- **THEN** later rollover retains that period's changed category quotas
- **AND** sparse replay does not skip the accepted limit change

#### Scenario: Linked refund restores only its original funding
- **WHEN** an expense 120 has funding 50 and a linked refund returns 120
- **THEN** outstanding category funding is 50 and unfunded payment is zero
- **AND** a card refund that restores covered funding removes the same repayment claim

#### Scenario: Funding preview includes prior spending coverage
- **WHEN** a person funds an already recorded cash expense 30 from unassigned 470
- **THEN** accepted coverage consumes that assignment and unassigned stays 470
- **AND** funding 470 through a proposal leaves outstanding funding 440 and unassigned 30
- **AND** both reviews show the same resulting pool as confirmation
