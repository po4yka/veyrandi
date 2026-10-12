# Spec Delta

## MODIFIED Requirements

### Requirement: Financial presentation examples remain exact

HTML screen artifacts MUST use synthetic examples selected from current financial
contracts. Expected money values SHALL use exact decimal strings or independently
checked values. Binary floating-point calculations SHALL NOT establish financial
correctness. Affected failure, incomplete-data, and hidden states MUST preserve
their contract meaning.

#### Scenario: Transfer with a fee

- **WHEN** a mockup shows a same-currency transfer and a fee
- **THEN** principal moves between accounts without becoming income or expense
- **AND** account totals reconcile and expense contains the fee once

#### Scenario: Missing rate or unaccepted proposal

- **WHEN** a mockup lacks a required conversion rate or shows a plan, renewal, or AI proposal
- **THEN** a missing rate produces an incomplete combined total
- **AND** an unaccepted intention or proposal leaves the accepted balance unchanged

#### Scenario: Save fails or values are hidden

- **WHEN** a mockup represents a failed save or hidden financial presentation
- **THEN** a failed save retains the draft and does not claim a durable financial effect
- **AND** hidden presentation conceals affected amounts and derived financial cues

#### Scenario: Opening-day and unavailable balances

- **WHEN** an account opens with EUR 1000.00 and records EUR 25.00 expense on that financial day
- **THEN** its balance is EUR 975.00, and a query before the opening reports unknown basis

#### Scenario: Eligible funding and refundable deposits

- **WHEN** the mockup adds investment value or pays a refundable deposit
- **THEN** investment value does not increase eligible received funds, and the deposit changes cash exposure without becoming consumed expense

#### Scenario: Cumulative refunds and subscription candidates

- **WHEN** refunds cumulatively exceed a purchase or a subscription slot has unlinked candidate records
- **THEN** the excess remains reviewable without clamping cash, and candidates remain unconfirmed with currency and link eligibility enforced

#### Scenario: Versioned AI evidence

- **WHEN** accepted source records change after an answer
- **THEN** the answer and its evidence retain one snapshot and show stale status; changing privacy or language does not recalculate the result

#### Scenario: Full comparison horizon

- **WHEN** subscription costs compare future and historical periods
- **THEN** the comparison uses next twelve and last twelve months with actual coverage disclosed

#### Scenario: Generic system-surface privacy

- **WHEN** Lock Screen names and amounts are not permitted
- **THEN** proposed Live Activity output and accessible labels omit private names and values

### Requirement: Native handoff separates design from acceptance

A screen artifact handoff MUST identify source scenarios, native components,
states, expected data, decisions, and evidence gaps. It SHALL select relevant
unit, UI, e2e, and screenshot checks by risk and identify the first TDD slice.
HTML evidence SHALL NOT prove native behavior. Decisions that require system
interaction MUST use an authorized native prototype or remain explicitly unverified.

#### Scenario: Hand off a bounded screen flow

- **WHEN** a contributor delivers an HTML flow for later native implementation
- **THEN** the handoff maps affected scenarios to proposed native checks and the first public test boundary
- **AND** it distinguishes browser observations, simulated outcomes, and unrun native checks
- **AND** an iOS design reference does not change the supported OS version

#### Scenario: A decision depends on native interaction

- **WHEN** the answer depends on VoiceOver, keyboard behavior, gestures, motion interruption, or real glass rendering
- **THEN** the contributor routes the question to the native prototype workflow within authorized scope
- **AND** browser screenshots alone do not mark that behavior accepted

#### Scenario: Adaptive mockup geometry

- **WHEN** Overview tiles enter narrow iPad dashboard columns or cost captions use larger text
- **THEN** figures stay within their cards and captions do not overlap chart marks, verified in a browser

#### Scenario: Preserved destination context

- **WHEN** a reviewer opens a record, switches destinations, and returns
- **THEN** the record route is restored on phone and iPad, without carrying it into another space
