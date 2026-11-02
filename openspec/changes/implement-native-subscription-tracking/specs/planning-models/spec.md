## ADDED Requirements

### Requirement: Native subscription setup from a service or the records
Add subscription SHALL offer service templates, a custom subscription, and the repeating charges found in the records. A template SHALL fill the name, the type, and the repeat and SHALL NOT suggest a price. A found charge SHALL become a subscription only when the person picks it, and no payment SHALL be added.

#### Scenario: Pick a found charge
- **WHEN** three monthly 9.99 EUR expenses of one payee are found and the person adds them
- **THEN** one subscription for that payee charges on the same day each month and the ledger has no new expense

### Requirement: Native subscription reactivation
An active subscription whose terms have ended SHALL start again with the same identity from today or later. Earlier terms and recorded payments SHALL stay. A subscription that still charges SHALL NOT reactivate.

#### Scenario: Reactivate an ended plan
- **WHEN** a plan ended on 2026-08-31 reactivates from 2026-10-01 at 13.99 EUR
- **THEN** it keeps its identity and both terms and charges again

### Requirement: Native subscription reminders and website
A subscription SHALL keep a reminder of standard, off, or 0 to 30 days before a charge, and an optional https website. The reminder schedule SHALL plan reminders for charges in the next 60 days and SHALL skip a reminder day before today. Opening the website SHALL ask first.

#### Scenario: Reminder lead time
- **WHEN** today is 2026-09-24 and a subscription with a 3-day reminder charges on the 26th
- **THEN** the first reminder is on 2026-10-23, because 2026-09-23 is past
