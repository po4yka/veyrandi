## ADDED Requirements

### Requirement: Root period stepper

Overview, Transactions, and Analytics SHALL show one period stepper on the trailing side of the space-name Menu: Previous, the period name, and Next. A month SHALL read as the abbreviated month and the year, for example "Sep 2026" or "сент. 2026 г.". Each stepper SHALL stop at the data bounds of DESIGN.md section 5. Capital SHALL show no stepper, because its figures are as of today. Planning SHALL show no stepper, because its blocks keep their own periods.

#### Scenario: Same place on each root

- **WHEN** Overview, Transactions, or Analytics is shown at the top of its content
- **THEN** the period stepper is on the row of the space-name Menu
- **AND** the current month reads "Sep 2026" in the example book

#### Scenario: Analytics range

- **WHEN** the user selects Week in the Analytics lead
- **THEN** the stepper beside the space-name Menu names the week and steps by one week

#### Scenario: Earliest period

- **WHEN** the selected period contains the earliest record
- **THEN** Previous is off

### Requirement: Transactions month

Transactions SHALL keep a selected month, owned outside the view tree like its query. While Search is off and no date or day filter is set, the record list and its summary SHALL contain only the records of that month. Search and an explicit date or day filter SHALL ignore the month. A month with no records SHALL say so and name the month.

#### Scenario: Previous month

- **WHEN** the user taps Previous on Transactions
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
- **THEN** the first rows after the space-name Menu are the summary and the records

#### Scenario: Select mode

- **WHEN** the user chooses Select in the More menu of Transactions
- **THEN** the list shows Done, Edit, and Move to Trash

## MODIFIED Requirements

### Requirement: Root toolbar

Every root SHALL show a system large title. Outside active Transactions Search, a native scroll header directly below it SHALL show the space-name Menu. A collapsed inline navigation title SHALL show the plain space name. Its navigation bar SHALL show the space avatar at the leading edge, a context item, a More menu, and an Add button with a text label. While the space-name Menu is out of the visible content, the avatar SHALL leave the navigation bar so that the collapsed inline title fits; it SHALL return when the Menu returns. The avatar SHALL be a system toolbar control with the glass capsule that the system draws around it. Its frame SHALL be at least 44 points wide and at least as high as the Add button. At accessibility text sizes and at regular width, Add MAY show its symbol only, and its accessibility label SHALL stay "Add". The top tab bar of an iPad leaves no room for the labeled button, and the system would move it into an overflow button. A pushed page SHALL show the system back control. It SHALL NOT inherit the root toolbar items. A page MAY add its own items.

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

- **WHEN** Transactions is scrolled on an iPhone until the space-name Menu is out of view
- **THEN** the navigation bar shows the inline title "Transactions" without truncation, the context item, the More menu, and Add
- **AND** it shows no avatar
- **AND** the avatar returns when the Menu is in view again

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
- **THEN** Transactions lists Select, Filters, Import statement, Export records, Calendar, and Trash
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
