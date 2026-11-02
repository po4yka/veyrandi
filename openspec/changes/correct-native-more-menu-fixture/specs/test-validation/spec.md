## ADDED Requirements

### Requirement: Exact accepted native More commands

The all-root More inventory fixture MUST require Hide amounts first and exactly one matching privacy command. Overview MUST also contain exactly one Customize Overview command as its second cell. Every other root MUST contain only the privacy command. Extra, missing, duplicated or reordered commands MUST fail. Existing privacy and dismissal assertions MUST remain enforced.

#### Scenario: Overview offers its existing customization

- **WHEN** the accepted English shell opens More on Overview
- **THEN** the ordered cells contain shell.more.amounts and native.overview.customize with their complete current labels
- **AND** no additional cell or duplicate command is accepted

#### Scenario: Other roots retain their privacy command

- **WHEN** the fixture opens More on each other accepted root
- **THEN** exactly one Hide amounts command exists and Customize Overview is absent
- **AND** dismissal still closes the menu without choosing an item
