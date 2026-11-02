## ADDED Requirements

### Requirement: Focused form input has one unobscured native completion owner

Financial forms SHALL keep their complete raw input clear of native bars, completion controls and the keyboard. Ending input SHALL clear focus without saving, preparing review, changing the entered value or discarding a draft. A correction to keyboard-hosted completion SHALL use the established native form presentation and preserve explicit Cancel, review, Save and privacy behavior. Ordinary Add SHALL remain medium.

#### Scenario: A focused Template amount changes its native viewport

- **WHEN** the keyboard opens or the form viewport changes while the Template amount is focused
- **THEN** the complete original amount remains visible outside native chrome and completion controls
- **AND** Done ends input without saving or changing its exact value
- **AND** the original English and Russian creation, relaunch and editable-use journeys remain required

#### Scenario: A new Goal editor presents before input

- **WHEN** the original Goal editor opens and the user edits its input
- **THEN** native completion introduces no invalid-frame runtime warning
- **AND** the complete original Goal spoken, visible, financial, correction and relaunch checks remain required

### Requirement: Native space menu owns a complete touch target

The native space Menu SHALL occupy the first scrollable content header on each
root and provide a label touch target of at least 44 by 44 points. The existing
app header, including the example-data banner and exit action, SHALL follow it.
A normal center tap SHALL open its original active-space picker and Settings
command on every root. The Menu SHALL NOT forward touches from another view or
require an alternate tap coordinate.

#### Scenario: Space menu on a List root

- **WHEN** a user selects Transactions, Planning, Capital or Analytics and taps the center of the visible space menu
- **THEN** the original menu opens with the active space selected and the Settings command
- **AND** the menu retains its accessible name and native control behavior

#### Scenario: Space menu on Overview

- **WHEN** a user taps the visible Overview space menu
- **THEN** the same native picker and Settings command open from its complete touch target
- **AND** the title and space context remain available after scrolling

### Requirement: Native space menu collapse and search placement

The shell SHALL use the native inline subtitle placement for the plain space
name after the Menu leaves the scroll viewport. It SHALL show no duplicate
visible space name at expanded or collapsed rest. Transactions SHALL retain its
native navigation-bar search drawer before this content header. Active Search
SHALL hide the Menu and retain the existing example banner.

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

The native Add chooser SHALL present its financial content over an opaque
semantic sheet background. Its ordinary-size initial presentation SHALL remain
medium, with native expansion to large. It SHALL prioritize native content
scrolling within the medium presentation and retain grabber expansion to large.
It SHALL retain recent records, their complete accessible descriptions, Manual
entry and the original no-Save chooser contract.

#### Scenario: Populated medium chooser

- **WHEN** a user opens Add over the populated Overview at the ordinary text size
- **THEN** the chooser opens at its original medium detent with its real recent records
- **AND** financial text behind the sheet does not show through the chooser content or navigation
- **AND** the original element-detection, hit-region, description and trait audit passes

### Requirement: Populated chooser arranges recent records by text size

At ordinary text sizes, recent rows SHALL use a compact horizontal arrangement
only when the complete content fits; otherwise they SHALL retain the vertical
arrangement. Accessibility text sizes SHALL use the vertical arrangement. The
chooser SHALL pass the existing enforced accessibility audit without an audit
filter.

#### Scenario: Read recent records without resizing the chooser

- **WHEN** the user scrolls the populated chooser content at medium
- **THEN** the native List scrolls its recent records before resizing the presentation
- **AND** the native drag indicator can still expand the chooser to large

#### Scenario: Meaningful recent-record captions retain rendered contrast

- **WHEN** the original populated chooser is displayed at ordinary size in light appearance
- **THEN** each complete original account-and-currency description and the Repeat recent header meets 4.5:1 on its actual native glyph pixels
- **AND** the account descriptions use the canonical secondary-label role rather than inheriting a translucent tint hierarchy from their buttons
- **AND** all original amounts, descriptions, actions, modal focus behavior and the four unfiltered semantic audit types remain required

### Requirement: Modal chooser keeps the presenting root inactive

While the native chooser is modal, presenting-root controls SHALL remain
inactive and excluded from accessibility focus, without changing their rendered
content or retained state. Dismissing the sheet SHALL restore the
presenting-root controls and accessibility content.

#### Scenario: Modal chooser preserves focus and presenter state

- **WHEN** the ordinary-size populated Add chooser opens at medium
- **THEN** Manual, Close and all three original recent amounts and account descriptions remain accessible
- **AND** presenting toolbar and tab controls cannot be activated while the modal chooser is open
- **WHEN** the chooser closes
- **THEN** its original root menu, toolbar and actual Settings action are available again

#### Scenario: Presented Add publishes its visible controls after navigation

- **WHEN** ordinary Add opens after a Planning workflow or over an Overview with recent records
- **THEN** the rendered medium chooser publishes Manual, Close and its complete current content to native accessibility
- **AND** each original workflow can enter Manual without changing its timeout, tap coordinate or presentation detent
- **AND** subsequent environment updates preserve the same chooser state and modal focus boundary

### Requirement: Add has one native presentation owner

Both shell Add and transaction Edit SHALL use one native page-sheet presentation
adapter. Their existing bindings SHALL remain the sources of desired
presentation state. The adapter SHALL preserve the current SwiftUI environment
and Add state, use explicit Close actions, and own native detents and
interactive dismissal.

#### Scenario: Shell Add and transaction Edit share one adapter

- **WHEN** shell Add or transaction Edit is presented
- **THEN** the one native page-sheet adapter presents it, and its existing binding stays the source of desired presentation state
- **AND** the current SwiftUI environment and Add state are kept, with explicit Close actions

### Requirement: Native Add presentation detents

It SHALL initialize ordinary Add at medium, accessibility-size and edit forms at
large, expand forms to large, return to medium when Choose method returns to the
ordinary chooser, and preserve a user's large chooser detent across unchanged
options. Unsaved forms SHALL prevent interactive dismissal.

#### Scenario: Add transitions preserve state and dismissal

- **WHEN** a user opens the ordinary Add chooser and expands it with the native grabber
- **THEN** unchanged environment or entry state updates retain that chosen large detent
- **WHEN** a user opens an entry form or transaction Edit
- **THEN** it uses large presentation and retains original draft, save, pause and discard behavior
- **WHEN** Choose method returns to the ordinary chooser
- **THEN** it returns to medium and retains original entry actions
- **WHEN** the sheet actually closes or Settings is requested during its close
- **THEN** completion occurs once, the current route is preserved, and focus or Settings waits for actual native dismissal

### Requirement: Native Add dismissal completes once

Actual dismissal SHALL complete once before focus return or a queued Settings
presentation. Removing the presenting mount SHALL dismiss only its own host. No
audit type, financial content or presenting-root inactivity rule is relaxed.

#### Scenario: Dismissal before focus return or Settings

- **WHEN** the sheet actually closes, or its presenting mount is removed
- **THEN** dismissal completes once before focus return or a queued Settings presentation
- **AND** only its own host is dismissed

### Requirement: The daily chart exposes complete usable native semantics

The Overview daily chart SHALL retain its native visual axes, gestures, exact readouts and day-selection slider. Its public accessibility representation SHALL have the whole meaningful chart extent instead of narrow generated date bins. An explicit native Audio Graph descriptor SHALL preserve complete selectable dates, exact spoken currency, zero and nonzero values, and unavailable states without inventing zero values. Hidden amounts SHALL remain concealed.

#### Scenario: Normal-size chart and Menu-region audits
- **WHEN** the original English or Russian normal-size Overview and Menu-region methods audit the native root
- **THEN** every original unfiltered audit type passes and every original Menu center and outer-target probe remains required
- **AND** chart semantics preserve exact data and the native Audio Graph route without changing visual geometry

#### Scenario: Complete daily accessible values
- **WHEN** the chart represents selectable zero, positive, negative or unavailable daily spending
- **THEN** its descriptor retains the full financial dates and exact monetary labels, while unavailable values remain unavailable
- **AND** native day selection and the exact selected readout remain available
- **WHEN** amounts are hidden
- **THEN** neither spoken chart labels nor its Audio Graph exposes financial values

### Requirement: Rotated Budget input remains wholly usable

The native Budget editor SHALL keep the complete active amount field and its label inside the actual usable native Form viewport after rotation. The field SHALL remain clear of navigation, Done, Save, keyboard and visible keyboard accessory regions while retaining focus, exact raw input, form identity and validation. Layout observation SHALL NOT duplicate safe-area padding, add timing delays or cap Dynamic Type.

#### Scenario: Native compact keyboard boundary
- **WHEN** the original normal or largest-text iPhone journey rotates with Limit focused and raw150 entered
- **THEN** the complete native Limit and its label remain above the actual keyboard boundary
- **AND** the same one-activation44-point Done and Save controls retain complete text, original eligibility, exact raw input and editor lifecycle

### Requirement: Budget period headings remain readable native content

Each Budget period SHALL retain its complete start and end dates as a semantic heading inside its native List group. The heading SHALL use the semantic headline font on the group's opaque content surface. It SHALL retain Dynamic Type, the existing date formatting and all original period values. This presentation SHALL NOT change period generation, amounts, rollover or completeness rules.

#### Scenario: Complete period headings and financial readout
- **WHEN** the original light Budget journey opens its regular expense limit
- **THEN** its original full unfiltered system contrast audit passes
- **AND** the complete existing traversal retains all 13 periods, 59 rows, 103 text leaves, exact values and 365-day horizon
- **AND** each complete period date range retains the native heading trait without relying on a translucent section-header presentation

### Requirement: Integrated Add keeps the accepted native medium presentation

Toolbar Add SHALL retain its native medium chooser, native expansion, existing large entry forms and accessibility-size large presentation on iPhone and iPad. The owner decision on 2026-10-22 supersedes the earlier full-screen Add candidate from main. Settings and accepted-record Edit keep their own native sheets. The single modal route, explicit current product context, exact raw input, retained drafts, native Close/Back, privacy cover and return focus SHALL remain required.

#### Scenario: Integrate current main without replacing the medium chooser
- **WHEN** the current main changes are integrated into the Overview follow-up
- **THEN** ordinary-type Add opens at medium with its native grabber and can expand natively
- **AND** Manual entry, Keep editing, saved drafts and direct entry defaults retain their existing exact input and native form presentation
- **AND** the original unfiltered accessibility, cash use/release and app-switcher privacy methods remain enforced on the integrated source
- **AND** the mockup and native handoff describe the same medium/large contract
