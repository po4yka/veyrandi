## ADDED Requirements

### Requirement: Project metadata matches product identity
The bundle identifier and display name in `project.yml` SHALL equal `AppIdentity`, and a tool test SHALL fail when they differ. The application category SHALL be `public.app-category.finance`.

#### Scenario: Drift between project and identity
- **WHEN** `project.yml` changes its bundle identifier and `AppIdentity` does not
- **THEN** the tool test fails and names both values

#### Scenario: Category
- **WHEN** the generated Info.plist keys are read from `project.yml`
- **THEN** the application category is finance

### Requirement: Shell strings use the package catalog
Text shown by `VeyrandiUI` SHALL resolve against the package resource bundle and a string catalog with English and Russian entries, not against the host app bundle.

#### Scenario: Russian locale
- **WHEN** the home screen renders with the Russian locale
- **THEN** its title and description use the Russian catalog entries

#### Scenario: English locale
- **WHEN** the home screen renders with the English locale
- **THEN** its title and description use the English catalog entries
