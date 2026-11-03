## ADDED Requirements

### Requirement: Native shared trip balance
A trip with two or more people SHALL split each linked expense, less refunds, equally in minor units, with the remainder to the first people, and SHALL keep balances per currency. Settle up SHALL propose the fewest transfers and, on confirmation, store them as a settlement of the trip. It SHALL write no ledger transaction.

#### Scenario: Uneven payments
- **WHEN** three people share a trip, you pay 100.00 EUR and the second person pays 20.01 EUR
- **THEN** the shares are 40.01, 40.00, and 40.00 EUR and the balances are 59.99, -19.99, and -40.00 EUR

#### Scenario: Confirmed settlement
- **WHEN** the proposed transfers are confirmed
- **THEN** every balance is zero and the book has no new record

### Requirement: Native edit conflict
When another change to a record was saved after the editor opened it, the editor SHALL offer "Keep mine" and "Keep the other change". "Keep mine" SHALL save the edit over the newer version; "Keep the other change" SHALL discard the edit.

#### Scenario: Two edits
- **WHEN** one form saves 20.00 EUR and a second form of the same record then saves 30.00 EUR
- **THEN** the second form shows the choice, and "Keep mine" leaves the record at 30.00 EUR

### Requirement: Native waiting-to-sync marker
A record row SHALL show "Waiting to sync" only while a sync transport has marked the record and not confirmed it.

#### Scenario: Confirmation
- **WHEN** the transport confirms a marked record
- **THEN** its row shows no marker
