## ADDED Requirements

### Requirement: Measured outside-menu dismissal

Native menu-dismissal fixtures MUST use one measured native-window-relative tap outside the complete owning menu collection and every command frame. They MUST retain the original screenshot, AX, geometry and chosen point before the tap. Missing, ambiguous, non-finite, empty or unsafe geometry MUST fail without a tap. The original ten-second menu disappearance assertion and existing privacy, root and navigation assertions MUST remain unchanged. Fixtures MUST NOT retry or select a command as a dismissal substitute.

#### Scenario: Complete native menu bounds exceed the painted popup

- **WHEN** the menu collection extends beyond the visibly painted popup
- **THEN** the dismissal point lies outside its complete measured frame and every menu command
- **AND** one native tap must make the original menu item disappear within the original bound

#### Scenario: No verified free point exists

- **WHEN** the owning collection is ambiguous or invalid, or no safe point exists inside the measured window
- **THEN** original pixels, AX and available geometry are retained
- **AND** the fixture fails without tapping or treating missing geometry as successful closure
