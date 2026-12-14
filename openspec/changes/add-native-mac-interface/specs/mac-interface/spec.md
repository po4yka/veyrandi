## ADDED Requirements

### Requirement: Mac views belong to the Mac target

The Mac app SHALL build its windows, navigation, forms, and menus from views of the Mac target. No file of the Mac target SHALL import the module that holds the iPhone and iPad screens.

#### Scenario: Source check

- **WHEN** the source rules run on the Mac target
- **THEN** a file that imports the iPhone and iPad interface module fails the check

### Requirement: Shared identity elements have one implementation

The Mac app and the iPhone and iPad app SHALL take the color tokens, the Geist fonts, the amount text, the category marks, the light, and the veil from one shared module. Neither app SHALL hold its own copy of one of them.

#### Scenario: Same amount text

- **WHEN** both apps show the same amount of money in the same locale
- **THEN** both show the same characters: the sign, the group separators, each minor unit of the currency, and the currency symbol or code

#### Scenario: Hidden amount

- **WHEN** Hide amounts is on
- **THEN** the amount text of both apps shows the same mask and says that amounts are hidden

#### Scenario: One token source

- **WHEN** a color token changes in the token source
- **THEN** both apps show the new color with no second edit

### Requirement: One book session for both apps

The Mac app SHALL read and commit records through the same book session as the iPhone and iPad app. A record that one app rejects SHALL be rejected by the other with the same reason.

#### Scenario: Invalid record

- **WHEN** a person enters a record on the Mac that the iPhone app rejects, such as an amount with more digits than the currency permits
- **THEN** the Mac app prevents the save, shows the reason at the field, and keeps the accepted book intact

#### Scenario: Draft survives an interruption

- **WHEN** a person types a record and the app stops before the save
- **THEN** the draft is available after the app starts again

### Requirement: Book window structure

A book window SHALL have a sidebar, a content area, and an inspector. The sidebar SHALL list each destination that has a Mac page, in the iPhone order and with the iPhone names and symbols, and Review in a separate group. A destination with no Mac page SHALL NOT show. The app SHALL open on Overview.

#### Scenario: English launch

- **WHEN** the Mac app opens a book in English and has the pages of this change
- **THEN** the sidebar shows Overview and Transactions in that order, then Review, and Overview is selected

#### Scenario: Russian launch

- **WHEN** the Mac app opens a book in Russian
- **THEN** the sidebar shows Обзор and Операции

#### Scenario: Review count

- **WHEN** agent proposals wait for the person
- **THEN** the Review item shows their count

#### Scenario: Space menu

- **WHEN** this Mac has more than one book
- **THEN** the header of the sidebar lists the books with the selected one, and a selection opens that book in the window

### Requirement: Window state is independent and restored

Each window SHALL keep its own sidebar selection, table selection, sort order, search text, period, and draft. A window SHALL restore its sidebar selection, its period, and its column layout after the app starts again. The windows of a book SHALL show the same accepted data.

#### Scenario: Two windows

- **WHEN** one window shows Overview and a person saves a record in a second window
- **THEN** the first window shows the new balance and stays on Overview

#### Scenario: Relaunch

- **WHEN** a person selects Transactions, quits the app, and opens it again
- **THEN** the window shows Transactions

### Requirement: Menu bar holds each command

Each command of the Mac app SHALL be in the menu bar. A command that cannot run SHALL be dimmed and stay in its place. A context menu SHALL hold only commands that the menu bar also holds. Add, Search, Settings, and Go to SHALL have the names and the shortcuts of the iPad commands.

#### Scenario: Add from the keyboard

- **WHEN** a person presses Command-N in a book window
- **THEN** the entry form opens in that window with the cursor in the amount field

#### Scenario: Command that cannot run

- **WHEN** no record is selected
- **THEN** Move to Trash is dimmed in the menu bar

#### Scenario: Go to a destination

- **WHEN** a person presses Command-2
- **THEN** the window shows Transactions

#### Scenario: Space that the person cannot change

- **WHEN** the person has read access only to the open space
- **THEN** Add, Edit, and Move to Trash are dimmed, and no entry form opens

### Requirement: Transactions table

Transactions SHALL show records in a table with at least a date, a payee or note, a category, an account, and an amount. A person SHALL be able to sort by a column, search, and select more than one record. With the sort by date, records SHALL be in groups by day. A category SHALL show its icon and its name with its color.

#### Scenario: Sort by date

- **WHEN** a person reverses the sort by date
- **THEN** the order of the days reverses and each record stays in its day

#### Scenario: Sort by another column

- **WHEN** a person sorts by category
- **THEN** the table is one list in category order with no day groups, and each row shows its date

#### Scenario: Search

- **WHEN** a person types a payee in the search field
- **THEN** the table shows only the records that match, and the result count is available to VoiceOver

#### Scenario: No result

- **WHEN** a search matches no record
- **THEN** the content area shows the empty result state with a command that clears the search

#### Scenario: Select a day

- **WHEN** a person selects a day on the day line above the table
- **THEN** the table shows the records of that day only

### Requirement: Commands for a selection of records

A selection of more than one record SHALL offer the batch commands of iPhone Transactions: change the selected records, move them to Trash, and export them. A command that changes records SHALL show the review of the same command on iPhone, with the number of records, before it applies.

#### Scenario: Move three records to Trash

- **WHEN** a person selects three records and confirms Move to Trash
- **THEN** the table shows none of the three, and Trash holds the three

#### Scenario: Cancel

- **WHEN** the person cancels the review
- **THEN** no record changes

#### Scenario: Export a selection

- **WHEN** a person selects two records and exports them
- **THEN** the file holds the two records with their exact amounts and currencies, and the book does not change

### Requirement: Inspector shows and edits the selection

The inspector SHALL show the detail of the one selected record. Edit SHALL change that detail into a form in the same place. With no selection or with more than one selected record, the inspector SHALL show no record detail.

#### Scenario: Select a record

- **WHEN** a person selects one record in the table
- **THEN** the inspector shows its amount, type, account, category, date, and note

#### Scenario: Edit a record

- **WHEN** a person edits the amount of the selected record and saves
- **THEN** the row and each total of the window show the new amount

### Requirement: Record entry in the window

The Mac app SHALL add Expense, Income, Transfer, and Refund records in the book window that has the focus. Return SHALL save, Command-Return SHALL save and start the next record of the same type, and Escape SHALL cancel. A cancel with typed input SHALL ask Keep editing or Discard. A change of selection SHALL NOT discard a draft.

#### Scenario: Save an income

- **WHEN** a person adds an income of EUR 500.00 to an account with EUR 100.00
- **THEN** the account balance is EUR 600.00 and the table shows the income

#### Scenario: Transfer between accounts

- **WHEN** a person transfers EUR 40.00 from one EUR account to another
- **THEN** the first balance goes down by EUR 40.00, the second goes up by EUR 40.00, and the total of both stays the same

#### Scenario: Save and start the next record

- **WHEN** a person types a valid expense and presses Command-Return
- **THEN** the expense is in the table, and the form is empty with Expense selected and the cursor in the amount field

#### Scenario: Cancel with input

- **WHEN** a person types an amount and presses Escape
- **THEN** the app asks Keep editing or Discard, and Keep editing returns to the form with the amount

#### Scenario: Selection changes during entry

- **WHEN** a person types an amount and then selects another sidebar item
- **THEN** the draft stays available with the typed amount

### Requirement: Undo and Redo for record changes

Edit › Undo SHALL reverse the last add, edit, or move to Trash that the person made to records in the window, and Edit › Redo SHALL apply it again. Undo of an add SHALL move the record to Trash. A command for a selection SHALL be one step. When a record of the step changed after the step, Undo SHALL change nothing and say so.

#### Scenario: Undo a move to Trash

- **WHEN** a person moves a record to Trash and selects Undo
- **THEN** the record is in the table again with its amount, and each total is as before

#### Scenario: Undo a command for a selection

- **WHEN** a person moves three records to Trash in one command and selects Undo once
- **THEN** the three records are in the table again

#### Scenario: Record changed in another window

- **WHEN** a person edits a record, the same record changes in another window, and the person selects Undo in the first window
- **THEN** the record keeps the later change, and the app says that nothing was undone

#### Scenario: Nothing to undo

- **WHEN** the person made no record change in the window
- **THEN** Undo is dimmed

### Requirement: Settings window

The Mac app SHALL show its settings in the Settings window of the app, with the scopes and the row names of the iPhone Settings. Sync and backup and Agent access SHALL be rows of that window. A setting that the Mac cannot apply SHALL NOT show.

#### Scenario: Open Settings

- **WHEN** a person presses Command-Comma
- **THEN** the Settings window opens, and no book window shows a sheet

#### Scenario: Setting that is absent on the Mac

- **WHEN** the person opens the appearance settings
- **THEN** the window shows no haptics switch and no app icon choice

#### Scenario: Sync state in the toolbar

- **WHEN** a person selects the sync state in the toolbar of a book window
- **THEN** the Settings window shows Sync and backup

### Requirement: Surface layers in a Mac window

A book window SHALL show one light behind its content area and its inspector, the veil on cards, grouped blocks, and form sections, and system glass on the toolbar and the sidebar. With Reduce Transparency or Increase Contrast, the veil SHALL be the opaque card color. With Reduce Motion, the light SHALL NOT move.

#### Scenario: Reduce Transparency

- **WHEN** Reduce Transparency is on
- **THEN** each veil section of the window has an opaque fill and its text meets the contrast floor

#### Scenario: Dark appearance

- **WHEN** the Mac uses dark appearance
- **THEN** the window shows the dark page with the light and the same three layers

### Requirement: Keyboard operation

Each control of a book window and of the Settings window SHALL be reachable with the keyboard, and no action SHALL depend on a pointer gesture only.

#### Scenario: Keyboard only

- **WHEN** a person uses the keyboard only
- **THEN** the person can add, edit, and move a record to Trash, and can open Settings

### Requirement: Hide amounts and the cover of the book

Hide amounts SHALL mask each amount and total in each window of the app and SHALL start as shown at each launch. In hidden mode the table SHALL NOT offer a sort by amount. The cover of the book SHALL stay a separate control with its owner check and SHALL cover each window that shows data of the book, the Settings window included.

#### Scenario: Two windows in hidden mode

- **WHEN** a person turns on Hide amounts in one window
- **THEN** each window masks its amounts

#### Scenario: Sort by amount

- **WHEN** Hide amounts is on
- **THEN** the amount column offers no sort

#### Scenario: Relaunch

- **WHEN** a person turns on Hide amounts and starts the app again
- **THEN** amounts show, and a book that the person hid with Hide book stays hidden

#### Scenario: Hidden book with Settings open

- **WHEN** a person hides the book while the Settings window shows the devices of the book
- **THEN** the Settings window shows no data of the book until the owner check passes

### Requirement: Review and history import keep their entries

The Review item SHALL show the proposal queue and the entry to history import. A book with accounts and no record SHALL show the history import offer on Overview. Agent access in the Settings window SHALL be the page where the person makes and revokes a grant.

#### Scenario: Book with accounts and no record

- **WHEN** the person saved the first account and the book holds no record
- **THEN** Overview offers history import

#### Scenario: Book with records

- **WHEN** the book holds records
- **THEN** Overview shows no offer, and Review holds the entry to history import

### Requirement: Complete English and Russian text on the Mac

Each visible string and each accessibility name of the Mac app SHALL have English and Russian text. An app command or a place that exists in both apps SHALL have the same English name and the same Russian name in both. A menu item that macOS supplies SHALL keep the system name.

#### Scenario: Russian interface

- **WHEN** the Mac uses Russian
- **THEN** each menu, column header, form label, and state shows Russian text

#### Scenario: Shared names

- **WHEN** a command exists on iPad and on the Mac, such as Add or Search
- **THEN** both apps use the same English name and the same Russian name for it
