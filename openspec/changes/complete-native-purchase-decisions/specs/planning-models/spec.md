## ADDED Requirements

### Requirement: Native purchase check
The native purchase check SHALL show the envelope after, the daily allowance after, work hours, similar purchases in 90 days, and the yearly cost of a repeat, each with a value or a reason that it is not available. It SHALL store nothing; Buy now, Wait, and Skip SHALL have equal weight, and Wait SHALL NOT be offered below the first tier.

#### Scenario: Over the envelope
- **WHEN** the Shopping envelope has 50.00 left and the pay basis is 18.00 an hour
- **THEN** a check of 90.00 shows over by 40.00 and 5 hours

### Requirement: Native pay in parts
Pay in parts SHALL split the price, the fees, and the interest into monthly payments with the remainder in the last payment, and SHALL show the totals only when fees and interest each have a value.

#### Scenario: Four parts with fees
- **WHEN** 600.00 is paid in four monthly parts from 5 Nov with 24.00 fees and 0.00 interest
- **THEN** each payment is 156.00, the total paid is 624.00, and the extra cost is 24.00

### Requirement: Native purchase refund and goal move
Recording a refund SHALL add a separate refund record up to the purchase amount and mark the review refunded. Move to goal SHALL use the goal funding review and keep moved funding apart from the not-spent estimate.

#### Scenario: Refund above the purchase
- **WHEN** a refund of 120.01 is recorded for a 120.00 purchase
- **THEN** it is refused and no record changes

### Requirement: Native purchase reminders and data
Review days and return windows SHALL schedule system reminders with generic text when permission exists. The purchase decisions SHALL be in data export, and restore SHALL remap their references to the restored identities.

#### Scenario: Restored review
- **WHEN** a book with a review of one record is restored to a new space
- **THEN** the review refers to the restored record and a review of a record that was not restored is dropped
