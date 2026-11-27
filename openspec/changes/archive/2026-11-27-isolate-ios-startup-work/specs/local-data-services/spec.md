## ADDED Requirements

### Requirement: Independent local book startup

The iOS app SHALL open a valid local ledger when AI preferences are unavailable. Background discovery SHALL read existing personal books without creating the initial personal registry or ledger.

#### Scenario: AI preferences cannot open
- **WHEN** the AI preferences store cannot open
- **THEN** the ledger remains available and the AI operation reports the storage failure

#### Scenario: Background refresh in the example
- **WHEN** the app receives a background refresh before the person starts a personal book
- **THEN** the next launch still opens the example and the personal ledger and registry remain absent
