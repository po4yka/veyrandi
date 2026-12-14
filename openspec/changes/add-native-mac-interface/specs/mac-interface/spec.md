## ADDED Requirements

### Requirement: Mac views belong to the Mac target

The Mac app SHALL build its windows, navigation, forms, and menus from views of the Mac target. No file of the Mac target SHALL import the module that holds the iPhone and iPad screens.

#### Scenario: Source check

- **WHEN** the source rules run on the Mac target
- **THEN** a file that imports the iPhone and iPad interface module fails the check

### Requirement: Shared identity elements have one implementation

The Mac app and the iPhone and iPad app SHALL take the color tokens, the Geist fonts, the amount text, the chart marks, and the category marks from one shared module. Neither app SHALL hold its own copy of one of them.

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

A book window SHALL have a sidebar, a content area, and an inspector. The sidebar SHALL list Overview, Transactions, Planning, Capital, and Analytics in that order with the names and symbols of the iPhone app, and Review in a separate group. The app SHALL open on Overview.

#### Scenario: English launch

- **WHEN** the Mac app opens a book in English
- **THEN** the sidebar shows Overview, Transactions, Planning, Capital, and Analytics in that order, and Overview is selected

#### Scenario: Russian launch

- **WHEN** the Mac app opens a book in Russian
- **THEN** the sidebar shows Обзор, Операции, Планирование, Капитал, and Аналитика

#### Scenario: Review count

- **WHEN** agent proposals wait for the person
- **THEN** the Review item shows their count

### Requirement: Window state is independent and restored

Each window SHALL keep its own sidebar selection, table selection, sort order, search text, period, and draft. A window SHALL restore its sidebar selection, its period, and its column layout after the app starts again. The windows of a book SHALL show the same accepted data.

#### Scenario: Two windows

- **WHEN** one window shows Overview and a person saves a record in a second window
- **THEN** the first window shows the new result and stays on Overview

#### Scenario: Relaunch

- **WHEN** a person selects Planning, quits the app, and opens it again
- **THEN** the window shows Planning

### Requirement: Menu bar holds each command

Each command of the Mac app SHALL be in the menu bar. A command that cannot run SHALL be dimmed and stay in its place. A context menu SHALL hold only commands that the menu bar also holds.

#### Scenario: Add from the keyboard

- **WHEN** a person selects File › New Record or presses its shortcut in a book window
- **THEN** the entry form opens in that window with the cursor in the amount field

#### Scenario: Command that cannot run

- **WHEN** no record is selected
- **THEN** Move to Trash is dimmed in the menu bar

#### Scenario: Go to a destination

- **WHEN** a person presses the shortcut of the third destination
- **THEN** the window shows Planning

### Requirement: Transactions table

Transactions SHALL show records in a table with a date, a payee or note, a category, an account, and an amount column, in groups by day. A person SHALL be able to sort by a column, search, and select more than one record. A category cell SHALL show the icon and the name with the color.

#### Scenario: Sort by date

- **WHEN** a person selects the date column header
- **THEN** the order of the days reverses and each record stays in its day

#### Scenario: Search

- **WHEN** a person types a payee in the search field
- **THEN** the table shows only the records that match, and the result count is available to VoiceOver

#### Scenario: No result

- **WHEN** a search matches no record
- **THEN** the content area shows the empty result state with a command that clears the search

#### Scenario: Split payment

- **WHEN** one expense uses two accounts
- **THEN** its row shows the complete expense amount in each original currency

### Requirement: Commands for a selection of records

A selection of more than one record SHALL offer Change category, Change account, Move to Trash, and Export. A command that changes records SHALL show how many records it changes before the person confirms it.

#### Scenario: Move three records to Trash

- **WHEN** a person selects three records and confirms Move to Trash
- **THEN** the table shows none of the three, and Trash holds the three

#### Scenario: Cancel

- **WHEN** the person cancels the confirmation
- **THEN** no record changes

### Requirement: Inspector shows and edits the selection

The inspector SHALL show the detail of the one selected record or item. Edit SHALL change that detail into a form in the same place. With no selection or with more than one selected record, the inspector SHALL show no record detail.

#### Scenario: Select a record

- **WHEN** a person selects one record in the table
- **THEN** the inspector shows its amount, type, account, category, date, and note

#### Scenario: Edit a record

- **WHEN** a person edits the amount of the selected record and saves
- **THEN** the row and each total of the window show the new amount

### Requirement: Record entry in the window

The Mac app SHALL add Expense, Income, Transfer, and Refund records in a form of the book window, with no sheet over the window. Return SHALL save and Escape SHALL cancel. A cancel with typed input SHALL ask Keep editing or Discard. A change of selection SHALL NOT discard a draft.

#### Scenario: Save an income

- **WHEN** a person adds an income of EUR 500.00 to an account with EUR 100.00
- **THEN** the account balance is EUR 600.00 and the table shows the income

#### Scenario: Transfer between accounts

- **WHEN** a person transfers EUR 40.00 from one EUR account to another
- **THEN** the first balance goes down by EUR 40.00, the second goes up by EUR 40.00, and the total of both stays the same

#### Scenario: Cancel with input

- **WHEN** a person types an amount and presses Escape
- **THEN** the app asks Keep editing or Discard, and Keep editing returns to the form with the amount

#### Scenario: Selection changes during entry

- **WHEN** a person types an amount and then selects another sidebar item
- **THEN** the draft stays available with the typed amount

### Requirement: Undo and Redo for record changes

Edit › Undo SHALL reverse the last add, edit, or move to Trash that the person made to a record in the window, and Edit › Redo SHALL apply it again. Undo of an add SHALL move the record to Trash.

#### Scenario: Undo a move to Trash

- **WHEN** a person moves a record to Trash and selects Undo
- **THEN** the record is in the table again with its amount, and each total is as before

#### Scenario: Nothing to undo

- **WHEN** the person made no record change in the window
- **THEN** Undo is dimmed

### Requirement: Settings window

The Mac app SHALL show its settings in the Settings window of the app, with the scopes and the row names of the iPhone Settings. Sync and backup and Agent access SHALL be panes of that window. A setting that the Mac cannot apply SHALL NOT show.

#### Scenario: Open Settings

- **WHEN** a person selects Settings in the app menu
- **THEN** the Settings window opens, and no book window shows a sheet

#### Scenario: Setting that is absent on the Mac

- **WHEN** the person opens the appearance settings
- **THEN** the window shows no haptics switch and no app icon choice

### Requirement: Destination results equal the iPhone results

For the same book and the same period, each figure that Overview, Planning, Capital, and Analytics show on the Mac SHALL equal the figure that the iPhone app shows.

#### Scenario: Same book on both apps

- **WHEN** both apps open the same synthetic book
- **THEN** the net worth, the month result, each budget remainder, and each category total are equal on both

#### Scenario: A result that is not available

- **WHEN** a figure needs a rate that the book does not have
- **THEN** the Mac page shows the same state word as the iPhone page and no number

### Requirement: Surface layers in a Mac window

A book window SHALL show one light behind its content area and its inspector, the veil on cards, grouped blocks, and form sections, and system glass on the toolbar and the sidebar. With Reduce Transparency or Increase Contrast, the veil SHALL be the opaque card color. With Reduce Motion, the light SHALL NOT move.

#### Scenario: Reduce Transparency

- **WHEN** Reduce Transparency is on
- **THEN** each card of Overview has an opaque fill and its text meets the contrast floor

#### Scenario: Dark appearance

- **WHEN** the Mac uses dark appearance
- **THEN** the window shows the dark page with the light and the same three layers

### Requirement: Pointer and keyboard operation

A pointer over a chart mark SHALL show the value of that mark. Each control SHALL be reachable with the keyboard, and no action SHALL depend on a pointer gesture only.

#### Scenario: Read a chart value

- **WHEN** the pointer is over a day of the cash flow chart
- **THEN** the chart shows the value of that day

#### Scenario: Keyboard only

- **WHEN** a person uses the keyboard only
- **THEN** the person can add, edit, and move a record to Trash

### Requirement: Files open a review

A file that a person drops on a book window or selects with an import command SHALL open a review of what the file adds. The app SHALL save nothing before the person confirms the review.

#### Scenario: Drop a bank file

- **WHEN** a person drops a supported bank file on the window
- **THEN** the review shows the records of the file, and the book has no new record

#### Scenario: Unsupported file

- **WHEN** a person drops a file that the app cannot read
- **THEN** the app says that it cannot read the file, and the book stays as it was

### Requirement: Hide amounts in each window

Hide amounts SHALL mask each amount, total, and chart value in each window of the app. In hidden mode the table SHALL NOT offer a sort by amount.

#### Scenario: Two windows in hidden mode

- **WHEN** a person turns on Hide amounts in one window
- **THEN** each window masks its amounts

#### Scenario: Sort by amount

- **WHEN** Hide amounts is on
- **THEN** the amount column offers no sort

### Requirement: Complete English and Russian text on the Mac

Each visible string and each accessibility name of the Mac app SHALL have English and Russian text. The same thing SHALL have the same name in the Mac app and in the iPhone app.

#### Scenario: Russian interface

- **WHEN** the Mac uses Russian
- **THEN** each menu, column header, form label, and state shows Russian text

#### Scenario: Shared names

- **WHEN** a command exists in both apps
- **THEN** both apps use the same English name and the same Russian name for it
