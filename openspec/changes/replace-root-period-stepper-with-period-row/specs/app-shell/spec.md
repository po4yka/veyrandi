# Spec Delta

## MODIFIED Requirements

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

### Requirement: Root toolbar

Every root SHALL show a system large title. Its navigation bar SHALL show the space avatar at the leading edge, a context item, a More menu, and an Add button with a text label. While the large title is collapsed, the avatar SHALL leave the navigation bar so that the inline title fits; it SHALL return when the root is back at the top of its content. The avatar SHALL be a system toolbar control with the glass capsule that the system draws around it. Its frame SHALL be at least 44 points wide and at least as high as the Add button. At accessibility text sizes and at regular width, Add MAY show its symbol only, and its accessibility label SHALL stay "Add". While the large title is collapsed on an iPhone, Add SHALL show its symbol only when its text label leaves no room for the complete inline title and the complete period subtitle, and it SHALL keep its text label when both fit. The room of the navigation bar SHALL make this selection, for each language and device; a text size alone SHALL NOT make it. The top tab bar of an iPad leaves no room for the labeled button, and the system would move it into an overflow button. A pushed page SHALL show the system back control. It SHALL NOT inherit the root toolbar items. A page MAY add its own items.

#### Scenario: Toolbar on every root

- **WHEN** each of the five roots is shown on an iPhone at the top of its content
- **THEN** it shows the avatar, the context item, the More menu, and the Add button with its text label

#### Scenario: Toolbar on an iPad

- **WHEN** each root is shown on an 11-inch iPad or iPad mini in portrait with the top tab bar, at default or largest Russian text size
- **THEN** the navigation bar shows the avatar, the context item, the More menu, and the Add button, and Add may show its symbol only
- **AND** its accessibility label is the localized Add label ("Add" in English or "Добавить" in Russian)
- **AND** the system overflow button does not replace Add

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

### Requirement: Five root destinations

The app SHALL provide exactly five root destinations in this order: Overview, Transactions, Planning, Capital, and Analytics. The Russian titles SHALL be Обзор, Операции, Планирование, Капитал, and Аналитика. Each destination SHALL have its own fixed symbol. Each symbol SHALL exist on the oldest supported iOS version. The app SHALL open on Overview. Add, Search, Ask AI, and Settings SHALL NOT be destinations.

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
- **AND** no two destinations share a symbol
- **AND** every symbol loads as a system image on iOS 26.5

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

### Requirement: Transactions month

Transactions SHALL keep a selected month, owned outside the view tree like its query. While Search is off and no date or day filter is set, the record list and its summary SHALL contain only the records of that month. Search and an explicit date or day filter SHALL ignore the month. A month with no records SHALL say so and name the month.

#### Scenario: Previous month

- **WHEN** the user selects the previous month in the period row of Transactions
- **THEN** the list and the summary show only the records of the previous month

#### Scenario: Search ignores the month

- **WHEN** the user searches for a payee that has records in two months
- **THEN** the results contain the records of both months

#### Scenario: Empty month

- **WHEN** the selected month has no records
- **THEN** Transactions states that the month has no records and names the month

### Requirement: Root lists hold content

The lists of Transactions, Planning, and Capital SHALL NOT show create or manage buttons that the More menu holds. A Planning or Capital block with no content SHALL be absent. Select mode SHALL keep Done, Edit, and Move to Trash in the list while it is on. Active Search hides the root toolbar, so Transactions SHALL keep Filters in the list while Search is on.

#### Scenario: Capital without other assets

- **WHEN** the book has no other asset
- **THEN** Capital shows no Other assets block
- **AND** New asset is in the More menu of Capital

#### Scenario: Transactions top

- **WHEN** Transactions is shown with records and Search is off
- **THEN** the first rows after the period row are the summary tiles and the records

#### Scenario: Select mode

- **WHEN** the user chooses Select in the More menu of Transactions
- **THEN** the list shows Done, Edit, and Move to Trash

### Requirement: Root header ownership preserves app content

Each accepted root SHALL keep its app-provided root content below the system large title. Overview, Transactions, and Analytics SHALL render one period row there, and the row SHALL NOT replace that content. No root SHALL render a space Menu in its scroll content. The app-provided example banner SHALL remain available independently of period row visibility.

#### Scenario: Personal roots without an example banner

- **WHEN** the user opens each of the five accepted roots outside Search
- **THEN** no space Menu is rendered in the native scroll content
- **AND** Overview, Transactions, and Analytics each render one period row
- **AND** the effective target of the selected period is at least 44 by 44 points and does not cover the large title
- **AND** ordinary activation of the selected period opens the period menu

#### Scenario: Example roots keep their exit

- **WHEN** the isolated example is open on each accepted root
- **THEN** the existing example banner is available
- **AND** the banner retains its existing start-own-data command

#### Scenario: Transactions Search keeps the example banner

- **WHEN** Search is presented on Transactions in the isolated example
- **THEN** the period row is absent
- **AND** the example banner and its exit remain available
- **AND** closing Search restores exactly one period row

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
- **AND** at accessibility text sizes the one enabled hittable native image-containing disclosure control exposes actual exit content after one expansion activation and removes it after one collapse activation, retaining query, real record and root throughout
- **AND** actual collapsed/expanded content visibility is checked without relying on framework-private or English image identifiers
- **AND** lazy result and banner/exit controls are reached independently within eight native movements, with existing44-point positive drag floor and unchanged gesture timings; bounded uptime and geometry observations preserve the original synchronization
- **AND** after result/exit checks, an explicit native field tap may restore focus solely for Close; no result traversal follows that focus tap and passive exact-query/root checks remain
- **AND** Close restores the unique period row and clears prior query and localized Clear search and filters action; reopened Search is proved empty before typing and resubmitting the same real query
- **AND** re-expansion, actual exit activation and setup persistence after relaunch remain required, without requiring keyboard focus to survive disclosure interaction

#### Scenario: Complete example poses use a fixed lifecycle boundary

- **WHEN** the complete example journey has passed all Portrait assertions
- **THEN** the fixture terminates and relaunches once with the same arguments and isolated real store before Landscape
- **AND** each pose retains all five roots, real period menu commands, submitted Search query and result, disclosure visibility and Close/reopen checks
- **AND** the real example exit and persisted personal setup after relaunch remain required once after both poses
- **AND** failure before the fixed boundary remains fatal, with no action retry, idle override or deadline increase
- **AND** the original iPad navigation and rotation methods keep their continuous app lifetime and all cross-rotation state assertions

#### Scenario: Minimized Russian diagnostic preserves public postconditions

- **WHEN** the separate Russian largest-text diagnostic opens only Transactions in Landscape Left in a fresh isolated example
- **THEN** it retains all submitted-query, real-record, disclosure-content, Close/reopen-empty, real-exit and relaunch postconditions above
- **AND** only unrelated all-root visits and the second pose are omitted for diagnosis; both complete English and Russian journeys remain required with original native limits and no acceptance credit from preparation

#### Scenario: Lazy control absence does not abort observation

- **WHEN** a requested real result, banner or exit is not yet realized after a bounded native movement
- **THEN** the diagnostic records an explicit unrealized-control marker instead of resolving that absent element's identifier
- **AND** the existing eight-movement limit, measured viewport, gesture, exact query/result and fatal failure assertions remain unchanged
- **AND** an absent control cannot be accepted as a successful result or cause a second activation attempt

### Requirement: Settings sheet host

While the device has one space, the avatar SHALL open the Settings sheet on every root. While the device has more than one space, the avatar SHALL open the space menu, and the Settings command of that menu SHALL open the Settings sheet. Settings SHALL show only rows that work. Its only row SHALL be the Hide amounts switch until a later change adds another working row. A footer under the switch SHALL state that the setting resets when the app restarts. Settings SHALL NOT show space switching, New space, Join, or a disabled placeholder. Close SHALL return to the same destination and stack. Closing it SHALL return accessibility focus to the avatar.

#### Scenario: Open Settings

- **WHEN** the device has one space and the user activates the avatar on any root
- **THEN** the Settings sheet opens with a Close button, the Hide amounts switch, and the footer

#### Scenario: Change the setting

- **WHEN** the user turns on the Hide amounts switch and closes Settings
- **THEN** every Hide amounts control reads "Show amounts"

#### Scenario: Only operable rows

- **WHEN** the Settings sheet is shown
- **THEN** every row responds to the user
- **AND** no row is disabled or only a placeholder

#### Scenario: Focus after Close

- **WHEN** the user closes the Settings sheet
- **THEN** accessibility focus is on the avatar

## REMOVED Requirements

### Requirement: Space menu

**Reason**: The owner decision of 2026-11-23 removes the space-name Menu from the scroll header.

**Migration**: None. See the requirement "Space menu on the avatar".

### Requirement: Root period stepper

**Reason**: The root period row replaces the stepper.

**Migration**: None. See the requirement "Root period row".

## ADDED Requirements

### Requirement: Space menu on the avatar

While the device has more than one space, the avatar SHALL be a menu. The menu SHALL list each space with a checkmark on the active space, and a Settings command. Choosing another space SHALL open that space. While the device has one space, the avatar SHALL show no menu. The menu SHALL NOT list New space or Join.

#### Scenario: Several spaces

- **WHEN** the device has two spaces and the user activates the avatar
- **THEN** a menu lists the two spaces with a checkmark on the active space, and a Settings command
- **AND** it lists nothing else

#### Scenario: Choose another space

- **WHEN** the user chooses the other space in the menu
- **THEN** that space opens
- **AND** the avatar shows its monogram

#### Scenario: Settings command

- **WHEN** the user chooses Settings in the menu
- **THEN** the Settings sheet opens

#### Scenario: One space

- **WHEN** the device has one space and the user activates the avatar
- **THEN** the Settings sheet opens and no menu is shown

### Requirement: Root period row

Overview, Transactions, and Analytics SHALL show one period row directly below the system large title. The row SHALL list the periods inside the data bounds of DESIGN.md section 5 from the newest to the oldest. The selected period SHALL be the first word, on the leading edge of the title, in a heavier weight. On Analytics the periods SHALL follow the range of the lead. The row SHALL contain text and one menu indicator only.

#### Scenario: Month names and years

- **WHEN** the row of Overview or Transactions is shown
- **THEN** each month reads as its full standalone name
- **AND** the selected month and the last month of each year show their year in their caption

#### Scenario: No drawn marks

- **WHEN** the row is shown in light or dark appearance
- **THEN** it shows no glow, color gradient, colored mark, or shape behind or between its words
- **AND** the only fade is the mask that fades the text out at the trailing edge
- **AND** no period overlaps another period or its caption

#### Scenario: Same place on each root

- **WHEN** Overview, Transactions, or Analytics is shown at the top of its content in the example book
- **THEN** the period row is directly below the large title
- **AND** on Overview and Transactions its first word is "September" with the caption "2026", and "August" follows it

#### Scenario: Capital and Planning

- **WHEN** Capital or Planning is shown
- **THEN** no period row is shown

#### Scenario: Analytics range

- **WHEN** the user selects Week in the Analytics lead
- **THEN** each word of the period row names one week
- **AND** the selected word names the selected week

#### Scenario: Oldest period

- **WHEN** the row is moved to its end
- **THEN** the last period is the period that contains the earliest record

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

While the period row is completely out of the visible content of Overview, Transactions, or Analytics, the collapsed navigation bar SHALL show the selected period as a plain subtitle. While any part of the row is visible, the navigation bar SHALL show no period subtitle. Active Transactions Search SHALL hide the period row and the subtitle; an example-data banner and its action SHALL stay available.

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

### Requirement: Transactions summary tiles

While Search is off, Transactions SHALL show the count of the records of the selected period and one summary tile for each currency that has a record in it, directly below the period row. A transfer is a record. Each tile SHALL show the currency, the net result with its sign as its largest figure, and the income and the expense of that currency. While amounts are hidden, the tiles SHALL be absent.

#### Scenario: Zero income

- **WHEN** a currency has expense and no income in the selected month
- **THEN** its tile shows an income of zero

#### Scenario: VoiceOver reads the summary

- **WHEN** VoiceOver focus is on the summary
- **THEN** it reads the record count and, for each currency, the net result, the income, and the expense as one element

#### Scenario: Two currencies

- **WHEN** the selected month has records in EUR and in GEL
- **THEN** Transactions shows one EUR tile and one GEL tile
- **AND** each tile shows its net result, its income, and its expense

#### Scenario: Currency with only transfers

- **WHEN** the selected month has an expense in EUR and one transfer between two GEL accounts
- **THEN** Transactions shows one EUR tile and one GEL tile
- **AND** the GEL tile shows a net result of zero, an income of zero, and an expense of zero

#### Scenario: Accessibility text size

- **WHEN** the text size is an accessibility size
- **THEN** the tiles stand one below the other
- **AND** no figure is truncated

#### Scenario: Hidden amounts

- **WHEN** amounts are hidden
- **THEN** Transactions shows no summary tile
- **AND** it still shows the record count

#### Scenario: Empty month

- **WHEN** the selected month has no records
- **THEN** Transactions shows no summary tile
