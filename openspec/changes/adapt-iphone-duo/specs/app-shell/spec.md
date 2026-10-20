# Adaptive shell delta

## Purpose

Keep native financial tasks usable and continuous as an iPhone window changes
between narrow and wide layouts, including the displays and poses of iPhone Duo.

## ADDED Requirements

### Requirement: Clear native search navigation

Active Transactions search SHALL keep its native sidebar control and title separate at regular width, including accessibility text sizes. The search field SHALL retain one native cancellation action.

#### Scenario: Large text with a sidebar

- **WHEN** Transactions search is active at regular width with accessibility text
- **THEN** the title does not intersect the native sidebar toggle
- **AND** the query, keyboard, and single native Close remain available

### Requirement: Width-adaptive iPhone navigation

On iOS 27 and later, the shell SHALL use native sidebar navigation at regular horizontal size class and native tabs at compact horizontal size class. The same five destinations, selected task, and independent navigation stacks SHALL remain available across changes. iPad adaptive navigation SHALL remain available.

#### Scenario: Wide iPhone becomes narrow

- **WHEN** a user opens an Analytics page on an iPhone and changes between compact and regular width
- **THEN** the native navigation changes between tabs and sidebar
- **AND** Analytics remains selected and the same page stays open
- **AND** all five destinations remain reachable

#### Scenario: Sheet across a width change

- **WHEN** a user opens Add or Settings and changes the available window size
- **THEN** the same task remains presented
- **AND** closing it returns to the same destination and navigation stack

### Requirement: Native actions across bar axes

The shell SHALL supply a localized semantic title and image for Add so the system can select the bar representation. Add, Settings, search, and amount privacy actions SHALL remain reachable with narrow and wide windows, horizontal and vertical bars, and accessibility text sizes. A bar representation SHALL NOT change an action's meaning or identity.

#### Scenario: Add in a constrained bar

- **WHEN** the system uses a vertical or constrained bar
- **THEN** Add retains its localized action name and opens the same entry flow
- **AND** closing entry restores the selected destination

#### Scenario: Search cancellation stays unique

- **WHEN** a user activates search on a narrow or wide iPhone
- **THEN** exactly one native cancellation control is available
- **AND** closing search clears the query and restores Transactions
- **AND** no duplicate app cancellation action is added solely because the width is regular

### Requirement: Continuous entry and financial privacy

Resizing and display changes SHALL preserve active search input, unfinished entry text, and the current review without saving a record. Primary entry actions SHALL stay reachable with the keyboard visible. Hidden amounts and the scene privacy cover SHALL continue to protect financial content during layout changes and app switching.

#### Scenario: Active search while resizing

- **WHEN** a user enters a search query and changes between narrow and wide windows
- **THEN** the exact query remains in the active field
- **AND** exactly one native cancellation action remains available
- **AND** reopening search after cancellation starts with an empty query

#### Scenario: Unfinished amount while resizing

- **WHEN** a user enters an unfinished localized decimal amount and the window changes size with the keyboard visible
- **THEN** the exact text remains available for correction
- **AND** Done and Save remain reachable without an accidental save

#### Scenario: Hidden content and background transition

- **WHEN** amounts are hidden and the app changes size or enters the background with a sheet open
- **THEN** sensitive values stay hidden
- **AND** the privacy cover fills the current scene above native presentations
