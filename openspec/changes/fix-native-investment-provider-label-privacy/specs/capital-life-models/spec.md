## ADDED Requirements

### Requirement: Hidden provider price identity
When amounts are hidden, an investment detail SHALL use a neutral localized provider-price label instead of freeform provider identity. Reveal SHALL retain the exact original identifier. The display projection MUST not alter quote values, origin, dates or authority.

#### Scenario: Provider identity contains amount and direction
- **WHEN** a valid provider quote identifier contains money or direction words and amounts are hidden
- **THEN** visible and accessible Detail source text shows the localized neutral provider-price label without the original identifier

#### Scenario: Explicit reveal preserves original facts
- **WHEN** amounts are shown again
- **THEN** Detail shows the exact original provider identifier and leaves the quote unchanged

#### Scenario: Manual source remains localized
- **WHEN** a manual price is displayed in either privacy mode
- **THEN** its existing localized manual-price description is preserved
