# app-shell Specification

## Purpose
Define the native application shell of Veyrandi. In this repository, the app shell is the container, the toolbar and menus, the sheet hosts, and the privacy cover that this specification defines. A root is the first screen of one destination. The earlier home screen no longer exists. The shell covers the five root destinations, the iPhone and iPad container, and navigation state for each destination. It covers the Add and Settings sheets, the Search and Ask AI entries, and app-wide display privacy. The shell hosts later feature screens. It does not claim any financial feature.

## Requirements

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

The toolbar item and the More menu item for Hide amounts SHALL change their label and symbol with the state. They SHALL read "Hide amounts" while amounts are shown and "Show amounts" while amounts are hidden. Their symbol SHALL show the state: an open eye while amounts are shown and a crossed-out eye while they are hidden. The Settings switch for Hide amounts SHALL be on while amounts are hidden.

#### Scenario: Toolbar item changes

- **WHEN** the user activates the Hide amounts item on Overview
- **THEN** the item reads "Show amounts"
- **AND** its symbol changes from the open eye to the crossed-out eye

#### Scenario: Russian labels

- **WHEN** the device language is Russian
- **THEN** the labels read "Скрыть суммы" while amounts are shown and "Показать суммы" while they are hidden

### Requirement: More menu

The More menu of every root SHALL list Hide amounts or Show amounts as its first item. The other items SHALL be the commands of that root that create or manage content. A read-only space SHALL show no command that changes the book. Choosing an item SHALL close the menu and act at once.

#### Scenario: Commands of each root

- **WHEN** the More menu opens on Transactions, Planning, or Capital in a writable space
- **THEN** Transactions lists Select, Filters, Import a bank file, Export records, Calendar, and Trash
- **AND** Planning lists its budget, cash budget, subscription, repeating payment, goal, purchase, and expense commands
- **AND** Capital lists New investment holding, New asset, New debt, New liability, Save snapshot, Growth scenario, Add account, and Reorder accounts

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

The Ask AI item on Analytics SHALL push a page in the Analytics stack. The page SHALL offer the free conversation of `DESIGN.md` section 7: a composer, a data scope, a message list, evidence chips and a change preview as a large sheet. It SHALL state the route, and it SHALL NOT use the network until the person sends a reviewed question on a cloud route.

#### Scenario: Open Ask AI

- **WHEN** the user activates Ask AI on Analytics
- **THEN** a page is pushed with a back control, the data scope and the composer, and nothing is sent

#### Scenario: Return

- **WHEN** the user activates the back control
- **THEN** the Analytics root is shown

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

#### Scenario: Aurora behind a root

- **WHEN** a root screen is shown
- **THEN** the aurora is the only gradient that the shell draws, behind the page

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

### Requirement: Interface language reaches every native string
Every native string, date, and number that the app shows or speaks SHALL use the interface language that the person selected in the app, also when the system language is different. A Russian interface SHALL NOT show English catalog text for a key that has a Russian value.

#### Scenario: Russian interface on an English system
- **WHEN** the system language is English and the person selects Russian in the app
- **THEN** placeholder names such as Account, Local space, Debt, and Amounts are hidden show their Russian values
- **AND** the spoken chart axis titles and dates are Russian

#### Scenario: New strings have both languages
- **WHEN** a palette name, the template load failure, or the model readiness row shows
- **THEN** it has an English and a Russian value in the package catalog

### Requirement: First-launch restore
The first-account setup screen SHALL offer Restore local backup before any account exists. Opening the restore route SHALL NOT create an account.

#### Scenario: Restore on a fresh install
- **WHEN** a fresh install shows the first-account setup
- **THEN** a Restore local backup link is available on the currency step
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

- **WHEN** a record is edited from the category records page and the user returns to it
- **THEN** the page shows the same category with the recalculated records

#### Scenario: Closed trip

- **WHEN** the trip detail is open and the user closes the trip from it
- **THEN** the detail shows the same trip as closed
- **AND** another open trip is not shown in its place

#### Scenario: Subject removed

- **WHEN** a category records page is open and the recalculated month has no such category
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

### Requirement: Destination presentation state survives a container rebuild

The Overview month and the Transactions query, filters, search presentation, and record selection SHALL be owned per destination outside the view tree. They SHALL survive a tab change and a size-class change of the container.

#### Scenario: Transactions query after a tab change

- **WHEN** the user types a search query on Transactions, selects Overview, and selects Transactions
- **THEN** the query, the filters, and the selected records are unchanged

#### Scenario: Overview month after a size-class change

- **WHEN** the user selects an earlier month on Overview and the container changes between compact and regular width
- **THEN** the same month stays selected

#### Scenario: Relaunch

- **WHEN** the app relaunches
- **THEN** Overview shows the current month, Transactions has an empty query, and no record is selected

### Requirement: Transactions month

Transactions SHALL keep a selected month, owned outside the view tree like its query. While Search is off and no date or day filter is set, the record list and its summary SHALL contain only the records of that month. Search and an explicit date or day filter SHALL ignore the month. Choosing a different month SHALL clear conflicting day and range filters. Search without a date filter SHALL name its all-time scope. A month with no records SHALL say so and name the month.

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
- **THEN** the first rows after the period row are the summary tiles and the records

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

The native macOS app SHALL support a local account with a chosen currency and opening balance, dated account balances, and an expense journal. It SHALL commit valid expenses with the same financial rules as iOS and use the accepted data after relaunch.

#### Scenario: Local expense survives relaunch
- **WHEN** a user opens a new book with EUR 100 and saves an expense of EUR 12.34
- **THEN** the overview shows EUR 87.66 and the journal contains one expense after relaunch

#### Scenario: Invalid expense
- **WHEN** the user enters zero, a negative expense or more digits than the currency permits
- **THEN** the app prevents the save and keeps the accepted book intact

### Requirement: Mac window ownership and privacy

Mac windows SHALL share accepted book changes, keep independent navigation, and cover financial information when the app is inactive or the user hides it.

#### Scenario: Work in two windows
- **WHEN** the user keeps the overview in one window and saves an expense in another
- **THEN** the overview reflects the new balance and each window keeps its own navigation

#### Scenario: Cover financial data
- **WHEN** the user hides the book or switches to another app
- **THEN** all book windows hide financial content and its accessibility values, including data in an open form

### Requirement: Bounded month caption work

The period row SHALL reuse one ledger index for a set of months and apply the same report rules as Overview to each month.

#### Scenario: Sparse history
- **WHEN** a book contains expenses in one of many months
- **THEN** only that month shows a result and the other months do not each scan the ledger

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

Below the period and day line, Transactions SHALL count all matching records including transfers. Show one tile per currency with the signed net result as the largest figure, income and expense. A single day with one currency and only one nonzero side MAY use the signed day total instead. Keep the full spoken breakdown and the full tile for time comparisons. Hide the tiles when amounts are hidden.

#### Scenario: One day of spending

- **WHEN** a single day has only expenses in one currency
- **THEN** the compact form shows the record count and the signed amount with the date
- **AND** VoiceOver retains the net amount, zero income and total expense

#### Scenario: Zero income

- **WHEN** a currency has expense and no income across multiple days in the selected month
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

A tap on a group of the spectrum or on its label SHALL open the records of that category in the Analytics stack. A tap on the Uncategorized group SHALL open the records that have no category. A tap on the Other group SHALL open the Categories report, because Other has no records page. The spectrum SHALL keep no selection after the tap. A touch and hold, then a drag, SHALL move a focus from group to group and SHALL open no page. VoiceOver SHALL get one button for each group with the name, the amount, and the shown percent.

#### Scenario: Open a category

- **WHEN** the user taps the label of a category in the spectrum
- **THEN** the records of that category are shown in the Analytics stack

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
- **THEN** the day line shows the thread and no strand, above the text "No records in" with the month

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

### Requirement: Mac ledger audit guarantees

The native Mac app SHALL preserve the selected expense source during a book refresh, display the complete expense in each original currency and refresh a reopened window. It SHALL accept system time zones, resume polling after Low Power Mode and keep grant tokens out of commands that enter shell history.

#### Scenario: Archived source

- **WHEN** the source of an open expense draft becomes unavailable
- **THEN** saving requires an explicit source choice

#### Scenario: Split payment

- **WHEN** one expense uses two accounts
- **THEN** the journal shows the complete expense amount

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

The Mac journal and agent proposal review SHALL display the stored financial day in the selected display locale and calendar, including when the device time zone skipped that day.

#### Scenario: Skipped local day

- **WHEN** a person in Pacific/Apia views a financial record dated December 30, 2011
- **THEN** both surfaces display the calendar date of that record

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
- **THEN** Analytics omits the empty yearly insight and its question

### Requirement: Financial screen hierarchy

The journal SHALL prioritize records and preserve search and day selection. Planning SHALL put active work before empty prompts. The report, calendar and summary controls SHALL stay readable and operable at accessibility sizes and in tablet panes. Hidden screens SHALL keep values and direction private.

#### Scenario: Large text

- **WHEN** the person changes range or calendar mode at an accessibility size
- **THEN** all choices have legible names, an accessible selection and a usable target

#### Scenario: Journal and plan

- **WHEN** a person views a short journal and a plan with a goal and no upcoming events
- **THEN** records and the active goal are easy to find and search and the calendar remain available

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
