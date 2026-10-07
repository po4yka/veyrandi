## ADDED Requirements

### Requirement: Specific statistical incompatibility reason
A statistical comparison that is unavailable because the selected contract differs from the reference contract SHALL name the first differing contract field in its gap. The fields SHALL be checked in this order: metric, geography, population, reference year, currency, period, vintage, income basis, cohort, components, price basis, normalization, unit. The gap text MUST be "incompatible metric contract: " followed by the field name.

#### Scenario: Different geography
- **WHEN** a selected contract and a reference contract differ only in geography and no transform is given
- **THEN** the comparison is unavailable with the gap "incompatible metric contract: geography"

#### Scenario: Several differences
- **WHEN** the contracts differ in vintage and in price basis
- **THEN** the gap names vintage

### Requirement: Statistical contract identity
A statistical contract SHALL contain visible, trimmed text for its vintage, cohort, components, price basis and normalization, and MUST reject text that is empty after trimming whitespace or that contains control or invisible format characters. An income contract SHALL have a gross or net income basis. A contract for any other metric SHALL have the basis not applicable. Missing contract inputs MUST NOT be inferred.

#### Scenario: Whitespace-only text
- **WHEN** a contract is built with a vintage of three spaces
- **THEN** it fails as an invalid value

#### Scenario: Income without basis
- **WHEN** an income contract is built with the basis not applicable
- **THEN** it fails as an invalid value
- **AND** a net wealth contract with the basis net fails the same way

#### Scenario: Trimmed identity
- **WHEN** two contracts differ only by surrounding whitespace in the cohort
- **THEN** their cohorts and the contracts are equal

### Requirement: Statistical transform scope
An approved statistical transform SHALL connect two contracts of the same metric and the same unit kind. A transform between different metrics, or between a money unit and a duration unit, MUST fail as an invalid value, and no transform SHALL convert one metric into another.

#### Scenario: Cross-metric transform
- **WHEN** a transform from an income contract to a net wealth contract is built with factor 1
- **THEN** construction fails as an invalid value

#### Scenario: Same-metric transform
- **WHEN** a transform from gross income to net income has factor 0.8
- **THEN** it is accepted and the comparison scales the selected value by 0.8

### Requirement: Population reach unavailability reason
Population reach SHALL return an unavailable result with the reason of the failing step. If the statistical comparison is unavailable, the result MUST carry the comparison gaps, or "unavailable statistical comparison" when it has none. If the comparison belongs to a different calculation context, the gap MUST be "unmatched calculation context". If the population contract differs from the compared reference contract, the gap MUST be "unmatched population". The result MUST NOT carry a count in any unavailable case.

#### Scenario: Upstream gap kept
- **WHEN** the comparison is unavailable with the gap "unsupported distribution tail"
- **THEN** population reach is unavailable with the gap "unsupported distribution tail"

#### Scenario: Different population
- **WHEN** the population contract differs from the reference contract
- **THEN** population reach is unavailable with the gap "unmatched population"

#### Scenario: Display quantum
- **WHEN** rank bounds are 0.60 to 0.70, the population is 10000 and the display quantum is 400
- **THEN** the exact bounds are 6000 to 7000
- **AND** the display bounds are 6000 to 7200, rounded outward to multiples of 400
