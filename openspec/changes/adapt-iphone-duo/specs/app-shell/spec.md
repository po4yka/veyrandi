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

The shell SHALL supply a localized semantic title and image for Add so the
system can select the bar representation. Add, Settings, search, and amount
privacy actions SHALL remain reachable with narrow and wide windows, horizontal
and vertical bars, and accessibility text sizes. A bar representation SHALL NOT
change an action's meaning or identity.

#### Scenario: Add in a constrained bar

- **WHEN** the system uses a vertical or constrained bar
- **THEN** Add retains its localized action name and opens the same entry flow
- **AND** closing entry restores the selected destination

#### Scenario: Customize commands on the outer display

- **WHEN** Overview customization opens on the outer display with accessibility text
- **THEN** its localized Cancel and Done commands are reachable in the native bar
- **AND** Cancel closes the editor and returns to Overview
- **AND** reopening and choosing Done also returns to Overview

#### Scenario: Search cancellation stays unique

- **WHEN** a user activates search on a narrow or wide iPhone
- **THEN** exactly one native cancellation control is available
- **AND** closing search clears the query and restores Transactions
- **AND** no duplicate app cancellation action is added solely because the width is regular

### Requirement: Native form commands across bar axes

Native form and detail toolbar commands SHALL remain reachable when bars change
axis. Commands that rely on a vertical representation SHALL supply semantic
titles and images. Keyboard accessory actions SHALL remain associated with the
keyboard.

#### Scenario: Entry commands with a vertical bar

- **WHEN** the entry form uses a vertical native bar, including the largest Russian text size
- **THEN** Cancel and Choose method retain their localized names and remain reachable
- **AND** focusing an unfinished amount and dismissing its keyboard does not remove those commands
- **AND** the saved form retains its Done command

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

### Requirement: Compact horizontal Add caption

At compact width in a horizontal native toolbar, Add SHALL paint both its approved plus image and localized text caption. Supplying a semantic Label SHALL NOT silently turn that presentation into an icon-only button. Vertical bars and regular-width bars SHALL retain the native icon representation and localized action name.

#### Scenario: Reference phone horizontal Add

- **WHEN** the accepted shell appears on a compact reference phone with a horizontal toolbar
- **THEN** Add shows its localized caption beside the approved plus image on every root
- **AND** its localized accessibility name and existing entry action are retained

### Requirement: Protected inactive entry snapshot

When amount hiding or a lock requires the privacy cover, the coordinator SHALL end editing in the source window before showing that cover. The complete inactive application snapshot SHALL remain opaque except for the app name, including when entry had keyboard focus. Ending editing SHALL NOT save, discard, or normalize an unfinished draft.

#### Scenario: Hidden unfinished entry enters App Switcher

- **WHEN** an unfinished amount `12.` has focus while amounts are hidden and the scene becomes inactive
- **THEN** the real App Switcher card contains only the app-name cover and a uniform opaque surface
- **AND** two inactive and active cycles retain the unfinished unsaved draft
- **AND** explicitly pausing, showing amounts, and reopening the draft reveals exactly `12.`
