## ADDED Requirements

### Requirement: Manual per-operation conversion

The application SHALL accept a positive exact manual rate for any distinct supported fiat currency pair without network access. The rate SHALL mean destination units per source unit. It SHALL preserve manual provenance and the explicit financial date in the accepted operation. Conversion preview and ledger acceptance SHALL use the same exact calculation and destination minor-unit rounding. Zero rounded movements SHALL be rejected.

#### Scenario: Manual conversion without a provider

- **WHEN** a user enters a positive manual rate for distinct supported fiat currencies
- **THEN** the application returns the converted amount and its immutable manual basis without a provider call

#### Scenario: Invalid manual input

- **WHEN** the rate is zero, negative, malformed, or unrepresentable, the pair has the same currency code, or the amount has invalid precision or rounds to zero
- **THEN** the application rejects the input with an explicit validation error

#### Scenario: Exact preview acceptance

- **WHEN** an operation attaches a manual basis and movements from the conversion preview
- **THEN** the ledger accepts the same destination amount even when the exact product needs more decimal digits than an intermediate Decimal can hold

#### Scenario: Corrected manual rate

- **WHEN** a command replaces an operation with a new manual basis and converted movements
- **THEN** balances reflect the replacement once, replay is idempotent, and the original immutable basis remains unchanged
