## ADDED Requirements

### Requirement: Hidden planning owner names
Native budget and goal surfaces SHALL replace user-entered owner names with the localized generic Budget or Goal label before visible and accessibility output when amounts are hidden. This SHALL apply to root rows, detail titles and assignment, recorded-spending matching and release review headers. The stored and entered original names SHALL remain exact and become available again when amounts are shown.

#### Scenario: A planning name contains a financial value
- **GIVEN** an accepted budget or goal name contains an amount or financial direction
- **WHEN** the person hides amounts and opens its detail or funding review
- **THEN** neither visible nor spoken owner labels include the original name, while the route remains available with a generic localized label
- **AND** showing amounts again restores the original name without editing the accepted owner or its financial effects

#### Scenario: Hidden planning owner labels are localized
- **WHEN** English or Russian hidden mode displays a budget or goal name in a financial route
- **THEN** it uses the corresponding localized generic label, independent of the content or script of the original name
