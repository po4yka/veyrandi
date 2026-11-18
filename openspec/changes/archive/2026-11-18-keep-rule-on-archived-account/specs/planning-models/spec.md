## ADDED Requirements

### Requirement: Repeating payment on an archived account
A repeating payment or a planned payment whose account is archived SHALL stay editable on that account. The form of an edit SHALL offer the account of the rule besides the active accounts, and SHALL mark it as archived. The form of a new repeating payment SHALL offer active accounts only.

#### Scenario: Edit of a rule on an archived account
- **WHEN** the person archives the account of a repeating payment and then changes the amount of that payment
- **THEN** the account row shows the archived account with its mark
- **AND** the save keeps the rule on that account

#### Scenario: New rule
- **WHEN** the person opens the form of a new repeating payment
- **THEN** the account row offers no archived account
