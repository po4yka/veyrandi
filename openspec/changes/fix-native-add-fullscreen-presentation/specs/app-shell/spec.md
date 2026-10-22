## MODIFIED Requirements

### Requirement: Add sheet host
Toolbar Add SHALL open one full-screen native flow on every root on iPhone and iPad. The flow SHALL retain its working chooser, manual entry, defaults, drafts, exact raw input and save commands. Closing the chooser SHALL preserve the selected destination and all stacks and return accessibility focus to its originating Add control. Opening the flow SHALL NOT itself create a record.

#### Scenario: Open Add
- **WHEN** the user activates Add on any root on iPhone or iPad
- **THEN** the Add flow fills the app window with native navigation and its existing chooser commands
- **AND** the underlying root remains the same but is visually covered
- **AND** no record is created until the existing Save command succeeds

#### Scenario: Close Add
- **WHEN** a page is open in Analytics, the user selects Planning, opens Add, and closes its chooser
- **THEN** Planning is still selected
- **AND** the Analytics page is still open after the user selects Analytics

#### Scenario: Focus after Close
- **WHEN** the user closes the full-screen Add chooser
- **THEN** accessibility focus returns to its originating Add control after native dismissal

#### Scenario: Unsaved entry
- **WHEN** the user edits raw entry text and requests Cancel or another existing close command
- **THEN** the existing Keep editing, draft and Discard choices preserve their current behavior
- **AND** no raw input is silently discarded or saved by a presentation change

#### Scenario: Original accessibility audit
- **WHEN** the English normal, English largest or Russian largest native sheet/menu audit opens Add
- **THEN** the full-window Add navigation geometry passes and every original accessibility audit remains enforced
- **AND** the later Settings, More and space-menu checks remain in the same method

## ADDED Requirements

### Requirement: Exclusive shell modal ownership
Add and Settings SHALL retain one current modal route. Dismissal of one presentation SHALL NOT clear a different current route. Settings SHALL retain its native sheet, operable controls, privacy state and focus return. Record editing SHALL retain its existing sheet and draft safeguards.

#### Scenario: Settings after Add
- **WHEN** the user closes Add and then opens Settings
- **THEN** only Settings is presented in its native sheet
- **AND** closing it preserves the root and returns focus to its originating avatar

#### Scenario: Record correction
- **WHEN** an accepted record opens its existing Edit route
- **THEN** its existing editor sheet, exact values and save or discard rules remain available

#### Scenario: Hidden or inactive app
- **WHEN** amounts are hidden and the app resigns active while Add is open
- **THEN** Add reads the same privacy state and the existing privacy cover protects its scene
- **AND** returning to the app does not save or discard the unfinished entry
