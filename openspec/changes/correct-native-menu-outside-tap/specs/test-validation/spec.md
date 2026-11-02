## ADDED Requirements

### Requirement: Measured outside-menu dismissal

Native menu-dismissal fixtures MUST use one measured native-window-relative tap
outside the complete owning menu collection and every command frame. They MUST
retain the original screenshot, AX, geometry and chosen point before the tap.

#### Scenario: Complete native menu bounds exceed the painted popup

- **WHEN** the menu collection extends beyond the visibly painted popup
- **THEN** the dismissal point lies outside its complete measured frame and every menu command
- **AND** one native tap must make the original menu item disappear within the original bound

#### Scenario: The free top strip belongs to the system status area

- **WHEN** a native menu viewport leaves space above the actual root navigation bar
- **THEN** the fixture binds one matching native root bar in the same window and excludes the system area above its measured top from candidate targets
- **AND** without a complete 44-point outside band, the largest outside band inset by one point from each edge supplies the target
- **AND** the target still lies outside the complete viewport, with the same single tap and original disappearance deadline
- **AND** missing, ambiguous or invalid native bar geometry fails before any tap

### Requirement: Outside-menu dismissal fails closed and keeps original assertions

Missing, ambiguous, non-finite, empty or unsafe geometry MUST fail without a
tap. The original ten-second menu disappearance assertion and existing privacy,
root and navigation assertions MUST remain unchanged. Fixtures MUST NOT retry or
select a command as a dismissal substitute.

#### Scenario: No verified free point exists

- **WHEN** the owning collection is ambiguous or invalid, or no safe point exists inside the measured window
- **THEN** original pixels, AX and available geometry are retained
- **AND** the fixture fails without tapping or treating missing geometry as successful closure

### Requirement: Accepted native Menu fixture journeys

The five remaining sheet/Menu fixtures SHALL use real first-account setup in fresh stores before accepted-shell commands. They SHALL retain their original Menu, Settings, privacy and semantic-audit checks and require the current localized Manual chooser rather than unavailable-feature copy.

#### Scenario: Three semantic-audit journeys

- **WHEN** the English normal, English largest or Russian largest sheet/Menu audit runs
- **THEN** it reaches the accepted Overview and opens Add, Settings, More and the space Menu
- **AND** elementDetection, hitRegion, sufficientElementDescription and trait remain enforced at every original audit point

#### Scenario: Active-space commands on every root

- **WHEN** the English Menu journey visits all five accepted roots
- **THEN** each Menu retains the selected current space and exactly two rows
- **AND** the Overview Menu Settings command opens the actual Settings sheet

#### Scenario: Russian sheets and Menu

- **WHEN** the Russian journey opens Add from accepted Overview
- **THEN** the actual Manual button has the localized title Вручную
- **AND** Settings privacy checks and the selected-space Menu assertions remain intact
