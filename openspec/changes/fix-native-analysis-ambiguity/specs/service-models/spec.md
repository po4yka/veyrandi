## ADDED Requirements

### Requirement: Ambiguous hidden account context needs explicit reveal
Native analysis SHALL require an explicit reveal before selecting, reviewing or generating a hidden account context whose selected currency has multiple active account units. The gate SHALL use the full accepted source read, not partial reviewed facts or retained history. It SHALL preserve selected identities, captured reviews, consent and history. One-account and distinct-currency hidden contexts SHALL remain usable. Reveal SHALL use the existing Hide amounts action and SHALL NOT dispatch a model or imply new consent.

#### Scenario: Two accepted EUR accounts while hidden
- **WHEN** two active EUR account units exist and amounts are hidden
- **THEN** neither ambiguous choice can be selected and a clear Show account details action reveals their actual names before selection

#### Scenario: Hide an already reviewed ambiguous context
- **WHEN** one EUR unit from a two-EUR source has already been reviewed and hidden mode is enabled
- **THEN** generation is blocked without clearing the original review or retained history until an explicit reveal

#### Scenario: Unambiguous hidden context
- **WHEN** a hidden source has one active unit per currency
- **THEN** selection, review and generation remain available with the existing explicit consent
