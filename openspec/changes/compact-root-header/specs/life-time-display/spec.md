# Spec Delta

## MODIFIED Requirements

### Requirement: Display unit switch

The Overview root SHALL have one switch between the money unit and the life-time unit. The selected unit SHALL apply on each surface of "Display unit scope". It SHALL stay selected across launches on the device. While the life-time unit is selected, each root screen SHALL show the switch, so that one action returns to the money unit. An amount entry field SHALL always use money. A root that shows the switch SHALL show it at the trailing edge of the large title row, so that the switch takes no row of its own. At an accessibility text size the root SHALL show the system large title, and the switch SHALL be in a row of its own below the title. In each place, each unit of the switch SHALL keep a touch target of at least 44 by 44 points.

#### Scenario: Select the life-time unit

- **WHEN** a person selects the life-time unit on Overview and opens Transactions
- **THEN** each cost row shows its life time
- **AND** the switch is on the Transactions screen

#### Scenario: Return in one action

- **WHEN** the life-time unit is selected and a person uses the switch on any root screen
- **THEN** each amount shows money again

#### Scenario: Switch without a default earning basis

- **WHEN** a person uses the switch and no default earning basis is selected
- **THEN** the app opens the selection of the default earning basis
- **AND** the unit stays money until a basis is selected

#### Scenario: Switch in the large title row

- **WHEN** Overview is shown on an iPhone at the default text size at the top of its content
- **THEN** the switch is at the trailing edge of the row of the large title
- **AND** the period row is the first row below the title and uses the full width

#### Scenario: Switch at an accessibility text size

- **WHEN** Overview is shown at an accessibility text size
- **THEN** the system large title is shown
- **AND** the switch is in a row of its own between the title and the period row
