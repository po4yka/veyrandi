## ADDED Requirements
### Requirement: Accepted space presentation protects saved names
The shell SHALL validate accepted space presentation against the exact selected registry space, store and principal. Hidden presentation SHALL replace saved restored-space names and monograms with a neutral localized ordinal from the full accepted registry order. Stored original names and financial authority SHALL remain unchanged.

#### Scenario: Hidden restored book keeps exact ordinal through reopening
- **WHEN** a real accepted registry contains two restored books with identical financial names and the second is selected
- **THEN** hidden chrome, Add and form scope labels use its full-registry ordinal and disclose no saved name
- **AND** reopening or showing details preserves the exact selected identity and original name

#### Scenario: Invalid presentation identity is rejected
- **WHEN** the selected descriptor is missing, foreign, duplicated or differs from the financial store or principal
- **THEN** presentation construction rejects the input rather than guessing a name or ordinal

#### Scenario: Personal and locale refresh preserve context
- **WHEN** the built-in Personal space is hidden or the interface locale changes
- **THEN** its localized built-in label stays available and the shell keeps navigation, privacy and accepted identity
