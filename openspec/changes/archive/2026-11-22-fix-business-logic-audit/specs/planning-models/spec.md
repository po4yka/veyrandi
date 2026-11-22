# Planning models delta

## ADDED Requirements

### Requirement: Planning reads future-linked coverage
A linked actual with a financial date after the cutoff SHALL leave the bill unpaid as of that cutoff. A forecast SHALL count the future payment once on the applicable date.

#### Scenario: Bill linked to a future payment
- **WHEN** a bill due on the fifth is linked to an actual on the fourteenth and read on the tenth
- **THEN** the bill is open at the cutoff and the period forecast includes the future charge once

### Requirement: Budget pace uses occurrence terms
The budget pace SHALL use the account and category of the terms which generated each payment.

#### Scenario: Category changes after a payment
- **WHEN** a payment is due before its rule changes category
- **THEN** the earlier payment stays in the earlier category for budget pace

### Requirement: Challenge summary and day coverage
A challenge SHALL use the same elapsed dates and unknown-day rules for its summary and calendar.

#### Scenario: Future expense and draft on a consumed date
- **WHEN** a challenge sees a future expense or an unreviewed draft on a consumed day
- **THEN** the future expense does not increase current spending and the draft does not make a consumed day unknown

### Requirement: Cap period changes across boundaries
The app SHALL treat an edit as less strict if it can increase permitted spending in any week or month, including weeks that cross a month boundary.

#### Scenario: Weekly 100 changes to monthly 60
- **WHEN** two portions of a week fall in different months
- **THEN** the monthly cap permits 120 in that week and the change waits 48 hours

### Requirement: Subscription year-to-date paid amount
The subscription page SHALL count accepted charges with an explicit link to the subscription and respect the financial date cutoff.

#### Scenario: Unrelated purchase from the same merchant
- **WHEN** a subscription and a one-off purchase share a merchant
- **THEN** the paid total includes the linked charge only
