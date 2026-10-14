## ADDED Requirements

### Requirement: Same-day subscription corrections preserve retired child provenance
A reviewed subscription correction that applies from the first effective day SHALL retire replaced price and recurrence children without dropping their identities or creating overlapping financial effects. The closed reviewed-subscription command SHALL permit retirement only for exact existing children and preserve their retirement on later owner edits. Generic record removal protection SHALL remain intact; new children cannot arrive pre-removed, and retirement must use the captured preparation instant. No correction SHALL rewrite the review operation, digest, full basis, cutoff or time zone to bypass validation.

#### Scenario: First-day annual subscription correction
- **GIVEN** an accepted annual EUR 120 subscription begins on the current financial day with normalized monthly EUR 10 and cash EUR 500
- **WHEN** a correction on that same day changes its annual charge to EUR 180 and is reviewed and accepted
- **THEN** the original price and recurrence identities remain retired, replacement children provide annual EUR 180 and monthly EUR 15, and the owner remains unique after reopen and identical retry
- **AND** actual charges remain zero and cash EUR 500 is unchanged

#### Scenario: Invalid removed subscription children
- **WHEN** a new owner contains an already removed child, or an existing child retirement uses another instant
- **THEN** the financial command is rejected without weakening the generic removed-record guard or changing the accepted owner
