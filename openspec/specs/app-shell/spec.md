# app-shell Specification

## Purpose
Define the native application shell of Veyrandi. In this repository, the app shell is the container, the toolbar and menus, the sheet hosts, and the privacy cover that this specification defines. A root is the first screen of one destination. The earlier home screen no longer exists. The shell covers the five root destinations, the iPhone and iPad container, and navigation state for each destination. It covers the Add and Settings sheets, the Search and Ask AI entries, and app-wide display privacy. The shell hosts later feature screens. It does not claim any financial feature.

## Requirements

### Requirement: Five root destinations

The app SHALL provide exactly five root destinations in this order: Overview, Transactions, Planning, Capital, and Analytics. The Russian titles SHALL be Обзор, Операции, Планирование, Капитал, and Аналитика. Each destination SHALL have its own fixed symbol. Each symbol SHALL exist on the oldest supported iOS version. The app SHALL open on Overview. Add, Search, Ask AI, Settings, and the space menu SHALL NOT be destinations.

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

### Requirement: One adaptive container

The tab bar on iPhone and the sidebar on iPad SHALL come from one native container that lists the same five destinations. The shell SHALL NOT replace the container when the size class changes. The selected destination and every destination stack SHALL survive rotation, a change between compact and regular width, and a sidebar collapse.

#### Scenario: iPhone

- **WHEN** the app runs at compact width
- **THEN** the five destinations appear in a native tab bar

#### Scenario: iPad

- **WHEN** the app runs on an iPad at regular width
- **THEN** a native sidebar lists the same five destinations in the same order
- **AND** selecting a destination shows its root

#### Scenario: Width change keeps the state

- **WHEN** a page is open in Analytics and the window changes between compact and regular width
- **THEN** Analytics stays selected
- **AND** the page stays open

### Requirement: Active space is visible

The active space name SHALL show in the first scrollable content header below the large title on every root, and in the sidebar header on an iPad. After the content menu leaves the viewport, the native inline subtitle SHALL show the plain space name. The space avatar SHALL show the first character of the space name without a change of case.

#### Scenario: Space name on every root

- **WHEN** each root is shown at its initial scroll position
- **THEN** its first scrollable content header shows the name of the active space

#### Scenario: Monogram

- **WHEN** the space name is "Personal", "Личное", or "home"
- **THEN** the monogram is "P", "Л", or "h"

#### Scenario: Empty name

- **WHEN** the space name is empty
- **THEN** the monogram is empty
- **AND** the app keeps running

### Requirement: Independent navigation stacks

Each destination SHALL keep its own navigation stack. Selecting a destination SHALL NOT change the stack of another destination. A destination SHALL show its stack as the user left it when the user returns to it from another destination. A stack SHALL hold only routes that belong to its destination.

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

### Requirement: Root toolbar

Every root SHALL show a native large title and the space header defined by Active space is visible. Its navigation bar SHALL show the space avatar at the leading edge, a context item, a More menu, and an Add button with a text label. The avatar SHALL be a system toolbar control with the glass capsule that the system draws around it. Its frame SHALL be at least 44 points wide and at least as high as the Add button. At accessibility text sizes and at regular width, Add MAY show its symbol only, and its accessibility label SHALL stay "Add". The top tab bar of an iPad leaves no room for the labeled button, and the system would move it into an overflow button. A pushed page SHALL show the system back control. It SHALL NOT inherit the root toolbar items. A page MAY add its own items.

#### Scenario: Toolbar on every root

- **WHEN** each of the five roots is shown on an iPhone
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

### Requirement: Hide amounts controls show the next action

The toolbar item and the More menu item for Hide amounts SHALL change their label and symbol with the state. They SHALL read "Hide amounts" while amounts are shown and "Show amounts" while amounts are hidden. The Settings switch for Hide amounts SHALL be on while amounts are hidden.

#### Scenario: Toolbar item changes

- **WHEN** the user activates the Hide amounts item on Overview
- **THEN** the item reads "Show amounts"
- **AND** its symbol changes

#### Scenario: Russian labels

- **WHEN** the device language is Russian
- **THEN** the labels read "Скрыть суммы" while amounts are shown and "Показать суммы" while they are hidden

### Requirement: More menu

The More menu of every root SHALL list Hide amounts or Show amounts as its first item. Until a later change adds a command, the menu SHALL hold only that item. Choosing the item SHALL close the menu and change the state at once.

#### Scenario: First item on every root

- **WHEN** the More menu opens on each of the five roots
- **THEN** its first item is "Hide amounts" while amounts are shown
- **AND** it has no other item

#### Scenario: Choose the item

- **WHEN** the user chooses "Hide amounts"
- **THEN** the menu closes
- **AND** the item now reads "Show amounts" on every root

#### Scenario: Privacy action reachable on every root

- **WHEN** any root is shown
- **THEN** Hide amounts or Show amounts is reachable from that root without a pushed page
- **AND** the Settings switch offers the same state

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

The avatar SHALL open the Settings sheet on every root. Settings SHALL show only rows that work. Its only row SHALL be the Hide amounts switch until a later change adds another working row. A footer under the switch SHALL state that the setting resets when the app restarts. Settings SHALL NOT show space switching, New space, Join, or a disabled placeholder. Close SHALL return to the same destination and stack. Closing it SHALL return accessibility focus to the avatar.

#### Scenario: Open Settings

- **WHEN** the user activates the avatar on any root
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

### Requirement: Space menu

The first scrollable content header below the large title SHALL contain a native space menu. Its native action capsule SHALL provide a complete hit region of at least 44 points in each dimension. An ordinary tap on the control SHALL open the menu without touch forwarding. After the menu leaves the viewport, the native inline subtitle SHALL show the plain space name without a menu action. Returning to the header SHALL restore the menu. The expanded header SHALL NOT duplicate the name in a navigation subtitle. The menu SHALL list the active space with a checkmark and a Settings command. The Settings command SHALL open the Settings sheet. The menu SHALL NOT list New space, Join, or another space until spaces persist.

#### Scenario: Open the space menu

- **WHEN** the user activates the space menu in the first scrollable content header on each root
- **THEN** an ordinary tap opens the active space with a checkmark and a Settings command
- **AND** it lists nothing else

#### Scenario: Collapse and restore the space header

- **WHEN** the user scrolls Overview or Transactions until the space menu leaves the viewport
- **THEN** the native inline subtitle shows the plain space name without a menu action
- **AND** returning to the first content header restores the menu and its active space and Settings commands

#### Scenario: Transactions search and the space header

- **WHEN** Transactions is shown before Search is active
- **THEN** its native Search drawer precedes the scrollable space header
- **WHEN** Search becomes active
- **THEN** the space menu is hidden
- **AND** an existing example-data banner and its action to start with the person's own data remain available

#### Scenario: Settings command

- **WHEN** the user chooses Settings in the space menu
- **THEN** the Settings sheet opens

### Requirement: Search on Transactions

The Search item on Transactions SHALL activate the native search field. The field MAY show under the title at rest. While a search is active, the results area SHALL state that there are no transactions to search yet. This state is a refusal only and provides no search result. While Search is active, exactly one native cancellation Button SHALL be available with its system localized label. The shell SHALL provide its native Close action only when the horizontal size class is regular and the device interface idiom is iPad. That action SHALL have identifier `shell.search.close` and call the native dismissSearch action. At compact width on an iPad and on every iPhone, active Search SHALL have empty app toolbar content and rely on the sole native field cancellation control. The shell SHALL retain avoidHidingContent so the regular-iPad Close remains available. Cancellation at compact and regular width SHALL dismiss the native search interface, clear the query, and return to the root. The active search toolbar SHALL not offer the root sheet actions. A new search after cancellation SHALL start with an empty query. No other destination SHALL offer Search.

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

The Ask AI item on Analytics SHALL push a page in the Analytics stack. The page SHALL state that analysis is not available yet. It SHALL NOT ask for consent, request a permission, or use the network. The system back control SHALL return to the Analytics root. Ask AI SHALL NOT open as a sheet. This page is a refusal only and provides no analysis.

#### Scenario: Open Ask AI

- **WHEN** the user activates Ask AI on Analytics
- **THEN** a page is pushed with a back control and a message that analysis is not available yet
- **AND** no consent prompt and no permission prompt appears

#### Scenario: Return

- **WHEN** the user activates the back control
- **THEN** the Analytics root is shown

### Requirement: Honest empty roots

Every root SHALL show a not-available-yet state that names its section. A root SHALL NOT show an amount, a zero, a currency figure, a chart, or a sample record.

#### Scenario: Each root

- **WHEN** each of the five roots is shown
- **THEN** it shows a state that says its section is not available yet

#### Scenario: No figure

- **WHEN** any root is shown
- **THEN** no text that the shell shows contains a digit or a currency symbol

### Requirement: App-wide Hide amounts

One Hide amounts state SHALL apply to every destination and every sheet. It SHALL start as shown at every launch. A change in any control SHALL change every control that shows it. The state SHALL change in the model first, and no view SHALL keep its own copy. Controls SHALL change at once with no animation. Every destination and sheet SHALL be able to read the same state, so that a feature screen reads one value.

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

### Requirement: Shell state stays in memory

While the process runs, the shell SHALL keep the selected destination, every stack, and the Hide amounts state across background and resume. Until a later change adds restoration, a relaunch SHALL start on Overview with empty stacks and amounts shown.

#### Scenario: Resume

- **WHEN** a page is open, amounts are hidden, and the app goes to the background and returns
- **THEN** the same destination, the same page, and the hidden state are still in place

#### Scenario: Relaunch

- **WHEN** the app is terminated and launched again
- **THEN** Overview is selected and no page is open
- **AND** amounts are shown

### Requirement: Privacy cover trigger

The app SHALL cover its content while the scene is inactive or in the background and amounts are hidden. A later change MAY add another trigger. The cover SHALL appear at once. It SHALL fade out in about 0.2 seconds, and at once when Reduce Motion is on.

#### Scenario: Hidden and not active

- **WHEN** amounts are hidden and the scene is inactive or in the background
- **THEN** the cover is shown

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
- **THEN** the root empty states, the Add message, the Settings rows and footer, the space menu, the Search message, and the Ask AI message read in Russian

### Requirement: Accessible names and stable identifiers

Every control in the toolbar, the menus, and the sheets SHALL have a localized accessibility label that states its purpose. The avatar label SHALL name Settings and the active space. Elements SHALL have identifiers that do not depend on the language, in the form `shell.<area>.<element>`. Tab identifiers SHALL be `shell.tab.` followed by the lowercase English destination name.

#### Scenario: Avatar label

- **WHEN** the active space is "Personal" and the language is English
- **THEN** the avatar label is "Settings · Personal"

#### Scenario: Space menu label

- **WHEN** the active space is "Personal" and the language is English
- **THEN** the space menu label is "Space: Personal"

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

#### Scenario: Largest text size

- **WHEN** the Overview root renders at the largest accessibility text size on a phone
- **THEN** the full empty-state title is readable without an ellipsis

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

The app tint SHALL be the tint of the default palette in the color token source (`docs/design/color-tokens.json`, change rebuild-color-system), with its light, dark, and increased-contrast values. Only controls and selection SHALL use the tint. Glass SHALL appear only on system navigation and controls. The shell SHALL NOT use a gradient. It SHALL NOT add a haptic or custom motion to tabs, Add, or menus. System materials and the tinted Add button SHALL follow Reduce Transparency, Increase Contrast, and Differentiate Without Color.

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
- **THEN** the day shows "No records on this day"

### Requirement: Native What's new
The app SHALL show What's new once after an update to a version with listed changes. It SHALL NOT show at first launch, over another sheet, or over the app lock. Settings SHALL open it again.

#### Scenario: First launch
- **WHEN** the app starts for the first time
- **THEN** What's new does not show

### Requirement: Native month review story
The Reports list SHALL open a story of the last complete month and of the current month so far. Each amount SHALL have a source row.

#### Scenario: Current month
- **WHEN** the person opens the current month
- **THEN** the story says that the month is incomplete and through which day
