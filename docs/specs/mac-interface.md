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

### Requirement: Shared identity elements have one implementation

The Mac app and the iPhone and iPad app SHALL take the color tokens, the Allo fonts, the amount text, the category marks, the page color, and the card color with its edge line from one shared module. Neither app SHALL hold its own copy of one of them.

#### Scenario: Same amount text

- **WHEN** both apps show the same amount of money in the same locale
- **THEN** both show the same characters: the sign, the group separators, each minor unit of the currency, and the currency symbol or code

#### Scenario: Hidden amount

- **WHEN** Hide amounts is on
- **THEN** the amount text of both apps shows the same mask and says that amounts are hidden

#### Scenario: One token source

- **WHEN** a color token changes in the token source
- **THEN** both apps show the new color with no second edit

### Requirement: Book window structure

A book window SHALL have a sidebar, a content area, and an inspector. The inspector SHALL be closed when nothing is selected, and its opening or closing SHALL NOT change the size of the window. The toolbar SHALL keep one set of items in one order on each page: Record actions, Add, Drafts, Inspector, iCloud sync, Agent access, Hide amounts, Hide book, and the search field. An item that cannot run is dimmed and stays in its place, and each frequent item shows its name. The sidebar SHALL list each destination that has a Mac page, in the iPhone order and with the iPhone names and symbols, and Review in a separate group. A destination with no Mac page SHALL NOT show. The app SHALL open on Overview.

#### Scenario: English launch

- **WHEN** the Mac app opens a book in English and has the pages of this change
- **THEN** the sidebar shows Overview, Transactions, Planning, Capital, Analytics, and Review in that order, and Overview is selected

#### Scenario: Russian launch

- **WHEN** the Mac app opens a book in Russian
- **THEN** the sidebar shows Обзор, Операции, Планирование, Капитал, and Аналитика before the review queue

#### Scenario: Change the language in Settings

- **WHEN** the person changes the app language
- **THEN** the window titles, app commands, transaction types, and their accessibility text use that language without a restart
- **AND** the system commands and the names that the person entered do not change

#### Scenario: Open an inspector in a narrow window

- **WHEN** the person opens an inspector in a narrow window or reduces the width with the inspector open
- **THEN** the sidebar collapses before the editor hides the amount, date, or actions
- **AND** the window restores the previous sidebar setting when there is space

#### Scenario: No selection

- **WHEN** the selection becomes empty, for example after Undo of an add or after a move to Trash
- **THEN** the inspector closes, the window keeps its width and the Inspector command is dimmed
- **AND** the next selection opens the inspector again, unless the person closed it with the Inspector command
- **AND** a plan that the person opens from the calendar opens the inspector even after the Inspector command closed it

#### Scenario: Stable page layout

- **WHEN** the person selects a row in Transactions, Planning, or Capital and the inspector opens
- **THEN** the section picker, the filters and the table columns keep their form, and the inspector keeps one width

#### Scenario: Toolbar on each page

- **WHEN** the person moves between the pages or opens a form
- **THEN** each toolbar item stays in its place, and Trips and events, Customize Overview and Import history show in their pages

#### Scenario: Review count

- **WHEN** agent proposals wait for the person
- **THEN** the Review item shows their count

#### Scenario: Space menu

- **WHEN** this Mac has more than one book
- **THEN** the header of the sidebar lists the books with the selected one, and a selection opens that book in the window

### Requirement: Record entry in the window

The Mac app SHALL add Expense, Income, Transfer, and Refund records in the book window that has the focus. Return SHALL save, Command-Return SHALL save and start the next record of the same type, and Escape SHALL cancel. A cancel with typed input SHALL ask Keep editing or Discard. A change of selection SHALL NOT discard a draft.

#### Scenario: Check an amount or date

- **WHEN** the amount is not positive, is not a number, or has too many decimal places
- **THEN** the form identifies the error and gives the currency limit for excess decimal places
- **AND** each other form of the Mac app names the field and the reason of an error, or says that the book changed or that the change could not be saved, and no form shows a message without its field
- **AND** a date before the account opened has a separate notice about its effect on the balance

#### Scenario: Save an income

- **WHEN** a person adds an income of EUR 500.00 to an account with EUR 100.00
- **THEN** the account balance is EUR 600.00 and the table shows the income

#### Scenario: Transfer between accounts

- **WHEN** a person transfers EUR 40.00 from one EUR account to another
- **THEN** the first balance goes down by EUR 40.00, the second goes up by EUR 40.00, and the total of both stays the same

#### Scenario: Save with Return

- **WHEN** a person types the digits of an amount one at a time and presses Return
- **THEN** the app saves the amount that the field shows, for a new record and for an edit
- **AND** each other form that Return confirms reads its fields when the person presses the key
- **AND** the search field of the window does not take Return from a form in the inspector or in a sheet
- **AND** Return in a field that adds an item to a list, such as a new category or a person, adds the item
- **AND** the fields of a form do not show through the bar with its commands

#### Scenario: Normal save

- **WHEN** a save is in progress and its outcome is not yet known
- **THEN** the form keeps Save and shows no command to check or retry an earlier save

#### Scenario: Save and start the next record

- **WHEN** a person types a valid expense and presses Command-Return
- **THEN** the expense is in the table, and the form is empty with Expense selected and the cursor in the amount field

#### Scenario: Cancel with input

- **WHEN** a person types an amount and presses Escape
- **THEN** the app asks Keep editing or Discard, and Keep editing returns to the form with the amount

#### Scenario: Keep the place after a save

- **WHEN** a person edits a record that a search found and saves it
- **THEN** the search text, the filters, the period, the page and the selection stay
- **WHEN** a person adds a record from Overview or another page
- **THEN** the window stays on that page, and on Transactions the new record is selected

#### Scenario: Selection changes during entry

- **WHEN** a person types an amount and then selects another sidebar item
- **THEN** the draft stays available with the typed amount

#### Scenario: First account

- **WHEN** the person opens a new book
- **THEN** the account form starts with one sentence about the app, and the name and opening balance fields show their edges and the examples Main card and 0
- **AND** an empty opening balance counts as 0, so the name is the only field that Create account needs

### Requirement: Inspector shows and edits the selection

The inspector SHALL show the detail of the one selected record. Edit SHALL change that detail into a form in the same place. With no selection or with more than one selected record, the inspector SHALL be closed. When the form cannot edit a record, the inspector SHALL say why next to the dimmed Edit and Duplicate.

#### Scenario: Select a record

- **WHEN** a person selects one record in the table
- **THEN** the inspector shows its amount, type, account, category, date, and note

#### Scenario: A record that the form cannot edit

- **WHEN** a person selects a debt payment or another record with more than one part
- **THEN** Edit and Duplicate are dimmed and the inspector says where to change the record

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

#### Scenario: Read the date range

- **WHEN** the person opens the inspector or changes the width
- **THEN** the date control still shows all dates, the selected month, or the dates of the selected week
- **AND** a change in width alone does not change the totals or the selection

#### Scenario: Open the records of a category

- **WHEN** a person opens a set of records from a report, such as a category, a day, a place, or a trip
- **THEN** Transactions shows the name of the set, or Selected records, with its dates when the report has them, in place of All dates
- **AND** the name goes away with Show all records, and hidden amounts hide the name

#### Scenario: Amount column

- **WHEN** a person sorts by another column, or the inspector opens or closes
- **THEN** the columns fit the width of the table and Amount stays visible

#### Scenario: Search with amounts hidden

- **WHEN** the person opens search with amounts hidden
- **THEN** the table states that amount search is off without disclosing any match
- **AND** the empty states distinguish an empty month, a new book, and no matches

#### Scenario: Sort by date

- **WHEN** a person reverses the sort by date
- **THEN** the order of the days reverses and each record stays in its day

#### Scenario: Filter by category

- **WHEN** amounts are shown and a person selects a category in the Category filter
- **THEN** the table shows only the records of that category, and Hide amounts removes the filter

#### Scenario: Sort by category

- **WHEN** a person turns on Sort by category
- **THEN** the button shows that it is on, its name and its accessibility label are Sort by category, and turning it off brings back the sort by date

#### Scenario: Turn off All dates

- **WHEN** a person turns off All dates
- **THEN** the month control shows in a place that was kept for it, and the checkbox and the filters do not move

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

#### Scenario: Restore an import with capital history

- **WHEN** a person selects a group in Trash with imported capital snapshots
- **THEN** the review shows the dates and net worth with any transactions in that group
- **AND** Restore uses the group ID even if the group has no transactions
- **AND** the record undo stack does not offer a partial reversal of the restored group

#### Scenario: Move three records to Trash

- **WHEN** a person selects three records and confirms Move to Trash
- **THEN** the table shows none of the three, and Trash holds the three

#### Scenario: Cancel

- **WHEN** the person cancels the review
- **THEN** no record changes

#### Scenario: Export a selection

- **WHEN** a person selects two records and exports them
- **THEN** the file holds the two records with their exact amounts and currencies, and the book does not change
- **AND** the save panel says that the file holds the selected records; with no selection it says that the file holds the records that the list shows now

### Requirement: Undo and Redo for record changes

Edit › Undo SHALL reverse the last add, edit, or move to Trash that the person made to records in the window, and Edit › Redo SHALL apply it again. Each step SHALL name its action in the Undo and Redo commands, such as Undo Add record or Undo Move to Trash. Undo of an add SHALL move the record to Trash. A command for a selection SHALL be one step. When a record of the step changed after the step, Undo SHALL change nothing and say so.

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

### Requirement: Menu bar holds each command

Each command of the Mac app SHALL be in the menu bar. A command that cannot run SHALL be dimmed and stay in its place. A context menu SHALL hold only commands that the menu bar also holds. Add, Search, Settings, and Go to SHALL have the names and the shortcuts of the iPad commands.

#### Scenario: Add from the keyboard

- **WHEN** a person presses Command-N in a book window
- **THEN** the entry form opens in that window with the cursor in the amount field

#### Scenario: A new budget or trip takes the keyboard

- **WHEN** a person creates a budget in Planning or a trip or event
- **THEN** the cursor is in the Name field, so the person can type the name at once

#### Scenario: Return presses the main button of a Capital sheet

- **WHEN** a person enters a debt or a repayment in a Capital sheet and presses Return
- **THEN** Return presses Review changes, and on the review it presses Save; Escape presses Cancel

#### Scenario: Command that cannot run

- **WHEN** no record is selected
- **THEN** Move to Trash is dimmed in the menu bar

#### Scenario: Go to a destination

- **WHEN** a person presses Command-2
- **THEN** the window shows Transactions

#### Scenario: Help menu

- **WHEN** the person opens the Help menu
- **THEN** it has the system search field and no command that ends in "Help isn't available"

#### Scenario: Space that the person cannot change

- **WHEN** the person has read access only to the open space
- **THEN** Add, Edit, and Move to Trash are dimmed, and no entry form opens

### Requirement: Hide amounts and the cover of the book

Hide amounts SHALL mask each amount and total in each window of the app and SHALL start as shown at each launch. In hidden mode the table SHALL NOT offer a sort by amount. The cover of the book SHALL stay a separate control with its owner check and SHALL cover each window and sheet that shows data of the book, the Settings window and the menu bar summary included. The cover SHALL close the book in three cases only: the person selects Hide book, the screen locks or the user session changes, and the Mac has no keyboard or pointer input for 15 minutes. The book SHALL stay visible when another app is active.

#### Scenario: Two windows in hidden mode

- **WHEN** a person turns on Hide amounts in one window
- **THEN** each window masks its amounts

#### Scenario: Sort by amount

- **WHEN** Hide amounts is on
- **THEN** the amount column offers no sort

#### Scenario: Relaunch

- **WHEN** a person turns on Hide amounts and starts the app again
- **THEN** amounts show, and a book that the person hid with Hide book stays hidden

#### Scenario: Another app is active

- **WHEN** a person moves to another app while a book window shows records
- **THEN** the window, its sheets and the Settings window keep the data of the book visible

#### Scenario: Screen lock and idle time

- **WHEN** the screen locks, the user session changes, or the Mac has no input for 15 minutes
- **THEN** the book is hidden as with Hide book, and it opens again only after the owner check

#### Scenario: Time asleep counts as idle time

- **WHEN** the Mac wakes from sleep, and the time with no input before the sleep plus the time asleep is 15 minutes or more
- **THEN** the book is hidden as with Hide book, also when a key press wakes the Mac
- **AND** a shorter sleep does not hide the book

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

### Requirement: Settings window

The Mac app SHALL show its settings in the Settings window of the app, with the row names of the iPhone Settings. The window SHALL have native tabs in this order: General, Space, Currencies, Notifications, iCloud sync, Backup, and Connections. A tab SHALL have no Done, Close, or back button. The Settings window SHALL use "space" for the space, as iPhone does. Backup, export, and restore SHALL be the Backup tab. Agent access SHALL be in the Connections tab. A setting that the Mac cannot apply SHALL NOT show. A setting that cannot be used SHALL say why.

#### Scenario: Display settings apply to all spaces

- **WHEN** the person opens Settings
- **THEN** the General tab shows Hide amounts and the menu bar, quick entry and widget switches, followed by appearance and language
- **WHEN** the person picks a theme, palette, interface language, region or start of the week
- **THEN** the book, Settings and menu bar summary use the saved choices across launches
- **AND** the system setting restores the Mac preference without a change to a record or its financial date
- **AND** a failed write keeps the last accepted settings and offers a retry

#### Scenario: Open Settings

- **WHEN** a person presses Command-Comma
- **THEN** the Settings window opens, and no book window shows a sheet

#### Scenario: Setting that is absent on the Mac

- **WHEN** the person opens the appearance settings
- **THEN** the window shows no haptics switch and no app icon choice

#### Scenario: Sync state in the toolbar

- **WHEN** a person selects the sync state in the toolbar of a book window
- **THEN** the Settings window shows the iCloud sync tab, and its first row is the sync status, On or Off

#### Scenario: Back up from Settings

- **WHEN** the person opens the Backup tab with amounts shown
- **THEN** the tab shows backup and export, and restore, with no second window
- **WHEN** amounts are hidden
- **THEN** the tab shows Amounts hidden and Show amounts, and no data of the book

#### Scenario: Notifications in a test book

- **WHEN** the book is a test book
- **THEN** the Notifications tab says that notifications are off in a test book

### Requirement: Local notifications on Mac

Mac Settings SHALL use the shared daily schedule, permission status, due reminder rules and budget warnings. The switches SHALL start off. Only Allow notifications SHALL request permission. A system inspection SHALL NOT delay opening the book.

#### Scenario: Check a daily schedule

- **WHEN** a person saves a time and a time zone without notification permission
- **THEN** the schedule preference is saved and the blocked state remains visible
- **WHEN** the system accepts the schedule
- **THEN** the settings show the pending time and time zone after readback

#### Scenario: Change the open book

- **WHEN** a person opts into payments, renewals, monthly review or budget warnings
- **THEN** the Mac uses the active book independently of desktop widgets
- **AND** notification text contains no book names, payees or amounts
- **WHEN** the book is covered or unavailable
- **THEN** the Mac removes its pending upcoming reminders without changing other apps or daily logging

### Requirement: A destination shows when its page exists

The sidebar SHALL show Planning, Capital, or Analytics only when the Mac app has its page, at its place in the order of DESIGN.md section 3. Its shortcut from Command-1 to Command-5 SHALL open it.

#### Scenario: Open Capital

- **WHEN** the person selects Capital or presses Command-4
- **THEN** the window shows the account table and net worth of the selected space

### Requirement: Mac reports show the accepted book

The report pages SHALL use the accepted book, the local day, the reporting currency, and the active exchange rates. A report with an incomplete flow total SHALL show the missing rate state. A chart and its table SHALL use the same report.

#### Scenario: Open the source records

- **WHEN** a person opens a day or category and searches the records
- **THEN** both the results and their totals include only matching source records until the person clears the filter

#### Scenario: An account transfer preserves net worth

- **WHEN** a person creates EUR accounts with 100 and 20, then transfers 40 from the first to the second without a fee
- **THEN** each account shows 60 and net worth stays at 120

### Requirement: One Planning page in the Mac app

Spending plans, Purchase decisions, Life tools and Trips and events SHALL be sections of the Planning page, in the same section picker as Payments and income, Schedules, Budgets, Goals and Subscriptions. They SHALL NOT open in a window or a sheet of their own. A section of this group SHALL show the detail of its selection beside its list on the page.

#### Scenario: Find a spending plan

- **WHEN** the person opens Planning in the Mac app
- **THEN** the section picker has Spending plans and Purchase decisions
- **AND** a selected spending plan shows its detail beside the list

#### Scenario: Tools menu

- **WHEN** the person opens the Tools menu
- **THEN** it has no command that opens Spending plans, Purchase decisions, Life tools or Trips and events in a separate window
- **AND** while the editor of a trip or event is open, the Tools and Go to commands are not available, and the editor keeps its text

#### Scenario: Compare budgets and goals

- **WHEN** the person opens Budgets, then Goals
- **THEN** each budget row shows the end of its period, Limit, Spent and Left
- **AND** a narrow table drops Spent first and keeps Limit and Left
- **AND** each goal row shows its target date, Target and Saved

#### Scenario: Save a budget

- **WHEN** the person enters the name and the limit of a new budget and selects Save
- **THEN** the budget is saved in one step, with no second screen that repeats the form
- **AND** a value that cannot be used shows its reason above Save, and the form stays open

### Requirement: Lists are tables with the detail in the inspector

The lists of a destination, such as budgets, subscriptions, recurring payments, goals, accounts, investments, and debts, SHALL be tables with sorting. The selected item SHALL show its detail in the inspector, and Edit SHALL open the form for the selected item in the inspector or a sheet of the same window.

#### Scenario: Select a subscription

- **WHEN** the person selects a subscription in the Planning table
- **THEN** the inspector shows its detail with the same values as the iPhone detail page

### Requirement: Payment planning on Mac

Planning SHALL use the same payment, budget, and goal commands as the iPhone app. A payment plan SHALL stay separate from the recorded transactions until the person records a payment.

#### Scenario: Resume a plan in the same book window

- **WHEN** a person leaves an unfinished payment, schedule, budget, goal, or subscription and returns to the same editor
- **THEN** the window restores the input for that type and item, without applying a change to the book
- **AND** Cancel asks before it discards changes
- **AND** the window clears the draft after a save or a confirmed discard and isolates input when the book changes

#### Scenario: Open the inspector in a narrow window

- **WHEN** the section names and Create cannot fit on one line
- **THEN** the section picker becomes a menu and Create keeps its full label

#### Scenario: Open Life tools or Purchase decisions in a narrow window

- **WHEN** the window is too narrow for the Life tools kinds on one line
- **THEN** the kind picker becomes a menu, and the page keeps the width of the window
- **AND** the purchase check form and its answer fit side by side, with the answer text on more lines

#### Scenario: Change the plan section

- **WHEN** a person changes between Payments and income, Budgets, and the other sections
- **THEN** each column has the header of its data, and the columns keep one order

#### Scenario: Inspect a plan with accessibility enabled

- **WHEN** a person selects a payment, budget, goal, schedule or subscription
- **THEN** the inspector exposes the fields and actions of that selection to accessibility
- **AND** a new book revision clears any review that used the previous revision

#### Scenario: Schedule and receive income

- **WHEN** the person creates a one-time or repeating income
- **THEN** the form offers income categories and keeps the saved direction fixed
- **AND** the table and calendar show income with a plus sign, separate from payments
- **AND** the balance increases only when the person records the income

#### Scenario: Schedule a payment

- **WHEN** a person creates a payment for today
- **THEN** the payment appears in Planning and the account balance stays the same

#### Scenario: Select a schedule without a payment this month

- **WHEN** a person pauses a repeating payment
- **THEN** the schedule stays in Schedules and can resume even when the selected month has no payment

#### Scenario: Unlink a partial payment

- **WHEN** a person records 5 toward a planned payment of 17 from an account with 100
- **THEN** the open amount is 12 and the account balance is 95
- **AND** unlinking the record removes its coverage and keeps the expense and the balance of 95

#### Scenario: Divide a budget into envelopes

- **WHEN** a person adds two category limits of 23 and 16 and saves the review
- **THEN** the total limit is 39, the two envelopes are visible in the selected period, and a limit move keeps the same total

#### Scenario: Cash cannot be reserved

- **WHEN** an account in another currency holds money, an opening balance is missing, or the account of a reserve is archived
- **THEN** the inspector names the reason, and the commands that reserve, use, or move cash are not available
- **AND** Release is available only for a protected reserve, because the engine accepts only a confirmed release
- **AND** an amount above the available cash gets its own message
- **AND** the review has Back, and only the command that opens the budget form has the name Edit

#### Scenario: Set aside money for budget periods

- **WHEN** a person assigns available cash, links it to a matching expense, moves it to another period, or releases it
- **THEN** the inspector uses the same funding commands as iPhone, requires confirmation to release protected cash, and shows any shortfall before a move
- **AND** a budget with reserved cash cannot be archived

#### Scenario: Set aside money for a goal

- **WHEN** a person saves a contribution of 15 from a pool of 100 without a transfer
- **THEN** the goal history shows 15 and the account balance stays at 100

#### Scenario: Release a protected contribution

- **WHEN** a person selects a protected contribution for release or reversal
- **THEN** review requires confirmation, reversal requires a reason, and any recorded transfer stays in the book

### Requirement: Capture from a file or text

The Mac app SHALL accept receipt images, PDF and text documents in the book window or the entry form. A file dropped on the book window SHALL open the review and start recognition at once, with the full image; Back to input lets the person crop the image and start again. The File menu SHALL open the same review for an editable book with accounts. A person can also enter text. Recognition and extraction SHALL run on the Mac. The review SHALL show the source, account, candidate fields, uncertain values and possible duplicates. It SHALL provide an explicit choice to retain the cropped receipt image. Only Save selected can add a record or a plan.

#### Scenario: Review a receipt

- **WHEN** a person drops an image on the entry form, selects the receipt area and starts recognition
- **THEN** the review shows the image, recognized text and editable candidates without changing the book or replacing the open draft

#### Scenario: Drop a receipt on the window

- **WHEN** a person drops a receipt image on a book window of an editable book with accounts
- **THEN** recognition starts with no Analyze step, and the review shows the editable candidates before any change to the book

#### Scenario: Close a review with recognized records

- **WHEN** a person presses Done or Escape while the review holds records that are not saved
- **THEN** the app asks Discard or Keep editing, and Keep editing returns to the same records

#### Scenario: Pay or plan a bill

- **WHEN** a document contains an unpaid invoice
- **THEN** the person must plan a payment or confirm payment before the item can be saved

### Requirement: Attachments in the record inspector

The inspector SHALL use the attachment store of the selected book for active records. A person can select a photo or PDF in the file panel. The stored item SHALL meet the 10 MB limit. The preview SHALL stay inside the app and hide its content when the book is hidden or amounts are hidden.

#### Scenario: Remove an attachment from a saved record

- **WHEN** a person adds a photo, views it in the inspector and confirms removal
- **THEN** the photo disappears and the record and its amount stay unchanged

#### Scenario: Hide attachments

- **WHEN** amounts are hidden
- **THEN** the record inspector does not list attachments or offer to add a file

### Requirement: Export the current records

File export SHALL use the visible records when the table has no selection. It SHALL check the book and export permission before and after rendering the file.

#### Scenario: Search before export

- **WHEN** two records match a search and none is selected
- **THEN** the CSV contains only the two matching records

### Requirement: Subscription review on Mac

Planning SHALL build the proposed subscription with the same fields and command preparation as the iPhone app. A review SHALL show the scheduled charges, the monthly cost, and the next charge dates when available.

#### Scenario: Review before save

- **WHEN** a person sets a subscription name, price, currency, and renewal schedule and selects Review changes
- **THEN** the inspector shows the proposed terms and the book stays unchanged until Save subscription
- **AND** the website is optional, but an invalid nonempty address blocks review

#### Scenario: Change a renewal schedule

- **WHEN** a person changes the price from a date, pauses renewals, or ends local tracking
- **THEN** the inspector shows the proposed schedule and costs before save and no command goes to the service provider

#### Scenario: Archive and restore a subscription

- **WHEN** a person archives a subscription and later restores it from the Planning table
- **THEN** its status changes from Archived to Active for the current term and no payment is recorded

### Requirement: Import a bank file

The File menu command (Shift-Command-I) and a single file dropped on a book window SHALL use the bank import session of F-024. The review SHALL show the destination book, row status, and balance effects. It SHALL apply only the ready rows after explicit confirmation. A change of book SHALL close the review. An uncertain result SHALL use the retained command for recovery.

#### Scenario: Drop a bank file

- **WHEN** the person drops a supported bank file on a book window
- **THEN** the person can change the mapping and review the rows before any change to the book

#### Scenario: Confirm an import

- **WHEN** a person excludes a row and confirms the other ready rows
- **THEN** only the accepted rows affect the book and the person can undo that import

#### Scenario: Another window changes the book

- **WHEN** the person selects another book in a second window before confirmation
- **THEN** the first window closes the import and neither book receives the file

### Requirement: Restore and reconcile accounts

Capital SHALL let a person restore an archived account with its currencies. The account inspector SHALL compare a statement balance with the book on the selected date. It SHALL show the adjustment before confirmation and reject an outdated review.

#### Scenario: Reconcile against a statement

- **WHEN** the book has EUR 100 and the statement has EUR 96 for the same date
- **THEN** the inspector shows a difference of EUR -4 and the balance stays at EUR 100 until confirmation

#### Scenario: Restore an archived account

- **WHEN** a person restores an account from Capital
- **THEN** the account and its archived currencies return to the table with their records

### Requirement: Menu bar summary respects privacy

A person SHALL be able to enable or remove the menu bar summary in Settings. The summary SHALL use the current month and the Overview cash flow figures. Hide amounts SHALL mask the figures. The cover SHALL hide all book data.

#### Scenario: Covered book

- **WHEN** the book is hidden
- **THEN** the menu bar summary shows no book name or amount

### Requirement: Add from the menu bar and from any app

The menu bar summary SHALL hold Add. A global shortcut SHALL run the same Add while another app is active. Add SHALL bring the front book window forward, or open a book window when none is open, and SHALL open the entry form there with the rules of Add on Command-N. Add in the menu bar SHALL be dimmed when the book is hidden or amounts are hidden. The shortcut SHALL be Control-Option-Command-N by default. Settings SHALL let the person record another shortcut or remove it. A shortcut SHALL use Control with Option or Command. The app SHALL refuse a shortcut that macOS uses or that another app holds as its own, keep the previous shortcut, and say why. When the window cannot open the form within 10 seconds, for example while a review sheet is open, Add SHALL only bring the window forward. The shortcut SHALL need no permission and no entitlement.

#### Scenario: Add from another app

- **WHEN** another app is active and the person presses Control-Option-Command-N
- **THEN** the front book window comes forward with the entry form and the cursor in the amount field

#### Scenario: No book window

- **WHEN** no book window is open and the person selects Add in the menu bar summary
- **THEN** a book window opens with the entry form

#### Scenario: Shortcut that macOS uses

- **WHEN** the person records Control-Command-F in Settings
- **THEN** Settings says that macOS uses the shortcut, and the previous shortcut stays

#### Scenario: Remove the shortcut

- **WHEN** the person selects Remove next to the shortcut in Settings
- **THEN** the shortcut shows None and no key combination opens Add from another app, also after the app starts again

### Requirement: Save a record PDF or an account statement

Save PDF SHALL use the same export checks as CSV. Transactions SHALL use the selection or the visible records when the selection is empty. Capital SHALL use the selected account currency from its opening date through today. The file SHALL keep original amounts, separate transfer fees, and classification amounts. A long note SHALL continue on the next page.

#### Scenario: Statement with a transfer fee

- **WHEN** the person saves a statement for a EUR 100 account after a EUR 40 transfer out with a EUR 0.10 fee
- **THEN** the document shows the principal, the fee, and the closing balance of EUR 59.90 separately

#### Scenario: Permission changes while preparing a PDF

- **WHEN** export permission is lost during rendering
- **THEN** the app writes no document

### Requirement: Catalog and reuse on Mac

File and Settings SHALL open a catalog with templates, categories, tags, payees and rules. An empty list SHALL name what it lacks, such as No templates, and a category row SHALL show its icon in its color. The editor SHALL use the same preparation and version checks as the iPhone. A review SHALL be read-only until the person chooses Edit or Save. Hide amounts SHALL keep the input and hide its values. The File command SHALL also open a template or a recent record as a new draft.

#### Scenario: Use a template

- **WHEN** the person chooses a saved active template from File
- **THEN** a new draft opens in the inspector and no event is added until the person saves it

#### Scenario: Review a rule

- **WHEN** the person sets a condition and an action and chooses Review changes
- **THEN** the rule stays out of the book until Save and a change to the book invalidates the review

### Requirement: Capital positions in a book window

Capital SHALL keep the net worth chart above the account, debt, investment, or other position table. Each window SHALL keep its own table and row selection. A position inspector SHALL use the selected identifier in the current book. The editor SHALL check the read basis and retain a reviewed command before a save. The privacy cover SHALL also cover the sheet and its accessibility elements.

#### Scenario: A rate or a price is missing

- **WHEN** one asset has no price and one account has no exchange rate
- **THEN** Capital and Overview show net worth, assets and liabilities from the known values, with "Known amounts only", as iPhone does
- **AND** each position with a missing price has Add price, which opens the price editor of that investment
- **AND** each position with a missing rate has Add a rate, which opens the Currencies tab of Settings with that currency selected
- **AND** the currency converter with no rate for the pair has Add a rate

#### Scenario: Net worth with no comparable change

- **WHEN** the shown range of the net worth history has no comparable change
- **THEN** the net worth card shows only the dates of the range below the chart: no change and no sentence about the missing comparison

#### Scenario: Empty position table

- **WHEN** the book has no debt, investment or other position
- **THEN** the table of that kind says No debts, No investments or No other positions

#### Scenario: Error in a position editor

- **WHEN** a value in the investment, trade, account or other position editor cannot be used
- **THEN** Review changes shows one sentence that names the field and the reason, such as "Enter a number in Quantity." or "The date is in the future."

#### Scenario: Inspect the capital of a book

- **WHEN** a person opens net worth history or a growth scenario
- **THEN** the sheet belongs to that book window and closes when the book revision changes or amounts are hidden

#### Scenario: Correct the opening balance of an account

- **WHEN** the person edits the name, opening balance, date, expiry or funding option of an account
- **THEN** review shows the original balance and the changes for the selected currency
- **AND** save changes the account and its opening together without posting income or spending

#### Scenario: Check reconciliation history

- **WHEN** a person opens an account with past reconciliations
- **THEN** the inspector shows each statement, book balance and difference for the selected account unit only
- **AND** Hide amounts hides the history

#### Scenario: Inspect monthly net worth

- **WHEN** Overview or Capital has at least three complete snapshots
- **THEN** the shared chart shows assets above zero, liabilities below zero and a line for net worth
- **AND** a missing value breaks the line
- **AND** a pointer previews a complete snapshot and a click keeps it after the pointer leaves
- **AND** the history table gives keyboard access to dates, assets, liabilities, net worth and changes
- **WHEN** there are two complete snapshots
- **THEN** the card compares them without a line
- **WHEN** amounts are hidden
- **THEN** the card clears selection and shows equal tracks without a history command

#### Scenario: Return to a selected position

- **WHEN** a person selects a debt, opens Overview and returns to Capital in the same window
- **THEN** the selected debt and its inspector are visible together
- **AND** the same rule applies to a selected account and to a single selected transaction

#### Scenario: Record a debt and a payment

- **WHEN** the person records an amount owed, reviews the terms, edits them and saves
- **THEN** the debt appears in Capital and account balances stay the same
- **AND** each form of a position keeps Review changes in the bar below the form, next to Cancel, while the fields scroll
- **WHEN** the person records a payment from an account in the same currency
- **THEN** the inspector shows the new principal and payment history, and cash changes once

#### Scenario: Adjust a debt without a payment

- **WHEN** a person adds a fee, changes a dated rate or waives part of the debt
- **THEN** the review keeps cash balances unchanged and uses the shared date and debt limits
- **AND** a waiver requires a reason and shows the new debt position before save

#### Scenario: Reverse a settlement

- **WHEN** a person selects a posted repayment and enters a reason
- **THEN** the review shows the effect on the debt and the account
- **AND** saving restores the balance once and keeps the reason in history
- **AND** the reversed item has no second reversal action

#### Scenario: Record a repayment

- **WHEN** a person enters 200 of principal for a debt with 2,400 left and reviews the repayment
- **THEN** After payment starts with Left to repay 2,200, then shows the paying account only
- **AND** the amounts of the repayment come after that, under Repayment

#### Scenario: A debt value that cannot be used

- **WHEN** a person leaves out the account of a repayment, or enters an amount, a rate or a priority that the app cannot read in a debt form
- **THEN** the form names the field and the reason, and the review does not open

#### Scenario: Confirm an overpayment

- **WHEN** a payment would create a credit
- **THEN** the person must confirm that credit before Save becomes available
- **AND** the confirmation uses the reviewed amounts, identifiers and date

#### Scenario: Review a trade

- **WHEN** a person buys, sells or reverses a trade
- **THEN** the review shows the quantity and the affected account balances before and after the change
- **AND** a sale with a selected lot policy requires matching lot quantities

#### Scenario: Correct a valuation

- **WHEN** the person selects a past valuation of an asset or a liability and enters a correction
- **THEN** the editor shows the previous amount and keeps the original valuation date
- **AND** the saved position keeps the valuation history

#### Scenario: The book changes during a review

- **WHEN** a second window changes the book after a person opens an editor
- **THEN** the editor blocks a new save on the old basis and asks the person to reopen it
- **AND** a retry after an uncertain save uses the original command

### Requirement: On-device questions in Analytics

The Mac sheet SHALL show model readiness and the scope of the question. Send or Command-Return SHALL authorize one on-device request with the selected accounts, period, language and optional data. Each question SHALL use the shared analysis service and the history store of the selected book. No answer can change a record.

#### Scenario: Readiness without a question

- **WHEN** a person opens Ask AI, checks the language and opens History without sending a question
- **THEN** Send stays disabled while the question is empty and there is no new history entry

#### Scenario: Protect the answer

- **WHEN** the sheet closes, amounts are hidden, the book is hidden or the source book changes
- **THEN** the sheet stops the current request and hides the question and answer

#### Scenario: Read a saved answer

- **WHEN** a person opens an answer in History
- **THEN** the service checks access and the sheet shows the original data and marks a change in the records

### Requirement: Desktop widgets for the current book

The Mac app SHALL publish a local snapshot only with the widget switch on, an authorized group container and an available book. The switch starts off. The app SHALL remove the previous snapshot when the book, access or privacy state changes. The extension SHALL use the masked display data when amounts are hidden. A widget link SHALL open a destination in the selected book only. It SHALL NOT change the selected book or add a record.

#### Scenario: Hide amounts or lock the book

- **WHEN** amounts are hidden after a snapshot was published
- **THEN** the next display data hides names and values
- **WHEN** the book is locked or the switch is turned off while an update is pending
- **THEN** the stored snapshot is removed and the pending update cannot replace it

#### Scenario: A widget belongs to a different book

- **WHEN** a person opens a link to an account of another book
- **THEN** the active book and selection stay unchanged

### Requirement: Capital scenarios in a book window

Capital SHALL offer Growth scenario next to the asset and liability totals. The growth sheet SHALL use the currency, book and day of the current report. A debt scenario SHALL use the shared payoff preparation, review and save commands.

#### Scenario: Model growth without a ledger entry

- **WHEN** the person changes the starting value, monthly flow, years, return, inflation, fees or tax
- **THEN** the sheet shows the estimated nominal and real values, contributions, costs, depletion date when applicable and monthly values
- **AND** neither a calculation nor dismissal changes the book

#### Scenario: Review a debt payoff plan

- **WHEN** the person selects an active debt owed to another party and enters a repayment budget, start date, horizon and strategy
- **THEN** the review shows interest, remaining debt and the payment schedule for that currency
- **AND** the review identifies other currencies outside the plan and a later book revision blocks a stale save
- **AND** saving a scenario keeps account balances unchanged

### Requirement: Split an expense and refund a purchase

The transaction inspector SHALL use the shared split and refund commands. A later book revision SHALL prevent a stale edit. Hidden amounts SHALL also hide the parts, refund links and input fields.

#### Scenario: Split into categories and transfers

- **WHEN** the person splits an eligible expense into two to six positive parts
- **THEN** the editor shows the remainder and permits confirmation only for an exact sum with at least one expense part
- **AND** a transfer destination has the same currency and differs from the source
- **AND** the inspector lists the saved parts and offers Undo split

#### Scenario: Assign a refund to purchases

- **WHEN** the person selects Record a refund in the inspector
- **THEN** the form shows the remaining amount and requests the bank credit in the account currency when it differs
- **AND** the person can allocate a refund across purchases or adjust the category shares of a single split purchase
- **AND** the command checks the date, coverage and excess choice and the refund keeps the links to its purchases

### Requirement: Purchase terms, commitments and challenges

Purchase decisions SHALL use the shared decision store, checks, calendar dates and planning commands. A check SHALL NOT post a payment. A saved installment plan SHALL preserve principal, fees, interest and payment dates.

#### Scenario: Check a purchase in parts

- **WHEN** the person selects Pay in parts and enters the term, first payment, total fees and total interest
- **THEN** the result shows the scheduled payments, total paid and extra cost
- **AND** blank charges block the check but explicit zero is valid
- **AND** a currency change clears amounts in the old currency
- **AND** Save installment plan adds a spending plan without a posted expense

#### Scenario: Change a spending commitment

- **WHEN** the person weakens, pauses or removes a commitment
- **THEN** the prior rule stays in force for 48 hours and the person can cancel the pending change
- **AND** a challenge keeps its dates, allowance, categories, payees and tags and distinguishes pending drafts from recorded spending

#### Scenario: Adjust purchase settings

- **WHEN** the person changes waiting thresholds, a small purchase limit, review categories or the independence scenario
- **THEN** a later check uses the saved preferences
- **AND** the patterns page links answers to the purchases and shows percentages only when the shared minimum is met

### Requirement: The month in Overview and Planning

The calendar SHALL use the book, month, rates and currency of its window. The first column SHALL follow the first weekday of the locale. The calendar SHALL hide behind the sheet cover and use only results for the current request.

#### Scenario: Inspect recorded days and the story

- **WHEN** the person opens Calendar in Overview
- **THEN** a day shows recorded spending and opens the records of that day
- **AND** the story uses only covered days, shows income, spending, weeks and categories, and opens the records of a week or category
- **AND** an empty month and a missing exchange rate have distinct states

#### Scenario: Inspect a planned month

- **WHEN** the person opens Calendar in Planning
- **THEN** the day number sits below the payment mark and any extra payment count
- **AND** the tint pill for today remains visible when the person selects another date
- **AND** the grid includes open occurrences and subscription charges and keeps totals by currency
- **AND** selecting an item opens the matching occurrence or subscription in the inspector
- **AND** the forecast shows its own date range, the monthly charge totals, missing prices and other currencies
- **AND** hover previews a month and a click keeps the selection

### Requirement: Analytics in a book window

Analytics SHALL use the same period limits, reporting currency, exchange rates, and financial report as the iOS app. Each window SHALL keep its filters and report selection until the book changes. A list of rows SHALL be no wider than its readable width, so that a name and its amount stay near in a wide window. A result for an earlier period, filter, or book SHALL NOT replace a newer result.

#### Scenario: Inspect a period

- **WHEN** the person selects a week, month or year and filters by account or category
- **THEN** the totals and the period, category, account, comparison and place rows use that selection
- **AND** the person can exclude imported records
- **AND** selecting a row with records opens the corresponding event identifiers in Transactions

#### Scenario: Record a place and open its transactions

- **WHEN** the person types a place or picks a saved place in an entry other than a transfer
- **THEN** saving the record uses the shared place choice without a location request
- **AND** only Search Apple Maps sends the query to Maps, and a result from an older query cannot replace a later choice
- **AND** a failed search still permits a name without coordinates
- **AND** the inspector hides the place, address and note when amounts are hidden
- **AND** Places lists all groups, including records without coordinates or a place
- **AND** Show map opens a map of the visible places with coordinates and a selected pin can open its transactions

#### Scenario: Inspect the category spectrum

- **WHEN** at least two categories have complete, nonnegative shares
- **THEN** the lead uses the common thread allocation, category colors and whole percentages
- **AND** a person can open a group with its label or the pointer
- **AND** Other opens the full category list

#### Scenario: Hide the figures

- **WHEN** a person hides amounts
- **THEN** the spectrum uses neutral groups independent of the amounts
- **AND** the window hides category labels, shares, account names, places and report detail rows

#### Scenario: Missing exchange rate

- **WHEN** the report cannot value a cash flow because an exchange rate is missing
- **THEN** the window shows the gap and offers the affected records
- **AND** the missing amount does not appear as zero

### Requirement: Overview settings for each book

The Mac SHALL use the Overview store for the selected book and owner. The editor SHALL preserve blocks it cannot display and check the revision before it saves. Overview and Analytics SHALL read the same cash flow mode.

#### Scenario: Read a short history

- **WHEN** the default Overview has fewer than two days with spending
- **THEN** the account balances appear next to the short summary and a single category has no breakdown
- **AND** a future month has an explanation instead of a daily average
- **AND** a custom block order stays in effect

#### Scenario: Follow a figure

- **WHEN** the person selects Week after a different Analytics period or account filter
- **THEN** Transactions shows the dates and records of that week
- **AND** Top spending uses weekly shares and Categories shows monthly shares with two decimal places
- **AND** Assets and Liabilities each open their own positions
- **AND** a missing comparison shows only the dates of the range, and a missing price, rate, or opening date has its own explanation

#### Scenario: Hide amounts keeps the page shape

- **WHEN** the person hides amounts on the default Overview
- **THEN** the same blocks show in the same places, with their amounts masked, and no block is added

#### Scenario: Upcoming payments keep their own dates

- **WHEN** the selected month does not include today
- **THEN** Upcoming payments shows its own 14-day period and opens the same list
- **AND** each row opens its recorded event or the correct month and type in Planning

#### Scenario: Compare spending days

- **WHEN** a daily column exceeds the common scale
- **THEN** the column has a visible break and the full amount at its top
- **AND** the selected day identifies income and spending separately

#### Scenario: Hide a block and restart

- **WHEN** a person hides Cash flow, saves and reopens the book
- **THEN** the block stays hidden until enabled again, and the balance stays the same

### Requirement: Chart value on hover

A pointer over a chart mark SHALL show the value of that mark in the place where a touch selection shows it on iPhone. A click SHALL keep the selection. The keyboard SHALL reach the same selection.

#### Scenario: Hover a cash flow bar

- **WHEN** the pointer is over a bar of the cash flow chart
- **THEN** the chart shows the period and the amount of that bar, and hides them when the pointer leaves, unless a click kept the selection

#### Scenario: Hidden amounts

- **WHEN** Hide amounts is on and the pointer is over a chart mark
- **THEN** the chart shows its hidden state and exposes no value

### Requirement: Cash flow on the desktop

Overview and Analytics SHALL offer Flow, Over time and a table. Each view SHALL use the records of the selected scope. Flow SHALL pool income, keep a shortfall separate, and show a list when values cannot form proportional bands. Over time SHALL place daily spending on a common scale and income below the baseline. A missing amount SHALL NOT count as zero.

#### Scenario: Inspect an unusually large day

- **WHEN** a person selects a day above the scale of the other days
- **THEN** the chart marks the break and shows the exact amount for that day
- **AND** the selected day opens only its source records

#### Scenario: Switch chart modes

- **WHEN** a person switches between Flow and Over time
- **THEN** the summary and scope stay the same and the selected day clears
- **AND** both pages remember the last chart mode

#### Scenario: Hide amounts on a flow chart

- **WHEN** the person hides amounts
- **THEN** the chart hides values, colors, source labels, and selection controls and shows neutral tracks

### Requirement: Separate access for Shortcuts and Spotlight

The Mac SHALL keep both settings off by default. Shortcuts SHALL read the current book only during an open, writable session with amounts visible. Spotlight SHALL index only the names of the five main sections.

#### Scenario: The book becomes unavailable

- **WHEN** the person locks the book, hides amounts, closes the last book window or turns off Shortcuts
- **THEN** the app clears the catalog and figures from memory and rejects pending publication for the previous state
- **AND** a widget setting alone cannot enable Shortcuts

#### Scenario: A request opens a draft

- **WHEN** an entry request matches the open book and the key window can show an editor
- **THEN** the app imports the request once and shows a draft for review without posting a record

#### Scenario: A section opens from Spotlight

- **WHEN** a person selects an indexed section with no editor open
- **THEN** the app opens that section without changing books
- **AND** an identifier with a book or record suffix has no effect

### Requirement: Time in the Overview

The Mac SHALL use the book's work comparison and the personal jobs to show the earning time of a purchase. A book with no record SHALL NOT show the work block until the person sets it up, and the block that is not set up SHALL say that no work hours are set. Only the personal space can show a life-time estimate. Its profile SHALL stay in local protected storage outside each book. Only the view that presents the estimate can read the profile.

#### Scenario: A price in work hours

- **WHEN** the person enters a cost of 120 and net pay of 200 for ten hours in the same currency
- **THEN** the preview and the saved block show six hours of work
- **AND** hiding amounts hides the name and result, and the account balance stays unchanged after relaunch

#### Scenario: The personal estimate is available

- **WHEN** a person saves a valid life-table profile in Settings
- **THEN** Overview can show the group range, median and optional day count
- **AND** the work comparison can show its share of remaining time for the chosen time base

#### Scenario: The profile is absent

- **WHEN** a person deletes the profile or opens another space
- **THEN** the Mac shows no life-time estimate or life-time share in Overview

### Requirement: Planned purchases and expenses on Mac

Planning SHALL open a searchable table of spending plans and a detail pane. The Mac SHALL use the same saved plans, payment stages, wishlist rules and funding commands as iPhone. An estimate alone SHALL have no effect on a balance.

#### Scenario: Save a purchase plan

- **WHEN** the person creates a purchase at a unit price of 30 with one unit and no fees
- **THEN** the plan shows an estimated cost of 30 and the account balance stays the same

#### Scenario: Inspect a planned expense

- **WHEN** the person selects a plan with costs and stages
- **THEN** the detail shows estimated cost, paid, assigned and outstanding amounts for the plan
- **AND** an inactive payment shows its reason and amount and contributes nothing to the paid total

#### Scenario: Pay a stage and recover a saved payment

- **WHEN** a person pays the next unpaid stage
- **THEN** entry starts with the unpaid amount, the currency and the plan name
- **AND** the plan stays open when the book refreshes after payment
- **AND** a refundable deposit stays separate from spending
- **WHEN** the app closes after saving the record but before linking the payment
- **THEN** the retained draft lets the person finish the link or keep the record alone without a second payment

#### Scenario: Link an existing record to a plan

- **WHEN** a person selects a record and assigns part of its amount to a stage
- **THEN** the review uses the available share across plans and shows any use of assigned funds
- **AND** the link leaves the amount of the original record unchanged
- **AND** the app saves a link that uses assigned money and its funding command together, for both existing and new records
- **AND** a retry after an interrupted save does not use the same assigned money twice

#### Scenario: Cancel a funded spending plan

- **WHEN** a person cancels a plan with reserved money
- **THEN** the sheet shows the reserved amount and lets the person keep or release it
- **AND** the app saves an optional reason in the plan history and any release with the cancellation
- **AND** the review shows and releases each reserve in its own currency even after an estimate changes currency
- **AND** plan edits and rate changes refresh the figures without a new ledger entry
- **AND** payments and deposits stay on record

#### Scenario: Return or retain a deposit

- **WHEN** the person opens a refundable deposit or one of its settlements
- **THEN** the inspector shows the paid, returned, retained and outstanding amounts
- **AND** a return reduces exposure without income, while retention records a cost without moving cash
- **AND** correction checks the outstanding amount without the settlement it replaces
- **AND** a refundable stage can link returned and retained amounts separately

#### Scenario: Change a plan in two windows

- **WHEN** a second window saves a change while a plan editor has an older revision
- **THEN** the editor cannot overwrite the newer revision

### Requirement: A summary and groups of tiles on Mac

The first block and each group of consecutive tiles SHALL span the content width. Each group SHALL use up to three columns. Cash flow SHALL show the difference and describe recorded income and spending. A missing rate SHALL suppress the sentence if the totals are incomplete.

#### Scenario: An expense without income

- **WHEN** the book has only an expense of 12.34 in the selected period
- **THEN** the difference is negative 12.34 and the sentence states that the book has no income
- **AND** Hide amounts removes the sentence, the leading category and the goal name

### Requirement: Life tools in Planning

Planning SHALL open a searchable table of shopping lists, weekend windows, jobs, habits and owned items. The table and its detail pane SHALL use the current space and check the revision of its life book on each change. The privacy cover SHALL include sheets that can change the data. The form of an owned item SHALL set its last day with the order and the date limits of [life-time-threads](life-time-threads.md). The detail pane SHALL show that day and say when it is before the purchase date, and the table SHALL show the item as ended. The Mac app SHALL show no work time of an item.

#### Scenario: Open a tool with no selection

- **WHEN** a person opens a shopping list or checks a purchase
- **THEN** the table or form uses the available height before the first selection or calculation

#### Scenario: A basket estimate without an expense

- **WHEN** a person adds a product with a unit price of 25 to the basket and reopens the book
- **THEN** the saved estimate is 25 and the opening balance of 100 stays at 100

#### Scenario: An interrupted checkout

- **WHEN** the person confirms a reviewed expense and the app stops before the list records the result
- **THEN** the app checks the ledger and the retained operation before it retries or discards the pending checkout
- **AND** reversal requires a reason and moves the recorded expense to Trash

#### Scenario: The person records work and costs

- **WHEN** a person adds pay terms and a shift to a job
- **THEN** the panel shows the shared engine's gross and net pay separately from linked income
- **AND** an overlapping shift cannot replace a saved shift

#### Scenario: Information outside the ledger

- **WHEN** the person records a habit outcome, a weekend budget or a warranty
- **THEN** the selected detail shows the result and the balance stays unchanged

#### Scenario: An item that the person no longer has

- **WHEN** the person edits an owned item and sets its last day
- **THEN** the detail pane shows the last day and the table shows the item as ended

### Requirement: Transfer data from Settings

Sync and backup SHALL offer an encrypted backup, readable JSON and record CSV independently of iCloud. The app SHALL use the same capture, export access, retained original and restoration services as iPhone. The sheet SHALL hide data when the book is locked or amounts are hidden.

#### Scenario: A local build without iCloud

- **WHEN** the owner opens Sync and backup in a local build
- **THEN** the owner can select spaces for an export and open the restore panel
- **AND** closing the panel without confirmation creates no file and changes no record

#### Scenario: Save an encrypted backup

- **WHEN** a person reviews the captured spaces and confirms that the recovery code is safe
- **THEN** the Save panel accepts a destination and the app verifies the bytes before it confirms the save
- **AND** retry uses the retained original if delivery is uncertain

#### Scenario: Restore private copies

- **WHEN** the person opens a backup with its code and reviews the retained records, drafts, reviews, analysis and attachments
- **THEN** approval creates new private spaces and keeps the existing books
- **AND** Open restored space selects the destination of that operation

### Requirement: Trips and events in Planning

A trip and an event SHALL be one object with dates, a budget, a category plan, members, payers and linked records in the current book. Planning SHALL hold them in the section Trips and events. The Trips button and the Trips block of Overview SHALL open that section, even if the block is hidden. Edits SHALL check the original revision.

#### Scenario: No trip or event yet

- **WHEN** the person opens Trips and events in a book with no trip or event
- **THEN** the section fills the page, says that there is no trip or event yet, and offers New trip or event

#### Scenario: Link and settle costs

- **WHEN** the person links expenses, chooses the payer and reviews the split
- **THEN** each currency shows the remaining transfers between participants
- **AND** confirmation records a settlement without changing account balances

#### Scenario: Close and reopen a trip

- **WHEN** the person closes a trip and opens the list again
- **THEN** the filter for closed trips can show it and the person can reopen it
- **AND** removing the trip keeps all financial records

### Requirement: Tools for the active window

The Tools menu SHALL open the currency converter in an available book window. Its commands Trips and events, Spending plans, Purchase decisions and Life tools SHALL be available on each page of a book window, and SHALL open their section of Planning. While amounts are hidden, the section SHALL say so in place of its content.

#### Scenario: Open a section from another page

- **WHEN** the person is on Transactions and chooses Tools > Life tools
- **THEN** the window shows Planning with the section Life tools, and no sheet opens

#### Scenario: Use a temporary rate

- **WHEN** the person converts 12 at a rate of 2
- **THEN** the result is 24 in the destination currency
- **AND** a change to either currency clears the temporary rate and leaves saved rates and balances unchanged

### Requirement: Purchase decisions on the Mac

The purchase check SHALL use the same price, earnings, budget, wait, savings and repeated cost calculations as iPhone. The result SHALL start with the answer of the budget: the amount left after the purchase, the amount over, the daily amount left, or the reason that there is no answer. With no budget for the purchase, the result SHALL offer Set a budget, which opens Budgets, and SHALL NOT calculate an answer from an account balance. When no pay is set, the line about hours of work SHALL open Earnings. An item on the waiting list SHALL use the linked spending plan. The purchase review SHALL save the answer, reason and return date in the current space.

#### Scenario: Check a purchase with no budget

- **WHEN** a book has an account with 2,000 and no budget, and the person checks a purchase of 900
- **THEN** the result says that the book has no budget yet and offers Set a budget
- **AND** Set a budget shows the Budgets section of Planning

#### Scenario: Check a purchase that uses a rate or a rounding

- **WHEN** the budget or the price uses a rate, or the amount left is rounded for display
- **THEN** the amount in the answer has the approximate mark
- **AND** the answer is a fit or an overrun from the exact amount, so a remainder of −0.004 is an overrun

#### Scenario: Check a price without a name

- **WHEN** the person checks a price without a purchase name
- **THEN** the check returns its result
- **AND** an attempt to save a plan or join the waiting list requests a name and focuses its field

#### Scenario: Similar purchases are not the price

- **WHEN** the person checks a price of 10 and the book has no similar purchase in the last 90 days
- **THEN** the check shows "Similar purchases in 90 days" with 0 and "Spent on similar purchases" with 0.00
- **AND** no row of that block has a name that reads as the total of the checked purchase

#### Scenario: Review a price without spending money

- **WHEN** a person adds a trip budget of 50 and checks a purchase of 35 in a book with an opening balance of 100
- **THEN** the check offers the waiting list and the balance stays at 100
