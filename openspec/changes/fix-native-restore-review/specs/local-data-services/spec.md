## ADDED Requirements

### Requirement: Private restore review identifies retained backup facts
Before confirmation, the native private restore review SHALL show the captured backup date and each source book's accepted event, trash, draft, pending command review and analysis counts from the immutable archive. These facts SHALL describe retained source history and SHALL NOT imply execution authority or activation. Hidden destination names SHALL have stable neutral ordinals.

#### Scenario: Equal opening balances with different retained contents
- **WHEN** a person reviews a captured archive before private restoration
- **THEN** the review shows capture date and all retained family counts, including zero
- **AND** the facts come from that archive rather than the live financial book

#### Scenario: Hidden multi-book review
- **WHEN** amounts are hidden and the review contains several destinations
- **THEN** each destination has a distinct neutral ordinal without exposing its entered name

### Requirement: Restore review facts meet the normal text contrast floor
Regular text for backup date, counts, currency and opening balance SHALL meet the DESIGN.md4.5:1 normal contrast floor on the actual review surface. These immutable read-only values SHALL remain legible without requiring Increase Contrast.

#### Scenario: Standard light private restore review
- **WHEN** the person reviews a private restore in standard light appearance
- **THEN** regular date, count, currency and opening-balance values meet at least4.5:1 contrast against their surface
