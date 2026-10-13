# Spec Delta

## ADDED Requirements

### Requirement: Plans mockup discovery
The mockup SHALL search plan names, notes and costs and filter type, status, target/payment date range, category and current book. Archive visibility SHALL remain independent of status. Results and qualified totals MUST keep current-space scope. Empty results SHALL offer clear filters and both creation routes. Search and filters MUST NOT change money.

#### Scenario: Combined filters and scope
- **WHEN** a person searches a name with active purchase, category and date filters
- **THEN** only matching current-book plans appear; clearing restores the list and balances are unchanged

### Requirement: Plan mockup lifecycle and independent facts
The mockup SHALL review draft, active, hold, completed and cancelled states with reasons/dates and archive visibility. Booking and fulfilment SHALL be recorded separately from payment. Completion MUST require selected required costs fulfilled or waived, required stages settled or waived and required milestones done or waived. Cancellation MUST retain payments, deposit exposure and contracts, and release only reviewed unused funding.

#### Scenario: Fulfilled does not mean paid
- **WHEN** a required purchase is delivered but its payment is unpaid
- **THEN** delivery is visible, cash is unchanged and completion stays blocked until payment or an explicit reasoned waiver

#### Scenario: Hold and reopen
- **WHEN** a plan is held then reopened
- **THEN** its dated history remains and no payment or allocation is recreated

### Requirement: Plan mockup milestones and reminder states
The mockup SHALL create/edit ordered required or optional milestones for saving review, quote expiry, payment, booking review and event dates. Status, fulfilment, waiver reason and evidence MUST remain inspectable. Reminder requests SHALL show scheduled/disabled/unavailable in-app states without claiming notification delivery. Pause/cancel SHALL review reminder policy; denied notifications MUST preserve milestone access.

#### Scenario: Required milestone
- **WHEN** required payment is settled but a required milestone remains pending
- **THEN** completion names that milestone; marking it done or waiving it with a reason changes no cash

### Requirement: Plan mockup affordability scenarios
The mockup SHALL retain explicit horizon, balance floor, payment dates, estimates, priority, selected options and dated receipts. It SHALL project signed received cash, active unpaid plan stages, bills and debt commitments once; undated income, rates or obligations MUST qualify coverage. Funding allocations MUST remain purposes, not extra receipts. Preview and snapshot saving MUST NOT change plans or money; applying selected inputs SHALL require a current reviewed command.

#### Scenario: Timing and receipt
- **WHEN** cash 100 and bill 30 precede plan cost 90, with receipt 50 arriving one month later
- **THEN** the early scenario reaches minus 20; moving only the scenario payment after the receipt leaves 30, without changing the plan deadline or cash

#### Scenario: Missing date or changed source
- **WHEN** a receipt has no date or an actual changes after review
- **THEN** coverage stays incomplete or confirmation requires refreshed review; no definitely affordable result or stale change is accepted

### Requirement: Plan mockup option comparison
The mockup SHALL create/edit candidate options for buy-now/later and repair/replace with required/optional/included costs, quantity, one-time/running cost horizon, resale and provenance. Comparisons MUST align currency, horizon and included cost scope and disclose unknown prices, rates or resale. Work/salary/saving equivalents SHALL name an explicit basis; missing earnings MUST remain unavailable. Selecting an option MUST be reviewed and SHALL create no purchase.

#### Scenario: Aligned running costs
- **WHEN** repair costs 100 plus monthly 10 and replacement costs 200 plus monthly 2 over 12 months, with known resale zero
- **THEN** aligned totals are 220 and 224; a 10 net-per-hour basis gives 22 and 22.4 hours, and selecting either records no expense

#### Scenario: Missing resale and differing horizons
- **WHEN** an option lacks a resale estimate or candidates use different horizons
- **THEN** comparison is qualified or requires horizon alignment, rather than treating unknown as zero or presenting unlike totals as directly comparable

### Requirement: Plan mockup command integrity and presentation
Every new command SHALL recheck current key, role and reviewed source generation. Save failure/cancel/conflict MUST keep accepted state and recoverable input; retry MUST be idempotent. Hidden amounts, EN/RU, larger text and compact/iPad routes MUST keep commands usable. Source, template and browser evidence MUST stay distinct from native, durable and remote acceptance.

#### Scenario: Failed or foreign confirmation
- **WHEN** a save fails or the active space/role changes after review
- **THEN** no change applies; the same entered draft can be retried or corrected under its original authorized scope
