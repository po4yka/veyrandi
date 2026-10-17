## ADDED Requirements

### Requirement: Native space menu owns a complete touch target

The native space Menu SHALL occupy the first scrollable content header on each root and provide a label touch target of at least 44 by 44 points. The existing app header, including the example-data banner and exit action, SHALL follow it. A normal center tap SHALL open its original active-space picker and Settings command on every root. The shell SHALL use the native inline subtitle placement for the plain space name after the Menu leaves the scroll viewport. It SHALL show no duplicate visible space name at expanded or collapsed rest. Transactions SHALL retain its native navigation-bar search drawer before this content header. Active Search SHALL hide the Menu and retain the existing example banner. It SHALL NOT forward touches from another view or require an alternate tap coordinate.

#### Scenario: Space menu on a List root

- **WHEN** a user selects Transactions, Planning, Capital or Analytics and taps the center of the visible space menu
- **THEN** the original menu opens with the active space selected and the Settings command
- **AND** the menu retains its accessible name and native control behavior

#### Scenario: Space menu on Overview

- **WHEN** a user taps the visible Overview space menu
- **THEN** the same native picker and Settings command open from its complete touch target
- **AND** the title and space context remain available after scrolling

#### Scenario: Space context after scrolling and searching

- **WHEN** the space menu leaves the root scroll viewport
- **THEN** the collapsed native title retains the plain space name without an actionable duplicate
- **WHEN** Transactions Search is active
- **THEN** the native field, keyboard, query and cancellation behavior remain available, the space Menu is absent and an existing example-data banner remains present
- **AND** returning to the expanded root restores the same Menu

#### Scenario: Partially visible and navigation-covered space Menu

- **WHEN** a native root rests with any positive area of the space Menu in the unobscured content viewport
- **THEN** the inline space subtitle remains absent
- **WHEN** native navigation fully covers the Menu, even while its frame remains inside the window
- **THEN** one plain inline space subtitle appears and the covered Menu cannot receive a tap
- **AND** scrolling back restores the original complete Menu and its Settings action

### Requirement: Populated chooser has a stable readable presentation

The native Add chooser SHALL present its financial content over an opaque semantic sheet background. Its ordinary-size initial presentation SHALL remain medium, with native expansion to large. It SHALL prioritize native content scrolling within the medium presentation and retain grabber expansion to large. It SHALL retain recent records, their complete accessible descriptions, Manual entry and the original no-Save chooser contract. At ordinary text sizes, recent rows SHALL use a compact horizontal arrangement only when the complete content fits; otherwise they SHALL retain the vertical arrangement. Accessibility text sizes SHALL use the vertical arrangement. It SHALL pass the existing enforced accessibility audit without an audit filter. While the native chooser is modal, presenting-root controls SHALL remain inactive and excluded from accessibility focus, without changing their rendered content or retained state. Dismissing the sheet SHALL restore the presenting-root controls and accessibility content.

#### Scenario: Populated medium chooser

- **WHEN** a user opens Add over the populated Overview at the ordinary text size
- **THEN** the chooser opens at its original medium detent with its real recent records
- **AND** financial text behind the sheet does not show through the chooser content or navigation
- **AND** the original element-detection, hit-region, description and trait audit passes

#### Scenario: Read recent records without resizing the chooser

- **WHEN** the user scrolls the populated chooser content at medium
- **THEN** the native List scrolls its recent records before resizing the presentation
- **AND** the native drag indicator can still expand the chooser to large

#### Scenario: Modal chooser preserves focus and presenter state

- **WHEN** the ordinary-size populated Add chooser opens at medium
- **THEN** Manual, Close and all three original recent amounts and account descriptions remain accessible
- **AND** presenting toolbar and tab controls cannot be activated while the modal chooser is open
- **WHEN** the chooser closes
- **THEN** its original root menu, toolbar and actual Settings action are available again


#### Scenario: Meaningful recent-record captions retain rendered contrast

- **WHEN** the original populated chooser is displayed at ordinary size in light appearance
- **THEN** each complete original account-and-currency description and the Repeat recent header meets 4.5:1 on its actual native glyph pixels
- **AND** the account descriptions use the canonical secondary-label role rather than inheriting a translucent tint hierarchy from their buttons
- **AND** all original amounts, descriptions, actions, modal focus behavior and the four unfiltered semantic audit types remain required

### Requirement: Add has one native presentation owner

Both shell Add and transaction Edit SHALL use one native page-sheet presentation adapter. Their existing bindings SHALL remain the sources of desired presentation state. The adapter SHALL preserve the current SwiftUI environment and Add state, use explicit Close actions, and own native detents and interactive dismissal. It SHALL initialize ordinary Add at medium, accessibility-size and edit forms at large, expand forms to large, return to medium when Choose method returns to the ordinary chooser, and preserve a user's large chooser detent across unchanged options. Unsaved forms SHALL prevent interactive dismissal. Actual dismissal SHALL complete once before focus return or a queued Settings presentation. Removing the presenting mount SHALL dismiss only its own host. No audit type, financial content or presenting-root inactivity rule is relaxed.

#### Scenario: Add transitions preserve state and dismissal

- **WHEN** a user opens the ordinary Add chooser and expands it with the native grabber
- **THEN** unchanged environment or entry state updates retain that chosen large detent
- **WHEN** a user opens an entry form or transaction Edit
- **THEN** it uses large presentation and retains original draft, save, pause and discard behavior
- **WHEN** Choose method returns to the ordinary chooser
- **THEN** it returns to medium and retains original entry actions
- **WHEN** the sheet actually closes or Settings is requested during its close
- **THEN** completion occurs once, the current route is preserved, and focus or Settings waits for actual native dismissal
