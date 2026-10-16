## MODIFIED Requirements

### Requirement: Shell strings use the package catalog
Text shown by `VeyrandiUI` SHALL resolve against the package resource bundle and a string catalog with English and Russian entries, not against the host app bundle.

#### Scenario: Russian locale
- **WHEN** the home screen renders with the Russian locale
- **THEN** its title and description use the Russian catalog entries

#### Scenario: English locale
- **WHEN** the home screen renders with the English locale
- **THEN** its title and description use the English catalog entries

#### Scenario: Russian transaction selection
- **WHEN** Transactions opens in Russian and the person enters and leaves record selection
- **THEN** its action reads Выбрать, then Готово, then Выбрать
- **AND** the same native action, current scope and selection behavior remain available at the largest supported text size in both orientations

#### Scenario: English transaction selection
- **WHEN** Transactions opens in English and the person enters and leaves record selection
- **THEN** its action reads Select, then Done, then Select
- **AND** translated user data and financial values are unchanged
