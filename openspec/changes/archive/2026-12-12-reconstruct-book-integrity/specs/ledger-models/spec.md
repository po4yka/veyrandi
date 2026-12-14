## ADDED Requirements

### Requirement: Currency-bound transfer entry
The editor SHALL invalidate the received amount and quote when the destination currency changes. A saved transfer SHALL disclose the debit, credit and fee with their currencies and respect hidden amounts.

#### Scenario: Replace a destination
- **WHEN** a person changes USD 100 to EUR 90 at 0.90 to a GEL destination
- **THEN** the source stays and saving requires fresh received terms even after draft recovery

#### Scenario: Transfer receipt
- **WHEN** USD 100 buys EUR 90 with a USD 2 fee
- **THEN** confirmation accounts for the full USD 102 debit and EUR 90 credit and identifies the fee

### Requirement: Indexed operation identity
A book SHALL resolve a submitted operation by identity without a full history scan and SHALL preserve the original outcome across reopen.

#### Scenario: Recover an acknowledgement
- **WHEN** an accepted expense is submitted again after reopen
- **THEN** an identical request returns its receipt once and a changed request with that identity fails
