# Development workflow delta

## MODIFIED Requirements

### Requirement: Shell strings use the package catalog
Text shown by `VeyrandiUI` SHALL resolve against the package resource bundle and a string catalog with English and Russian entries, not against the host app bundle.

#### Scenario: Russian locale
- **WHEN** the app shell renders with the Russian locale
- **THEN** its destination titles, toolbar labels, and messages use the Russian catalog entries

#### Scenario: English locale
- **WHEN** the app shell renders with the English locale
- **THEN** its destination titles, toolbar labels, and messages use the English catalog entries
