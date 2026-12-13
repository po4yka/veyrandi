## ADDED Requirements

### Requirement: Verify the final decision and delivery
A conflict choice SHALL match the accepted decision. A record export SHALL keep the selected book, current export authority and separate cash and allocation amounts until handoff.

#### Scenario: Two open reviews
- **WHEN** the first review completes and a second submits the opposite choice
- **THEN** the app rejects that choice without changing the accepted version

#### Scenario: Related record edits
- **WHEN** a conflicting edit creates a related payee or place
- **THEN** the person can review and apply the complete supported edit together

#### Scenario: Permission changes during delivery
- **WHEN** a book loses export permission while the delivery job starts
- **THEN** the app withholds the bytes and leaves no successful delivery

#### Scenario: Settings CSV
- **WHEN** Settings exports a split expense
- **THEN** the file identifies the allocations separately and counts the movement once

#### Scenario: Single foreign movement
- **WHEN** two versions have equal original amounts but different debits
- **THEN** review identifies both account effects and respects amount hiding

#### Scenario: Account statement PDF
- **WHEN** a transfer has a fee on the source account
- **THEN** the destination statement excludes the source fee allocation
