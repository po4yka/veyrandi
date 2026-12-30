---
paths:
  - Sources/VeyrandiUI/Shell
  - Sources/VeyrandiUI/Analytics/NativeAnalyticsComparisonPage.swift
  - Sources/VeyrandiUI/Analytics/NativeChangeBridgeMark.swift
  - Sources/VeyrandiUI/ReportMarks/NativeReportMarks.swift
  - Sources/VeyrandiUI/OverviewContent/NativeOverviewTripsList.swift
  - Sources/VeyrandiUI/OverviewContent/NativeOverviewTripLinkPicker.swift
  - Sources/VeyrandiUI/OverviewContent/NativeTripYearLine.swift
  - Sources/VeyrandiUI/Marks/NativeTimeRing.swift
  - Sources/VeyrandiUI/Chrome
  - Sources/VeyrandiUI/Welcome
  - Sources/VeyrandiUI/Navigation
  - Sources/VeyrandiUI/Sheets
  - Sources/VeyrandiUI/Privacy
  - Sources/VeyrandiUI/CategoriesReport/NativeCategoriesBreakdown.swift
  - Sources/VeyrandiUI/CategoriesReport/NativeCategoriesLead.swift
  - Sources/VeyrandiUI/CategoriesReport/NativeCategoriesModel.swift
  - Sources/VeyrandiUI/CategoriesReport/NativeCategoriesText.swift
  - Sources/VeyrandiApplication/Reporting/NativeAnalyticsSpendingTimeline.swift
  - Sources/VeyrandiUI/Calendar/NativePlanningAgendaSection.swift
  - Sources/VeyrandiUI/Calendar/NativeCalendarPage.swift
  - Sources/VeyrandiUI/Calendar/NativeCalendarGrid.swift
  - Sources/VeyrandiUI/Calendar/NativePlannedRows.swift
  - Sources/VeyrandiUI/Planning/NativeScheduleWeek.swift
  - Sources/VeyrandiUI/Overview/NativeOverviewRunway.swift
  - Sources/VeyrandiUI/Overview/NativeOverviewUpcoming.swift
  - Sources/VeyrandiApplication/Overview/NativeOverviewUpcomingProjection.swift
  - Sources/VeyrandiUI/DesignSystem/LumenCalendarTile.swift
  - Sources/VeyrandiPresentation/Locale
  - Sources/VeyrandiUI/Calendar/NativeUpcomingPage.swift
  - Sources/VeyrandiUI/Calendar/NativeUpcomingContent.swift
  - Sources/VeyrandiUI/DesignSystem/LumenAgenda.swift
  - App/NativeAppView.swift
  - App/NativeAmountsHiddenPreference.swift
  - App/NativeAppView+Open.swift
  - App/NativeAppView+Mount.swift
  - App/NativeFirstLaunchView.swift
  - App/NativeOpeningPreference.swift
  - App/NativeAppViewProtection.swift
  - App/SystemSurfaces/Intents/RecordExpenseConfirmation.swift
  - App/SystemSurfaces/SystemSurfaceSearchIndex.swift
  - Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceLink.swift
  - Sources/VeyrandiUI/Finance/NativeTrashList.swift
---
# app-shell Specification

## Purpose
Define the native application shell of Veyrandi. In this repository, the app shell is the container, the toolbar and menus, the sheet hosts, and the privacy cover that this specification defines. A root is the first screen of one destination. The earlier home screen no longer exists. The shell covers the five root destinations, the iPhone and iPad container, and navigation state for each destination. It covers the Add and Settings sheets, the Search and Ask AI entries, and app-wide display privacy. The shell hosts later feature screens. It does not claim any financial feature.

## Requirements

### Requirement: Five root destinations

The app SHALL provide exactly five root destinations in this order: Overview, Transactions, Planning, Capital, and Analytics. The Russian titles SHALL be Обзор, Операции, Планирование, Капитал, and Аналитика. Each destination SHALL have its own fixed symbol, which the app holds in its resources as a custom symbol image. The app SHALL open on Overview. Add, Search, Ask AI, and Settings SHALL NOT be destinations.

#### Scenario: English launch

- **WHEN** the app launches in English on an iPhone
- **THEN** the tab bar shows Overview, Transactions, Planning, Capital, and Analytics in that order
- **AND** Overview is selected and its large title reads "Overview"

#### Scenario: Russian launch

- **WHEN** the app launches with Russian as the device language
- **THEN** the five tab titles read Обзор, Операции, Планирование, Капитал, and Аналитика
- **AND** the Add button reads "Добавить"

#### Scenario: Closed destination set

- **WHEN** the list of destinations is read
- **THEN** it holds exactly the five destinations in the order above
- **AND** every symbol loads from the app resources as a symbol image

### Requirement: One surface from launch to the first figures

From the launch screen to the first Overview figures, the app SHALL show one surface. The launch screen SHALL have the page color. The shell SHALL then show its tab bar or sidebar, the Overview title, the toolbar, and the current month at their final places, with placeholders at the places of the lead caption, figure, flow, and text. The content SHALL replace the placeholders at the same places. No spinner, splash page, or logo animation SHALL show in this time, and a delay or a fade SHALL NOT hide a change of the layout. The ledger read that opens a stored book SHALL also supply the space, the Overview layout, and the ledger session, with no second read for them. While the app lock is on, the lock screen replaces this surface until the person unlocks the app.

#### Scenario: Open a book with accounts

- **WHEN** the app launches and the book had an account at the last opening
- **THEN** each frame has the page color of the current appearance, on the launch screen and in the app
- **AND** the shell and the placeholders show from the first frame of the app
- **AND** the light of Overview starts with the first content of Overview, and it starts one time
- **AND** the page, the toolbar, and the space and Settings buttons of the sidebar accept no tap, and no sheet opens, also not What's New, before the book is open
- **AND** until the book is open, VoiceOver reads one loading element and no tab, toolbar item, or placeholder
- **AND** Customize Overview and the blocks show together with the first figures
- **AND** the placeholders do not show when the first visible block of the last opening was not the cash flow block

#### Scenario: Select a tab before the book is open

- **WHEN** the person taps a tab after the shell shows and before the book is open
- **THEN** the app selects that tab at once and shows an empty page with the page color
- **AND** the tab stays selected when the book opens, and its root replaces the empty page, for the example and for a stored book
- **AND** a touch on a tab that starts before the book is open and ends after it also selects the tab

#### Scenario: No choice yet

- **WHEN** a fresh installation launches, or the person did not select a way in on the welcome
- **THEN** the welcome shows after the launch screen, on the same page color, with no shell, placeholder, or spinner before it

#### Scenario: Prepare the example

- **WHEN** the person selects the example on the welcome
- **THEN** the notice of the example shows at its final place in the Overview content while the app prepares the example
- **AND** the month is the month of the example

#### Scenario: Open a book without accounts

- **WHEN** the app launches and the last opening had no account
- **THEN** an empty page with the page color shows until the [first setup](first-setup.md) replaces it
- **AND** no tab bar and no placeholder show before the setup or during it

#### Scenario: Saved appearance and language

- **WHEN** the person saved a mode, a palette, a language, or a region that is different from the device setting
- **THEN** the first frame of the app uses the saved values
- **AND** the launch screen follows the device mode, because iOS draws it before the app runs

#### Scenario: The book does not open

- **WHEN** the book cannot open
- **THEN** the page of the failure replaces the placeholders and offers its recovery actions

### Requirement: One adaptive container

The tab bar on iPhone and the sidebar on iPad SHALL come from one native container that lists the same five destinations. The shell SHALL NOT replace the container when the size class changes. The selected destination and every destination stack SHALL survive rotation, a change between compact and regular width, and a sidebar collapse.

#### Scenario: iPhone

- **WHEN** the app runs at compact width
- **THEN** the five destinations appear in a native tab bar

#### Scenario: iPad

- **WHEN** the app runs on an iPad at regular width
- **THEN** a native sidebar lists the same five destinations in the same order
- **AND** selecting a destination shows its root

#### Scenario: Sidebar at the largest text size

- **WHEN** the sidebar is shown at an accessibility text size in English, German or Russian
- **THEN** the destination names, the space name and Settings grow with the text size and show no symbol
- **AND** Settings starts at the same edge as the destination names
- **AND** a name breaks between words, or inside a word only at a hyphenation point of the app language, where it shows a hyphen; a part that still does not fit in the width of the system sidebar becomes smaller, to 0.7 of its size at most
- **AND** VoiceOver reads each name with no hyphen

#### Scenario: Width change keeps the state

- **WHEN** a page is open in Analytics and the window changes between compact and regular width
- **THEN** Analytics stays selected
- **AND** the page stays open

### Requirement: Active space is visible

The space avatar in the navigation bar of every root SHALL show the active space. The avatar SHALL show the first character of the space name without a change of case, and its accessibility label SHALL name the active space. The sidebar header on an iPad SHALL also show the active space name. No root SHALL show the space name in its scroll header or in its collapsed navigation bar.

#### Scenario: Space name on every root

- **WHEN** each root is shown at the top of its content
- **THEN** its navigation bar shows the avatar with the monogram of the active space
- **AND** no space name is shown below the large title

#### Scenario: Monogram

- **WHEN** the space name is "Personal", "Личное", or "home"
- **THEN** the monogram is "P", "Л", or "h"

#### Scenario: Empty name

- **WHEN** the space name is empty
- **THEN** the monogram is empty
- **AND** the app keeps running

### Requirement: Independent navigation stacks

Each destination SHALL keep its own navigation stack. Selecting a destination SHALL NOT change the stack of another destination. A destination SHALL show its stack as the user left it when the user returns to it from another destination. A stack SHALL hold only routes that belong to its destination. The modeled stack SHALL equal the pages that are shown; no page SHALL be pushed outside the modeled stack.

#### Scenario: Stack of another destination

- **WHEN** a page is open in Analytics, the user selects Planning, and then selects Analytics
- **THEN** the Analytics stack is unchanged
- **AND** the Planning stack stays empty

#### Scenario: Open page after a tab change

- **WHEN** the Ask AI page is open, the user selects Overview, and then selects Analytics
- **THEN** the Ask AI page is still on top

#### Scenario: Route of another destination

- **WHEN** a stack that holds the Ask AI route is set for Planning
- **THEN** the Planning stack stays empty
- **AND** the Analytics stack is unchanged

#### Scenario: Modeled stack equals shown pages

- **WHEN** the user opens Ask AI and then an analysis history run
- **THEN** the Analytics stack holds the Ask AI route followed by the history run route
- **AND** the back control returns to Ask AI without cancelling a running generation

### Requirement: Opening a route from any destination

Opening a route SHALL select the destination that owns the route and push the route there. It SHALL leave the stacks of the other destinations unchanged. It SHALL NOT push a route that is already on top of that stack.

#### Scenario: Open from another destination

- **WHEN** the Ask AI route is opened while Overview is selected
- **THEN** Analytics is selected
- **AND** the Analytics stack holds the Ask AI route once
- **AND** the Overview stack is unchanged

#### Scenario: Repeated open

- **WHEN** the Ask AI route is opened twice in a row
- **THEN** the Analytics stack still holds the Ask AI route once

### Requirement: Overview month link

A system surface link with a month SHALL select Overview, clear its stack, and show that month when the month is between the first month of the book and the current month. The current month SHALL be the financial month of the current day in the device time zone, whatever calendar the region of the device uses. A month outside these limits SHALL keep the shown month.

#### Scenario: Non-Gregorian region

- **WHEN** the region of the device uses the Buddhist or the Islamic calendar and a link names the current financial month
- **THEN** Overview shows that month

### Requirement: Root toolbar

Every root SHALL show a system large title, except Transactions during a search ([Clear native search navigation](#requirement-clear-native-search-navigation)). Its navigation bar SHALL show the space avatar at the leading edge, a context item, a More menu, and an Add button with a text label. While the large title is collapsed, the avatar SHALL leave the navigation bar so that the inline title fits; it SHALL return when the root is back at the top of its content. The avatar SHALL be a system toolbar control with the glass capsule that the system draws around it. Its frame SHALL be at least 44 points wide and at least as high as the Add button. At regular width and regular height, the avatar SHALL keep its size for the default text at each text size, because the top tab bar leaves no room for a larger one. At accessibility text sizes and at regular width, Add MAY show its symbol only, and its accessibility label SHALL stay "Add". While the large title is collapsed on an iPhone, Add SHALL show its symbol only when its text label leaves no room for the complete inline title and the complete period subtitle, and it SHALL keep its text label when both fit. The room of the navigation bar SHALL make this selection, for each language and device; a text size alone SHALL NOT make it. The top tab bar of an iPad leaves no room for the labeled button, and the system would move it into an overflow button. A pushed page SHALL show the system back control. It SHALL NOT inherit the root toolbar items. A page MAY add its own items.

#### Scenario: Toolbar on every root

- **WHEN** each of the five roots is shown on an iPhone at the top of its content
- **THEN** it shows the avatar, the context item, the More menu, and the Add button with its text label

#### Scenario: Toolbar on an iPad

- **WHEN** each root is shown on an 11-inch iPad or iPad mini in portrait with the top tab bar, at the default or the largest text size, in each interface language
- **THEN** the navigation bar shows the avatar, the context item, the More menu, and the Add button, and Add may show its symbol only
- **AND** its accessibility label is the localized Add label ("Add" in English or "Добавить" in Russian)
- **AND** the system overflow button does not replace Add

#### Scenario: Toolbar in a narrow iPad window

- **WHEN** a root is shown at the top of its content in a compact iPad window, beside the window controls, in English or Russian
- **THEN** Add keeps its text label only when the label fits beside the window controls, the avatar, the context item, and the More menu
- **AND** otherwise Add shows its symbol only, and the system overflow button does not replace Add

#### Scenario: Transactions with record panes

- **WHEN** Transactions shows the list and the record pane on an iPad
- **THEN** the list column shows the avatar and the More menu
- **AND** the context item and Add are at the trailing top of the record pane, next to the actions of the record
- **AND** during a search the record pane shows neither of them
- **AND** while the record pane shows a page opened from the record, the context item and Add are in the list column

#### Scenario: Avatar hit area

- **WHEN** a root is shown
- **THEN** the frame of the avatar control is at least 44 points wide
- **AND** it is at least as high as the frame of the Add button

#### Scenario: Pushed page

- **WHEN** the Ask AI page is open
- **THEN** the navigation bar shows the system back control and the page title
- **AND** it shows no avatar, no More menu, and no Add button

#### Scenario: Collapsed title fits

- **WHEN** Transactions is scrolled on an iPhone until the period row is out of view
- **THEN** the navigation bar shows the inline title "Transactions" without truncation, the context item, the More menu, and Add
- **AND** it shows no avatar
- **AND** the avatar returns when the root is at the top of its content again

#### Scenario: Collapsed title at a large text size

- **WHEN** a root is scrolled on an iPhone in Russian at text size xxxL or larger until the large title is collapsed
- **THEN** the navigation bar shows the inline title of the root, and the period subtitle on Overview, Transactions, and Analytics
- **AND** Add shows its symbol with no text label, and its accessibility label is "Добавить"
- **AND** Add shows its text label again when the root is at the top of its content

#### Scenario: Collapsed title with room for the Add label

- **WHEN** Transactions is scrolled on an iPhone in English at the default text size until the period row is out of view
- **THEN** the navigation bar shows the inline title, the period subtitle, and Add with its text label

### Requirement: Context item by destination

The context item SHALL be Hide amounts or Show amounts on Overview, Planning, and Capital. It SHALL be Search on Transactions and Ask AI on Analytics. Each item SHALL have a label that states its action.

#### Scenario: Overview, Planning, and Capital

- **WHEN** Overview, Planning, or Capital is shown
- **THEN** the context item is the Hide amounts control

#### Scenario: Transactions

- **WHEN** Transactions is shown
- **THEN** the context item is Search

#### Scenario: Analytics

- **WHEN** Analytics is shown
- **THEN** the context item is Ask AI

#### Scenario: Ask AI mark

- **WHEN** Analytics is shown at compact width or compact height, as on an iPhone in portrait
- **THEN** the Ask AI item shows the Thinking Orb beside the short word for AI

#### Scenario: Ask AI mark next to the top tab bar

- **WHEN** Analytics is shown at regular width and regular height, as on an iPad with the top tab bar
- **THEN** the Ask AI item shows the Thinking Orb above the short word for AI, so that Ask AI and Add fit next to the top tab bar

### Requirement: Hide amounts controls show the next action

The toolbar item and the More menu item for Hide amounts SHALL change their label and symbol with the state. They SHALL read "Hide amounts" while amounts are shown and "Show amounts" while amounts are hidden. Their symbol SHALL show the state: an open eye while amounts are shown and a crossed-out eye while they are hidden. The Settings switch for Hide amounts SHALL be on while amounts are hidden.

#### Scenario: Toolbar item changes

- **WHEN** the user activates the Hide amounts item on Overview
- **THEN** the item reads "Show amounts"
- **AND** its symbol changes from the open eye to the crossed-out eye

#### Scenario: Transactions and Analytics keep the eye in the More menu

- **WHEN** Transactions or Analytics is shown on iPhone or iPad
- **THEN** Hide amounts is the first item of the More menu and the toolbar shows no Hide amounts item
- **AND** Add keeps its word on iPhone

#### Scenario: Russian labels

- **WHEN** the device language is Russian
- **THEN** the labels read "Скрыть суммы" while amounts are shown and "Показать суммы" while they are hidden

### Requirement: More menu

The More menu of every root SHALL list Hide amounts or Show amounts as its first item. The other items SHALL be the commands of that root that create or manage content. A read-only space SHALL show no command that changes the book. The menu SHALL NOT repeat a page that the root itself shows or links to: Accounts and Portfolio review on Capital, Plans and Purchase decisions on Planning. Choosing an item SHALL close the menu and act at once.

#### Scenario: Commands of each root

- **WHEN** the More menu opens on Transactions, Planning, or Capital in a writable space
- **THEN** Transactions lists Select, Filters, Import a bank file, Export records, Calendar, and Trash
- **AND** Planning lists its budget, cash budget, subscription, repeating payment, goal, purchase, and expense commands
- **AND** Capital lists New investment holding, New asset, New debt, Save snapshot, Growth scenario, Add account, and Reorder accounts

#### Scenario: First item on every root

- **WHEN** the More menu opens on each of the five roots
- **THEN** its first item is "Hide amounts" while amounts are shown

#### Scenario: Choose the item

- **WHEN** the user chooses "Hide amounts"
- **THEN** the menu closes
- **AND** the item now reads "Show amounts" on every root

#### Scenario: Privacy action reachable on every root

- **WHEN** any root is shown
- **THEN** Hide amounts or Show amounts is reachable from that root without a pushed page
- **AND** the Settings switch offers the same state

#### Scenario: Root command from More

- **WHEN** the user chooses New goal in the More menu of Planning
- **THEN** the menu closes and the goal form opens

### Requirement: Add sheet host

Add SHALL open a sheet on every root. The sheet SHALL state that adding records is not available yet and SHALL offer Close. It SHALL NOT offer Save. It SHALL NOT create or change a record. This sheet is a refusal only and provides no entry. Closing it SHALL leave the selected destination and every stack unchanged. Closing it SHALL return accessibility focus to the Add button.

#### Scenario: Open Add

- **WHEN** the user activates Add on any root
- **THEN** a sheet opens with a Close button, a message that adding records is not available yet, and no Save button

#### Scenario: Close Add

- **WHEN** a page is open in Analytics, the user selects Planning, opens Add, and closes it
- **THEN** Planning is still selected
- **AND** the Analytics page is still open after the user selects Analytics

#### Scenario: Focus after Close

- **WHEN** the user closes the Add sheet
- **THEN** accessibility focus is on the Add button

### Requirement: Settings sheet host

While the device has one space, the avatar SHALL open the Settings sheet on every root. While the device has more than one space, the avatar SHALL open the space menu, and the Settings command of that menu SHALL open the Settings sheet. Settings SHALL show only rows that work: a row that would open an empty feature SHALL be absent. Purchases and access SHALL show only while the App Store offers a product or the person has access. Unfinished changes SHALL show only while a change waits or saved reviews could not be opened. Delete local space SHALL stand in its own group at the end, apart from the daily rows. A choice on a Settings page SHALL apply at once, with no Save button. Every page and sheet that Settings opens SHALL have a Close button. Restore of a backup SHALL stand only beside an action that makes a backup: on the Backup page (Sync and backup when sync is available) and in Import and export. The Backup page SHALL offer Delete a backup only while a backup exists. In the example book the Backup page SHALL say that the example book has no backup. The head of Settings SHALL show one mark for each space of this device, with its name, and New space. Settings SHALL NOT show Join or a disabled placeholder. The mark of the open space SHALL have the selected trait. A choice of another mark SHALL open that space when the marks settle, within 0.4 seconds, and a second choice before that SHALL replace the first one. When the space does not open, the head SHALL show the space that stays open and a message that the records are kept. While the list of spaces cannot be read, the header of This space SHALL name the open space. In hidden mode a space other than Personal SHALL show its number and not its name, also in its mark, and New space SHALL be unavailable. In the example book the head SHALL name the book Example book. The rows SHALL stand in the groups This space, Only you, All spaces, App, and Help, and each row SHALL have a decorative icon that VoiceOver skips. At an accessibility text size the rows SHALL have no icon. A row SHALL show its current value only after the value is read, and no value when the read fails. Close SHALL return to the same destination and stack. Closing it SHALL return accessibility focus to the avatar.

#### Scenario: Open Settings

- **WHEN** the device has one space and the user activates the avatar on any root
- **THEN** the Settings sheet opens with a Close button and the Hide amounts switch

#### Scenario: Change the setting

- **WHEN** the user turns on the Hide amounts switch and closes Settings
- **THEN** every Hide amounts control reads "Show amounts"

#### Scenario: Only operable rows

- **WHEN** the Settings sheet is shown
- **THEN** every row responds to the user
- **AND** no row is disabled, only a placeholder, or a door to an empty page

#### Scenario: Several spaces in the head

- **WHEN** the device has more than one space and Settings opens
- **THEN** the head shows a mark and a name for each space, and only the open space has the selected trait
- **AND** at an accessibility text size the marks are rows that show each name in full

#### Scenario: Choose another space in the head

- **WHEN** the user taps the mark of another space
- **THEN** the space opens, and the mark opens while the mark of the space before folds
- **AND** with Reduce Motion the old mark fades to the new one, with no movement
- **AND** when the user taps the mark of the open space before the marks settle, no space changes

#### Scenario: Current values

- **WHEN** the reporting currency is set and the values are read
- **THEN** the Reporting currency row shows its code, and Appearance, Language and region, AI analysis, and Sync and backup show their state
- **AND** VoiceOver reads the value with the row

#### Scenario: Nothing waits

- **WHEN** no change waits for review
- **THEN** Settings shows no Unfinished changes row

#### Scenario: A choice applies at once

- **WHEN** the user chooses a default account, an entry mode, or a daily logging time
- **THEN** the choice is saved with no Save button
- **AND** a choice made while an earlier one is still saving is saved after it, so the last choice wins

#### Scenario: Close on every page

- **WHEN** the user opens any page or sheet from Settings
- **THEN** the page has one Close button, and it closes Settings

#### Scenario: Focus after Close

- **WHEN** the user closes the Settings sheet
- **THEN** accessibility focus is on the avatar

### Requirement: Search on Transactions

The Search item on Transactions SHALL activate the native search field. The field MAY show under the title at rest. While a search is active in a book with no record, the results area SHALL show "No matching records", also while the person types. This state is a refusal only and provides no search result. While Search is active, exactly one native cancellation Button SHALL be available with its system localized label. The shell SHALL provide its native Close action only when the horizontal size class is regular and the device interface idiom is iPad. That action SHALL have identifier `shell.search.close` and call the native dismissSearch action. At compact width on an iPad and on every iPhone, active Search SHALL have empty app toolbar content and rely on the sole native field cancellation control. The shell SHALL retain avoidHidingContent so the regular-iPad Close remains available. Cancellation at compact and regular width SHALL dismiss the native search interface, clear the query, and return to the root. The active search toolbar SHALL not offer the root sheet actions. A new search after cancellation SHALL start with an empty query. No other destination SHALL offer Search.

While Search is active, the first result rows SHALL come before the summary of the results, so that they show above the software keyboard. The summary SHALL follow the last result row. A row of filter tokens SHALL show only when a filter other than the search text is set; the search field clears its own text.

#### Scenario: Type in a book with no record

- **WHEN** Search is active in a book with no record and the person types
- **THEN** "No matching records" stays in the results area after each character
- Test: `ShellSearchTests.testSearchActivatesTheFieldClearsOnCloseAndClearsExplicitly`

#### Scenario: Results above the keyboard

- **WHEN** the person types a payee in Search on an iPhone and the keyboard is open
- **THEN** the first matching record shows between the field and the keyboard
- **AND** the summary of the results follows the last record

#### Scenario: Clear a search and its filter

- **WHEN** a search has text and no filter
- **THEN** no row of filter tokens shows, and the clear button of the field removes the text
- **WHEN** the person adds a filter to that search and selects Clear in the row of filter tokens
- **THEN** the filter and the text go away
- Test: `ShellSearchTests.testClearRemovesTheFilterAndTheSearchText`

#### Scenario: Compact search cancellation

- **WHEN** Search is active at compact horizontal size class
- **THEN** the native field exposes exactly one cancellation Button with its localized system label
- **AND** app toolbar content is empty, including on a compact iPad window
- **AND** activating the sole control dismisses Search and returns to the Transactions root

#### Scenario: Regular-width search cancellation

- **WHEN** Search is active at regular horizontal size class
- **THEN** exactly one native cancellation Button is available with its system localized label
- **AND** on the regular-width iPad presentation, the sole app-owned Close Button has identifier `shell.search.close`
- **AND** on a regular-width iPhone, app toolbar content is empty and the sole cancellation control belongs to the native field
- **AND** activating the sole control dismisses Search and returns to the Transactions root

#### Scenario: Wide-phone landscape cancellation

- **WHEN** Search is active on a wide phone in landscape
- **THEN** its actual native presentation exposes exactly one cancellation Button, including when its horizontal size class is regular
- **AND** no app-owned `shell.search.close` control is added
- **AND** cancellation clears the query and restores the Transactions root without a runtime-version branch or UIKit search-control manipulation

#### Scenario: One native toolbar trigger

- **WHEN** Transactions is shown on an iPad
- **THEN** its toolbar has exactly one Search trigger
- **AND** that trigger activates the native search field and Cancel returns to the root

#### Scenario: Activate Search

- **WHEN** the user activates Search on Transactions
- **THEN** the search field becomes active
- **AND** the results area states that there are no transactions to search yet

#### Scenario: Enter text

- **WHEN** the user types a query
- **THEN** the results area keeps the no-transactions message
- **AND** no result row appears

#### Scenario: Cancel

- **WHEN** the user cancels the active search through its sole native cancellation control at either horizontal size class
- **THEN** the Transactions root is shown again
- **AND** the search interface is dismissed

#### Scenario: Search again after typing

- **WHEN** the user types a query, cancels Search at either horizontal size class, and activates Search again
- **THEN** the field is active with an empty query
- **AND** typing a new query and closing returns to the same Transactions root

### Requirement: Ask AI page

The Ask AI item on Analytics SHALL push a page in the Analytics stack. The page SHALL offer the free conversation of `DESIGN.md` section 7: a composer, a data scope, a message list, evidence chips and a change preview as a large sheet. It SHALL state the route, and it SHALL NOT use the network until the person sends a reviewed question on a cloud route.

The Analytics root SHALL have no other Ask action. When a person opens the week comparison, the work insight, or the yearly subscription costs from Analytics, that page SHALL offer Ask about this one time if its period can be asked about.

#### Scenario: Open Ask AI

- **WHEN** the user activates Ask AI on Analytics
- **THEN** a page is pushed with a back control, the data scope and the composer, and nothing is sent

#### Scenario: Ask about a report

- **WHEN** the user opens a report from an Analytics card and activates Ask about this
- **THEN** Ask AI opens with the period of that report as the data scope, and nothing is sent
- **AND** the back control returns to the report

#### Scenario: Return

- **WHEN** the user opens Ask AI from the Analytics root and activates the back control
- **THEN** the Analytics root is shown

### Requirement: App-wide Hide amounts

One Hide amounts state SHALL apply to every destination and every sheet. It SHALL keep its value after a relaunch until the person shows amounts. The value SHALL belong to the device: every personal book on the device SHALL share it, and the example book and each test store SHALL keep their own value, so that one UI test SHALL NOT change the next. The app SHALL read the stored value before the first frame (owner decision 2026-12-17). A change in any control SHALL change every control that shows it. The state SHALL change in the model first, and no view SHALL keep its own copy. Controls SHALL change at once with no animation. Every destination and sheet SHALL be able to read the same state, so that a feature screen reads one value.

#### Scenario: Change in the toolbar

- **WHEN** the user hides amounts with the More menu on Overview and opens Settings
- **THEN** the Hide amounts switch is on

#### Scenario: Change in Settings

- **WHEN** the user turns on the Settings switch and selects another destination
- **THEN** the More menu of that destination reads "Show amounts"

#### Scenario: Value in every destination

- **WHEN** amounts are hidden
- **THEN** a view in any of the five destinations and in any sheet reads the hidden state
- **AND** a view outside the shell reads the shown state

#### Scenario: Repeated set

- **WHEN** the state is set to hidden twice in a row
- **THEN** amounts are still hidden
- **AND** setting the state to shown then shows amounts

### Requirement: Names in rows, titles, and choices when amounts are hidden

When amounts are hidden, a row, a page title, a sheet title, a value, and a menu choice that show a saved name from the person SHALL show the words of the name and each digit as "•" (owner decision 2026-12-17). This SHALL apply to the name of a record, an account, a category, a category group, a tag, a payee, a place, a template, a trip, a goal, a plan and its parts, a waiting purchase, a challenge, a shopping list and its items, a habit, a job, an owned item, a weekend budget, an AI review, an API token, and a space. It SHALL apply also to the name of an account, a category, or a category group from an import file. A note is not a name: a title that uses the note of a record SHALL show a neutral text or no text in its place, and the note of an imported row, a plan, a plan stage, and a plan template SHALL not show. The saved name, the accessibility identifier, and the text that the person types SHALL stay exact. The name of a member, a device, a provider, or a model SHALL NOT change. A screen with a stricter rule SHALL keep that rule.

#### Scenario: A row names a shopping list with digits

- **GIVEN** the person has the shopping list "Groceries 2024"
- **WHEN** amounts are hidden
- **THEN** its row in Planning names "Groceries ••••"
- **AND** the row names "Groceries 2024" again when amounts are shown

#### Scenario: An imported row has a note

- **GIVEN** the import review has a row with the note "Call the dentist"
- **WHEN** amounts are hidden
- **THEN** the row shows no note
- **AND** the row shows "Call the dentist" again when amounts are shown

### Requirement: Shell state stays in memory

While the process runs, the shell SHALL keep the selected destination, every stack, and the Hide amounts state across background and resume. Until a later change adds restoration, a relaunch SHALL start on Overview with empty stacks. The Hide amounts state SHALL be the same as before the relaunch.

#### Scenario: Resume

- **WHEN** a page is open, amounts are hidden, and the app goes to the background and returns
- **THEN** the same destination, the same page, and the hidden state are still in place

#### Scenario: Relaunch

- **WHEN** amounts are hidden and the app is terminated and launched again
- **THEN** Overview is selected and no page is open
- **AND** amounts are still hidden in the first frame

#### Scenario: Another test store

- **WHEN** amounts are hidden in one test store and the app is launched with a new test store
- **THEN** amounts are shown in the new store

### Requirement: Names inside sentences when amounts are hidden
When amounts are hidden, a sentence, a button, a field label, a spoken label, or a Siri answer that contains a name from the person SHALL show the words of the name and each digit as "•" (owner decision 2026-12-17). This SHALL apply to a record, an account, a category, a tag, a payee, a budget, a plan and its parts, a template, a subscription in a question, and a space. The stored name, the match of a Siri request, and a copied name SHALL stay exact. A screen with a stricter rule SHALL keep that rule.

#### Scenario: A limit reason names a category with digits
- **GIVEN** the category "Rent 1200" is in a budget
- **WHEN** amounts are hidden and its envelope limit is below its confirmed moves
- **THEN** the reason and its accessibility hint name "Rent ••••"

#### Scenario: A filter token names an account with digits
- **GIVEN** Transactions has a filter for the account "Card 4417"
- **WHEN** amounts are hidden
- **THEN** the token and its Remove filter label name "Card ••••"

### Requirement: Privacy cover trigger

The app SHALL cover its content while the scene is inactive or in the background and amounts are hidden. A later change MAY add another trigger. The cover SHALL appear at once. It SHALL fade out in about 0.2 seconds, and at once when Reduce Motion is on. From the connection of a scene to its first activation, hidden amounts and Hide in the app switcher SHALL NOT show the cover while no book is open, because the launch surface shows no amount. When the book opens before the first activation, the cover SHALL show. The app lock SHALL still show it.

#### Scenario: Hidden and not active

- **WHEN** amounts are hidden and the scene is inactive or in the background
- **THEN** the cover is shown

#### Scenario: Launch with hidden amounts

- **WHEN** amounts are hidden, the app lock is off, and the app launches
- **THEN** the cover is not shown while the scene waits for its first activation and no book is open
- **AND** the cover is shown when the book opens before the first activation
- **AND** the cover is shown when the scene enters the background, also before a first activation

#### Scenario: Hidden and active

- **WHEN** amounts are hidden and the scene is active
- **THEN** the cover is not shown

#### Scenario: Shown amounts

- **WHEN** amounts are shown and the scene is inactive or in the background
- **THEN** the cover is not shown

#### Scenario: Removal timing

- **WHEN** the cover is removed
- **THEN** the removal duration is about 0.2 seconds
- **AND** the removal duration is 0 seconds when Reduce Motion is on

### Requirement: Privacy cover appearance

The cover SHALL be opaque and have one uniform surface across the whole application snapshot outside the app name. It SHALL show no space name, destination, amount, or chrome, including sheet contours and dimmed presenting content. One AppShell integration SHALL render the cover at its owning scene/window boundary above every native sheet. SheetScaffold SHALL NOT add a redundant cover. Content under the cover, including presented sheet content, SHALL be hidden from assistive technology. Showing or removing the cover SHALL NOT dismiss or recreate a sheet, change navigation or hidden state, or affect another window. Removing the root integration or disconnecting its owning window SHALL remove only its owned renderer and observers and restore the underlying accessibility state.

#### Scenario: Cover content

- **WHEN** the cover is shown
- **THEN** the whole application snapshot interior is opaque and uniform outside the app name
- **AND** it shows no application or sheet chrome

#### Scenario: Cover over a sheet

- **WHEN** a sheet is open and the cover is shown
- **THEN** one scene/window cover hides the sheet content, its native contour, and the dimmed presenting content
- **AND** the sheet remains presented with its state intact

#### Scenario: Cover ownership and cleanup

- **WHEN** the AppShell integration is removed or its owning window disconnects
- **THEN** only its owned privacy renderer and observers are removed
- **AND** the underlying accessibility state is restored and no other window is changed

#### Scenario: After return

- **WHEN** the app returns to the foreground
- **THEN** no cover remains and the same destination, page, presented sheet, and hidden state are restored
- **AND** a second background/foreground cycle protects the same snapshot and restores the same controls
- **AND** showing amounts again leaves the real root or sheet visible in the app switcher and its controls reachable after return

### Requirement: Complete English and Russian strings

Every string that the shell shows SHALL have English and Russian entries in the package catalog and SHALL be a whole phrase. With Russian as the device language, the titles, labels, messages, and the system-owned controls of the shell SHALL appear in Russian. Shell strings SHALL contain no emoji and no exclamation mark.

#### Scenario: Catalog is complete

- **WHEN** every shell string is looked up in English and in Russian
- **THEN** each has an entry in both languages

#### Scenario: System-owned controls in Russian

- **WHEN** the app launches with Russian as the device language, the user opens the Add sheet, and the user activates Search on Transactions
- **THEN** the Close control has its Russian accessibility label
- **AND** the search Cancel control has its Russian label

#### Scenario: Surfaces in Russian

- **WHEN** the app runs with Russian as the device language and each surface is shown
- **THEN** the root empty states, the Add message, the Settings rows and footer, the period row and its menu, the Search message, and the Ask AI message read in Russian

### Requirement: Accessible names and stable identifiers

Every control in the toolbar, the menus, and the sheets SHALL have a localized accessibility label that states its purpose. With one space, the avatar opens Settings and its label SHALL name Settings and the active space. With more than one space, the avatar is the space menu and its label SHALL name the active space as "Space: <name>". The header of the iPad sidebar SHALL keep the label "Space: <name>". Elements SHALL have identifiers that do not depend on the language, in the form `shell.<area>.<element>`. Tab identifiers SHALL be `shell.tab.` followed by the lowercase English destination name.

#### Scenario: Avatar label

- **WHEN** the book has one space, the active space is "Personal", and the language is English
- **THEN** the avatar label is "Settings · Personal"

#### Scenario: Space menu label

- **WHEN** the book has two spaces, the active space is "Personal", and the language is English
- **THEN** the avatar label is "Space: Personal"
- **AND** in compact width the avatar is the one control whose label names the space

#### Scenario: iPad sidebar header

- **WHEN** the app shows the iPad sidebar and the active space is "Personal"
- **THEN** the header of the sidebar has the label "Space: Personal"

#### Scenario: Settings row of the iPad sidebar

- **WHEN** the app shows the iPad sidebar in portrait or in landscape, in a left-to-right or a right-to-left language
- **THEN** the symbol and the text of the Settings row align with those of the destination rows

#### Scenario: Period row label

- **WHEN** Transactions shows September 2026 and the language is English
- **THEN** the selected period has the label "Month" and the value "September 2026"

#### Scenario: Same identifiers in both languages

- **WHEN** the tab identifiers are read for English and for Russian
- **THEN** each tab has the same identifier in both languages, for example `shell.tab.overview`
- **AND** the system exposes the tab identifier to UI tests late or not at all (never at launch on the iOS 26.5 runtime, and on many launches not on the iOS 27.0 runtime), so UI tests identify a tab by its order and its label

#### Scenario: Icon-only controls

- **WHEN** a control shows only a symbol
- **THEN** its accessibility label states its action and does not name the symbol

### Requirement: Readable at accessibility text sizes

At every text size up to the largest accessibility size, the empty-state title and message SHALL wrap and SHALL NOT truncate. The system navigation title keeps native behavior. At the largest accessibility size the system can end a long large title with an ellipsis, because a native large title does not wrap, so the full name SHALL stay readable in the label of the selected tab and in the empty-state title. The tab bar, the avatar, the context item, the More menu, and Add SHALL stay reachable.

Empty-root content SHALL use native vertical scrolling when its title, symbol and description exceed the unobscured content viewport. Content that fits SHALL remain centered. The complete title and the complete description SHALL each be reachable for reading inside that viewport, without navigation, search or tab chrome covering their pixels. Scrolling SHALL preserve the selected root, navigation state, native toolbar and current appearance. The correction SHALL NOT reduce text size, cap Dynamic Type, replace text, or introduce truncation. An AX frame MAY include blank leading outside the viewport only when the entire canonical phrase is proved in its actual visible pixels. No missing glyph, line or ellipsis is accepted. This scroll contract applies to empty roots; the separate Add-sheet contract is unchanged.

At every text size, a sheet title that does not fit between the bar buttons SHALL wrap on its own row below them and SHALL NOT end with an ellipsis. At an accessibility text size in a regular height, a sheet SHALL show Cancel and its confirmation action on the first row and its complete title on the next rows, and VoiceOver SHALL read that title as a heading. The title stays in view when the form scrolls, and text that scrolls below a title on its own row is not readable through that row. A long hint of a price field wraps and does not end with an ellipsis. A segmented choice in a form SHALL be a vertical list, and a value picker in a form SHALL show its complete value and open its options as a menu. The choice of an option SHALL keep the other entries of the form. At an accessibility text size or in a compact height, the sheet that names a space SHALL put its action in the top bar beside Cancel, and its hint below the field, above the explanation, so that no control covers a text of the form.

#### Scenario: Largest text size

- **WHEN** the Overview root renders at the largest accessibility text size on a phone
- **THEN** the full empty-state title is readable without an ellipsis

#### Scenario: Long sheet title at the default size

- **WHEN** the New shopping list sheet opens in Russian at the default text size
- **THEN** its complete title is below Cancel and Save

#### Scenario: Long price hint at the default size

- **WHEN** Add item of a shopping list opens in Russian at the default text size
- **THEN** the complete hint of the price field is readable

#### Scenario: Form controls at the largest size

- **WHEN** a Life tools form is shown in Russian at the largest accessibility text size
- **THEN** its complete title is below Cancel and Save
- **AND** each option of the habit result takes its own row
- **AND** the category picker shows its complete value
- **AND** the rows that scroll below the title are not readable through it

#### Scenario: Name of a new space at the largest size

- **WHEN** the New space sheet opens at the largest accessibility text size with the keyboard shown
- **THEN** Create, the field, the hint, and the explanation do not cover each other, and assistive technology finds each of them
- **AND** Create can be used without a scroll while the keyboard is shown
- **AND** text that scrolls is not readable behind the title

#### Scenario: Controls at the largest size

- **WHEN** the app runs at the largest accessibility text size
- **THEN** the five tabs, the avatar, the context item, the More menu, and Add can be activated

#### Scenario: Largest empty root in a short viewport

- **WHEN** the English Transactions empty root is shown on a phone in landscape at the largest accessibility text size
- **THEN** native vertical scrolling reaches the complete title and description within the unobscured content viewport
- **AND** neither target is accepted while its pixels lie behind the tab bar or other native chrome
- **AND** the selected Transactions root and its native controls remain usable

#### Scenario: Empty root that fits

- **WHEN** empty-root content fits the unobscured content viewport at normal text size
- **THEN** the native empty state remains centered with its existing text, symbol and appearance

#### Scenario: Add message at the largest size

- **WHEN** the Add sheet opens at the largest accessibility text size, in English or in Russian
- **THEN** the title and the message of the sheet lie fully inside the window without a scroll

#### Scenario: Longest Russian title

- **WHEN** Planning is shown in Russian at the largest accessibility text size
- **THEN** the full name "Планирование" is readable in the label of the selected tab and in the empty-state title
- **AND** the large navigation title can end with the ellipsis of the system

### Requirement: Tint and glass

The app tint SHALL be the tint of the default palette in the color token source (`docs/design/color-tokens.json`, change rebuild-color-system), with its light, dark, and increased-contrast values. Only controls and selection SHALL use the tint. Liquid Glass SHALL appear on system navigation, on controls, and on floating elements, and SHALL NOT be a content surface. The shell SHALL NOT use a gradient other than the aurora behind a root, which the surface-layers capability defines. It SHALL NOT add a haptic or custom motion to tabs, Add, or menus. System materials and the tinted Add button SHALL follow Reduce Transparency, Increase Contrast, and Differentiate Without Color.

#### Scenario: Light tint

- **WHEN** the tint is read for the light appearance
- **THEN** it equals the light tint of the default palette in the color token source

#### Scenario: Dark tint

- **WHEN** the tint is read for the dark appearance
- **THEN** it equals the dark tint of the default palette in the color token source

#### Scenario: Ink on the tint

- **WHEN** the shell draws text or a glyph on a tint fill, such as the avatar monogram
- **THEN** it uses the on-tint color of the default palette in the color token source for the current appearance
- **AND** the contrast of the ink on the tint is at least 4.5 to 1 in both appearances, and at least 7 to 1 with Increase Contrast

#### Scenario: Native feedback only

- **WHEN** the user changes a tab, activates Add, or opens a menu
- **THEN** only the system feedback and the system motion occur

#### Scenario: System accessibility settings

- **WHEN** Reduce Transparency or Increase Contrast is on
- **THEN** the bars, the menus, and the Add button stay legible

#### Scenario: Aurora behind the Overview root

- **WHEN** the Overview root is shown
- **THEN** the aurora in its hero zone is the only gradient that the shell draws, behind the page

#### Scenario: Other root

- **WHEN** the Transactions, Planning, Capital, or Analytics root is shown
- **THEN** the shell draws the neutral page with no aurora

### Requirement: No new data access or permission

The shell SHALL NOT request a permission, use the network, read or write app storage, or collect data. The privacy manifest and the usage descriptions SHALL NOT gain an entry for the shell.

#### Scenario: Privacy declarations

- **WHEN** the change is complete
- **THEN** the privacy manifest still declares no collected data and no accessed API types
- **AND** the Info.plist keys add no usage description

#### Scenario: No storage

- **WHEN** the shell source is reviewed
- **THEN** it has no call that reads or writes app storage or the network

### Requirement: Empty Transactions results remain complete at compact accessibility height
The native Transactions empty-result presentation SHALL retain its complete localized message without font caps or shrinking. At compact vertical size class with accessibility Dynamic Type, it SHALL prioritize the text over the decorative search image. Other size contexts SHALL retain the existing image and label. Query, privacy, commands and navigation semantics SHALL remain unchanged.

#### Scenario: Compact accessibility presentation
- **WHEN** a successful Transactions query is empty and the local vertical size class is compact with an accessibility Dynamic Type size
- **THEN** the native unavailable view presents the complete existing empty-result text without its decorative magnifying-glass image
- **AND** the same strict whole-message viewport checks and bounded native reveal decide whether it is completely readable above the native tab bar
- **AND** no font cap, fixed height, language special case or clipping allowance is introduced

#### Scenario: Existing ordinary and regular-height presentation
- **WHEN** the local vertical size class is not compact or Dynamic Type is not an accessibility size
- **THEN** the existing native unavailable label and magnifying-glass image remain
- **AND** the same complete localized empty-result text is retained

#### Scenario: Rotation and query preservation
- **WHEN** the accepted Transactions root rotates or native Search closes through its existing Close action
- **THEN** only the empty-result label presentation follows the current native environment
- **AND** existing Search, keyboard, Close, root-selection, menu and query/filter assertions remain unchanged
- **AND** financial values, hidden-amount rules and nonempty or invalid-query branches do not change

### Requirement: Native calendar day view
Transactions SHALL open a month calendar that shows the spending of each day and opens the records of a selected day.

#### Scenario: Empty day
- **WHEN** the person selects a day without records
- **THEN** the day shows "No records on this day" with the "Add a record" action of an empty month

### Requirement: Native What's new
The app SHALL show What's new once after an update when a version after the last seen one, up to the running one, has listed changes. The sheet SHALL list the changes of each such version, the newest first, so an update that skips a version keeps the notes of the skipped version. It SHALL NOT show at first launch, over another sheet, or over the app lock. Settings SHALL open the changes of the running version again.

#### Scenario: First launch
- **WHEN** the app starts for the first time
- **THEN** What's new does not show

#### Scenario: Skipped version
- **WHEN** the last seen version is 0.9.0, version 0.10.0 has listed changes, and the app updates to 0.10.1, which has none
- **THEN** What's new shows the changes of 0.10.0

### Requirement: Native month review story
The Reports list SHALL open a story of the last complete month and of the current month so far. Each amount SHALL have a source row.

#### Scenario: Current month
- **WHEN** the person opens the current month
- **THEN** the story says that the month is incomplete and through which day

### Requirement: Root header ownership preserves app content

Each accepted root SHALL keep its app-provided root content below the system large title. Overview, Transactions, and Analytics SHALL render one period row there, and the row SHALL NOT replace that content. No root SHALL render a space Menu in its scroll content. In example mode each root SHALL show one example notice with the start-own-data command as the first row of its scroll content, above the period row, and Settings SHALL show the same notice below its head. Search on Transactions SHALL hide the notice with the period row. No bottom accessory of the tab container SHALL show the notice. The notice SHALL be one line. Its text SHALL NOT grow above the largest standard text size, and the Large Content Viewer SHALL show it at a larger size. When the name and the command do not fit in the line, the notice SHALL be one control that shows the command after one activation.

#### Scenario: Personal roots without an example banner

- **WHEN** the user opens each of the five accepted roots outside Search
- **THEN** no space Menu is rendered in the native scroll content
- **AND** Overview, Transactions, and Analytics each render one period row
- **AND** the effective target of the selected period is at least 44 by 44 points and does not cover the large title
- **AND** ordinary activation of the selected period opens the period menu
- **AND** in an iPad window each part of the selected period responds to a tap, in portrait and in landscape
- **AND** in an iPad window where two columns of 380 points fit beside the margins (456 points at xxL and larger), Planning, Capital and Analytics show their content in two lists side by side: the first starts at the edge of the large title, the second ends at the trailing margin, also in a right-to-left language
- **AND** in a narrower window and at accessibility text sizes the content of these roots is one column in the middle of the space beside the sidebar
- **AND** a change between one and two columns keeps the scroll place of the first list

#### Scenario: Example roots keep their exit

- **WHEN** the isolated example is open on each accepted root
- **THEN** each root shows one example notice at the top of its content
- **AND** the notice scrolls with the content and covers nothing
- **AND** the notice retains the start-own-data command
- **AND** Settings shows the same notice and command

#### Scenario: Transactions Search in the example

- **WHEN** Search is presented on Transactions in the isolated example
- **THEN** the period row and the example notice are absent
- **AND** closing Search restores exactly one period row and one example notice

#### Scenario: Native List host keeps the visible space context

- **WHEN** the period row crosses the viewport boundary inside a native List host
- **THEN** positive visible intersection keeps only the content row, while complete occlusion yields exactly one plain inline period subtitle
- **AND** the measured root viewport is not inset twice and original activation, Search and return behavior remain intact

#### Scenario: Current native layouts remain intact

- **WHEN** the header is mounted on the current Overview and List roots
- **THEN** Overview keeps its existing ScrollView and content
- **AND** the List roots keep their native List
- **AND** a collapsed native navigation bar of Overview, Transactions, or Analytics shows the plain period subtitle

#### Scenario: Example disclosure retains a submitted Search context

- **WHEN** the isolated example Search submits its unique amount query 30.80 in English or 30,80 in Russian
- **THEN** pre-submission Search exposes its keyboard and sole native Close while hiding the period row, and native Return dismisses the keyboard while retaining exact query, exactly one real matching event ending 000000000084 and selected Transactions
- **AND** actual collapsed/expanded content visibility is checked without relying on framework-private or English image identifiers
- **AND** the lazy result is reached within eight native movements, with the existing 44-point positive drag floor and unchanged gesture timings; bounded uptime and geometry observations preserve the original synchronization
- **AND** after the result checks, an explicit native field tap may restore focus solely for Close; no result traversal follows that focus tap and passive exact-query/root checks remain
- **AND** Close restores the unique period row and the example notice, and clears prior query and localized Clear search and filters action; reopened Search is proved empty before typing and resubmitting the same real query
- **AND** after Search closes, when the name and the command do not fit in the line, the one enabled hittable notice control shows the actual exit command after one activation and removes it after one dismissal
- **AND** a second activation of the notice, actual exit activation and setup persistence after relaunch remain required

#### Scenario: Complete example poses use a fixed lifecycle boundary

- **WHEN** the complete example journey has passed all Portrait assertions
- **THEN** the fixture terminates and relaunches once with the same arguments and isolated real store before Landscape
- **AND** each pose retains all five roots, real period menu commands, submitted Search query and result, notice command visibility and Close/reopen checks
- **AND** the real example exit and persisted personal setup after relaunch remain required once after both poses
- **AND** failure before the fixed boundary remains fatal, with no action retry, idle override or deadline increase
- **AND** the original iPad navigation and rotation methods keep their continuous app lifetime and all cross-rotation state assertions

#### Scenario: Minimized Russian diagnostic preserves public postconditions

- **WHEN** the separate Russian largest-text diagnostic opens only Transactions in Landscape Left in a fresh isolated example
- **THEN** it retains all submitted-query, real-record, notice-command, Close/reopen-empty, real-exit and relaunch postconditions above
- **AND** only unrelated all-root visits and the second pose are omitted for diagnosis; both complete English and Russian journeys remain required with original native limits and no acceptance credit from preparation

#### Scenario: Lazy control absence does not abort observation

- **WHEN** a requested real result is not yet realized after a bounded native movement
- **THEN** the diagnostic records an explicit unrealized-control marker instead of resolving that absent element's identifier
- **AND** the existing eight-movement limit, measured viewport, gesture, exact query/result and fatal failure assertions remain unchanged
- **AND** an absent control cannot be accepted as a successful result or cause a second activation attempt

### Requirement: Interface language reaches every native string
Every native string, date, and number that the app shows or speaks SHALL use the interface language that the person selected in the app, also when the system language is different. A Russian interface SHALL NOT show English catalog text for a key that has a Russian value. An arrow between two values SHALL point from the first value to the second in the reading direction of the interface language, also when a value uses another script. VoiceOver SHALL speak words in place of an arrow between two values, and an answer of Siri SHALL use words and no arrow. A translation SHALL NOT have an arrow where the English text has words.

#### Scenario: Arrow in a right-to-left language
- **WHEN** the interface language is Arabic and a transfer goes from Checking to Savings
- **THEN** Checking is on the right, Savings is on the left, and the arrow points left

#### Scenario: Russian interface on an English system
- **WHEN** the system language is English and the person selects Russian in the app
- **THEN** placeholder names such as Account, Local space, Debt, and Amounts are hidden show their Russian values
- **AND** the spoken chart axis titles and dates are Russian

#### Scenario: Arabic interface on an English system
- **WHEN** the system language is English and the person selects Arabic in the app
- **THEN** the layout of each page and each sheet goes from right to left, and an arrow between two names points from the source to the target
- **AND** when the person then selects German in the same Settings sheet, the sheet opens again at its first page from left to right, and no text is mirrored

#### Scenario: No interface language selected
- **WHEN** the person has selected no language in the app, or selects System setting again
- **THEN** the layout keeps the direction of the system, also when the system forces a right-to-left layout for text in English

#### Scenario: New strings have both languages
- **WHEN** a palette name, the template load failure, or the model readiness row shows
- **THEN** it has an English and a Russian value in the package catalog

### Requirement: First-launch restore
The first page of the first setup SHALL offer Restore local backup before any account exists. Opening the restore route SHALL NOT create an account.

#### Scenario: Restore on a fresh install
- **WHEN** a fresh install shows the first setup
- **THEN** a Restore local backup link is available on its first page
- **AND** a restored and opened space shows its own accounts without a setup account

### Requirement: Ask AI language default
Ask AI SHALL start in the interface language when the session has no language choice. After the person selects a language, Ask AI SHALL keep that language when the page opens again in the same app session.

#### Scenario: Russian interface
- **WHEN** the interface is Russian and Ask AI opens for the first time
- **THEN** the analysis language is Russian

#### Scenario: Choice is kept
- **WHEN** the person selects English, leaves Ask AI, and opens it again
- **THEN** the analysis language is English

#### Scenario: Readiness row
- **WHEN** the on-device model is available
- **THEN** the readiness row states that the model is ready, in the interface language, and shows no system build string

### Requirement: Example reference day
In example mode, every screen that reads the current day SHALL use the reference day of the example data as today. Example screens SHALL open on periods that contain example records. A period or month that the person changes SHALL stay when the screen appears again.

#### Scenario: Analytics in example mode
- **WHEN** the real date is later than the example month and the person opens Analytics in example mode
- **THEN** the cash flow period is the month of the example reference day

#### Scenario: Month is kept
- **WHEN** the person selects another Overview month in example mode and switches tabs and back
- **THEN** the selected month stays

### Requirement: Record detail order
Record detail SHALL show the record summary first, then its category, tags, payee, report inclusion, and account movements, and Move to Trash last. Category and tags SHALL show only when the record has them and amounts are not hidden. The metadata sheet SHALL always have a way to close it.

#### Scenario: Classified record
- **WHEN** a record with a category and two tags opens
- **THEN** the detail shows the category name and both tag names above the account movements
- **AND** Move to Trash is the last command

#### Scenario: Metadata without an editable component
- **WHEN** the metadata sheet opens for a record that has no editable component
- **THEN** the sheet states that the record is not available and has a Close control

### Requirement: Move one record to Trash with Undo
Move to Trash on a record page and in the swipe actions of a record row SHALL move a record that has no linked movements in other records at once, with no review sheet, and SHALL show the Undo notice. When the move also takes linked records, the review sheet SHALL list them before the move, and for one chosen record its text SHALL use the singular. Select mode SHALL keep its review sheet.

#### Scenario: Swipe one expense to Trash
- **WHEN** the person swipes an expense with no refund or transfer link and taps Move to Trash
- **THEN** the record leaves the list, no review sheet opens, and the Undo notice shows

#### Scenario: Record with a refund
- **WHEN** the person moves a purchase that has a refund to Trash from its page
- **THEN** the review sheet lists the purchase and the refund before the move

### Requirement: Trash page
The Trash page SHALL show each removed group with the rows of its records, the count of the days that are left before the removal is final, and a Restore button. The newest removal SHALL be first. The count of days SHALL come from the purge deadline of the group. Restore on the page and on the detail of a group SHALL restore one record with no linked movements at once, with no review sheet. For a group with more records, and when the restore at once does not succeed, the review sheet SHALL open. The page SHALL have the same content when it opens from Settings and from Transactions.

#### Scenario: Restore one record from the list
- **WHEN** the person taps Restore on a group with one record
- **THEN** the record leaves Trash and no review sheet opens

#### Scenario: Restore a group
- **WHEN** the person taps Restore on a purchase and its refund
- **THEN** the review sheet lists the two records before the restore
- **AND** the accepted restore gives the same haptic and the same spoken "Restored" as the restore of one record

#### Scenario: A restore of one record that fails
- **WHEN** the save of an immediate restore fails or its outcome is unknown
- **THEN** the review sheet opens and states that result

#### Scenario: Restore from the detail
- **WHEN** the person restores a record from its page in Trash
- **THEN** the departing page keeps the record with its action disabled
- **AND** the Trash page shows the result

#### Scenario: Empty Trash
- **WHEN** the Trash has no records
- **THEN** the page says that Trash is empty and that deleted records stay for 30 days, on the open page with no card
- **AND** the thread above the text shows one dashed loop
- **AND** the thread has the same place as on the page with records

### Requirement: Increase Contrast toolbar ink
Rasterized toolbar glyphs SHALL use the Increase Contrast variant of the palette ink when Increase Contrast is on.

#### Scenario: Increase Contrast
- **WHEN** Increase Contrast is on
- **THEN** the Add plus glyph uses the high-contrast ink, as its label does

### Requirement: Localized time zone choice
The daily logging time zone SHALL show the localized time zone name with its identifier and SHALL be searchable by name or identifier.

#### Scenario: Search by name
- **WHEN** the interface is Russian and the person searches for "Моск"
- **THEN** the list contains Europe/Moscow

### Requirement: Every pushed page is a route

Every page pushed inside a destination stack SHALL be a route in the modeled stack of that destination. A route SHALL carry stable identifiers and scope only: a space identifier, an entity identifier, a day, a period, or a kind. It SHALL NOT carry a copied record, a calculated result, or a binding.

#### Scenario: Detail pages are modeled

- **WHEN** the user opens a budget, goal, subscription, debt, investment holding, account list, trip, work insight, analysis history run, or any Overview drill-down
- **THEN** the modeled stack of that destination holds exactly one route for the page
- **AND** the route resolves to the same page after a Codable round trip

#### Scenario: Pushed detail survives a tab change

- **WHEN** a budget detail is open in Planning, the user selects Overview, and then selects Planning
- **THEN** the budget detail is still on top

#### Scenario: Route of a page reached from another root

- **WHEN** the user opens a debt detail from the Overview net worth page
- **THEN** the route is pushed in the Overview stack
- **AND** the Capital stack stays unchanged

#### Scenario: Same page not pushed twice

- **WHEN** a route is opened while the same route is already on top of its stack
- **THEN** the stack is unchanged

### Requirement: Overview drill-downs survive recalculation

A pushed Overview page SHALL stay pushed while the Overview recalculates the same month, and SHALL show the recalculated values. When the subject of the page is no longer in the recalculated result, the page SHALL show a recovery state instead of another subject. The page SHALL NOT change subject because the order or the count of categories, days, or trips changed.

#### Scenario: Return to the foreground

- **WHEN** the day records page is open and the app returns from the inactive state
- **THEN** the day records page is still on top with the same day

#### Scenario: Edit behind a drill-down

- **WHEN** a record is edited from the category page and the user returns to it
- **THEN** the page shows the same category with the recalculated records

#### Scenario: Closed trip

- **WHEN** the trip detail is open and the user closes the trip from it
- **THEN** the detail shows the same trip as closed
- **AND** another open trip is not shown in its place

#### Scenario: Subject removed

- **WHEN** a category page is open and the recalculated month has no such category
- **THEN** the page shows a recovery state with the system back control

#### Scenario: Unavailable values resolved

- **WHEN** the unavailable values page is open and the user adds the missing currency rate from its own "Currency and rates" sheet
- **THEN** the sheet closes and the page stays open with no remaining unavailable value

### Requirement: Focus returns to the presenting control

After a sheet closes, accessibility focus SHALL return to the control that presented the sheet when that control is still visible on the top page of the selected destination. Otherwise no focus request SHALL be made.

#### Scenario: Sheet from a pushed page

- **WHEN** the Add sheet is presented from the trip detail page and then closed
- **THEN** accessibility focus is on the Add control of the trip detail page
- **AND** the root Add button receives no focus request

#### Scenario: Sheet from the root header

- **WHEN** Settings is presented from the avatar of a root and then closed
- **THEN** accessibility focus is on the avatar

#### Scenario: Presenting page left before close

- **WHEN** a sheet is presented from a pushed page, the page is popped programmatically, and the sheet closes
- **THEN** no control receives a focus request

### Requirement: Keyboard on iPad

A person SHALL record, edit, and move a record to Trash with a hardware keyboard only. Command-N SHALL open Add. Escape SHALL close each page of Add: the method list, the form, the capture pages, and the Saved page. When the form has text that is not saved, Escape SHALL ask the same question as the Cancel button before the text goes. Command-Return SHALL save the form when Save is available. On Transactions with the record panes, the Up and Down arrows SHALL move the selection of the list, and the record pane SHALL show the selected record. While a record is open, the Actions menu SHALL have Edit (Command-E) and Move to Trash (Command-Delete). These commands SHALL do the same as the Edit button and the Move to Trash button of the record. They SHALL be unavailable while a sheet is open, while the book is read-only, and while the app is locked.

#### Scenario: Record with the keyboard

- **WHEN** the person types Command-N, types an amount, and types Command-Return
- **THEN** the record is saved and Add closes

#### Scenario: Escape with text that is not saved

- **WHEN** the form has an amount that is not saved and the person types Escape
- **THEN** the app asks whether to keep the draft
- **AND** Keep editing keeps the form open with its text

#### Scenario: Arrows in the list

- **WHEN** a record is open in the record pane and the person types Down arrow
- **THEN** the next row of the list is selected and the record pane shows its record

#### Scenario: Edit and Trash with the keyboard

- **WHEN** a record is open and the person types Command-E, changes the amount, and types Command-Return
- **THEN** the record shows the new amount
- **AND** Command-Delete moves the open record to Trash with Undo

### Requirement: Days rotor on Transactions

The list of Transactions SHALL give VoiceOver a rotor with the name "Days". Each entry SHALL be one day of the list, with the label of its day header. The rotor SHALL include the days whose rows are not loaded yet, and it SHALL scroll to the day that the person selects.

#### Scenario: Move by day

- **WHEN** VoiceOver is on and the person selects the Days rotor on Transactions
- **THEN** each flick moves to the header of the next or the previous day of the list

### Requirement: Dropped receipt

When a person drops an image or a PDF on the app window, the app SHALL open Add with the review of the capture: an image goes to the Receipt method, and a PDF goes to the File method. The app SHALL save nothing before the person accepts a draft in the review. When the dropped item is not an image or a PDF, the app SHALL show the alert "This file cannot be added" with the message "Drop an image or a PDF of a receipt." and SHALL open nothing. The window SHALL take no drop while a sheet is open, while the book is read-only, or while the app is locked. The app SHALL keep a copy of a dropped PDF, with its original name, only in its own temporary folder. The app SHALL remove that folder when Add closes, before it writes the next copy, and when the app starts.

#### Scenario: Drop an image

- **WHEN** the person drops a photo of a receipt on the window
- **THEN** Add opens the Receipt method, reads the photo on the device, and shows the drafts for review
- **AND** no record is saved until the person saves a draft

#### Scenario: Drop a file of another type

- **WHEN** the person drops a text file on the window
- **THEN** the app shows "This file cannot be added" and Add does not open

### Requirement: Destination presentation state survives a container rebuild

The chosen month and the Transactions query, filters, search presentation, and record selection SHALL be owned outside the view tree. They SHALL survive a tab change and a size-class change of the container.

#### Scenario: Transactions query after a tab change

- **WHEN** the user types a search query on Transactions, selects Overview, and selects Transactions
- **THEN** the query, the filters, and the selected records are unchanged

#### Scenario: Overview month after a size-class change

- **WHEN** the user selects an earlier month on Overview and the container changes between compact and regular width
- **THEN** the same month stays selected

#### Scenario: Relaunch

- **WHEN** the app relaunches
- **THEN** Overview shows the current month, Transactions has an empty query, and no record is selected

### Requirement: One chosen month

Overview, Transactions, and Analytics SHALL show one chosen month. A month that the person chooses in the period row of one of these roots, a month from a system surface link, and the month of a day opened from the calendar SHALL be the month of the other two. A week or a year range in Analytics SHALL keep its own period; when Analytics returns to the month range, it SHALL show the chosen month. With no choice, the chosen month SHALL be the month of today, or of the example reference day in example mode. When the clock passes into a new month while the roots show the month of the earlier clock, the roots SHALL follow the clock.
Planning and Capital SHALL not take the chosen month: they SHALL keep today and show no month.

#### Scenario: Choose November on Overview

- **WHEN** the person chooses November on Overview and opens Transactions and Analytics
- **THEN** Transactions lists the records of November and Analytics reports November

#### Scenario: Choose a month in Analytics

- **WHEN** the person chooses October in the period row of Analytics and opens Overview
- **THEN** Overview shows October

#### Scenario: Planning and Capital keep today

- **WHEN** the person chooses November on Overview and opens Planning and Capital
- **THEN** Planning and Capital show today and no month

### Requirement: Transactions month

Transactions SHALL show the chosen month. While Search is off and no date or day filter is set, the record list and its summary SHALL contain only the records of that month. Search and an explicit date or day filter SHALL ignore the month. Choosing a different month SHALL clear conflicting day and range filters. Search without a date filter SHALL name its all-time scope. A month with no records SHALL say so and name the month.

#### Scenario: Previous month

- **WHEN** the user selects the previous month in the period row of Transactions
- **THEN** the list and the summary show only the records of the previous month

#### Scenario: Search ignores the month

- **WHEN** the user searches for a payee that has records in two months
- **THEN** the results contain the records of both months

#### Scenario: Empty month

- **WHEN** the selected month has no records
- **THEN** Transactions states that the month has no records and names the month

#### Scenario: Change month after a day selection

- **WHEN** the person selects August after opening September 24 from the calendar
- **THEN** the chart, summary and records use August and other filters remain in effect

### Requirement: Root lists hold content

The lists of Transactions, Planning, and Capital SHALL NOT show create or manage buttons that the More menu holds. A Planning or Capital block with no content SHALL be absent. Select mode SHALL keep Done, Edit, and Move to Trash in the list while it is on. Active Search hides the root toolbar, so Transactions SHALL keep Filters in the list while Search is on.

#### Scenario: Capital without other assets

- **WHEN** the book has no other asset
- **THEN** Capital shows no Other assets block
- **AND** New asset is in the More menu of Capital

#### Scenario: Transactions top

- **WHEN** Transactions is shown with records and Search is off
- **THEN** the first rows after the period row are the summary rows and the records

#### Scenario: Select mode

- **WHEN** the user chooses Select in the More menu of Transactions
- **THEN** the list shows Done, Edit, and Move to Trash

### Requirement: Financial report calendar

Monthly report queries and steps SHALL use Gregorian financial months. Weekly reports SHALL follow the accepted week-start preference.

#### Scenario: Financial report calendar remains correct

- **WHEN** The system calendar is non-Gregorian or the person changes the week start
- **THEN** Monthly queries keep Gregorian boundaries and weekly screens agree

### Requirement: Responsive native reports

Search and map interactions SHALL remain responsive with a large book. Chart actions SHALL remain reachable when targets cannot fit.

#### Scenario: Responsive native reports remains correct

- **WHEN** The person searches a large ledger, selects a place, or opens a dense subscription chart
- **THEN** Search work yields to typing and the screen lays out only the necessary content with reachable actions

### Requirement: Native Mac local ledger

The native macOS app SHALL support a local account with a chosen currency and opening balance, dated account balances, and the record table of Transactions. It SHALL commit valid records with the same financial rules as iOS and use the accepted data after relaunch.

#### Scenario: Local expense survives relaunch
- **WHEN** a user opens a new book with EUR 100 and saves an expense of EUR 12.34
- **THEN** the overview shows EUR 87.66 and Transactions contains one expense after relaunch

#### Scenario: Invalid expense
- **WHEN** the user enters zero, a negative expense or more digits than the currency permits
- **THEN** the app prevents the save and keeps the accepted book intact

### Requirement: Mac window ownership and privacy

Mac windows SHALL share accepted book changes, keep independent navigation, and cover financial information when the user hides the book, the screen locks, or the Mac is idle for 15 minutes. The [mac-interface](mac-interface.md) spec owns these cases.

#### Scenario: Work in two windows
- **WHEN** the user keeps the overview in one window and saves an expense in another
- **THEN** the overview reflects the new balance and each window keeps its own navigation

#### Scenario: Cover financial data
- **WHEN** the user hides the book
- **THEN** all book windows hide financial content and its accessibility values, including data in an open form
- **WHEN** the user switches to another app
- **THEN** the book windows stay visible

### Requirement: Bounded month caption work

The period row SHALL reuse one ledger index for a set of months and apply the same report rules as Overview to each month.

#### Scenario: Sparse history
- **WHEN** a book contains expenses in one of many months
- **THEN** only that month shows a result and the other months do not each scan the ledger

### Requirement: Month captions during a new calculation

While the row calculates new results, for example after a change of the unit, it SHALL keep each month in its place and SHALL follow the [wait rule](../design/spec/13-state-and-recovery-design.md#waits). It SHALL NOT show or read a last result as a result of the new unit. While amounts are hidden, the row SHALL show no result.

#### Scenario: Change of the unit

- **WHEN** the person changes the unit from money to life time and the new results are not ready
- **THEN** each caption keeps its last result with its own currency, and no month moves
- **AND** after 300 ms a placeholder of the same size replaces each last result
- **AND** VoiceOver reads the month with no result and says "In progress" for the row
- **AND** the person can select a month during the calculation
- **AND** the row does the same in Transactions, where the unit switch goes away after a change to money
- Test: `RootMonthResultsTests.resultsDuringAChangeOfTheUnit`
- Test: `RootHeaderMonthRowTests.rowDuringAChangeOfTheHeader`

### Requirement: Space menu on the avatar

While the device has more than one space, the avatar SHALL be a menu. The menu SHALL list each space with a checkmark on the active space, and a Settings command. Choosing another space SHALL open that space. While the device has one space, the avatar SHALL show no menu. The menu SHALL NOT list New space or Join.

#### Scenario: Several spaces

- **WHEN** the device has two spaces and the user activates the avatar
- **THEN** a menu lists the two spaces with a checkmark on the active space, and a Settings command
- **AND** it lists nothing else

#### Scenario: Choose another space

- **WHEN** the user chooses the other space in the menu
- **THEN** that space opens on Overview, also when another tab was selected
- **AND** the avatar shows its monogram

#### Scenario: Settings command

- **WHEN** the user chooses Settings in the menu
- **THEN** the Settings sheet opens

#### Scenario: One space

- **WHEN** the device has one space and the user activates the avatar
- **THEN** the Settings sheet opens and no menu is shown

### Requirement: Root period row

Overview, Transactions, and Analytics SHALL show one period row directly below the system large title, or below the example notice in example mode. The row SHALL list the periods inside the data bounds of DESIGN.md section 5 from the newest to the oldest. The selected period SHALL be the first word, on the leading edge of the title, in a heavier weight. On Analytics the periods SHALL follow the range of the lead. The row SHALL contain text and one menu indicator only.

#### Scenario: Month names and years

- **WHEN** the row of Overview, of Transactions, or of Analytics in the Month range is shown
- **THEN** each month reads as its full standalone name
- **AND** the selected month and the last month of each year show their year in their caption
- **AND** at an accessibility text size, the row reads the full month name and the year, for example "September 2026" or «Сентябрь 2026»
- **AND** in Japanese, Korean, and Chinese the full name has the year first, for example "2026年9月"
- **AND** in Vietnamese the full name is the system form of the month and the year with a capital first letter, for example "Tháng 9 năm 2026"
- **AND** when the calendar of the locale is Buddhist, each year of the row is the Buddhist year, for example 2569, as in the other dates of the screen
- **AND** when the calendar of the device has other months than the Gregorian calendar, for example the Islamic calendar, each date of the interface uses the Gregorian calendar, because the financial months are Gregorian
- **AND** each year uses the digits of the locale

#### Scenario: No drawn marks

- **WHEN** the row is shown in light or dark appearance
- **THEN** it shows no glow, color gradient, colored mark, or shape behind or between its words
- **AND** the only fade is the mask that fades the text out at the trailing edge
- **AND** no period overlaps another period or its caption

#### Scenario: Same place on each root

- **WHEN** Overview, Transactions, or Analytics is shown at the top of its content in the example book of a test, with its fixed date
- **THEN** the period row is directly below the example notice, which is directly below the large title
- **AND** the title, the example notice, and the selected period start on one edge at each window width, also in the list column of Transactions on an iPad
- **AND** on Overview and Transactions its first word is "September" with the caption "2026", and "August" follows it

#### Scenario: Capital and Planning

- **WHEN** Capital or Planning is shown
- **THEN** no period row is shown
- **AND** in example mode, the example notice starts on the edge of the title

#### Scenario: Analytics range

- **WHEN** the user selects Week in the Analytics lead
- **THEN** each word of the period row names one week
- **AND** the row keeps its height, so the lead below it stays in place
- **AND** the selected word names the selected week

#### Scenario: Oldest period

- **WHEN** the row is moved to its end
- **THEN** the last period is the period that contains the earliest record
- **AND** it rests on the leading edge of the title and is not cut off, also when its name is short

#### Scenario: Right-to-left period row

- **WHEN** Overview, Transactions, or Analytics opens in Arabic
- **THEN** the selected period starts on the right edge of the title, and the earlier periods follow it to the left
- **AND** the row stays on that edge when the other periods load after the selected one
- **AND** the text fades out at the left edge
- **AND** the accessibility frame of each period is where the period is drawn

#### Scenario: Largest text size

- **WHEN** a root with the period row is shown at the largest accessibility text size
- **THEN** the selected period and its caption are complete and are not truncated

### Requirement: Period selection

A horizontal drag along the period row SHALL select the period that comes to rest at the leading edge. A tap on another period SHALL select it. The selected period SHALL be a menu with a command that selects the current period. Each input SHALL change the same period state as the earlier stepper. VoiceOver SHALL find one adjustable element for the row. The app SHALL add no haptic to a period change.

#### Scenario: Months in the period menu

- **WHEN** the row lists months and the user opens the period menu
- **THEN** the menu lists each month inside the data bounds, grouped by year
- **AND** the selected month has a checkmark

#### Scenario: VoiceOver stops at the bounds

- **WHEN** the current month is selected and the user increments the period row with VoiceOver
- **THEN** the selected period does not change

#### Scenario: Tap an earlier period

- **WHEN** the user taps "August" in the period row of Transactions
- **THEN** "August" is the first word of the row
- **AND** the list and the summary show only the records of August

#### Scenario: Return to the current period

- **WHEN** an earlier month is selected and the user chooses the current-period command in the period menu
- **THEN** the current month is selected

#### Scenario: Current period command is off

- **WHEN** the current month is selected and the user opens the period menu
- **THEN** the current-period command is off

#### Scenario: VoiceOver adjusts the period

- **WHEN** VoiceOver focus is on the period row and the user decrements
- **THEN** the previous month is selected
- **AND** the value of the element is the name of that month

#### Scenario: Reduce Motion

- **WHEN** Reduce Motion is on and the user selects a period in the menu
- **THEN** the row shows the new period without a moving transition

### Requirement: Period result captions

Each period other than the selected one SHALL show its net result as a caption: income minus expense in the reporting currency, with a plus or a minus character and the currency; a result of zero has no sign. The caption SHALL be present only when every income, expense, and refund amount of the period converts to the reporting currency. An estimated result SHALL have the same estimate mark as the Overview figure of that month.

#### Scenario: Month with no records

- **WHEN** a month has no records
- **THEN** that month shows its name and no result

#### Scenario: Sign without color

- **WHEN** the row is shown with Increase Contrast or in grayscale
- **THEN** each result still shows its plus or minus character

#### Scenario: Earlier month result

- **WHEN** Transactions is shown and August has a net result of 446.00 in the reporting currency EUR
- **THEN** the caption of "August" shows a positive result of 446 EUR

#### Scenario: Deficit month

- **WHEN** a month has more expense than income
- **THEN** its caption starts with a minus character

#### Scenario: Missing rate

- **WHEN** a month has a record in a currency with no rate to the reporting currency
- **THEN** that month shows its name and no result

#### Scenario: Hidden amounts

- **WHEN** amounts are hidden
- **THEN** no period shows a result

### Requirement: Current month and distant captions

The caption of the month of today SHALL show the result to date and the words "in progress" after it. A month after today SHALL show no result. A caption SHALL keep the full secondary text color at every distance from the selected period.

#### Scenario: Current month in progress

- **WHEN** today is 24 September 2026, August is selected, and September has a net result to date of 60.00 EUR
- **THEN** the caption of "September" shows a positive result of 60 EUR and the words "in progress"
- **AND** the caption of an earlier month shows its result with no such words

#### Scenario: Month after today

- **WHEN** a month after the month of today has a record
- **THEN** that month shows its name and no result

#### Scenario: Caption at a distance

- **WHEN** a period three places after the selected period has a result
- **THEN** its name is fainter than the name next to the selected period
- **AND** its caption has the same text color as the caption next to the selected period

### Requirement: Collapsed period subtitle

While the period row is completely out of the visible content of Overview, Transactions, or Analytics, the collapsed navigation bar SHALL show the selected period as a plain subtitle. While any part of the row is visible, the navigation bar SHALL show no period subtitle. Active Transactions Search SHALL hide the period row and the subtitle.

#### Scenario: Scroll past the row

- **WHEN** the user scrolls Transactions until the period row is out of view
- **THEN** the navigation bar shows the selected month as its subtitle

#### Scenario: Partial visibility

- **WHEN** any part of the period row is inside the content viewport, also after a rotation
- **THEN** the navigation bar shows no period subtitle

#### Scenario: Search

- **WHEN** Search becomes active on Transactions
- **THEN** the period row is hidden
- **AND** the navigation bar shows no period subtitle

### Requirement: Transactions summary rows

Below the period and day line, Transactions SHALL count all matching records including transfers. Show one row per currency on the open page, with no card: the signed net result as the largest figure, then income and expense. Rows of two or more currencies SHALL stand one below the other with a divider between them. A single day with one currency and only one nonzero side MAY use the signed day total instead. Keep the full spoken breakdown and the full row for time comparisons. Hide the rows when amounts are hidden.

#### Scenario: One day of spending

- **WHEN** a single day has only expenses in one currency
- **THEN** the compact form shows the record count and the signed amount with the date
- **AND** VoiceOver retains the net amount, zero income and total expense

#### Scenario: Zero income

- **WHEN** a currency has expense and no income across multiple days in the selected month
- **THEN** its row shows an income of zero

#### Scenario: VoiceOver reads the summary

- **WHEN** VoiceOver focus is on the summary
- **THEN** it reads the record count and, for each currency, the net result, the income, and the expense as one element

#### Scenario: Two currencies

- **WHEN** the selected month has records in EUR and in GEL
- **THEN** Transactions shows one EUR row and one GEL row, one below the other
- **AND** each row shows its net result, its income, and its expense
- **AND** no row has a card surface

#### Scenario: Currency with only transfers

- **WHEN** the selected month has an expense in EUR and one transfer between two GEL accounts
- **THEN** Transactions shows one EUR row and one GEL row
- **AND** the GEL row shows a net result of zero, an income of zero, and an expense of zero

#### Scenario: Accessibility text size

- **WHEN** the text size is an accessibility size
- **THEN** each row shows its figure above its income and expense
- **AND** no figure is truncated

#### Scenario: Hidden amounts

- **WHEN** amounts are hidden
- **THEN** Transactions shows no summary row
- **AND** it still shows the record count

#### Scenario: Empty month

- **WHEN** the selected month has no records
- **THEN** Transactions shows no summary tile

### Requirement: Spectrum on the Analytics root

The lead of the Analytics root SHALL show the spectrum below the expense figure when the report has at least two expense categories. The spectrum SHALL draw 24 threads that divide into one group for each of the four largest categories and Other, from the grouping that the category strip and the Flow chart use. Each group SHALL end at a label with the name, the amount, and a whole percent. The whole percents SHALL add up to 100. Each category with an amount SHALL have one thread or more.

#### Scenario: Five groups

- **WHEN** the Analytics root shows a period with more than five expense categories
- **THEN** the spectrum shows the four largest categories and Other, in the order of the category strip
- **AND** each label shows its amount and a whole percent, and the percents add up to 100

#### Scenario: One category

- **WHEN** the period has one expense category
- **THEN** the person can open that category without a redundant share chart

#### Scenario: Small category

- **WHEN** a category has less than one part in 24 of the expense
- **THEN** its group has one thread

### Requirement: Spectrum action

A tap on a group of the spectrum or on its label SHALL open the page of that category in the Analytics stack. A tap on the Uncategorized group SHALL open the records that have no category. A tap on the Other group SHALL open the Categories report, because Other has no records page. The spectrum SHALL keep no selection after the tap. A touch and hold, then a drag, SHALL move a focus from group to group and SHALL open no page. VoiceOver SHALL get one button for each group with the name, the amount, and the shown percent.

#### Scenario: Open a category

- **WHEN** the user taps the label of a category in the spectrum
- **THEN** the page of that category is shown in the Analytics stack

#### Scenario: Open the Other group

- **WHEN** the user taps the Other group of the spectrum or its label
- **THEN** the Categories report is shown in the Analytics stack

#### Scenario: Spoken value

- **WHEN** VoiceOver reads a group of the spectrum
- **THEN** it speaks the category name, the amount, and the percent that the label shows

### Requirement: Spectrum states

With hidden amounts, the spectrum SHALL show a neutral fan of equal groups with no color, no name, and no amount, and its geometry SHALL NOT use the amounts. With hidden amounts at an accessibility text size, the spectrum SHALL show neutral threads with no groups. With an incomplete total or a negative category, the spectrum SHALL show no fan and no percent. With an empty period, the spectrum SHALL show neutral threads and no labels. With Increase Contrast, a group SHALL be a solid band with no threads. At an accessibility text size, or when a group would rise at 45 degrees or more, a ranked list SHALL replace the fan.

#### Scenario: Hidden amounts

- **WHEN** Hide amounts is on
- **THEN** the spectrum shows equal neutral groups and one neutral track in the place of each label
- **AND** no category name, amount, or share is visible

#### Scenario: Hidden amounts at an accessibility text size

- **WHEN** Hide amounts is on and the text size is an accessibility size
- **THEN** the spectrum shows neutral threads with no groups, and the caption that amounts are hidden
- **AND** no category name, amount, or share is visible

#### Scenario: Incomplete total

- **WHEN** an amount of a category cannot be calculated
- **THEN** the spectrum shows dashed neutral threads, the known amounts with no percent, and the word Incomplete

#### Scenario: Negative category

- **WHEN** a category has a negative amount
- **THEN** the spectrum shows neutral threads and a ranked list with signed amounts and no percent

#### Scenario: Accessibility text size

- **WHEN** the text size is an accessibility size
- **THEN** a ranked list with one row and one bar for each group replaces the fan

#### Scenario: Steep fan

- **WHEN** the rows of the labels are so high that a group would rise at 45 degrees or more
- **THEN** a ranked list with one row and one bar for each group replaces the fan

### Requirement: Categories report by day

The Categories report SHALL show the expense of the period, the change from the earlier period, one mark with the cumulative spending of the four largest categories and Other across the days, and one row for each category. The change SHALL use equal days: the period from its first day to today, or to its last day when it ended, against the same count of first days of the earlier period, cut at the end of that period. The report SHALL show no comparison for a custom period, for a future period, and when the earlier period has no expense and no refund in the compared days of the complete period. A comparison that the report shows SHALL stay visible while the person moves the end of the period. In the life-time unit, the total, the rows, their changes, and their percents SHALL be one block, so all of them show time or all of them show money. A comparison with a missing rate SHALL name each currency with no rate and show no change amount. The changes of the rows SHALL add up to the change of the total, so a category with spending only in the earlier period SHALL have a row. When each row has a change and there are two or more rows, the report SHALL name the category with the largest change, up or down.

#### Scenario: Equal days

- **WHEN** today is 24 September and the person opens the Categories report for the month
- **THEN** the change of the total and of each row is against 1 to 24 August
- **AND** a line below the change of the total names the category with the largest change

#### Scenario: Select a category

- **WHEN** the person taps the band of a category in the mark
- **THEN** the readout shows the name, the amount, and the change of that category, and its row is selected
- **AND** the higher of the band of that category and its earlier line has the full height of the mark, and the other bands are not visible
- **AND** a tap on the plot shows the total again, and a tap on the icon of another category selects that category

#### Scenario: Days that the mark shows

- **WHEN** today is 24 September and the person opens the Categories report for the month
- **THEN** the mark and the day lines of the rows cover 1 to 24 September, and the earlier line covers 1 to 24 August
- **AND** for a year with its first record on 1 June, they start on 1 June, and the date below the mark shows that day

#### Scenario: Move the end of the period

- **WHEN** the person touches and holds the mark, then drags to 13 September
- **THEN** the readout, the rows, and the percents show 1 to 13 September against 1 to 13 August
- **AND** the page stays open when the drag goes in the direction of the back swipe
- **AND** a release shows the complete period again

#### Scenario: Category that stopped

- **WHEN** a category has spending in the compared days of August and none in September
- **THEN** its row is after the other rows, with a zero amount and the change, and it opens no page
- **AND** the report shows that row and the comparison also when September has no expense

#### Scenario: Filters

- **WHEN** the person filters the report by an account or a category
- **THEN** the days, the total, and the comparison use the same filter for the two periods

#### Scenario: Hidden amounts

- **WHEN** Hide amounts is on
- **THEN** the mark shows equal neutral threads that do not use the amounts, and no row, amount, percent, or change is visible

#### Scenario: Shares not available

- **WHEN** the total is incomplete or a category has a negative amount
- **THEN** the report shows no mark and no percent, a caption gives the reason, and the rows stay

#### Scenario: VoiceOver

- **WHEN** VoiceOver is on the mark and the person adjusts its value
- **THEN** the end of the period moves by one day, and VoiceOver speaks the period, the total or the amount of the selected category, and the change
- **AND** the mark has one action for each category that selects it, and activation of the mark clears the selection

### Requirement: Spectrum motion

The spectrum SHALL have one loop: a front of light for each group. The loop SHALL stop when the spectrum is off screen, the scene is not active, Reduce Motion is on, Low Power Mode is on, or the thermal state is serious or more. No other mark of the Analytics root SHALL move in a loop. A period change SHALL move the threads to the new groups with no pass through zero, and with Reduce Motion it SHALL be a fade.

#### Scenario: Reduce Motion

- **WHEN** Reduce Motion is on
- **THEN** the spectrum shows its static form with no light

#### Scenario: Period change

- **WHEN** the user selects another period
- **THEN** the threads move to their new groups and the labels change to the new categories

### Requirement: Transactions day line

While Search is off, Transactions SHALL show the day line below the period row: one thread for the period, a strand below it for the expense of each day, and a stem above it for the income of each day. The lengths SHALL use the report rows of the Over time chart in the reporting currency, for the records that the filters of the list return. The day line SHALL NOT move at rest. A day after today SHALL show only the thread at a lower strength.

#### Scenario: Usual month

- **WHEN** the selected month has an expense on 12 days and an income on 1 day
- **THEN** the day line shows 12 strands below the thread and 1 stem above it
- **AND** the longest strand is the day with the largest expense

#### Scenario: Category filter

- **WHEN** the person filters the list by one category
- **THEN** each strand shows only the expense of that category on its day

#### Scenario: Search

- **WHEN** Search is on
- **THEN** Transactions shows no day line

#### Scenario: Month after today

- **WHEN** the selected month starts after today
- **THEN** the day line shows the thread at the lower strength and no strand

### Requirement: Day line period

The period of the day line SHALL be the selected month, or the date range of the filters when the range has a start and an end. A period of 62 days or less SHALL have one slot for each day. A longer period SHALL have one slot for each calendar week, with the first weekday of the locale. Transactions SHALL show no day line for a period of more than 366 days, for a date range with one open end, and for the Draft, Planned, and Dated after today states.

#### Scenario: Date range of one year

- **WHEN** the date range of the filters is 1 January to 31 December of one year
- **THEN** the day line shows one slot for each calendar week

#### Scenario: Open date range

- **WHEN** the date range of the filters has a start and no end
- **THEN** Transactions shows no day line

### Requirement: Day line scale

The longest strand SHALL be the largest expense of a slot, and the longest stem the largest income. When the largest expense is more than two times the next largest expense, the scale SHALL fit the next largest expense, and the largest strand SHALL show a break mark and its amount. A strand of an amount above zero SHALL be visible.

#### Scenario: One large day

- **WHEN** one day has an expense of 940 EUR and the next largest day has 88 EUR
- **THEN** the strand of 88 EUR has the full length
- **AND** the strand of 940 EUR has the full length with a break mark and its amount with no fraction digits in the format of the locale

### Requirement: Day line selection

A tap on the day line SHALL select the nearest day that has a record on or before today and SHALL set the day filter of the list to that day. The day line SHALL stay in its place with each day of the period, with the selected day at full strength and a head in the tint, and each other day at a lower strength. A tap on the selected day SHALL remove the day filter. A tap on a week slot SHALL set the date range of the filters to the days of that week. The list SHALL NOT scroll.

#### Scenario: Tap on a day

- **WHEN** the person taps the day line at 17 September, which has one record
- **THEN** the list shows only the record of 17 September and the Day token
- **AND** the day line still shows each day of September

#### Scenario: Second tap

- **WHEN** the person taps the selected day again
- **THEN** the day filter is removed and the list shows the month

#### Scenario: Tap between days with records

- **WHEN** the person taps a day with no record
- **THEN** the nearest day with a record is selected

#### Scenario: Tap on a week

- **WHEN** the day line shows weeks and the person taps the week of 6 to 12 July
- **THEN** the date range of the filters is 6 July to 12 July
- **AND** the day line shows the seven days of that week

### Requirement: Day line states

While amounts are hidden, each day with a record SHALL show one short mark of one length, and the day line SHALL show no amount. A slot that has a record with no rate SHALL show no strand and no stem, and the thread across it SHALL be dashed. A period with no record SHALL show the thread alone at a lower height.

#### Scenario: Hidden amounts

- **WHEN** amounts are hidden and two days have records of 5 EUR and 500 EUR
- **THEN** the two days show marks of one length

#### Scenario: Missing rate

- **WHEN** a day has a record in a currency with no rate
- **THEN** the thread across that day is dashed and the day has no strand

#### Scenario: No records

- **WHEN** the selected month has no record
- **THEN** the day line shows the thread and no strand, above the text "No records in" with the month, or "No records yet" in a book with no record

### Requirement: Month without records

When the selected month has no record and no filter is on, Transactions SHALL show the empty month in the row of the day line. The message SHALL be "No records in" with the month, or "No records yet" when the book has no record, and the actions SHALL be in place below it. One faint thread SHALL go from each day of the month up to today to one ring above the message, and one stronger thread SHALL go from the day that Add uses. That day SHALL be today in the current month, the last day of a past month, and the first day of a month after today. A month with no passed day SHALL show the one stronger thread only. The threads SHALL NOT move at rest. At an accessibility text size and in a compact height the row SHALL show no thread. The message and the actions SHALL show at once when the book has no record in the month, and SHALL otherwise wait for the current query. When only the book changed, the empty month SHALL stay until the new result replaces it. When the query changed in the same month and the book has a record in the month, the day line SHALL stay in place of the empty month.

In a window that shows the record panes, the empty month SHALL be one page with no record pane, as wide as the other root pages. The panes SHALL come back when the month has a record, and when the person opens the search, turns on a filter or opens a page from Transactions. A record that the person opened SHALL stay open in its pane when the month changes, also beside an empty month.

#### Scenario: New book

- **WHEN** the book has no record
- **THEN** the message is "No records yet", and the month offers "Add a record" and "Import a bank file", and no other month

#### Scenario: Month without records in a book with records

- **WHEN** the selected month has no record and August 2026 is the nearest month with records
- **THEN** the month also offers "Aug 2026" with its count of records, and a tap selects August 2026
- **AND** the earlier month shows when an earlier and a later month are at the same distance

#### Scenario: Month after today

- **WHEN** the selected month starts after today and has no record
- **THEN** the month offers "Add a record" with its first day as the date, and does not offer the import

#### Scenario: Filters without a result

- **WHEN** the filters or the search return no record
- **THEN** Transactions shows "No matching records" and no action of the empty month
- **AND** the filter row above keeps its action to clear the filters

#### Scenario: Day without records

- **WHEN** the day filter is the only filter and the day has no record
- **THEN** Transactions shows "No records on this day" and "Add a record", which uses that day as the date

#### Scenario: Book that the person can only read

- **WHEN** the person cannot write to the book
- **THEN** the month offers no Add and no import

#### Scenario: Empty month in an iPad window

- **WHEN** an iPad window of regular width shows a month without records
- **THEN** the threads, the message and the actions use one page in the middle of the window, and no pane is beside them
- **AND** the same page shows while amounts are hidden
- **AND** a tap on each part of the month button opens the list of months, in portrait and in landscape
- **AND** the month button starts on the edge of the title, and the page has one margin at each side, with the sidebar open or closed and in a right-to-left language

#### Scenario: Return to an empty month in an iPad window

- **WHEN** the person goes from a month with records to a month without records, and opened no record
- **THEN** the page of the empty month shows, and no record opens in its place
- **AND** the list and the record pane stay until the month is loaded, and then the empty month takes the window in one step
- **AND** each return gives the same result, also when Transactions opened on the month with records
- **AND** when a month with records shows again, its list has the large title and the same controls as before

#### Scenario: First record in an iPad window

- **WHEN** the person saves the first record of the month
- **THEN** the list and the record pane show, the pane has the new record, and the record lands on the day line of the list

### Requirement: Day line appearance

The end of a strand SHALL take the color of the category with the largest expense of its slot, and a stem SHALL use the positive color. With Increase Contrast the thread, the strands, and the stems SHALL use the label color with heavier strokes and no category color. In a right-to-left layout the first day SHALL be at the right.

#### Scenario: Increase Contrast

- **WHEN** Increase Contrast is on
- **THEN** each strand and each stem uses the label color
- **AND** an income is above the thread and an expense is below it

#### Scenario: Right to left

- **WHEN** the layout is right to left
- **THEN** the first day of the period is at the right end of the thread

### Requirement: Day line accessibility

The day line SHALL be one adjustable accessibility element with the label "Days of the period". With no selected day its value SHALL be the count of the days, or of the weeks for a period in weeks, that have records. With a selected day its value SHALL be the date, the count of its records, and its expense and its income; it SHALL have no amount while amounts are hidden or while the unit is time. An increment SHALL select the next day with a record, and a decrement the day before.

#### Scenario: Value at rest

- **WHEN** VoiceOver focus is on the day line of a month with records on 14 days
- **THEN** it reads "Days of the period, 14 days with records"

#### Scenario: Increment

- **WHEN** no day is selected and the person swipes up
- **THEN** the first day with a record is selected and VoiceOver reads its date and its amounts

### Requirement: Upcoming payment answer coverage
A payment shortcut SHALL give a negative answer for the next 14 days only when its snapshot covers that period.

#### Scenario: Upcoming payment answer coverage
- **WHEN** an older snapshot has no matching payment and ends before the last requested day
- **THEN** Siri and the snippet indicate that fresh data is needed

### Requirement: Record an expense by voice with a confirmation

On iPhone and iPad, the Record expense action of Siri and Shortcuts SHALL show a confirmation in place before it saves. The confirmation SHALL show each value that Save records: the amount, the account, the category, the date, the book, and the note when it has one. Each value SHALL be visible in full within the 340-point height of the confirmation at each text size, in the language of the confirmation. It SHALL have the buttons Save and Edit. The action SHALL save nothing before the person selects Save. Save SHALL record the expense in the book with no step in the app, and SHALL record nothing when the app requires authentication at that time. Edit, and a Save that cannot start because the book does not open or the expense is not valid for it, SHALL open the expense as a draft for review in the app. When the book does not accept the record or its outcome is not known, the action SHALL make no draft and SHALL ask the person to check the expense in the app, so that one expense is not saved twice. The action SHALL need an unlocked device. When the app requires authentication or the book is not open, the action SHALL show no confirmation and SHALL ask the person to open the book. When amounts are hidden, the confirmation and the spoken question SHALL show no amount, and the confirmation SHALL offer Edit only, with no Save, because Siri can mishear an amount that the person cannot see (owner decision 33, 2026-12-25). When amounts become hidden while a confirmation shows, its Save SHALL record nothing and SHALL open the draft for review.

#### Scenario: Save from the confirmation
- **WHEN** the person asks Siri to record 12.50 from Cash in Food and selects Save
- **THEN** the book has one new expense of 12.50 from Cash in Food
- **AND** Siri says that the expense is saved

#### Scenario: Edit from the confirmation
- **WHEN** the person selects Edit in the confirmation
- **THEN** the app opens the expense as a draft for review and the book has no new record

#### Scenario: Cancel
- **WHEN** the person cancels the confirmation
- **THEN** the book and the drafts have no change

#### Scenario: Amounts are hidden
- **WHEN** amounts are hidden and the person asks Siri to record an expense
- **THEN** the confirmation shows no amount and has Edit but no Save

#### Scenario: Amounts become hidden before Save
- **WHEN** a confirmation with Save shows and the person hides amounts, then selects Save
- **THEN** the book has no new record and the app opens the expense as a draft for review

### Requirement: Names of accounts and goals in system search

The iPhone and iPad app SHALL offer a switch that puts the names of accounts and goals into the system search. The switch SHALL be off by default. The index SHALL hold the names of the open book only, and no amount. When amounts are hidden, each digit in a name SHALL show as "•". Turning the switch off, turning on Require authentication, opening the example book, or closing or deleting the open book SHALL remove the names from the index. A change of book SHALL replace the names. A result SHALL open the account or the goal in the app (owner decisions 8, 2026-12-16, and of 2026-12-25).

#### Scenario: The switch is off
- **WHEN** the person did not turn the switch on and searches an account name in the system search
- **THEN** the app gives no result

#### Scenario: The switch is on
- **WHEN** the person turned the switch on and searches a goal name in the system search
- **THEN** the result shows the name with no amount and opens the goal

#### Scenario: The app requires authentication
- **WHEN** the switch is on and the person turns on Require authentication
- **THEN** the names leave the system search

#### Scenario: The open book is deleted
- **WHEN** the switch is on and the person deletes the open book
- **THEN** the names of that book leave the system search

### Requirement: Upcoming payment marks on Overview

An upcoming row on Overview SHALL show the identity mark that Planning shows for the same item. A planned item SHALL use the ring form. A recorded future operation SHALL use the row form, which has no ring. Hidden amounts SHALL replace the mark with the neutral mark.

#### Scenario: Planned payment with a category

- **WHEN** a repeating payment has a category and is due in the next 14 days
- **THEN** Overview shows the icon and the color of this category, not the subscription mark
- **AND** a payment with no category shows the uncategorized mark

### Requirement: Mac ledger audit guarantees

The native Mac app SHALL preserve the selected expense source during a book refresh, display the complete expense in each original currency and refresh a reopened window. It SHALL accept system time zones, resume polling after Low Power Mode and keep grant tokens out of commands that enter shell history.

#### Scenario: Archived source

- **WHEN** the source of an open expense draft becomes unavailable
- **THEN** saving requires an explicit source choice

#### Scenario: Split payment

- **WHEN** one expense uses two accounts
- **THEN** its row in Transactions shows the complete expense amount

#### Scenario: Reopen after an external write

- **WHEN** the person opens a window after an external edit with all windows closed
- **THEN** the window shows the current balance

#### Scenario: System time zone alias

- **WHEN** the device uses a valid time zone alias
- **THEN** the person can record a dated expense

#### Scenario: Resume polling

- **WHEN** Low Power Mode ends in an active synced book
- **THEN** periodic polling resumes

#### Scenario: Connect an agent

- **WHEN** the person copies a connection command
- **THEN** the command contains no grant token and accepts it separately

### Requirement: Mac financial date display

The Mac Transactions table, the record detail, and the agent proposal review SHALL display the stored financial day in the selected display locale and calendar, including when the device time zone skipped that day.

#### Scenario: Skipped local day

- **WHEN** a person in Pacific/Apia views a financial record dated December 30, 2011
- **THEN** each of these surfaces displays the calendar date of that record

#### Scenario: Review a proposal created between whole seconds

- **WHEN** a valid proposal contains a timestamp with fractional seconds
- **THEN** the Mac review shows its record and permits approval while its basis remains valid

### Requirement: Mac owner check

The Mac app SHALL ask for Touch ID or the Mac password before it shows a book that the user hid, before it shows the recovery kit of a book that already syncs, and before it makes an agent token. A cancelled or failed check SHALL leave the book hidden, the kit not shown, and no token made. A Mac that has no password SHALL continue without the check.

#### Scenario: Show a hidden book

- **WHEN** the user hid the book and selects Show book
- **THEN** the system asks for Touch ID or the Mac password
- **AND** the book stays hidden when the user cancels

#### Scenario: Show the recovery kit

- **WHEN** the user selects Show recovery kit and the check fails
- **THEN** the kit is not shown

#### Scenario: Make a token

- **WHEN** the user selects Make token on the agent access page or the history import page and passes the check
- **THEN** the app makes the token and shows it once

### Requirement: Data-aware financial screens

The shell SHALL keep detail routes and amount privacy when it omits redundant charts and empty comparisons. Each income and expense value SHALL use its own estimate status. Changes to the presentation MUST preserve saved layout choices.

#### Scenario: First account and first purchase

- **WHEN** a book has an opening balance and then a single expense
- **THEN** the default Overview keeps the account easy to find and omits empty comparisons and repeated summaries

#### Scenario: Only expenses use a conversion

- **WHEN** a report has exact income in the reporting currency and converted expenses
- **THEN** the income remains exact in the summary and detail, and the expense retains its estimate

#### Scenario: Read the report with amounts hidden

- **WHEN** a person hides amounts
- **THEN** the new presentations do not reveal amounts through text, accessibility or chart geometry

### Requirement: Direct actions and readable forms

The app SHALL label the purpose of a filled balance, give a reason for an invalid expense, offer a direct way to create a missing goal and disable unavailable moves. The app SHALL preserve the selected scope on category detail and show comparable month information in the calendar.

#### Scenario: Create a goal

- **WHEN** a person with write access opens the first goal action
- **THEN** the goal form opens without an intermediate explanation page

#### Scenario: Correct an expense

- **WHEN** a person enters zero for an expense and then enters a valid amount
- **THEN** the error clears and the person can save with the selected account and category

#### Scenario: Read in Russian

- **WHEN** the person opens a new Russian demonstration and uses a larger text size
- **THEN** sample categories have Russian names, the person can read the amounts and access the primary actions

### Requirement: Stable actions and explanations on financial screens

The shell SHALL keep a first goal confirmation available until the person closes it. The sparse Overview SHALL show its hidden sentence. An accessible calendar day SHALL communicate recorded activity even when the grid uses a dot in place of the amount.

#### Scenario: Save from the first goal tile

- **WHEN** the first goal is saved from Overview and the tile updates
- **THEN** the person can still read the confirmation and choose Done to return to the goal tile

#### Scenario: Hide a sparse summary

- **WHEN** the person hides amounts with one expense
- **THEN** the summary explains that amounts are hidden without a sign or a ranked name

#### Scenario: Read a day with no spending

- **WHEN** a recorded day has income but no expense
- **THEN** the accessible day indicates activity without giving an amount or direction

#### Scenario: Open history with a stable balance

- **WHEN** a sparse Overview has an account and no change in net worth
- **THEN** its account area still opens net worth history

#### Scenario: Compare converted spending

- **WHEN** only one week has a converted expense or refund
- **THEN** that week and the change carry the estimate in money and time, while converted income does not qualify spending

#### Scenario: Read a compact peak

- **WHEN** a peak has more precision than the currency permits
- **THEN** the compact figure rounds the original quantity once to whole units and the spoken amount keeps the currency precision

#### Scenario: Read a group on the category chart

- **WHEN** a group shows a compact money or time amount
- **THEN** its accessible value gives the amount with a full unit, the estimate when applicable and the displayed share

### Requirement: Financial evidence and comparisons

Each visible or spoken financial result SHALL identify a supported value or a reason for its absence. Each capital group SHALL carry its own estimate in currency and time. The default Overview SHALL omit unsupported comparisons and repeated breakdowns while keeping details and saved arrangements accessible.

#### Scenario: Two purchases on the first day

- **WHEN** a new account has two expenses in the same category on one day
- **THEN** the default Overview keeps the account and records reachable without a one-day trend, a 100 percent ranking or a comparison to a week before coverage

#### Scenario: Mixed capital

- **WHEN** only liabilities use a conversion
- **THEN** liabilities and the affected net worth carry the estimate while the exact assets do not
- **AND** the rule also applies when only assets use a conversion

#### Scenario: Retained capital

- **WHEN** a person saves capital or the app retains month-end capital
- **THEN** the saved values retain their own estimate markers after a reload even if rates change

#### Scenario: Future period

- **WHEN** the person selects a future month
- **THEN** the app distinguishes the future period from missing history or a missing price

#### Scenario: Missing rate on a single category

- **WHEN** an expense cannot be valued in the reporting currency
- **THEN** the report explains the gap and offers a way to review rates even without a chart

#### Scenario: Empty subscription list

- **WHEN** the book has no applicable subscriptions
- **THEN** Analytics omits the empty yearly insight

### Requirement: Financial screen hierarchy

The journal SHALL prioritize records and preserve search and day selection. Planning SHALL put active work before empty prompts. The report, calendar and summary controls SHALL stay readable and operable at accessibility sizes and in tablet panes. Hidden screens SHALL keep values and direction private.

#### Scenario: Large text

- **WHEN** the person changes range or calendar mode at an accessibility size
- **THEN** all choices have legible names, an accessible selection and a usable target

#### Scenario: Journal and plan

- **WHEN** a person views a short journal and a plan with a goal and no upcoming events
- **THEN** records and the active goal are easy to find and search and the calendar remain available

### Requirement: Calendar days

Planning, Upcoming and both month views SHALL keep the day number separate from the payment mark or recorded value. Each day button SHALL have a target of at least 44 by 44 pt. Today and the selected day SHALL remain distinct, including when the person selects today.

#### Scenario: Read and select a day

- **WHEN** the person moves the selection from an empty day to a day with payments
- **THEN** the outline moves to the new day and all date columns stay in place
- **AND** a day with several payments shows one mark and the number of other payments
- **AND** a recorded amount that cannot fit leaves an activity dot and the accessible value stays available
- **AND** hidden amounts remove the category colors and amounts
- **AND** with Reduce Motion the selection changes in place

#### Scenario: Change the available width or text size

- **WHEN** the seven columns cannot fit the minimum targets and gaps, or the person uses an accessibility text size
- **THEN** the week and month grids show dates as rows
- **AND** the date editor keeps its native date control
- **AND** selecting a date in the month rows scrolls to its details or empty message and moves accessibility focus there
- **AND** the recorded day announces today, the record count and any visible spending amount
- **AND** an initial selection of today leaves the grid in place
- **AND** at accessibility text sizes the planned payments for the month precede the annual subscription forecast

### Requirement: Planned payments in one card

The planned payments of the Planning root, of the Upcoming page, and of the Planned month SHALL be one list on one surface. Each day with a payment SHALL be one row group: the day number and the short weekday at the leading edge, and the payments of the day beside them. A day with no payment SHALL take no space. On the Planning root and the Upcoming page, the first listed day of a month after the current month SHALL also show the short month name. A day with several payments SHALL show its total and count below its payments, and a day with one payment SHALL show no total. VoiceOver SHALL read each date as a heading with the full weekday, day, and month, and SHALL read the total of several payments after those payments. Each payment SHALL stay a separate button with a target of at least 44 pt.

#### Scenario: Days with and without payments

- **WHEN** the next 14 days have two payments on 1 October, one on 6 October, and none on the other days
- **THEN** one card shows the two dates, with the two payments beside the first and one beside the second
- **AND** only the first date has a total

#### Scenario: Select a day in the week

- **WHEN** the person selects a day with a payment in the week
- **THEN** the list moves to that day and accessibility focus goes to its date heading

#### Scenario: Weekday names above the week

- **WHEN** the week has room for seven columns, for example on an iPhone 18 Pro Max in portrait, and VoiceOver reads it
- **THEN** the row of short weekday names is one element, and it speaks the full names in the order of the columns

#### Scenario: Large text in the list

- **WHEN** the text size is an accessibility size
- **THEN** the full date is above the payments of its day, and each amount is below the name of its payment

#### Scenario: Hidden amounts in the list

- **WHEN** amounts are hidden
- **THEN** the list keeps the dates, replaces the names with numbered labels, and omits the amounts, the totals, and the categories

### Requirement: Links of the Planning page

Each link row of the Planning page SHALL show a symbol and the state of its page
when a state exists: the number of current plans for Plans, the kinds of kept
records for Life tools, and the number of subscriptions to review. At an
accessibility text size the row SHALL have no symbol.

#### Scenario: Life tools with two kinds of records

- **WHEN** the book has a habit and a job that are not archived, and no other life record
- **THEN** the Life tools row names Jobs and Habits

#### Scenario: No records

- **WHEN** the book has no plan and no life record
- **THEN** the Plans and Life tools rows show the symbol and the name only

### Requirement: Planning agenda detail

The Upcoming heading in Planning SHALL open the current book's 14-day agenda on the Planning stack. The week SHALL use the calendar preference. The first item in date order SHALL supply the lead. Each row SHALL open its payment occurrence or subscription. Expand on the root SHALL still open the month.

#### Scenario: Scroll and return

- **WHEN** a person scrolls up in a populated agenda on an iPhone or iPad with room for the week
- **THEN** the lead shrinks, blurs, and fades as the veil closes from the center to both edges before the week shrinks
- **AND** the week starts to shrink about 55% through the collapse, even when the lead wraps
- **AND** payment marks shrink with the tiles while the day numbers keep their type size and stay clear of the marks
- **AND** the side openings scale with the column width and meet later on the return than they separate on the way up
- **AND** the edges stay rounded as the side openings close and reopen
- **AND** the page light follows the vertical payment list when the week can scroll horizontally
- **AND** the native navigation bar, book control, and Planning day tiles stay visible
- **AND** the payment rows use category rings and the lead uses the card figure for a known amount
- **AND** the first row remains available and a reverse scroll restores the lead
- **AND** with Reduce Motion the lead scrolls with the content without blur or deformation

#### Scenario: Large text in the lead

- **WHEN** the next amount needs a separate line
- **THEN** the opening grows to show the name, date, and amount above the pending caption
- **AND** the caption precedes the payment rows

#### Scenario: Empty day

- **WHEN** the person selects a day with no items
- **THEN** the date stays selected and the page shows the empty-day message
- **AND** opening Upcoming from an explicitly selected empty day in Planning shows the same message immediately
- **AND** opening a week without selecting a day positions the week without adding an empty-day message
- **AND** an empty agenda has no next payment
- **AND** dates outside the agenda window have no action and announce only the date

#### Scenario: Open a payment and hide amounts

- **WHEN** the person opens a payment, returns to Upcoming, and hides amounts
- **THEN** the lead and rows replace names with numbered labels and omit amounts and direction
- **AND** Back returns to the Planning root

### Requirement: Compare periods and report rows

The Compare periods page SHALL show the change from the first period to the second as a bridge: a level line for the first total, one floating step for each category change in its category color, and a level line with a bead for the second total. The bridge SHALL fold the changes after the fifth into one neutral step when there are more than six, and its last level SHALL agree with the second total. When the week and the month both have a comparison, one control SHALL select the period. A new selection SHALL fold the old steps and walk the bead along the new steps one time. With Reduce Motion the page SHALL show the new period at once, with no movement.

Each category row SHALL show the category icon, the two amounts, the signed change and a signed bar on one scale, and SHALL open the records of the two periods.

The Reports rows on the Analytics root SHALL show a mark of their own data: income and spending for Cash flow, the category shares for Categories, the largest places for Places, and the part of the month or of the trip that has passed for the current story and for Trips and events. The row SHALL give the passed part also in words, and a finished month SHALL have no ring. Income SHALL have the positive color, and an amount of zero SHALL have no bar. When a category has a negative net amount, the strip SHALL be absent. When amounts are hidden, marks of amounts SHALL be absent and Cash flow and Categories SHALL say that amounts are hidden. Trips and events SHALL name the trip in progress, else the next trip.

#### Scenario: Week and month
- **WHEN** a person opens Compare periods and selects Month
- **THEN** the two totals, the bridge and the category rows show this month against the same days of the last month

#### Scenario: More than six changed categories
- **WHEN** seven categories changed between the two weeks
- **THEN** the bridge has five category steps and one neutral step, and the list has all seven rows

#### Scenario: Pay change in the life-time unit
- **WHEN** the life-time unit is on, the pay changed between the weeks, and a category has the same money but other hours
- **THEN** a neutral step holds the hours of that category, and the bridge ends on the second total

#### Scenario: Compare periods from the Week range
- **WHEN** the Analytics range is a week, so that it has no two complete weeks
- **THEN** the page says that no complete comparison is available and offers no Month choice

#### Scenario: Closed trip with incomplete costs
- **WHEN** a closed trip has a linked record with no exchange rate, or a linked record that is excluded from reports
- **THEN** its row on Trips and events says that the costs are incomplete, or that records are not counted

#### Scenario: Hidden comparison
- **WHEN** amounts are hidden
- **THEN** the page shows no total, no bridge and no category row

### Requirement: Trips and events list

The Trips and events page SHALL start with a line of twelve months, from five months before the current month, with an arc over the days of each trip and a head at today. The line SHALL be a thread mark: solid to today and dashed after it, and the head SHALL be on the arc of a trip in progress. Each open trip SHALL show as its ticket card, and each closed trip SHALL show as a row with its dates and its cost. The arc of a new trip SHALL draw from its first day after its form closes; with Reduce Motion the new line fades in. The opening of the page SHALL NOT move the line.

#### Scenario: No trips
- **WHEN** the book has no trip
- **THEN** the page shows the twelve months, says that there are no trips or events, and offers New trip or event

### Requirement: Records to link to a trip

The Link existing records page of the trip editor SHALL show each active record one time, in this order: the records that were linked when the page opened, the other records inside the dates of the trip, and all other records. The linked records SHALL be in one section, newest first, with their dates, and Unlink unavailable record SHALL be at its end. The other two parts SHALL have the days, the day headers, and the rows of Transactions, newest first. The part inside the dates SHALL have the dates of the trip as its title when the trip is longer than one day. The last part SHALL have the title Other records only when a part is above it. The page SHALL have a native search field that matches as Search on Transactions does and keeps the order of the parts. While amounts are hidden, an amount in the search field SHALL match no record, and the page SHALL say so.

#### Scenario: Link a record from the last week

- **WHEN** the person opens the page for a trip in a book with many older records
- **THEN** the linked records and the records inside the dates of the trip are above all other records
- **AND** the other records start with the newest day

#### Scenario: Switch a record on or off

- **WHEN** the person links or unlinks a record on the page
- **THEN** the record keeps its place until the page opens again

#### Scenario: No record to show

- **WHEN** no record matches the search text
- **THEN** the page says No matching records and shows no unavailable link
- **AND** a book with no active record shows No records yet

### Requirement: Consistent analytics publication
Analytics SHALL publish totals with their corresponding selection. Independent secondary failures SHALL preserve usable spending totals.

#### Scenario: Exclude history
- **WHEN** imported records are excluded during a refresh
- **THEN** no prior total is labelled as excluding history and only a matching result can replace it

#### Scenario: Secondary failure
- **WHEN** the places calculation fails for a valid spending period
- **THEN** the spending total remains available

### Requirement: Protected financial input and navigation
The app SHALL hide stored money and private purchase categories in hidden forms, require a valid account choice before capture, and protect unsaved edits on exit.

#### Scenario: Open a hidden form
- **WHEN** a person opens a saved analysis limit or purchase settings while amounts are hidden
- **THEN** the form and accessibility values reveal no stored amount or private category

#### Scenario: Review and leave
- **WHEN** no usable default exists or an edited form closes
- **THEN** capture waits for account selection and exit retains edits or asks before discard, including on Mac

### Requirement: Direct and legible financial actions
Reports and settings SHALL show applicable actions, readable dates, clear destinations, and localized disclosure text without duplicate empty panels.

#### Scenario: Open a report
- **WHEN** a person taps a category or reads the week at an accessibility text size
- **THEN** the category opens its records directly and all dates and navigation actions remain reachable

#### Scenario: Read a sparse or hidden book
- **WHEN** data is missing or hidden
- **THEN** available facts and actions stay accessible without repeated placeholder sections

### Requirement: Accurate external and sync status
The app SHALL distinguish stale coverage, absent samples, failure, truncation and pending changes from complete results.

#### Scenario: Read an old snapshot
- **WHEN** the date advances or a valuation is missing
- **THEN** widgets use the actual date and coverage and do not connect a trend across gaps

#### Scenario: Act on incomplete input
- **WHEN** sync fails or conflicts, a shared message cannot be written, or an input is shortened
- **THEN** the result identifies the condition without a false claim of success

### Requirement: Preserve the meaning of an edit
The app SHALL keep the source currency through manual review, keep unresolved fragments available after a save, identify the import destination, and keep each window's draft with its book.

#### Scenario: Correct a mixed message
- **WHEN** a person saves part of a message or changes the account in a correction
- **THEN** the remaining text is available and a number cannot silently change currency

#### Scenario: Switch books
- **WHEN** a person changes the export selection or switches the active book on Mac
- **THEN** import identifies its actual destination before file selection and returning to a book restores its unsaved input

### Requirement: Consistent visible and spoken state
The app SHALL conceal private names and notes in hidden widgets and account selectors, distinguish hidden plans, and keep day selection adjustable even with a single interval.

#### Scenario: Read or adjust a view
- **WHEN** a person reads a hidden surface, adjusts the journal, or returns from system settings
- **THEN** private text stays hidden, the journal announces its selection only after interaction and notification status reflects current permission without changing the schedule

### Requirement: A setup guide names only rows that exist

Setup guides SHALL list the Shared spaces guide only when Settings has the rows that its steps name: Sync and backup, and Members and sharing.

#### Scenario: Book without sync and sharing

- **WHEN** the app has no sync service or no sharing service, and a person opens Help > Setup guides
- **THEN** the list has no Shared spaces guide
- **AND** the other guides stay

### Requirement: Populated chooser has a stable readable presentation

The native Add chooser SHALL present its financial content over the system sheet
glass. In dark appearance, a translucent layer of the page color SHALL cover the
sheet ground, so that each text has a contrast of at least 4.5:1 at each
height of the sheet with the default accessibility settings. Its ordinary-size initial presentation SHALL remain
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

### Requirement: Add opens the amount and Save closes it with Undo

Add SHALL open the amount-first form at once. The form SHALL choose the account
before the person types: the default account of the space; else the only active
account; else the account of the newest active record. With several accounts and
no record, the form SHALL ask for the account. The chosen account SHALL be
visible before Save. Entry method SHALL open the other ways of entry. Save of a
new record or of an edit SHALL close Add with no Saved page and SHALL show a
notice with Undo. For a new record the notice SHALL show the record as a row
(category, day, amount) on each page; a tap on the row SHALL open Transactions at
the day of the record (owner decision of 2026-12-18). The row SHALL hide the
category name and the amount when the book hides them. The first account of a
book with no category SHALL bring the starter categories in the same save. Undo of a new record SHALL move it to Trash; Undo of an edit
SHALL restore the record as it was. A record linked to a trip or a plan, and a
save with more captured records to review, SHALL keep the Saved page.

#### Scenario: Expense with a recent category

- **WHEN** a book has one account and a recent category, and the person taps Add and types an amount
- **THEN** the account is already chosen, and a tap on the category chip and a tap on Save save the expense

#### Scenario: Several accounts

- **WHEN** a book has five accounts and its newest record is from Card
- **THEN** a new expense starts from Card

#### Scenario: Empty book

- **WHEN** a book has several accounts and no record
- **THEN** the form asks for the account; a line above Save names the cause only when the account field is out of view

#### Scenario: A category that does not apply to the new type

- **WHEN** the person changes an expense with a category to an income, and the category does not apply to income
- **THEN** the category row shows the conflict; a line above Save names the cause only when that row is out of view

#### Scenario: An amount that is not valid

- **WHEN** the amount field has text that is not a valid amount
- **THEN** the amount field shows its own error, and Save shows no second reason

#### Scenario: An amount that is not complete

- **WHEN** the amount is valid but another amount of the record, such as the received amount, is missing
- **THEN** Save says to check the amounts, unless the field with the missing amount is in view

#### Scenario: Undo a new record

- **WHEN** the person saves an expense and taps Undo in the notice
- **THEN** the record is moved to Trash and the notice says that the record is moved to Trash

#### Scenario: The saved record on another page

- **WHEN** the person saves an expense from Overview
- **THEN** the notice shows the category, the day, and the amount of the record, and a tap on it opens Transactions at that day

#### Scenario: The saved record on Transactions

- **WHEN** the notice of a saved record shows on Transactions
- **THEN** the notice shows its short text and Undo, with no record row

#### Scenario: Starter categories

- **WHEN** the person creates the first account of a new book
- **THEN** the book has six expense categories and one income category, and a later account adds none

### Requirement: Native Add presentation detents

It SHALL open ordinary Add on the amount-first form at large, initialize
accessibility-size and edit forms at large, return to medium when Entry method
returns to the chooser of the other entry methods, and preserve a user's large
chooser detent across unchanged options. Unsaved forms SHALL prevent interactive
dismissal.

#### Scenario: Add transitions preserve state and dismissal

- **WHEN** a user opens the chooser with Entry method and expands it with the native grabber
- **THEN** unchanged environment or entry state updates retain that chosen large detent
- **WHEN** a user opens an entry form or transaction Edit
- **THEN** it uses large presentation and retains original draft, save, pause and discard behavior
- **WHEN** Entry method returns to the chooser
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

Toolbar Add SHALL open the amount-first form at once (owner decision of 2026-12-16), and Entry method SHALL keep the native medium chooser, native expansion, existing large entry forms and accessibility-size large presentation on iPhone and iPad. The owner decision on 2026-10-22 supersedes the earlier full-screen Add candidate from main. Settings and accepted-record Edit keep their own native sheets. The single modal route, explicit current product context, exact raw input, retained drafts, native Close/Back, privacy cover and return focus SHALL remain required.

#### Scenario: Integrate current main without replacing the medium chooser
- **WHEN** the current main changes are integrated into the Overview follow-up
- **THEN** Entry method opens the chooser at medium with its native grabber and it can expand natively
- **AND** Manual entry, Keep editing, saved drafts and direct entry defaults retain their existing exact input and native form presentation
- **AND** the original unfiltered accessibility, cash use/release and app-switcher privacy methods remain enforced on the integrated source

### Requirement: Exclusive shell modal ownership
Add and Settings SHALL retain one current modal route. Dismissal of one presentation SHALL NOT clear a different current route. Settings SHALL use the native full-screen host approved on 29 October 2026 and retain operable controls, privacy state and focus return. Record editing SHALL retain its existing sheet and draft safeguards.

#### Scenario: Settings after Add
- **WHEN** the user closes Add and then opens Settings
- **THEN** only Settings is presented in its native full-screen cover
- **AND** closing it preserves the root and returns focus to its originating avatar

#### Scenario: Record correction
- **WHEN** an accepted record opens its existing Edit route
- **THEN** its existing editor sheet, exact values and save or discard rules remain available

#### Scenario: Hidden or inactive app
- **WHEN** amounts are hidden and the app resigns active while Add is open
- **THEN** Add reads the same privacy state and the existing privacy cover protects its scene
- **AND** returning to the app does not save or discard the unfinished entry

### Requirement: Native card OCR uses one uniform bounded measurement input

Every captured card SHALL use one uniform nearest-neighbor 2x RGBA8/sRGB copy as
the sole normal Vision OCR input. Recognition SHALL remain accurate en-US with
language correction off and no expected words, custom words, regions, cropping,
phrase filtering, fallback, retry or warmup. The first result from that chosen
measurement SHALL supply all positive-content and name-only text assertions. A
copy or recognition failure SHALL fail the method.

#### Scenario: Measure all card text through the same representation
- **WHEN** any real card is inspected, independent of its content or expected state
- **THEN** exactly one bounded whole-image nearest-neighbor 2x copy supplies the one normal OCR request
- **AND** original input is at most 2,097,152 pixels and output is at most 8,388,608 pixels, with overflow checks before allocation
- **AND** no diagnostic observation can replace that first result or convert its failure to success
- **AND** all pixel checks still inspect the original raster and exact unscaled decoration template

### Requirement: Native card pixel assertions use the original capture

The original captured raster SHALL remain the sole input to every opacity,
uniformity, corner, decoration-template and other pixel assertion. Normalized
OCR bounds SHALL map to the original dimensions without replacing its pixels.
Original pixel thresholds, complete-word positive controls, private-text
oracles, gestures, draft facts, negative controls and the 600-second case bound
SHALL remain unchanged.

#### Scenario: Pixel assertions read the original raster
- **WHEN** card OCR measures the uniform 2x copy
- **THEN** every opacity, uniformity, corner, decoration-template and other pixel assertion reads the original captured raster
- **AND** normalized OCR bounds map to the original dimensions, and the original thresholds, controls and 600-second case bound are unchanged

### Requirement: Native card OCR diagnostics cannot replace the chosen measurement
A runner-only diagnostic SHALL be off by default and run at most once per runner. It SHALL retain the normal first normalized OCR result as the sole result for all existing positive-content and cover text assertions. Additional diagnostic observations SHALL NOT replace that result or turn its failure into a pass.

#### Scenario: Compare original card representations
- **WHEN** the original privacy method runs with the explicit runner diagnostic environment flag
- **THEN** one diagnostic sequence records the normal first nearest-neighbor 2x result, the original after that measurement, an immutable same-size RGBA8/sRGB copy, a PNG round-trip of that copy and the original again, with at most five accurate en-US OCR requests including the one normal request
- **AND** every request keeps language correction off, adds no custom words or expected text, and uses the whole image without cropping or phrase filtering
- **AND** all raw phrase arrays, request revisions and each image's dimensions, bit depth, color space, alpha, stride and object/provider identities are retained; a diagnostic error is visible and stops additional probes
- **AND** the original image is limited to 2,097,152 pixels, the 2x copy to 8,388,608 pixels and encoded PNG data to 8 MiB, with overflow checks before allocation
- **AND** the complete whitespace-delimited Manual positive control, name-only opaque uniform cover, original pixels, exact decoration template, gestures, draft facts and 600-second case deadline remain unchanged
- **AND** diagnostic observations and a separate SDK-finalization allowance do not establish native acceptance or a production cause

### Requirement: Reviewed system decoration has exact canvas-specific profiles

For the existing reviewed M5 portrait geometry, the original hidden-card canvas
SHALL select a separate exact light or dark system-decoration fixture. The
existing original-image sample at row4 and the horizontal center SHALL be opaque
white or opaque black. Any other canvas SHALL fail. The selector SHALL reject
dimensions other than614x820 before reading the sample. Other geometries SHALL
retain their existing checks and SHALL NOT inherit this profile.

#### Scenario: Match a reviewed light or dark hidden card
- **WHEN** a hidden card has the existing reviewed M5 geometry and its original canvas sample is opaque white or opaque black
- **THEN** white selects the unchanged light fixture and black retains the separately reviewed earlier dark fixture, except for an exact all1500-pixel match to the separately reviewed additional dark capture
- **AND** the original complete region and every other inspected original pixel retain their exact checks

### Requirement: Stored system-decoration fixtures are exact

The original light fixture and the earlier approved dark fixture SHALL remain
unchanged. One additional observed dark-capture fixture SHALL be stored
separately and SHALL contain exactly its native60x25 region at x278..<338 and
y791..<816, with unchanged RGBA8 pixels and sRGB metadata. The earlier approved
dark fixture SHALL contain exactly the original60x25 region at x278..<338 and
y791..<816 from the reviewed native dark cards, with unchanged RGBA8 pixels and
sRGB metadata.

#### Scenario: Stored fixtures keep their reviewed regions
- **WHEN** the system-decoration fixtures are read
- **THEN** the light fixture and the earlier approved dark fixture are unchanged
- **AND** each dark fixture holds exactly its native 60x25 region at x278..<338 and y791..<816 with unchanged RGBA8 pixels and sRGB metadata

### Requirement: Dark system-decoration selection is exact

For the opaque-black canvas, the selector SHALL use the additional fixture only
when all1500 original-region RGBA pixels match it exactly; otherwise the
existing exact earlier-dark pixel comparison SHALL remain in force. Any region
that matches neither dark reference SHALL fail. Selection between the two
separately reviewed exact dark references SHALL be permitted; this SHALL NOT
permit any other profile.

#### Scenario: Qualify the complete native privacy journeys
- **WHEN** the approved dark profile is implemented
- **THEN** all three complete original Root, Settings and Add methods and all twelve checker methods run with the original600-second per-case bounds and no reserved time
- **AND** original cards, both inactive/resume cycles, draft facts, native and strict results, warnings, emitter coverage and owned cleanup are inspected before acceptance

### Requirement: System-decoration comparison admits no tolerance

No per-channel tolerance, variant interpolation, shifted match or future-variant
admission SHALL be introduced. All1500 region pixels, including their
background, SHALL match the selected fixture exactly. No region exemption,
tolerance, rescaling, search, admission of an unreviewed profile or change to
original opacity, uniformity, name bounds, corner masks or normal OCR SHALL be
introduced.

#### Scenario: Reject a changed or unsupported decoration profile
- **WHEN** the region is changed, shifted or missing, a nearby or interior mark or transparency is introduced, or the selector receives an unsupported canvas or dimensions
- **THEN** the pixel assertion or selector fails without admitting an unreviewed profile
- **AND** all eight original checker controls remain enforced with their original inputs and assertions, with the two existing light/dark selection and rejection controls unchanged, plus two additional-capture controls for exact matching and rejection of a single RGB-channel change by1 on one opaque pixel, another single changed pixel, shift, missing decoration, nearby or interior marks and transparency

### Requirement: Shared native setup validation waits for its numeric keyboard

All native first-account test fixtures that type into native.setup.opening SHALL guard a visible native keyboard with one XCTestCase waitForNativeKeyboard(in:) helper before their original numeric input. The existing initial account-name caller SHALL use the same readiness policy.

#### Scenario: Enter the first opening balance

- **WHEN** a first-account input fixture performs its original single tap on native.setup.opening
- **THEN** it waits for the actual native keyboard with the existing shellTimeout through the shared Bool guard before its original single numeric typeText
- **AND** a failed keyboard precondition records failure and stops that setup input operation
- **AND** every original financial value, assertion, native readiness, command count, success condition and time bound remains unchanged; shared launchAcceptedShell retains its single Save and ten-second native.accounts wait
- **AND** production logic, timeouts and every original privacy/checker assertion remain unchanged; no extra tap, Done, dismissal or retry substitutes for the keyboard precondition

#### Scenario: Save immediately after numeric input

- **WHEN** any of the60 saved first-account input routes has typed its original opening balance and waits for its original Save
- **THEN** it requires a visible native keyboard through the existing waitForNativeAction with requiresVisibleKeyboard true and the unchanged shellTimeout
- **AND** absent, empty, nonfinite or offscreen keyboard frames fail readiness; the actual keyboard frame must fit fully in the application window through the existing ShellFrameContainment comparison
- **AND** all original action existence, enabled, finite in-window frame, position above the keyboard and hittable checks remain enforced
- **AND** callers outside the typed first-account Save context that can act without a keyboard keep the explicit default false; no fixed sleep, key-layout special case, extra tap, Done, retry, timeout or financial assertion change is introduced

#### Scenario: Compile the shared readiness policy in both native runners

- **WHEN** UI and E2E tests compile the shared native action readiness helper
- **THEN** both test targets include the same existing Tests/VeyrandiShellTests/ShellFrameContainment.swift source through project.yml
- **AND** the generated project retains all existing test helpers, resources and targets without a duplicate geometry implementation or new dependency


#### Scenario: Shared first-account name waits for native input readiness

- **WHEN** launchAcceptedShell enters the unchanged synthetic first-account name
- **THEN** after the original single account-field tap it requires the existing bounded native keyboard readiness before the original typeText command
- **AND** it verifies the complete unchanged raw name before entering the original opening balance
- **AND** the original opening-field readiness, values, Save, accepted-state assertions and total case bound remain unchanged
- **AND** absent readiness fails without a second tap, sleep, retry, timeout increase, programmatic input or claimed Add/Settings acceptance

#### Scenario: Reject an existing keyboard without visible geometry

- **WHEN** the shared keyboard helper runs after the original first-account name or opening-field tap
- **THEN** its single original shellTimeout predicate wait requires keyboard existence and ShellFrameContainment.contains for the actual keyboard frame inside the current application window
- **AND** an absent, zero-area, nonfinite or offscreen keyboard fails readiness; the existing shared frame comparison remains unchanged
- **AND** failure reports the actual keyboard frame or absence and current window frame before stopping that input operation
- **AND** every caller, original focus tap, typeText command, raw-value assertion, visible-keyboard Save requirement and case deadline remains unchanged, without a second tap, retry, extra wait, host setting or production change
- **AND** a failed software-keyboard precondition supplies no Settings or privacy acceptance and does not establish why the keyboard is hidden

#### Scenario: A completed sheet request is delivered once to its exact origin

- **WHEN** the existing native dismissal callback publishes a valid request and its presenting control is mounted or reappears
- **THEN** the original modifier observes the initial request and changes native accessibility focus only after an exact model claim succeeds
- **AND** each presentation has a distinct transient delivery identity; claim matches that exact published request, destination, route and origin while the sheet is nil and its page is still selected
- **AND** a successful claim clears the published request once; a nil acknowledgement, wrong control or stale identity does not clear actual focus or consume a newer request
- **AND** real model selection or origin-path navigation invalidates the published request; unchanged or unrelated paths do not, and a new real presentation clears any earlier delivery
- **AND** real presentation, modifier disappearance or owner navigation clears only an already focused local binding; unrelated controls do not write redundant false values
- **AND** no sleep, yield, delay, retry, UIKit focus bridge, onAppear replay, substitute target, greater timeout or weaker native focus assertion is permitted
- **AND** the original full Add and Settings command journeys, target identities,10-second focus waits, case bounds, exact financial/privacy/setup assertions and source/product/lifecycle guards remain required

### Requirement: Clear native search navigation

Active Transactions search SHALL show the native inline title at every width and text size. A large title scrolls with the results during a search and stops cut under the status bar. At regular width, the title and the native sidebar control SHALL stay separate, including at accessibility text sizes. The search field SHALL retain one native cancellation action.

#### Scenario: Title while the results scroll

- **WHEN** a person drags the results of a Transactions search on an iPhone, with the software keyboard open or closed
- **THEN** the complete title stays between the status bar and the search field
- **AND** this is true for a search with no result and at the largest text size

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
- **THEN** Cancel and Entry method retain their localized names and remain reachable
- **AND** focusing an unfinished amount and dismissing its keyboard does not remove those commands

#### Scenario: A control beside the keyboard Done button

- **WHEN** a field of the purchase check, a refund, a linked amount or a split has the focus, and another control of the form is visible beside Done
- **THEN** a tap on that control operates it, because only the Done button above the keyboard takes taps
- **AND** Done closes the keyboard and keeps the entered text, and Save stays available during the input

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

### Requirement: Adaptive Settings viewport
Settings SHALL use one native full-screen cover on iPhone and iPad with a native split view and usable scrollable content at supported text sizes. In a regular-width window the list of Settings SHALL be the sidebar column and the chosen page SHALL show beside it, with one Close action at the trailing top of the page column; before a choice the page column SHALL say "Choose a setting". In a compact-width window the split view SHALL collapse to one stack that pushes each page, as on iPhone. Its presentation SHALL preserve Close, the current root and stack, privacy state and existing commands without hiding accessibility content or replacing the native host.

#### Scenario: Largest localized Settings
- **WHEN** Settings opens at the largest supported text size in English or Russian on iPad
- **THEN** its native full-screen cover exposes usable form content and scrolling with an operable Close action
- **AND** the complete original Add, Settings, More and Space audit method passes with every original audit type and no handled findings
- **AND** original full-screen images, accessibility trees and every reported issue remain available for review

#### Scenario: Ordinary and compact presentation
- **WHEN** Settings opens at ordinary text size or in a supported iPhone layout
- **THEN** its native full-screen cover adapts to the available window without changing its working commands or route ownership
- **AND** Close returns to the same root and stack and preserves the existing accessibility focus contract

#### Scenario: Privacy and nested navigation
- **WHEN** the user changes Hide amounts, opens a working Settings destination or backgrounds the app
- **THEN** the existing privacy projection, scene cover, nested Back navigation and return state remain intact
- **AND** the presentation change does not save, discard or expose private financial input

#### Scenario: Adopt the owner-approved full-screen Settings host

- **WHEN** the owner-approved Settings presentation is applied after the 29 October 2026 decision
- **THEN** the native presenter and DESIGN.md consistently use the full-screen Settings navigation host on iPhone and iPad
- **AND** the existing Form, route binding, dismissal callback, scopes, commands, Back, Close and privacy projection remain unchanged
- **AND** original phone and M5 audit methods retain every audit type and unhandled finding; privacy, navigation, focus and final composition require their relevant original checks

### Requirement: Controlled Settings audit inspection
The test fixture SHALL keep its original Settings audit failure and default execution while permitting an explicit, bounded Inspector or foreground-scroll diagnostic. The diagnostic SHALL NOT grant accessibility acceptance or change production presentation.

#### Scenario: Default audit execution
- **WHEN** both explicit diagnostic environment values are absent or are not `1`
- **THEN** the original Add audit, Close, Settings, More and Space route and its error propagation remain unchanged
- **AND** all four original audit types and unhandled issue callbacks remain enabled

#### Scenario: Inspect an original Settings finding
- **WHEN** the Inspector pause value is `1`, the foreground-scroll value is not `1`, and the original Settings audit reports an unhandled issue
- **THEN** the fixture captures the original full screen, accessibility tree and public issue fields before an asynchronous pause of at most 300 seconds
- **AND** a readiness marker identifies the exact application PID from its public snapshot, the original issue and the route and source checkpoint
- **AND** a missing application PID prevents readiness and the pause without removing the original failure
- **AND** the external diagnostic retains its original 600-second total bound

#### Scenario: Preserve failure and continuation state
- **WHEN** either diagnostic completes or is cancelled
- **THEN** the fixture restores its previous XCTest continuation setting and retains every original recorded failure
- **AND** it rethrows the same original audit error when one exists, including when the pause is cancelled
- **AND** a successful audit or an operational error with no reported issue does not pause

#### Scenario: Compare the foreground after one native scroll
- **WHEN** VEYRANDI_SETTINGS_FOREGROUND_SCROLL is `1` and the original Settings audit completes, including with zero findings
- **THEN** the fixture retains the original full screen, accessibility tree and every reported issue and failure before moving any content
- **AND** it binds one Settings Form, navigation bar and Close action in the same application window and PID, with finite complete geometry and no keyboard
- **AND** it sends at most one native upward drag inside the measured clear Form body, without a pause, repeated gesture or action retry
- **AND** it retains the resulting full screen and accessibility tree and requires the same PID, window, Form, navigation and Close frames plus an observed upward displacement of the same uniquely identified foreground row
- **AND** only a valid comparison runs a second audit with the same four audit types and every issue unhandled, in a separate named activity
- **AND** zero initial findings do not omit that measured comparison or its second audit
- **AND** the original audit error has priority over a later diagnostic error and all original recorded failures remain failures
- **AND** the external diagnostic retains its original 600-second total bound and supplies no accessibility acceptance credit
- **AND** the absent-flag default path and the separate Inspector pause path remain unchanged

#### Scenario: Localize three foreground boundaries without acceptance
- **WHEN** VEYRANDI_SETTINGS_STAGED_SCROLL is `1` and both earlier diagnostic flags are absent or not `1`
- **THEN** the existing selected method runs a diagnostic-only sequence on the restored Form with a fresh accepted app launch for each stage, retaining the original baseline audit before movement
- **AND** the three named stages place the toggle fully above the clear viewport while its footer and the complete scope header remain visible, then the footer fully above while the complete scope header remains visible, then the complete scope header above
- **AND** every baseline and shifted audit uses the same four enforced types and returns false for every issue, retaining original failures and original-error priority
- **AND** each stage binds unique finite Form, window, navigation, Close, scope-header cell and Payees owners in the same positive application PID without a keyboard
- **AND** at most four measured native upward drags per stage use the current clear viewport and observed remaining travel, including only measured unconsumed travel from the preceding drag
- **AND** before each drag the current uniquely owned Form supplies finite nonempty realized-cell frames; the X coordinate is the midpoint of the strictly positive leading strip between the clear viewport edge and the minimum cell leading edge, and the full vertical segment stays inside the actual Form/clear viewport and outside every current realized cell
- **AND** absent or invalid cells, no clear strip or a segment that touches a cell fails before a gesture; original Y endpoints, requested travel, measured loss, slow press/hold timing and all exact following-content criteria remain unchanged, with current cells, lane and endpoints retained
- **AND** the host frames stay equivalent under the existing immediate-adjacent-edge test policy and the two retained native anchors must show the same finite nonnegative upward displacement, unchanged shapes and ownership
- **AND** a target removed by native virtualization is explicitly reported as a projected target derived from those two agreeing actual anchors, never as its actual after-frame or evidence of an offender
- **AND** a still-exposed target must agree with that projection; missing or ambiguous anchors, inconsistent movement, changed owners, invalid geometry or unmet stage boundaries prevent the shifted audit
- **AND** original full-screen images, full accessibility trees, actual and projected frames, requested and observed travel, issue counts and every unhandled issue remain available per named stage
- **AND** the three-stage sequence has one unchanged external 600-second total bound with no SDK-finalization reserve and no Inspector pause
- **AND** its runner must record diagnostic_only true and native_acceptance false, even when no issue is reported
- **AND** a first observed count transition requires a later separate fresh run before localization credit; no count supplies accessibility acceptance or identifies an offender
- **AND** absent-flag normal execution and the existing Inspector and one-scroll paths remain unchanged; conflicting diagnostic flags fail before a launch

#### Scenario: Compare baseline text with actual VoiceOver speech without acceptance
- **WHEN** VEYRANDI_SETTINGS_BASELINE_VOICEOVER is `1` on the existing English largest Sheets and Menus selector and all three earlier diagnostic flags are absent or not `1`
- **THEN** the diagnostic retains the original accepted synthetic Overview, Add audit, Close and Settings baseline route with all four enforced types and every finding unhandled
- **AND** it retains every original failure, restores XCTest continuation and gives the original Settings audit error priority over a later diagnostic error
- **AND** one positive public AUT PID and unique native window, Settings Form, bar, Close, Footer cell and Scope-header cell own the three exact visible StaticText leaves Footer, This space and Personal, with complete labels and finite frames inside their original cell and clear Form body
- **AND** original full-screen pixels, full hierarchy and owner/leaf geometry remain available before the comparison and at each observation
- **AND** the fixture records the initial VoiceOver state, registers teardown restoration before enabling it and restores that state on every path before app termination using the existing ShellSheetTests public service pattern
- **AND** before each target a unique noninteractive Settings navigation-title StaticText in the same bar/window has its full label, finite visible frame and separation from Close proved, receives one focus tap and supplies a complete actual Settings speech observation under the existing10-second predicate bound
- **AND** each exact native leaf receives one focus tap and one bounded existing10-second currentSpeech predicate observation, requiring its complete existing text words in order at the start of the actual utterance, without a Button-role expectation
- **AND** that target utterance must differ from its retained Settings sentinel utterance; missing sentinel evidence or no text transition fails closed, including when VoiceOver was already enabled before launch
- **AND** actual utterance transitions, no-speech and service-error facts, waiter result, target label/frame and original focus pixels bind each reading without claiming a private focused-element identity
- **AND** before and after each focus the same PID, unique owners, labels and equivalent original frames remain required; changed ownership or geometry invalidates the baseline comparison
- **AND** there is no Hide amounts activation, double tap, scrolling, reveal, focus retry, new timeout, production change, handled issue or waived audit finding
- **AND** the diagnostic retains one600-second external total with no reserve, diagnostic_only true and native_acceptance false, even if all three readings match
- **AND** matching speech does not remove the original audit RED, identify an opaque issue or establish an SDK defect; all normal, staged, Inspector, foreground and Core Catalog paths remain unchanged when this flag is absent or not `1`
- **AND** a conflicting diagnostic flag or an unavailable iOS27 public VoiceOver service fails explicitly before launch, with no skip or alternate path
