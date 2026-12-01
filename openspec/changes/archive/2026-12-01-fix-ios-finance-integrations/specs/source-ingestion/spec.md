## ADDED Requirements

### Requirement: Durable capture from Shortcuts
Entry actions SHALL import each request once into its book. The bank message action SHALL report success only for input that contains a payment amount.

#### Scenario: Durable capture from Shortcuts
- **WHEN** the app processes an entry request again after its draft was stored
- **THEN** the request produces no second draft

#### Scenario: Bank message without an amount
- **WHEN** the action receives plain text without a payment amount
- **THEN** the person sees that no payment was saved
