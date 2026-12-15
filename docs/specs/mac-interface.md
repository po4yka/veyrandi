---
paths:
  - Mac
  - Sources/VeyrandiPresentation
  - tools/swift_rules.py
  - config/module-imports.json
  - project.yml
---
# mac-interface Specification

## Purpose
The native Mac interface defines the structure, commands, shared elements, and module boundary of the Mac app so that it follows the conventions of macOS and shares one look and feel with the iPhone and iPad app.

## Requirements

### Requirement: Mac views belong to the Mac target

The Mac app SHALL build its windows, navigation, forms, and menus from views of the Mac target. No file of the Mac target SHALL import the module that holds the iPhone and iPad screens.

#### Scenario: Source check

- **WHEN** the source rules run on the Mac target
- **THEN** a file that imports the iPhone and iPad interface module fails the check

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

### Requirement: Inspector shows and edits the selection

The inspector SHALL show the detail of the one selected record. Edit SHALL change that detail into a form in the same place. With no selection or with more than one selected record, the inspector SHALL show no record detail.

#### Scenario: Select a record

- **WHEN** a person selects one record in the table
- **THEN** the inspector shows its amount, type, account, category, date, and note

#### Scenario: Edit a record

- **WHEN** a person edits the amount of the selected record and saves
- **THEN** the row and each total of the window show the new amount

### Requirement: Stale data is visible

After a failed refresh the Mac SHALL mark the last read as stale. Each window SHALL prevent a record save until the next successful read. A sync in progress SHALL let the person type and disable Save.

#### Scenario: Retry a failed read

- **WHEN** a read fails while the person edits a record
- **THEN** the window shows a warning and Retry, keeps the draft, and disables Save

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
