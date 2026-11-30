# Spec Delta

## MODIFIED Requirements

### Requirement: Display unit switch

The Overview root SHALL have one switch between the money unit and the life-time unit. The switch SHALL have one button for each unit, and assistive technology SHALL read each button with its name and its selected state. The selected unit SHALL apply on each surface of "Display unit scope". It SHALL stay selected across launches on the device. In the money unit only Overview SHALL show the switch. While the life-time unit is selected, each root screen SHALL show the switch, also during a search, so that one action returns to the money unit. An amount entry field SHALL always use money. The life-time unit SHALL have effect only while a default earning basis is available. On a root that shows a period row, the switch SHALL be at the trailing edge of that row, so that the switch takes no row of its own. On a root with no visible period row, and on each root at an accessibility text size, the switch SHALL be in a row of its own below the large title. In each place the switch SHALL be reachable by assistive technology, and each unit SHALL keep a touch target of at least 44 by 44 points.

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

#### Scenario: Save a basis from the switch

- **WHEN** a person uses the life-time button with no default earning basis and saves a basis in the selection that opens
- **THEN** the life-time unit becomes selected

#### Scenario: Switch during a search

- **WHEN** the life-time unit is selected and a person searches Transactions
- **THEN** the switch stays on the screen

#### Scenario: Money unit on another root

- **WHEN** the money unit is selected and a person opens Transactions
- **THEN** the Transactions screen shows no switch

#### Scenario: Switch in the period row

- **WHEN** Overview is shown on an iPhone at the default text size at the top of its content
- **THEN** the period row is the first row below the large title
- **AND** the switch is at the trailing edge of the period row

#### Scenario: Switch at an accessibility text size

- **WHEN** Overview is shown at an accessibility text size
- **THEN** the switch is in a row of its own between the large title and the period row

#### Scenario: Switch on a root with no period row

- **WHEN** the life-time unit is selected and Capital is shown
- **THEN** the switch is in a row of its own below the large title
