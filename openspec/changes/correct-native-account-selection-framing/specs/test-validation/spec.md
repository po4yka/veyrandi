## ADDED Requirements

### Requirement: Account replacement uses the actual bounded native edit menu
The Account correction fixture SHALL retain its original press, Select All wait and native replacement command. It SHALL navigate at most one observed native edit-menu page before that unchanged wait, without modifying product behavior or granting unsupported financial or input-layout acceptance.

#### Scenario: Select All is already present
- **WHEN** the original native opening-field press exposes Select All
- **THEN** the fixture performs no paging action
- **AND** the same Select All10-second wait, tap, raw450.25, Done, Save and relaunch assertions remain required

#### Scenario: One owned native menu page
- **WHEN** Select All is absent and one app-owned edit menu contains at least one native MenuItem and exactly one direct-child exact-label Next Page Button
- **THEN** the unique window, Other owner and pager are bound through that native page without assuming a current MenuItem title
- **AND** exactly one app-wide exact-label Next Page Button has the same identifier and frame as the bound owner child
- **AND** original PNG/full AX and measured readiness/geometry are retained before requiring complete finite44-point owner/pager bounds within the owning window and enabled/hittable owner and pager
- **AND** the fixture taps that exact native Next Page once and retains original PNG/full AX afterward
- **AND** the original Select All10-second wait and native replacement still decide success without assuming the destination page contains Select All

#### Scenario: Missing or unsafe native page
- **WHEN** the native edit-menu window, owner or pager is missing, ambiguous, incomplete, non-finite, disabled or unhittable
- **THEN** the fixture records the original captures and a failure before any paging tap
- **AND** no app-wide blind pager action, coordinate fallback, loop, retry, second press, replacement shortcut or timeout increase is permitted
- **AND** all existing ordinary/largest financial, raw-input, focus, privacy and persistence assertions remain unchanged

### Requirement: Account opening is arranged inside its actual native Form
Before the original opening-field wait and single tap/press, the fixture SHALL arrange the same account's real opening row inside its current foreground native Form without changing product behavior, raw input or command assertions.

#### Scenario: Largest sheet opening row is not materialized
- **WHEN** the unique Edit account sheet starts before the opening row in its native Form
- **THEN** the fixture binds the unique owning window, Edit account bar and unlabeled CollectionView, with the original Capital source name in that Form before movement
- **AND** at most four native drags remain inside the measured clear body from the current Form/window intersection below the navigation bar, with overlapping vertical scroll-indicator bounds retained as diagnostics only
- **AND** one global and Form-owned opening field in one cell has identical finite positive field frames, original500.00, enabled/hittable state, at least44x44 native cell and complete cell/input containment before the unchanged wait, tap and single press
- **AND** original window PNG/full AX and measured viewport/movement facts are retained before assertions and that tap

#### Scenario: Opening ownership or framing cannot be proved
- **WHEN** the window, bar, Form, cell or field is missing, ambiguous, non-finite, incomplete, disabled, unhittable or has changed original input after the bounded movements
- **THEN** the fixture retains original captures and fails before tapping the opening field
- **AND** no forced tap, extra press, retry, focus change, timeout increase or weakened financial, Done, rotation, privacy, same-account or relaunch assertion is allowed

### Requirement: Inline Account Save is arranged before its original action
After the original450.25 replacement, Done and rotation checks, the fixture SHALL arrange the exact inline Save inside the same unique native Edit account Form before its unchanged readiness wait and single tap.

#### Scenario: Save is below the largest sheet viewport
- **WHEN** the real inline Save is not materialized or complete after keyboard dismissal and portrait restoration
- **THEN** the fixture uses the same unique window, Edit account bar and Form and at most four native drags inside its measured clear viewport
- **AND** one exact global/Form-owned opening input retains450.25 with no keyboard or saved acknowledgement before and during movement
- **AND** the initial Account name materialization oracle remains required before opening focus and is not reapplied to the later Save phase after that row has scrolled away
- **AND** one global/Form-owned Save Button in one cell has matching finite complete frames, exact Save label, enabled/hittable state and a44-point native cell before the original readiness wait and single tap
- **AND** original PNG/full AX and movement facts are retained before assertions

#### Scenario: Save arrangement cannot be proved
- **WHEN** ownership, original raw input, unsaved state, keyboard absence or complete native Save framing is not proved within the same movement bound
- **THEN** the fixture fails before Save without a forced tap, extra action, retry or longer timeout
- **AND** all original Done, rotation, financial, persistence and relaunch assertions remain required
