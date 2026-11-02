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

#### Scenario: Correct a wage-equivalent source

- **WHEN** net pay changes from EUR 3200.00 to EUR 6400.00 for 160 paid hours
- **THEN** a EUR 1600.00 purchase shows 40 work hours and a 0.25 pay multiple (25 percent) consistently in its card, detail, bar, and accessible text
- **AND** missing or nonpositive pay is unavailable, and hidden mode conceals derived values

#### Scenario: Cancel or reject a profile replacement

- **WHEN** a user opens replacement of an active API profile and cancels or submits an invalid replacement
- **THEN** the previous profile and route remain active without exposing its credential
- **AND** a valid confirmed replacement changes the profile once

#### Scenario: Search current and historical records

- **WHEN** a user searches a saved note, payee, tag, category, original currency amount, or either transfer amount with a date filter
- **THEN** matching accessible records from the selected date scope appear and open their details
- **AND** hidden mode disables amount matching, and unrelated spaces remain excluded


### Requirement: Native handoff separates design from acceptance

A screen artifact handoff MUST identify source scenarios, native components,
states, expected data, decisions, and evidence gaps. It SHALL select relevant
unit, UI, e2e, and screenshot checks by risk and identify a bounded implementation slice.
HTML evidence SHALL NOT prove native behavior. Decisions that require system
interaction MUST use an authorized native prototype or remain explicitly unverified.

#### Scenario: Hand off a bounded screen flow

- **WHEN** a contributor delivers an HTML flow for later native implementation
- **THEN** the handoff maps affected scenarios to proposed native checks and the relevant public behavior boundary
- **AND** it distinguishes browser observations, simulated outcomes, and unrun native checks
- **AND** an iOS design reference does not change the supported OS version

#### Scenario: A decision depends on native interaction

- **WHEN** the answer depends on VoiceOver, keyboard behavior, gestures, motion interruption, or real glass rendering
- **THEN** the contributor routes the question to the native prototype workflow within authorized scope
- **AND** browser screenshots alone do not mark that behavior accepted

#### Scenario: Review Capital targets and savings goal scope

- **WHEN** a reviewer uses Capital history and range controls at compact and iPad widths
- **THEN** displayed hit regions are at least 44 points in both dimensions, with a list alternative for dense charts
- **AND** the card catalog identifies savings goals as planned scope while undecided layouts remain proposals
- **AND** the handoff records browser evidence separately from unrun native checks
