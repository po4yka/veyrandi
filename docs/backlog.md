# Backlog

Planned work that is not in the code yet. Each section states why the work exists, the open requirements in the spec format with the spec that they go to, and the open tasks. When you implement an item, move its requirements into the target spec in `docs/specs/` and remove the item in the same commit as the code ([development workflow](development-workflow.md#backlog)). A requirement whose heading starts with "Check:" needs a code check first: it can be already implemented or no longer wanted.

The items came from the changes that were open on 2026-12-14; their full proposals, designs, and task histories are in Git history.

## Verify the Russian largest-text first-account journey on iPhone Duo

The shell adapts to iPhone Duo widths and bar axes. One acceptance check is still open: the driver exposes the currency row with native scrolling at the largest Russian text size, but the affected entry journey is not recorded as verified.

### Open tasks
- Capture the largest-text currency-row obstruction before a tap on the outer display, and verify that the driver exposes the row with native scrolling and that the Russian entry journey passes.

## Finish the acceptance checks of the app shell

The app shell, its Search, its privacy cover, and their test lanes are in the code. The listed requirements and checks are open or unverified.

Decision to keep: During Search the app shows its own Close action only at regular width on an iPad; compact iPad windows and all iPhones show only the native field cancellation control, with no runtime-version branch and no UIKit search-control change.

### Requirement: Check: Installed iPad lane in normal Apple CI

Target spec: test-validation

Normal Apple CI SHALL run the ipad lane on a separate, job-owned 11-inch iPad in Dark appearance with the fixed iOS 27 rendering runtime after the full phone gate. CI SHALL retain both result bundles and clean up only the exact device identifiers created by that job. Snapshot recording SHALL not run the iPad acceptance lane.

#### Scenario: CI protects regular-width toolbar behavior

- **WHEN** normal Apple CI validates the app shell
- **THEN** it runs the full phone gate and the installed ipad lane on an 11-inch iPad
- **AND** a missing root action or duplicate Search trigger fails validation
- **AND** an interrupted creation or test still cleans up each exact job-owned device

### Requirement: Check: Summary chip text uses Geist Medium

Target spec: typography

Summary chip text SHALL use locally bundled Geist Medium.

#### Scenario: Summary chip text

- **WHEN** a summary sentence shows a chip
- **THEN** the chip text uses Geist Medium and scales with its native text style

### Open tasks
- Run the installed-app regression for the smaller-iPad toolbar on an 11-inch iPad and an iPad mini. Check native chrome, the largest Russian text, and Search activation and Cancel on both supported runtimes. More sits beside the avatar at regular width, Context and Add stay at the trailing edge, and the native search field is in the navigation drawer.
- Confirm that active Search has exactly one cancellation Button at regular iPad width and in compact iPad windows, on all iPhones, and in wide-phone landscape, and that repeated Search works on both supported runtimes.
- Decide whether the iPad lane runs in hosted CI or stays a local lane, and if it runs in CI, measure its added duration before the step budget is final.
- Prove with installed regressions that the unavailable-message identifiers on the semantic title Text and the largest Russian Add title are found by label and full-title bounds on the supported devices, and that the title wraps without ellipsis; compare snapshots.
- Run both installed privacy regressions with the single AppShell scene/window cover integration removed and restored. Check that the whole Settings card stays opaque and uniform, that trigger, immediate appearance, fade, Reduce Motion, and state retention are unchanged, and that the window and its observers are cleaned up.
- Run the native Portrait-cleanup regression on four iPad and three phone poses with pre and post PNG review, and measure the lane before any CI budget change.
- Run all seven package bundles three times with atomic coverage counters, four workers, and the unchanged floor. Record the raw combined counts and the detailed counters of CashRetentionStep and FXJSON.
- Run the owned-phone Dark then Light appearance preflight on exact-head hosted CI and check that the actual canvas follows the requested mode.
- Run the rendered-text completeness comparison against the affected installed tests on exact-head CI; unit evidence alone does not prove installed rendering.
- Confirm that a failed exact-head CI run uploads the compact diagnostics and the failed-test PNG and TXT attachments before the full SDK artifact.
- Run lint, the package and tool tests that cover this change, and only the affected UI test classes on one dedicated Simulator.

## Give the Mac app a native window, menus, and Transactions

The owner decided on 2026-12-14 that the Mac app gets its own interface with the conventions of macOS, with one look and feel shared with the iPhone and iPad app. This covers steps 1 to 4 of the order of work in DESIGN.md section 17 (docs/design/spec/17-mac.md).

Decision to keep: Mac views stay in the Mac target and never import VeyrandiUI; a new shared module (working name VeyrandiPresentation) holds the identity elements and the book session, Undo uses the undo manager of the window, and the Mac keeps DomainTimeZone for the day of a record.

The requirements "Native Mac local ledger", "Mac ledger audit guarantees", and "Mac financial date display" of app-shell stay as they are, except that they name the Transactions table and the record detail in place of the journal. That wording change is part of this work; the rest of the requirements are unchanged. The texts below are the changed requirements with the new wording.

### Requirement: Shared identity elements have one implementation
Target spec: mac-interface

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
Target spec: mac-interface

The Mac app SHALL read and commit records through the same book session as the iPhone and iPad app. A record that one app rejects SHALL be rejected by the other with the same reason.

#### Scenario: Invalid record

- **WHEN** a person enters a record on the Mac that the iPhone app rejects, such as an amount with more digits than the currency permits
- **THEN** the Mac app prevents the save, shows the reason at the field, and keeps the accepted book intact

#### Scenario: Draft survives an interruption

- **WHEN** a person types a record and the app stops before the save
- **THEN** the draft is available after the app starts again

### Requirement: Book window structure
Target spec: mac-interface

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
Target spec: mac-interface

Each window SHALL keep its own sidebar selection, table selection, sort order, search text, period, and draft. A window SHALL restore its sidebar selection, its period, and its column layout after the app starts again. The windows of a book SHALL show the same accepted data.

#### Scenario: Two windows

- **WHEN** one window shows Overview and a person saves a record in a second window
- **THEN** the first window shows the new balance and stays on Overview

#### Scenario: Relaunch

- **WHEN** a person selects Transactions, quits the app, and opens it again
- **THEN** the window shows Transactions

### Requirement: Menu bar holds each command
Target spec: mac-interface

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
Target spec: mac-interface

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
Target spec: mac-interface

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
Target spec: mac-interface

The inspector SHALL show the detail of the one selected record. Edit SHALL change that detail into a form in the same place. With no selection or with more than one selected record, the inspector SHALL show no record detail.

#### Scenario: Select a record

- **WHEN** a person selects one record in the table
- **THEN** the inspector shows its amount, type, account, category, date, and note

#### Scenario: Edit a record

- **WHEN** a person edits the amount of the selected record and saves
- **THEN** the row and each total of the window show the new amount

### Requirement: Record entry in the window
Target spec: mac-interface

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
Target spec: mac-interface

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
Target spec: mac-interface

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
Target spec: mac-interface

A book window SHALL show one light behind its content area and its inspector, the veil on cards, grouped blocks, and form sections, and system glass on the toolbar and the sidebar. With Reduce Transparency or Increase Contrast, the veil SHALL be the opaque card color. With Reduce Motion, the light SHALL NOT move.

#### Scenario: Reduce Transparency

- **WHEN** Reduce Transparency is on
- **THEN** each veil section of the window has an opaque fill and its text meets the contrast floor

#### Scenario: Dark appearance

- **WHEN** the Mac uses dark appearance
- **THEN** the window shows the dark page with the light and the same three layers

### Requirement: Keyboard operation
Target spec: mac-interface

Each control of a book window and of the Settings window SHALL be reachable with the keyboard, and no action SHALL depend on a pointer gesture only.

#### Scenario: Keyboard only

- **WHEN** a person uses the keyboard only
- **THEN** the person can add, edit, and move a record to Trash, and can open Settings

### Requirement: Hide amounts and the cover of the book
Target spec: mac-interface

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
Target spec: mac-interface

The Review item SHALL show the proposal queue and the entry to history import. A book with accounts and no record SHALL show the history import offer on Overview. Agent access in the Settings window SHALL be the page where the person makes and revokes a grant.

#### Scenario: Book with accounts and no record

- **WHEN** the person saved the first account and the book holds no record
- **THEN** Overview offers history import

#### Scenario: Book with records

- **WHEN** the book holds records
- **THEN** Overview shows no offer, and Review holds the entry to history import

### Requirement: Complete English and Russian text on the Mac
Target spec: mac-interface

Each visible string and each accessibility name of the Mac app SHALL have English and Russian text. An app command or a place that exists in both apps SHALL have the same English name and the same Russian name in both. A menu item that macOS supplies SHALL keep the system name.

#### Scenario: Russian interface

- **WHEN** the Mac uses Russian
- **THEN** each menu, column header, form label, and state shows Russian text

#### Scenario: Shared names

- **WHEN** a command exists on iPad and on the Mac, such as Add or Search
- **THEN** both apps use the same English name and the same Russian name for it

### Requirement: Native Mac local ledger
Target spec: app-shell

The native macOS app SHALL support a local account with a chosen currency and opening balance, dated account balances, and the record table of Transactions. It SHALL commit valid records with the same financial rules as iOS and use the accepted data after relaunch.

#### Scenario: Local expense survives relaunch
- **WHEN** a user opens a new book with EUR 100 and saves an expense of EUR 12.34
- **THEN** the overview shows EUR 87.66 and Transactions contains one expense after relaunch

#### Scenario: Invalid expense
- **WHEN** the user enters zero, a negative expense or more digits than the currency permits
- **THEN** the app prevents the save and keeps the accepted book intact

### Requirement: Mac ledger audit guarantees
Target spec: app-shell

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
Target spec: app-shell

The Mac Transactions table, the record detail, and the agent proposal review SHALL display the stored financial day in the selected display locale and calendar, including when the device time zone skipped that day.

#### Scenario: Skipped local day

- **WHEN** a person in Pacific/Apia views a financial record dated December 30, 2011
- **THEN** each of these surfaces displays the calendar date of that record

#### Scenario: Review a proposal created between whole seconds

- **WHEN** a valid proposal contains a timestamp with fractional seconds
- **THEN** the Mac review shows its record and permits approval while its basis remains valid

### Open tasks
- Build a SwiftUI prototype of the book window with synthetic data in two or three variants for the open points of DESIGN.md section 17: the place of the entry form, the table surface, the sidebar parts, the text styles, and the shortcuts. The owner selects a variant in the running app.
- Measure the light and the veil in a large Mac window: text contrast over a table and the frame time while a table scrolls.
- Record the owner selection in DESIGN.md section 17 and the decision log, and update the requirements above that the selection changes.
- List for each catalog feature whether the Mac app has it, and get the owner to confirm the list.
- Add the shared module to Package.swift and project.yml, link it from VeyrandiUI and the Mac target, and add it to the scope of the view rules.
- Move the color sets, the Geist fonts with their registration, VeyrandiTypography, the Lumen values, and the motion tokens into the shared module. Give it its own resource bundle, keep the string bundle of VeyrandiUI for App and Widgets, and move the color set path of tools/color_tokens.py.
- Move the amount text with its tests and strings into the shared module, with the row size given by the caller.
- Move the book session into the shared module and replace the reading and committing of MacLedger and MacEntrySession with it. The Mac keeps DomainTimeZone for the day of a record. The desktop UI tests and PersonalBookRoundTripTests must pass.
- Move the light, its shader source, and the veil. Keep LumenCoverProbe and the touch response of the veil in VeyrandiUI. The iOS snapshot comparison must show no difference.
- Build the sidebar, content area, and inspector with Overview, Transactions, and Review, and the space menu. Keep the Overview content, the history import offer, and the Review pages. Restore the window state.
- Build the menu bar with each command and its dimmed state, and the toolbar. Add takes Command-N and New Window moves to Option-Command-N.
- Build the Settings window with Sync and backup and Agent access, covered by the book cover.
- Update the documents that name the current shortcuts, Journal, or the panels: README.md, docs/testing.md, F-087, the application structure document, the feature coverage map, and the macos-readiness skill.
- Build the Transactions table with its columns, day groups for the sort by date, sorting, search, and the day line, replacing Journal.
- Build the record detail and the edit form in the inspector.
- Build the entry of Expense, Income, Transfer, and Refund with the keyboard rules and the draft.
- Build the commands for a selection, with their reviews, and Trash.
- Connect Undo and Redo to the undo manager of the window.
- Apply Hide amounts to each window, reset it at launch, and remove the sort by amount in hidden mode.
- Dim the commands that change the book in a space that the person cannot change.
- Review each Mac screen in the running app in light and dark appearance, with Reduce Transparency, Increase Contrast, and Reduce Motion, in English and Russian, and with the keyboard only.
- Check the Mac string catalog for a missing Russian string and for a name that differs from the iOS name.

## Build the Mac Overview page

This is step 5 of the order of work in DESIGN.md section 17 (docs/design/spec/17-mac.md). It starts after the section "Give the Mac app a native window, menus, and Transactions": it needs the shared module, the book window, and the owner selection of the prototype. The current Mac Overview shows only the balance of one account.

### Requirement: Mac Overview shows the iPhone blocks
Target spec: mac-interface

The Mac Overview SHALL show the summary sentence and the blocks of DESIGN.md section 4, with the content and the order of the iPhone Overview of the same space and period. The page SHALL follow the column rules and the readable width that DESIGN.md section 11 gives an iPad window.

#### Scenario: Same content as iPhone

- **WHEN** a book has accounts, records of the current month, and upcoming payments
- **THEN** the Mac Overview shows the same summary sentence and the same block values as the iPhone Overview for the same period

#### Scenario: Wide window

- **WHEN** the person makes the window wider than the readable width of one column
- **THEN** the page adds a column, and no block or line of text becomes wider than its readable width

### Requirement: Chart value on hover
Target spec: mac-interface

A pointer over a chart mark SHALL show the value of that mark in the place where a touch selection shows it on iPhone. A click SHALL keep the selection. The keyboard SHALL reach the same selection.

#### Scenario: Hover a cash flow bar

- **WHEN** the pointer is over a bar of the cash flow chart
- **THEN** the chart shows the period and the amount of that bar, and hides them when the pointer leaves, unless a click kept the selection

#### Scenario: Hidden amounts

- **WHEN** Hide amounts is on and the pointer is over a chart mark
- **THEN** the value shows the mask of the amount text

### Requirement: Light of the Mac Overview
Target spec: mac-interface

The Mac Overview SHALL show the mood of the light that the iPhone Overview shows for the same state. The light and the veil SHALL have no response to the pointer or to other input.

#### Scenario: Same mood

- **WHEN** the iPhone Overview shows a given mood of the light for a book state
- **THEN** the Mac Overview shows the same mood for that state

### Open tasks
- Move the chart marks, the category marks, and the cash flow chart into the shared module. The iOS snapshot comparison must show no difference.
- Move the presentation of the summary sentence and of the block values into the shared module, with no UIKit dependency.
- Build the Mac Overview page in the Mac target with the column rules of section 11, and remove the single account balance page.
- Add the hover and click selection of chart marks, with a keyboard route.
- Get the owner decision whether block configuration (F-079) comes to the Mac in this step.
- Add a desktop UI test for the Overview content and run the design review in light and dark appearance, with the accessibility settings of the layers, in English and Russian.
- Update F-087, the feature coverage map, and the stage boundary of section 17.

## Build the Mac Planning, Capital, and Analytics pages

This is step 6 of the order of work in DESIGN.md section 17. Each destination is a separate batch of work, in the order that the owner selects. The proposed order is Analytics, Planning, then Capital, because large charts and comparisons gain the most from a large window. The catalog feature list of the Mac (an open task of the window section) sets which features each page has.

### Requirement: A destination shows when its page exists
Target spec: mac-interface

The sidebar SHALL show Planning, Capital, or Analytics only when the Mac app has its page, at its place in the order of DESIGN.md section 3. Its shortcut from Command-1 to Command-5 SHALL open it.

#### Scenario: Analytics page added

- **WHEN** the Mac app has the Analytics page and no Planning or Capital page
- **THEN** the sidebar shows Overview, Transactions, and Analytics in that order, and Command-5 opens Analytics

### Requirement: Lists are tables with the detail in the inspector
Target spec: mac-interface

The lists of a destination, such as budgets, subscriptions, recurring payments, goals, accounts, investments, and debts, SHALL be tables with sorting. The selected item SHALL show its detail in the inspector, and Edit SHALL change that detail into its form in the same place.

#### Scenario: Select a subscription

- **WHEN** the person selects a subscription in the Planning table
- **THEN** the inspector shows its detail with the same values as the iPhone detail page

### Requirement: Same figures as iPhone
Target spec: mac-interface

Each figure of a Mac page SHALL be equal to the figure of the iPhone page for the same space, period, and filters, because both apps take it from the same application services.

#### Scenario: Net worth

- **WHEN** a book has assets and liabilities in two currencies
- **THEN** the Mac Capital page shows the same net worth and the same conversion basis as the iPhone Capital page

### Requirement: Ask AI on the Mac
Target spec: mac-interface

Analytics SHALL offer Ask AI with the consent, the data paths, and the processing limits of F-076. The Mac app SHALL compose the analysis services that the iPhone app composes.

#### Scenario: No consent

- **WHEN** the person opens Ask AI and has not given consent
- **THEN** the Mac app shows the consent step first and sends no book data

### Open tasks
- Get the owner decision on the order of the three destinations.
- For each destination: move the presentation that has no UIKit dependency from VeyrandiUI into the shared module, build the page in the Mac target, add the shortcut and the menu commands, add a desktop UI test for its main path, and run the design review.
- Compose the AI and analysis services for the Mac target; today NativeAIComposition and NativeAnalysisComposition are in the iOS target.
- Show the chart and table alternatives of DESIGN.md section 11 on each page.
- Update F-087, the feature coverage map, and the stage boundary of section 17 after each destination.

## Bring capture and system surfaces to the Mac

This is step 7 of the order of work in DESIGN.md section 17. It starts after the Transactions table exists, because each capture route ends in the review of records.

### Requirement: Import and export with Mac commands
Target spec: mac-interface

File › Import a bank file (Shift-Command-I) and a file dropped on a book window SHALL open the file import review of F-024. File › Export records (Shift-Command-E) SHALL export the selected records, or all records of the period when no record is selected, in the formats of F-025.

#### Scenario: Drop a bank file

- **WHEN** the person drops a supported bank file on a book window
- **THEN** the Mac app opens the import review and changes no record before the person approves it

### Requirement: Capture from a file
Target spec: mac-interface

A receipt image or a document file that the person opens or drops SHALL become an editable draft for review, with the extraction rules of F-015 and F-016. Extraction SHALL run on the device.

#### Scenario: Receipt image

- **WHEN** the person drops a receipt image on the entry form
- **THEN** the form shows a draft with the amount, the date, and the payee that it found, and saves nothing before the person saves it

### Requirement: Menu bar summary respects privacy
Target spec: mac-interface

The menu bar summary SHALL show the same summary figures as the Overview. It SHALL show the mask when Hide amounts is on, and it SHALL show no book data while the cover of the book is on.

#### Scenario: Covered book

- **WHEN** the cover of the book is on
- **THEN** the menu bar summary shows no amount and no name from the book

### Open tasks
- Check which VisionKit and Vision APIs for document and receipt extraction exist on macOS 26, and record the result in docs/apple-platform-research.md.
- Build the import and export commands and the drop target of the book window.
- Build the menu bar summary with MenuBarExtra and a setting to turn it off.
- Bring the widgets of DESIGN.md section 16 to the Mac with the code of the Widgets target, the App Intents of the system surfaces, and Spotlight indexing (F-085) that excludes private books.
- Review usage descriptions, entitlements, and PrivacyInfo.xcprivacy of the Mac target for each new route.
- Update F-087, the feature coverage map, and the stage boundary of section 17.

## Verify the Planning reserve on the Simulator

The main budget block of Planning shows the reserve in code. One run check is open: AXe cannot read the app while the Overview root is on screen, so it did not read the spoken value of the reserve.

### Open tasks
- Read the spoken value of the Planning reserve with AXe on the Simulator, when AXe can read the app (state in docs/design/lumen-elements-reserve.md, Part 9).
- Capture frames that show the settle motion of the threads above the baseline after a data change; the recorded frames show the ink bleed only.

## Compact root header: final check

On Overview the main figure started at about 40 % of the screen height because the display unit switch and the example notice each took a row. The switch now sits in the period row and the notice sits in the tab container accessory; one check is open.

Decision to keep: Do not put the unit switch in a `ToolbarItem(placement: .largeTitle)`, because VoiceOver cannot reach its content.

### Open tasks
- Run the targeted UI test classes of the example header and of the unit switch on the Simulator and confirm that they pass.

## Drive Simulator appearance in UI fixtures through native Settings

XCUIDevice.appearance writes can differ from the Simulator operating-system mode and persist a test override, so fixtures must change the appearance through the observed native Settings controls. The shared helper, the fixture replacements, and the source guard exist; the Manual chooser measurement is open.

### Requirement: Measure the Manual chooser phrase without its leading native icon
Target spec: native-system-appearance-driver

The Manual chooser fixture SHALL measure its title phrase without the leading native keyboard image, by using the native image geometry and not an inferred pixel rectangle.

#### Scenario: Measure the Manual chooser phrase without its leading native icon
- **WHEN** the Manual chooser accessibility text crop includes its decorative keyboard image
- **THEN** the fixture resolves the exact Manual button and one native keyboard image within that button
- **AND** the nonempty finite image frame lies inside both the button and complete title crop
- **AND** the existing display-grid recognition region excludes only the leading area through that measured image edge
- **AND** missing or ambiguous native image identity fails with the actual hierarchy and geometry
- **AND** exact complete English and Russian phrase OCR, space-name OCR, full window bounds, both appearances and both orientations remain required
- **AND** no inferred pixel rectangle, OCR character filter, smaller text or shortened phrase establishes acceptance

### Open tasks
- Identify the actual leading keyboard image in the exact Manual button, keep all existing phrase, space, geometry, appearance, and orientation checks, and qualify both original chooser methods in the complete ten-case iPad lane. The earlier result was eight passes and two failures; keep all runtime warnings.
- Run lint, the package or tool tests that cover the fixtures, and only the affected UI test classes on one dedicated Simulator after the Manual chooser fix.

## Complete native test-validation fixtures and form completion

Native Overview acceptance was blocked by real rotation, raster text recognition, and fixture failures. Most corrections are in code and in the living specs. The items below are open or unconfirmed.

Decision to keep: A native fixture fixes a failing check by measuring the actual viewport or raster and keeping every original assertion; it never retries, filters an audit, extends a deadline, or repairs recognized text from the expected text.

### Requirement: Check: Space menu fixtures follow the avatar menu

Target spec: app-shell

The change planned the space Menu in the first scrollable content header, with a collapsed inline subtitle and covered-Menu fixtures. The code now has the space menu on the avatar (living requirement "Space menu on the avatar"), so these planned requirements were dropped from the delta. Confirm that no content-header space menu is still wanted.

### Requirement: Check: Focused form input has one unobscured native completion owner

Target spec: app-shell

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

### Requirement: Check: Modal chooser keeps the presenting root inactive

Target spec: app-shell

While the native chooser is modal, presenting-root controls SHALL remain
inactive and excluded from accessibility focus, without changing their rendered
content or retained state. Dismissing the sheet SHALL restore the
presenting-root controls and accessibility content.

#### Scenario: Presented Add publishes its visible controls after navigation

- **WHEN** ordinary Add opens after a Planning workflow or over an Overview with recent records
- **THEN** the rendered medium chooser publishes Manual, Close and its complete current content to native accessibility
- **AND** each original workflow can enter Manual without changing its timeout, tap coordinate or presentation detent
- **AND** subsequent environment updates preserve the same chooser state and modal focus boundary

### Requirement: Check: Measured raster recognition input

Target spec: test-validation

Native complete-phrase recognition SHALL analyze actual screenshot pixels inside the measured visible text region. It SHALL retain original captures and geometry. It MUST fail for empty or invalid regions, missing text, ellipsis and unexpected recognized characters. It SHALL NOT repair the recognized phrase from the expected text.

#### Scenario: A native Menu is completely covered by top chrome

- **WHEN** the native covered-Menu fixture positions the unchanged Menu under system chrome
- **THEN** its measured occluding region spans the actual window top to the actual navigation-bar bottom, with the navigation-bar width
- **AND** positioning and containment use that same measured region rather than fitting a64-point List accessibility wrapper inside a54-point navigation bar
- **AND** the complete original Menu frame remains inside the actual window and occluding region, outside the content viewport, non-hittable, and accompanied by exactly one plain inline space name

### Requirement: Check: Native financial fixtures retain exact independent boundaries

Target spec: test-validation

Goal fixtures SHALL compare exact purpose-bearing full-currency speech
separately from exact visible money on the same original row capture.
Notification fixtures SHALL establish the actual pre-command authorization and
preserve complete pending, Recheck, relaunch and off behavior.

#### Scenario: A pushed Notifications page has a separate Form

- **WHEN** Notifications opens from the Settings root
- **THEN** positioning uses its actual unique page and native collection owner rather than a root-only identifier
- **AND** its viewport is the actual page collection intersected with its window below its own navigation bar
- **AND** an underlying root navigation bar or an arbitrary window inset cannot replace those observed boundaries
- **AND** the complete control, original tap point, hittability, movement limit and deadlines remain required

#### Scenario: Native action readiness has slow AX observations

- **WHEN** the original Save readiness predicate evaluates the actual native action
- **THEN** resolved existence, enabled state and frame, live hittability, original frame checks and original keyboard relation all remain required within the same 10-second wait
- **AND** bounded diagnostics retain the actual evaluation values and query times instead of qualifying readiness from later AX queries
- **AND** a snapshot error is non-ready and a timed-out waiter remains a failure, with no action retry or changed timeout

#### Scenario: A DatePicker consumes a centered field-reveal drag

- **WHEN** the original lazy Form reveal starts within a DatePicker and does not move the Form
- **THEN** the same bounded reveal uses the existing complete44-point start region at the appropriate measured viewport edge
- **AND** the start region and endpoint remain inside that viewport and its actual window
- **AND** the original distance,0.1-second press, twelve-gesture cap, exact input, full-control checks and audits remain unchanged

#### Scenario: The same native popup frame differs only below the approved point tolerance

- **WHEN** the observed closest collection and a live candidate have the same type and identifier but their frame components differ by no more than0.000001 points
- **THEN** finite positive frame comparison accepts only differences within that maximum for each component
- **AND** the original ancestry and exactly one matched candidate remain required
- **AND** differences above that maximum, invalid geometry and ambiguous candidates fail
- **AND** the original full outside target, single tap, selected-root checks and shared ten-second closure deadline remain unchanged

#### Scenario: Native shared edges contain floating-point roundoff

- **WHEN** complete native control and viewport edges differ by at most 0.000001 point
- **THEN** point containment and scroll direction may coalesce only the exterior shared edges within that limit
- **AND** raw finite positive geometry, complete raster containment, native hittability and the original eight-movement bound remain required
- **AND** clipping of 0.01 point or one physical pixel remains rejected on every edge

#### Scenario: Lazy restored header and largest landscape selection
- **WHEN** Search restores ordinary Transactions with retained List scroll
- **THEN** the original Menu is revealed within the existing native movement bound before exact existence, uniqueness and hittability checks
- **WHEN** the largest selection action fits the actual unobscured native viewport
- **THEN** invented fixture margins do not prevent bounded native scrolling
- **AND** the complete action remains clear of real native bars and retains every Select and Done state assertion

#### Scenario: A financial token is part of a different amount
- **WHEN** the original Vision observation contains a negative or positive sign absent from the expected money, a foreign currency prefix, an extended number or two occurrences of the expected money
- **THEN** its substring cannot qualify one exact visible monetary value
- **AND** generic native label and date callers, original request accuracy, complete captures and all monetary signs retain their existing requirements

#### Scenario: Absent lazy target during native positioning
- **WHEN** an original root control is not exposed after one bounded native movement
- **THEN** diagnostics record absence without dereferencing that missing element's identifier, label or frame
- **AND** the original remaining movement budget, target, complete-frame and final context assertions remain required

#### Scenario: Native scroll drawer changes the final viewport
- **WHEN** native drag feedback collapses or expands the Search drawer around a reachable original selection control
- **THEN** the fixture measures the coherent final pose after the established slow native gesture and terminal hold before choosing another direction
- **AND** no extra movements, larger timeout, truncated text or incomplete target can qualify it

#### Scenario: Search keyboard occludes inherited lazy content
- **WHEN** minimized landscape Search leaves insufficient native content height for the inherited example banner
- **THEN** the fixture retains the actual occluded pose and all original Search field, keyboard, Menu, exact query and cancellation checks
- **AND** after the original native submit it reveals and verifies that same banner and own-data exit within the existing bound while Search and the exact query remain active
- **WHEN** the original English empty-result caption is below the first native content viewport
- **THEN** the fixture reveals that same caption through bounded scrolling before its exact text check, while preserving the original keyboard visibility assertions, active Search, exact query, Menu and selected root; native scrolling may naturally dismiss the keyboard

#### Scenario: Budget period header is virtualized before a visible fact

- **WHEN** a current native Budget cell inventory starts with period facts whose preceding header has been virtualized away
- **THEN** the fixture reads the complete current inventory once and identifies its actual unique ordered period headers by exact independently generated interval labels
- **AND** leading facts use only the immediately following actual header and must equal the complete ordered suffix of the immediately previous accepted interval, with one to three Spending, Outgoing carry or Remaining rows
- **AND** missing, ambiguous, duplicate, unordered or invalid headers, missing or interposed facts, changed labels or values and invalid interval boundaries fail; repeated amounts never select an interval
- **AND** normal terms and all represented period rows retain exact order and values, and context validation still runs for previously measured rows
- **AND** the original entire-cell viewport guard, unique visible rows, exact per-leaf OCR and contrast, all59 rows/103 leaves/13 intervals, stable bottom,64-step bound, unchanged pan geometry, full unfiltered contrast audit, native chrome and initial/terminal semantic audits remain required

### Requirement: Check: Native menu cancellation and reachability fixtures

Target spec: test-validation

Menu cancellation SHALL use one measured complete 44-point target outside the
actual entire popup presentation viewport and SHALL preserve the original
logical popup owner, item-disappearance, sheet-state and selected-root
assertions. Reachability SHALL use the actual unobscured native viewport with
original finite movement limits.

#### Scenario: Large native fields are outside their lazy viewport

- **WHEN** the selected account is committed but AX5 amount input is below the Form viewport, or Note is under the Save footer
- **THEN** the fixture uses its existing bounded full-control reveal before the original single tap and input
- **AND** it preserves exact input, failed-save recovery, discard, cash and privacy assertions

#### Scenario: Fractional native viewport edge preserves a complete pan target

- **WHEN** the actual root viewport has a fractional edge, including the retained top116.00000000000001
- **THEN** the fixture builds the complete44-point start region directly within the original viewport and derives its gesture center from that region
- **AND** it preserves raw geometry validation, the original distance and endpoint guards, the eight-movement bound and every complete-header assertion without added gesture space

### Requirement: Check: Lazy Analytics content has an independent scroll owner

Target spec: test-validation

Native header fixtures SHALL resolve the actual Analytics List independently of its lazy report card. They SHALL retain the original positive report-card assertion after bounded native materialization, before testing the root Menu and example banner. Post-menu root-context checks SHALL identify the stable selected root container instead of requiring an offscreen lazy child to stay mounted. No report failure, loading state or different caption may substitute for the original accepted report card.

#### Scenario: Largest Russian example opens Analytics in compact height

- **WHEN** the complete original demo journey opens Analytics after its landscape relaunch
- **THEN** its actual List is uniquely identified before the report card is mounted
- **AND** at most eight native content movements reveal the original report-card identity before the unchanged positive existence assertion
- **AND** the same original Menu, current space, Settings command and example banner remain reachable with their existing complete-target bounds and movement limits

### Open tasks
- Enclose all observed text in the measured raster with a fixed two-pixel margin, and qualify geometry boundaries and the complete Budget method through the full phone and iPad gates (the margin code exists; the gates are not recorded).
- Pass the complete card text recognition boundary on the host with the original request configuration (see the fix for host card text recognition).
- Resolve rendered Add content that is missing from native accessibility after presentation; keep the medium detent, exact Cash use and release, populated chooser assertions, full modal audits, and retained input.
- Correct measured outside-menu dismissal and the native viewport fixture causes, correct the fractional root-pan regression at the actual 240 point height, and pass the complete Russian header, chrome, and selection journeys with no retries or removed assertions.
- Resolve the Template amount displacement and the form runtime warnings (five remaining in Cash use and release, Goal assignment, and Investment metadata) through native completion-owner corrections; keep exact input, focus, draft, privacy, review, Save behavior, and the medium Add presentation.
- Correct the Notifications, AX5 amount, clipped Note, retained M5 Cash release, and Investment metadata fixture owners; bind Goal pixels to their amount leaf; keep complete Investment Done captions; qualify slow setup observations with no extra taps and no changed 10-second waits.
- Resolve the iPad M5 Planning popup dismissal from native evidence with its single outside tap and closure assertions unchanged.
- Correct DatePicker-owned reveal gestures with the same twelve-movement cap, accept popup frames that differ by at most 0.000001 point, and integrate current main; then qualify the affected methods and the complete ordinary lanes.

## Connect financial sources through reviewed compiled adapters

The app needs data from banks, brokerages, exchanges and other financial systems. A small stable host contract lets a contributor add a reviewed read-only source adapter without changing ledger rules for each provider. The host registry, read authorization and account binding exist; transport, credentials, sync, ingestion and lifecycle do not.

Decision to keep: Bundle reviewed Swift adapters with an explicit registry; do not load downloaded code or data-only request scripts, and give a connector no writable ledger reference.

### Requirement: Reviewed bundled registration, remote manifests
Target spec: financial-connectors

#### Scenario: No executable remote installation

- **WHEN** a remote manifest requests an unbundled adapter or new executable behavior
- **THEN** the system reports unsupported and installs no executable code

### Requirement: Check: Source disclosure and manual recovery
Target spec: financial-connectors

The system SHALL disclose supported accounts, datasets, history, recipients, fees and prerequisites before access. Unsupported sources SHALL offer existing manual or file recovery.

#### Scenario: Operator backend required offers recovery

- **WHEN** a connector requires an operator server or publisher secret that the supported direct client route cannot protect
- **THEN** the source offers manual or file recovery

### Requirement: Credential protection in transport and storage
Target spec: financial-connectors

Credentials SHALL remain protected and excluded from logs, exports and fixtures. The system MUST use scoped credential handles, Keychain access, the declared browser-code or PKCE flow, and connection-generation checks.

#### Scenario: Unverifiable key scope is disclosed

- **WHEN** the provider has no permission-inspection operation
- **THEN** the system explains the verification limit and requires restricted-key setup

### Requirement: Account binding for ranges and reconnect
Target spec: financial-connectors

The system SHALL ingest only selected source accounts into selected accessible destination accounts and ranges.

#### Scenario: Unselected account in a page

- **WHEN** a page contains data from an account outside the current selection
- **THEN** the data is rejected and is not imported into any account

#### Scenario: Reconnect identity uncertain

- **WHEN** a reconnected source cannot prove the former account identity
- **THEN** the system requests reviewed mapping and preserves accepted history

### Requirement: Reviewed transport and recipients
Target spec: financial-connectors

The system MUST restrict authenticated requests and redirects to the reviewed origin policy. Source access SHALL NOT imply permission to share finance data with AI, cloud, diagnostics or Shortcuts recipients.

#### Scenario: Cross-origin credential redirect

- **WHEN** a provider request redirects outside the allowed credential origin policy
- **THEN** no credential is sent to the new origin and the request fails visibly

#### Scenario: Recipient changes

- **WHEN** an adapter requires a new intermediary or broader data scope
- **THEN** access waits for reviewed disclosure and authorization rather than silently expanding

### Requirement: Local stop and truthful revocation of an active connection
Target spec: financial-connectors

Pause or disconnect MUST stop new ingestion and invalidate in-flight acceptance. Disconnect SHALL remove local credentials and report supported remote revocation outcomes accurately. Accepted records SHALL remain unless deletion is separately selected.

#### Scenario: Late response after disconnect

- **WHEN** an earlier run returns after disconnect
- **THEN** the response cannot stage or commit data or restart the connection

#### Scenario: Remote revocation fails

- **WHEN** local credential removal succeeds but remote revocation fails
- **THEN** local access remains stopped and remote revocation is shown as unconfirmed

### Requirement: Check: Second independent adapter
Target spec: financial-connectors

The contributor contract SHALL let an independent source adapter supply manifest, normalization, source-specific tests and registration without changing ledger rules or generic sync for that provider.

#### Scenario: Add a second independent adapter

- **WHEN** a contributor adds a second source using the current shared contract
- **THEN** only adapter source, manifest, source tests, registration and required build wiring need source-specific edits

### Requirement: Controlled connector disable with history
Target spec: financial-connectors

A disabled connector MUST start no requests and accept no late ingestion. Its state SHALL explain coverage and recovery while preserving accepted records. An app update MUST NOT silently expand authorization.

#### Scenario: Adapter disabled with history

- **WHEN** an adapter becomes disabled while accepted history exists
- **THEN** history remains available and new access is blocked with an explained state

### Requirement: Exact scoped source evidence
Target spec: source-ingestion

Imported evidence MUST preserve exact amounts, units, scoped source identity, state, time precision and provenance. Unknown or invalid fields SHALL remain explicit; binary floating-point loss or guessed financial values SHALL NOT be accepted.

#### Scenario: Invalid monetary precision

- **WHEN** a source amount cannot be represented under its declared unit precision
- **THEN** the item is failed or explicitly partial and no guessed amount is committed

#### Scenario: Date-only source event

- **WHEN** a source supplies only a booking date
- **THEN** the evidence retains date-only precision and does not invent a precise time

### Requirement: Distinct balances and coverage
Target spec: source-ingestion

The system SHALL preserve source balance basis, timestamp and history coverage. An available balance SHALL NOT replace a ledger balance, and a position snapshot SHALL NOT be presented as complete activity history.

#### Scenario: Only available balance supplied

- **WHEN** a source supplies an available balance but no ledger balance
- **THEN** the result is labeled available and ledger balance remains unavailable

#### Scenario: Older history inaccessible

- **WHEN** the requested period exceeds source history limits
- **THEN** the missing period is shown as a coverage gap rather than successful complete history

### Requirement: Durable page progress
Target spec: source-ingestion

The system MUST persist staged page evidence and its accepted checkpoint consistently before advancing. Partial failures SHALL retain explicit coverage and recover without skipping unpersisted items or erasing accepted records.

#### Scenario: Checkpoint save fails

- **WHEN** the page/checkpoint persistence boundary fails
- **THEN** the run does not advance past that page and reports a recoverable failure

#### Scenario: Cursor expires

- **WHEN** a stored source cursor is no longer accepted
- **THEN** a bounded rescan uses normal identity reconciliation and does not delete history

#### Scenario: Malformed item in page

- **WHEN** a page includes an item that cannot be normalized
- **THEN** the run reports failed or partial coverage and does not silently mark the page complete

### Requirement: Replay and correction review
Target spec: source-ingestion

The system MUST reconcile repeated source IDs and revisions without unexplained duplicates. Explicit source changes SHALL preserve user edits and revision evidence. Uncertain cross-source links MUST be reviewed, and absent items SHALL NOT imply deletion without source evidence.

#### Scenario: Same page repeated

- **WHEN** a persisted page is returned again with the same scoped IDs and revisions
- **THEN** the same intended source records are retained without extra financial effects

#### Scenario: Equal purchases distinct

- **WHEN** two records have equal amounts without reliable shared identity
- **THEN** they remain distinct unless a reviewed match establishes linkage

#### Scenario: Pending record settles

- **WHEN** the source proves a pending-to-booked linkage and changes the amount
- **THEN** one intended payment retains the updated source evidence and conflicting user corrections receive review

#### Scenario: Record absent from partial page

- **WHEN** an accepted source item is not present in a later incomplete result
- **THEN** accepted history is not deleted

### Requirement: Linked asset activity
Target spec: source-ingestion

Exchange evidence MUST distinguish orders, fills, transfers, fees and holdings. It SHALL preserve exact quantity and source/network asset identity. Linked trade legs MUST use existing financial owners without duplicate cash effects; missing prices and unsupported activity SHALL remain explicit.

#### Scenario: Trade has third-asset fee

- **WHEN** a fill uses base/quote assets and a fee in a third asset
- **THEN** all supported quantities and the fee asset remain traceable without counting the cash movement twice

#### Scenario: Ticker ambiguous or price absent

- **WHEN** two assets share a ticker or an asset has no eligible price
- **THEN** identity is not collapsed by ticker and missing valuation is shown as unvalued

#### Scenario: Unsupported derivative returned

- **WHEN** a source returns an unsupported derivative event
- **THEN** the event is visible as unsupported and is not converted to a guessed ordinary expense

### Requirement: Bounded refresh and observable health
Target spec: source-ingestion

The system SHALL honor source limits, cancellation and connection generation. Refresh status MUST distinguish persisted progress, complete coverage, expired access, partial failure and unknown outcome. Background refresh SHALL NOT promise exact timing or continuous delivery.

#### Scenario: Disconnect during sync

- **WHEN** connection generation changes while a page is being fetched
- **THEN** the stale run cannot stage or commit the returned data

#### Scenario: Rate limit interrupts refresh

- **WHEN** the source rate-limits a paged read
- **THEN** accepted history remains and recovery follows bounded source-aware retry

#### Scenario: Request succeeds but import incomplete

- **WHEN** a network request succeeds while staging or later pages fail
- **THEN** freshness and coverage do not claim complete successful ingestion

### Requirement: Source-defined atomic change batches
Target spec: source-ingestion

The system MUST distinguish durable page progress from a final source batch cursor where the feed requires atomic multi-page acceptance. It SHALL restart mutated pagination from the declared batch boundary and reconcile cross-page replacements before publishing financial effects.

#### Scenario: Pagination mutates within a change batch

- **WHEN** the source requires restarting a change batch during pagination
- **THEN** the final cursor does not advance and recovery restarts from the declared batch boundary without duplicate financial effects

#### Scenario: Pending replacement spans pages

- **WHEN** a linked pending removal and booked addition arrive on different pages of an atomic source batch
- **THEN** incomplete pages do not publish duplicate replacement effects and the complete accepted batch reconciles one intended payment

### Open tasks
- Record the first synthetic host slice with exact scenario IDs, public service boundaries and module placement, so that it needs no personal accounts or backend.
- Specify the account, import and persistence prerequisites (F-005, F-007, F-022, F-024) and verify that no connector can claim a ledger save before they exist.
- Document the manifest and registration API with its evidence level.
- Implement normalized source values (exact decimal amount, unit, sign, source and account identity, date-only values, balance basis, unknown fields) and document the typed evidence and unsupported-state semantics.
- Implement scoped credential handles, Keychain access, the declared browser-code and PKCE flow, approved origins, and rotating refresh credentials with per-key request ordering under concurrent reads. Document scopes, credential accessibility, recipients and retention, and review the privacy manifest and usage descriptions.
- Implement account discovery and reviewed binding through existing account owners, plus the UI flow for scope disclosure, authorization cancellation, account mapping and denied access.
- Implement the sync coordinator: bounded paging, durable page and checkpoint transitions, source-aware retry, cursor expiry, rate limits, atomic multi-page batches and provider cursor restart. Document backfill, lookback, coverage, and manual versus best-effort background refresh.
- Implement identity and revision matching, reviewed uncertain linkage, and the UI recovery flow for partial import, conflicting corrections and reconnect.
- Implement exchange datasets (trade, cash, fee and transfer legs, network asset identity) after the trade and cash owners exist, and document supported datasets and fee semantics.
- Implement connection lifecycle (pause, unlink, credential removal, generation invalidation, disabled adapter, separate deletion) and UI for stale, partial and failed health, reconnect and disconnect; document retention and provider-side recovery.

## Fix host card text recognition without image export

The modern host OCR migration passed only with image export enabled, so it was withdrawn and the original host card tests were restored. The normal host Vision failure (Vision error e5rt13 in the narrow-card test) is not resolved and no root cause is proved.

### Requirement: Host card recognition passes without image export

Target spec: test-validation

Host card checks SHALL pass in the normal run with image export unset. A pass that needs image export SHALL NOT count as host acceptance. The fix SHALL keep the original public boundary: the narrow-card test and the ten render fixtures with all their assertions, with no retry, fallback, alternate backend, substituted text, or skipped test.

#### Scenario: Optional export is not normal host acceptance

- **WHEN** filtered checks pass with image export enabled but normal no-export checks fail
- **THEN** the evidence identifies the conditional pass and retains the normal failure
- **AND** the host recognition fix remains open

#### Scenario: Normal run recognizes the narrow card

- **WHEN** the narrow-card test runs with image export unset
- **THEN** recognition completes and the original whole-sentence, exact amount, and relative-height assertions pass

### Open tasks
- Find the cause of the normal no-export host Vision failure and fix it through the unchanged card assertions.
- Run the normal no-export complete check, the coverage gate, and the full analysis after the fix.

## Find why the Budget contrast journey stops at native Done readiness

The phone Budget contrast journey stops at native Done readiness before it reaches contrast, and the retained log cannot show why the wait failed. Bounded waiter and query timing diagnostics now exist in the UI-test helper; the cause is not yet known.

### Open tasks
- Review the waiter and timing evidence from a real run of the original phone Budget contrast journey, address any confirmed cause, and pass that journey under its approved contract with the ten-second deadline, every native readiness predicate and the single standard activation unchanged. Keep each original failure on the record.

## Verify one-shot sheet focus return

After Add or Settings closes, the shell returns accessibility focus to the control that opened it, one time and only for the exact presentation. The model code is in place; its verification is open.

### Open tasks
- Run the model boundary regressions for the one-shot sheet focus request (unique request identity, consume-once claim, invalidation on navigation and presentation) and the scoped format and lint checks.
- Run the installed Add and Settings journeys that check focus return to the exact origin control, with the original 10-second focus waits and no weaker assertion.
- Run lint, the package and tool tests that cover this change, and only the affected UI test classes on one dedicated Simulator.

## Complete manual numeric entry on iPad

Manual entry on iPad could leave a numeric popover above the keyboard that blocked the Done action. The code now uses the numbers-and-punctuation keyboard and one Done action; the original journey is not yet recorded as passing.

### Open tasks
- Run the journey that types the raw amount `12.`, activates Done once, keeps editing, and discards explicitly, on iPad and phone, and pass the phone and iPad save, draft, correction and privacy regressions plus the repository and compiler checks.

## Complete investment input without invalid-frame warnings

New investment holding and Edit investment opening reported invalid-frame runtime warnings from their keyboard toolbar hosts. Done now lives in native bars and the footer, but the unchanged failure journeys are not yet recorded as passing on the final source.

### Open tasks
- Review the separate candidate that groups the native toolbar actions with a fixed toolbar spacer, and apply it only if the unchanged journeys still show clipped or overlapping action targets. Keep labels, fonts and handlers unchanged.
- Run lint, the covering package or tool tests, and only the affected UI test classes on one dedicated Simulator, and pass the original investment-opening failure journey with an empty SDK runtime-warning array.

## Show investment opening save feedback next to Save

After Save, the retained investment opening review did not show visible failure feedback, because the status sat after many reviewed facts while Save stayed fixed. The status now sits above Save for ordinary text sizes.

### Requirement: Check: Unsupported opening status above Save
Target spec: capital-life-models

#### Scenario: Unsupported status

- **WHEN** the existing form state identifies an unsupported opening correction
- **THEN** its same original status appears once above the unchanged original action
- **AND** unsupported eligibility, Review again, original facts, privacy and original command identity remain unchanged

### Requirement: Check: Save feedback at the largest text size keeps status and Save in the clear viewport
Target spec: capital-life-models

#### Scenario: The same retained review at largest English text

- **WHEN** the complete same public journey runs with the existing largest accessibility text argument
- **THEN** the status wraps without clipping and the complete status and Save remain in the actual clear viewport
- **AND** every original exact-value, retained-review, reconfirmation and relaunch assertion remains enforced

### Open tasks
- Inspect the original post-Save hierarchy and pixels of the retained-opening save-failure journey, and confirm the outcome is a known failure and not an unknown or already acknowledged save.
- Run the strengthened failure and relaunch journey on ordinary and largest text sizes, and pass it with the status fully visible above Save without test scrolling. The largest-text run failed earlier because the quantity input was behind the footer and the keyboard did not appear; fix only that setup arrangement.
- Move the unsupported-opening status above Save if that placement is still wanted (today it stays in the form).

## Complete Trip and Work insight input on Overview without warnings

The Trip and Work insight editors on Overview reported invalid frame dimensions from their six private fields, each with its own keyboard toolbar host. The editors now own focus and one parent Done; the native journeys that qualify the change are not yet all passing.

### Requirement: Check: Trip record actions use a fully visible picker-owned control
Target spec: service-models

The Trip record picker SHALL expose each record action as one native switch that a user can see and hit completely before activation.

#### Scenario: Trip record switch is fully visible

- **WHEN** the original Trip journey selects the Expense EUR 702.00 record or checks the reopened Income EUR 2,200.00 record
- **THEN** one app window owns one identified picker list, one existing records bar, one matching record cell and one uniquely identified native switch with its complete original label and value
- **AND** the whole-row native switch is the control, its single unlabeled native switch is visible inside the cell, and the cell is at least 44 by 44 points
- **AND** the entire record and control are inside the picker viewport below its bar and the control is hittable before the original activation
- **AND** at most four slow native list pans reveal the record, each pan keeping the same app process, owners, labels, identifiers, values and fixed window, picker and bar frames
- **AND** the caller still uses one original tap and the original amount, privacy, save and relaunch assertions

### Open tasks
- Pass all four original current-source native journeys (Trip and Work, ordinary and largest text) with the one-physical-pixel local discovery rule, and keep the original warning, lifecycle, financial and privacy checks.
- Replace the padded-toggle grouping candidate with a whole-row native toggle in the Trip record picker: check its one unlabeled native switch inside the cell instead of a contained-frame inequality, then prove the switch identity, label and value, the 44-point cell bounds, the switch visibility, the original selection, and the original full-journey audits and financial facts. Today the largest-text picker row is a vertical stack with a separate toggle.
- Run lint, the covering package or tool tests, and only the affected UI test classes on one dedicated Simulator.

## Pass the full Light system contrast audit of the Budget detail

Native Budget and Goal detail text needs the DESIGN contrast roles, and the Budget bottom edge must not let financial glyphs bleed through the tab controls. The visual fixes and the Dark conditional audit exist, but the original Light full system contrast audit with every issue unhandled is still red on an occluded accessibility leaf on the phone.

### Requirement: Full Budget system contrast qualification

Target spec: planning-models

The original Light Budget contrast method SHALL pass its full system audit with every issue unhandled and the original pixel floors unchanged.

#### Scenario: Full Budget system contrast qualification

- **WHEN** the original Light Budget contrast method reaches its full system audit after the original amount, caption and date checks
- **THEN** the original full audit SHALL pass with every issue unhandled and the original pixel floors unchanged
- **AND** no conditional financial or Edit admission applies to that original Light method
- **AND** a passing glyph measurement or native edge visual check alone does not complete this qualification
- **AND** the first stable full-audit pose is chosen only by complete actual physical-window and native-content leaf geometry, keeping the original selected period and centered header rather than choosing by audit results
- **AND** the exact original amount and complete caption are measured before the audit and again after returning to the original opening rows, with their original 4.5 floor unchanged
- **AND** outbound and return positioning share at most ten original native pans with full 44-point start and end regions, and the original opening confirmation, complete financial text traversal and unfiltered semantic audits remain required

### Open tasks
- Make the original Light full unfiltered Budget contrast audit pass on the merged Xcode 27.1 SDK, with the original native pixel boundary, and keep the original pixel floors.
- Keep the separate unchanged Main Dark conditional journey and the exact M5 Edit proof passing on the merged source, and retain the exact Goal spoken and visible checks.
- Run lint, the package or tool tests that cover this change, and only the affected UI test classes on one dedicated Simulator.

## Qualify the full-screen Settings against the largest-text audit

At the largest text size the English Settings accessibility audit reports potentially inaccessible text on the 13-inch iPad, and no element identifies the cause. Settings is now a native full-screen cover; the audit result on that host is not qualified.

Decision to keep: Do not wrap the Settings form in an inset-grouped List and do not hide the underlying tab root from accessibility to lower the audit count; both were tried, and neither cleared the audit, so they stay withdrawn.

### Open tasks
- Run the complete original Add, Settings, More and Space audit methods on the 13-inch iPad at the largest text size in English and Russian with the full-screen Settings host. Keep every audit type and every finding unhandled, and keep the original screenshots and accessibility trees.
- Run the original phone audits and the complete privacy profile on the full-screen Settings host, and check Close, root and stack return, nested Back, and focus.
- Correct the retained Add focus failure, and qualify the correction with its own audit; a Settings audit or a privacy pass does not close it.
- Run lint, the package and tool tests that cover this change, and only the affected UI test classes on one dedicated Simulator.

## Finish the stability audit verification

The stability audit found paths that can lose parts of a cloud copy, prevent recovery, or leave the app in an incorrect state. The fixes are in code; three verification groups remain open.

### Open tasks
- Verify app lock, presentation, split editing, capture, notification, and task lifetimes with package tests and iOS Simulator tests.
- Verify agent access, pending history review, book selection, and CLI input with package tests and the desktop runner in an interactive macOS session.
- Verify the AI stream and budget paths and the backup and provider error paths with the affected package tests. Verify StoreKit with the local StoreKit configuration on the Simulator.
- Run the live iCloud check for device removal with signed test clients that have independent stores and device identities (owned by the device removal work).

## Gate merges to main with one required check

On 2026-12-09, `main` became red five times in one day because no check was required before a merge, each merge cancelled the `main` run of the merge before it, and no pull request check compiled the iOS app. The workflow now has the `Merge gate` job and the iOS compile job. The repository ruleset is a setting that the owner applies, and the runs that prove the gate are not yet checked.

### Open tasks
- Check that a pull request run shows `Merge gate` and `Build the iOS app` with results, and note the added runner minutes.
- Check that after a merge, a push to `main` is not cancelled by the next merge.
- Make `Merge gate` the one required status check in the ruleset of `main` (owner action), then check with one test pull request that it cannot merge before `Merge gate` passes.

## Native subscription comparison with the last 12 months

The native charts work covers the chart forms of DESIGN.md section 5. One part is open: the comparison of the planned subscription months with the recorded months, because the ledger persists no links between subscription charges and recorded actuals.

### Requirement: Subscription comparison with the last 12 months

Target spec: native-charts

When the ledger records the actual charges linked to subscriptions, the Subscription costs page SHALL show a comparison of the next 12 planned months with the last 12 recorded months as cumulative lines, the recorded line thin, solid, and neutral and the planned line heavier, dashed, in the tint with an end dot. The comparison SHALL be absent when no linked recorded charge exists in the last 12 months.

#### Scenario: No recorded history

- **WHEN** no linked recorded subscription charge exists in the last 12 months
- **THEN** the comparison view is absent and the other views stay

### Requirement: Recorded months in the subscription comparison

Target spec: native-charts

A recorded month before the first accepted record of the book SHALL be unavailable and leave a gap, the current month SHALL be marked as in progress, and the headline difference with its whole percent SHALL show only when all 12 recorded months are available.

#### Scenario: Incomplete recorded history

- **WHEN** the book's first accepted record is in March and today is in September
- **THEN** the recorded line starts in March, the months before it are gaps, the legend says that the earlier months are unavailable, and no difference or percent shows

### Open tasks
- Persist a collection of links between subscription charges and recorded actual records in the ledger, then build the recorded series of the comparison from it.
- Add the comparison view to the Subscription costs page with projection tests and previews.
- Run lint, the package or tool tests that cover the charts, and the affected UI test classes on one dedicated Simulator.
- Open owner questions that keep two parts out: the even-pace basis for the budget pace line and tick (needs a domain definition), and a stored subscription type for the months-by-type view. The Transactions day-total bar is also out, because the native list has no day headers.

## Close the open first-release native gaps

An audit of the native app against the retired HTML mockups left 64 open gap rows, and the owner decision of 2026-11-11 puts the open rows into the first release except the exceptions that `docs/product-decisions.md` names. The state of each row below is the audit state of 2026-11-10 (partly refreshed on 2026-11-15 and 2026-12-06): check the current code before work on a row, because later work can have closed it. Rows CA-7, AN-15 and AN-16 are done and are not listed.

### Open tasks
- Implement or defer each row of the first group: OV-8, OV-18, OV-34 (Add chooser groups, export entry points, goal tile foot and Reached state).
- Implement or defer AN-10, AN-12, AN-13 (purchase and plan integration, Buy now path, entry points).
- Implement or defer AN-19 (the pay basis and fix actions of the purchase check lines).
- Implement or defer AN-17, AN-22, AN-29 (system surfaces and notifications).
- Implement or defer AN-18, AN-20, AN-21, AN-23, AN-24, AN-25, AN-27, AN-28 (effects, waits, patterns, commitments).
- Implement or defer AN-30, AN-32 (month story and equivalents).
- Implement or defer SE-10 to SE-16 and SE-38 (sync, backup, restore, storage full).
- Implement or defer SE-7, SE-19, SE-20, SE-21, SE-23 (automation and connections).
- Implement or defer SE-27 to SE-32, SE-36, SE-37 (setup, spaces, menus, Help, appearance, rows, author).
- Implement or defer SY-6, SY-16, SY-24, SY-25, SY-27, SY-28, SY-29, SY-35, SY-36 (glyphs, tracks, bars, motion, proposals).
- Implement or defer SY-15, SY-30 (iPad sheets and sidebar).
- Implement or defer SY-17 to SY-23, SY-33, SY-34 (notifications, Siri, trip cover, Live Activity, hidden snapshot).
- Implement each row in its own bounded change with its spec text and tests, or record an owner deferral with its date next to the row key.

### Row requirements

Each row below states its requirement. A row that the audit marks as a proposal stays a proposal; `DESIGN.md` and `docs/design/spec/` keep authority over this text.

### Group: Overview, records, entry, capture and import

#### OV-8 Add chooser groups

- The Add chooser has these groups beside Manual, With AI, Drafts, and Repeat recent: Templates, Plan ahead, Import a bank file, and All drafts.
- Templates: a template is usable from the chooser, from Settings > Templates > Use now, and Duplicate is on the record menu, the row menu, and a swipe.
- Plan ahead holds the budget entry, named by state: "Edit budget" when the space has a budget, "Set a budget" (RU «Задать бюджет») when it has none. It opens the existing edit or create sheet. A read-only space does not show it. The budget entry is first in the group. (Planning row 22 implemented the Plan ahead group on 2026-11-11; check the budget entry.)
- Import a bank file: one command name, "Import a bank file" (RU «Импортировать файл банка»), in the Transactions More menu, the Settings data row, the Overview and Transactions capsule, the Add chooser file row, and the sheet title. Rows state no file format. Only the Files step footer lists the formats: CSV, TSV, TXT, XLS, XLSX, OFX, QFX, QIF. PDF is not offered. The run reads the file, maps columns, plans new accounts, reviews rows, then shows "Import {k} records (and create {a} accounts)" and Undo import.

#### OV-18 Export entry points

- Export records is in Transactions More, and it exports the filtered records.
- Export report is in Analytics More, and it opens the export level with the scope "This report".
- The Settings export stays.

#### OV-34 Goal tile foot and Reached state

- The goal tile shows the saved amount as the figure ("EUR 3,000.00"), "of EUR 5,000.00" under it, the ring, and "EUR 2,000.00 to go" right under the figure. The foot reads "Next EUR 250.00 on 1 Oct", at the bottom like the feet of the Week and Liabilities tiles. No separate Target figure.
- Reached: the ring closes, the percent stays exact (104% at EUR 5,200.00), "to go" becomes "Reached" with a check symbol, and the foot is absent.


### Group: Analytics and purchase decisions

#### AN-10 Purchase and plan integration

- Skip or Buy now on a check creates a purchase plan that carries the decision.
- The Plans view has a Waiting group. A plan page with a wait shows a "Wait" group ("Wait ended" after a decision) with Started, "Wait until" ("Planned end" after a decision), Timezone, Waiting period (in days), and "Desire at start" ("{n} of 5" or "No rating").
- The plan page has a "Purchase decision" row, and Check, Decide, Extend, and Buy actions. A decided plan offers Move to goal and Buy now after Skip, and Reopen while the outcome is not Buy and no goal move exists.
- A record that matches a decision shows a "Purchase decision" row; a pending match shows "Review match".
- F-262: "Not spent" and moved figures stay separate. A later bought link removes only the skip estimate.

#### AN-12 Buy now path

- Buy now and Decide now first show match candidates, then an explicit match review. Add new opens the existing Expense form, filled from the check.
- A saved new expense has a separate match card on its record page. A match creates one plan-actual link and shows the variance of the actual against the last price.
- From the decide sheet: candidates, or "Bought, no record yet", and Add new.

#### AN-13 Check a purchase entry points

- "Check a purchase" opens from: Add > Plan ahead; the Plans empty state and the Plans menu; the plan page ("Purchase decision"); the Share sheet with the item name and link; and the Purchase decisions hub.
- The check holds a transient item, exact price and currency, category, link or note, repeat, and financing fields. Buy now, Wait, and Skip are equal actions. No Wait below the first tier. A check or a dismissal writes no plan and no actual.

#### AN-17 Check a purchase App Intent

- Purchase decisions > "Shortcuts and Wallet" > Check a purchase, through Shortcuts and Siri, plus an "App is opened" setup guide.
- Missing fields stay missing. The snippet is read-only. Every choice opens a confirmation step; Cancel writes nothing. The person builds the automation. A locked or hidden snippet shows generic text.

#### AN-18 Goal delay line

- Source stays: `docs/purchase-decisions/calculation-rules.md` lines 34-37 and `screen.md` (Effect). No mockup-only content.

#### AN-19 Pay basis and fix actions

- Source stays: `calculation-rules.md` lines 40-44, `screen.md` (Unavailable line), and spec/07 (2026-10-15). No mockup-only content.

#### AN-20 Wait by price editor

- Settings > This space > Spending commitments holds wait thresholds, weekly and monthly category caps, a fixed 48-hour delay before a looser rule takes effect, cancellation, stricter edits that apply at once, and the Wait by price rules of each space (owner decision 2026-10-16).
- Effective rules show in checks. Rules never block entry.
- The counts, the Waiting list, the reviews, the patterns, and the wait tiers come from the open space only.

#### AN-21 Planning Waiting block and outcomes

- Planning has a Waiting block after the goal block with the rows "Waiting" and "Purchase decisions", then the outcomes ("Not spent", "Moved to goals"). A shared space shows "Purchase decisions" and the outcomes.
- The Waiting page lists each waiting plan with its price and "{state} · {end}". Empty: "Nothing is waiting. Check a purchase before you buy."
- The hub has a state line, the outcomes, "Check a purchase" (writers only), and "Waiting" with its count.

#### AN-22 Notification routing

- Source stays: `screen.md` (Entry points). No mockup-only content.

#### AN-23 Patterns links and Insight card

- Purchase patterns groups by category, payee, weekday, local time band, and days after income. Each group links to its records. Below five answers there is no rate. Small purchases show the count and the net total of the month, with no savings projection. Local grouping works without AI.

#### AN-24 Similar purchases and cap crossing

- A cap crossing names actual or forecast and links its records.

#### AN-25 Allowance line

- Source stays: `calculation-rules.md` lines 28-31. No mockup-only content.

#### AN-27 Check form link and reasons

- A wait has a start and an extend, a local start and end, the retained tier and time zone, an optional 1 to 5 desire rating ("Desire rating · optional"), "Reasons · optional", and "Reflection · optional". Ready stays ready until a decision.
- Example: a 240.00 wait that starts on 22 Oct 19:30 ends on 29 Oct 19:30 in Europe/Berlin.

#### AN-28 Commitments and challenge page

- Spending commitments sit under Settings > This space (see AN-20).
- Planning > Spending challenges: an editable period, a category, payee, or tag scope, and a zero or stated allowance. Confirmed actuals and refunds set the spending. State order: Over, then Unknown, then On track. Day states and source records are visible. Wallet and capture drafts stay unknown until review. No badge, no check-in savings, no celebration.

#### AN-29 Wallet tap feedback

- Shortcuts and Wallet > Wallet tap feedback > Capture review. A synthetic event identity deduplicates repeated triggers. Declined stays an unconfirmed draft; a rejection changes no total. A timeout creates no draft and no feedback. Confirm opens the existing Expense review and posts only on Save.

#### AN-30 Month story

- The story shows a coverage proof: a fact bar of the days the records cover, labeled with the days and the month length, with the first and last day of the month at its ends.
- "Source records" group: Income, Expense, and Difference for the month; the largest category with "{share} · Share of expense · largest category" (opens that category's records); "Week with the most expense" with its dates and amount; "Days covered" with the record count and days left; and "Cash flow" for the covered days (opens the Cash flow report).
- A rate gap replaces the whole story with one line.

#### AN-32 Saving-time and repeated-cost equivalents

- Source stays: `docs/insights/README.md` (fact table, F-145 and F-146). No mockup-only content.

### Group: Settings, connections and services

#### SE-7 Automation features F-223 to F-237

Each line is one feature of the Shortcuts and Siri hub.

- F-223: selected capture JSON rows carry distinct source row IDs. A manual batch is atomic. A selected import subset is atomic and keeps the unresolved rows. The same app operation replays its result; distinct identical purchases stay separate.
- F-224: guided action graph; review of source, trigger, processing, recipient, time zone, and recording policy; a validator that writes nothing; local active, paused, archive, Trash, and restore states; system setup that the person reports; observed invocation health.
- F-225: message and email source setup; review of supplied rows and their classification. A balance is not an expense; an invoice is an unpaid draft; ambiguous or model input goes to review. No inbox or bank feed is read.
- F-226: selected text, image, or screenshot trigger setup with editable supplied capture rows. Non-financial content is ignored. The existing capture stays the manual alternative. No OCR, screenshot trigger, or source-app identification is claimed.
- F-227: an opaque checkpoint reference; a reset keeps app-owned command receipts. Templates omit personal names, books, accounts, private input, checkpoints, and credentials.
- F-228: an imported profile is inactive and unbound. An explicit local rebind and a new test come before activation. Overlapping current profiles are candidates, with the steps to turn off system triggers.
- F-229: a shortcut name that the person selects; launcher request and completion stay unknown apart; a review state for iOS 27; the app-owned quick entry as the alternative. No inspection of the shortcut graph.
- F-230: review controls for foreground or background, authentication, protected data, and the approved target. Reviewed writes wait for the foreground. Unattended writes need an active reviewed policy. An unlock denial or an access change gives no private output and no write.
- F-231: cancel before commit; a failed save keeps the input; an unknown response resolves against the original receipt; replay; a version-checked local inverse to Trash. Later edits block undo. No outside payment is reversed.
- F-232: a repeated result has no ledger effect. Confirmation checks the payload, profile, entity, access, and source revisions again. Hidden review masks amounts.
- F-233: intelligent workflow with processing and recipient selection, a separate model disclosure, and review of a supplied generated draft. "Prepare AI review" enters the existing AI flow. App rules do not approve an external model or its transcript.
- F-234: time, NFC, location, app, and keyboard templates carry the captured time zone and a manual equivalent. Context creates no payment.
- F-235: new, find, and edit plan; category, goal, and plan funding; contributions; due and payment matching; and purchase check use the existing commands. Navigation does not pay, reserve cash, or create an expense.
- F-236: report text or CSV, or a retained statistical fact, with an explicit book, period, and fields, the original-currency basis, coverage and provenance, and an exact disclosure preview. Output creation and delivery have different identities. An unknown delivery resolves before a retry. Cancel or expiry clears temporary content; external copies stay.
- F-237: a reviewed named Run or Edit URL with encoded components, a default with no input, and a separate bounded text disclosure. Success is unverified workflow output; cancel, error, missing, and unknown stay recoverable. Returned text cannot choose accounts or claim a ledger save.

#### SE-10 Sync delivery and recovery detail (F-073)

- Sync and backup > "Delivery and recovery": the book, the sync state ("Opted in" or "Local only"), the key state ("Current key available" or "Waiting for a valid key"), and one row for each queued operation.
- Upload acknowledgement and device acknowledgement are separate states. Before a retry of an unknown result, the app checks the original upload: "Original upload acknowledged. No new write." or "No acknowledgement found. Retry the same operation."
- States: storage full; deferred in background or Low Power Mode; account, protected data, or key not available ("Protected data unavailable"); stale access; competing revisions; a device that is not authorized ("Authorize this device before delivery.").
- "Review sync enrollment" states the book, the cloud contents ("Encrypted financial contents and attachments; minimal transport metadata"), the recipients ("Authorized devices and current book members"), and recovery.
- A transfer, a split group, and a deletion marker travel as one complete operation. A repeated receipt cannot create a second financial effect.

#### SE-11 Sync conflict choice

- Status "1 change needs review", with each version as a row: "You" and the other member, each with its value and the value and time it changed from.
- Actions under "Choose a version": "Keep my change" and "Keep {name}'s change". The result names what was kept ("You kept {name}'s change. {record} updated.").
- Footer: "Financial data syncs end-to-end encrypted. Local records stay usable offline."

#### SE-12 Device list and Remove device

- A "Devices" group: "This iPhone" with "Current", and each other device with its last sync date.
- "Remove {device}" is a destructive row. It asks first and states the revocation. After removal the footer reads "The iPad was removed. It can no longer open the synced data."
- Devices, recovery, and backup stay reachable when sync is off.

#### SE-13 Sync state on each root

- When sync is offline or has a conflict, each root shows one status line at the top of the lead with one button to the sync page: "1 change needs review" with "Review", or "Offline · 1 change waits on this iPhone" (count form for more), or "Offline · Changes sync when the connection returns", with "Details".
- The line has no amounts, so hidden mode needs no change. The setup and lock covers hide it. A queue counts the changes of its own space.

#### SE-14 Background sync

- Sync runs from a push or subscription trigger in the background, and defers in background or Low Power Mode (F-073).

#### SE-15 Automatic backup

- A "Backup" group: "Encrypted backup" with the last backup date ("Backed up just now" after a run), and "Automatic backup", off by default, with "Off · would run every night at 03:00" or "Every night at 03:00".

#### SE-16 Replace-current restore

- F-074: a backup holds the selected authorized books, all current record families, drafts, settings, and attachments, with explicit runtime exclusions. A local snapshot and external delivery are separate.
- Restore to a new private book is the default. Replace is owner-only, behind an ask, and keeps the current data in a recovery copy.
- Format, shape, key, coverage, and attachment errors fail before any change. An interrupted commit rolls back. An unknown committed restore resolves its original operation.

#### SE-19 User-owned file sync (F-115, Planned)

- A named storage account and file; the contents, recipient, and key consequences; separate device authorization; upload and a deduplicated, validated device receipt.
- A missing, damaged, or conflicting file, key loss, expired or revoked access, and disconnect keep the local data. A conflict selects a reviewed current file or restores the remote snapshot into a separate private book. No routine retry deletes a remote file.

#### SE-20 Personal data API (F-094)

- Connections > Personal data API: a scoped named grant with rights, expiry, limit, and a foreground request. The grant handle shows once.
- Read records uses current-book pagination and opaque versions. Expense, Income, Transfer, and Refund creation, simple updates, paired transfer correction, and reviewed deletion use the existing commands.
- Replay returns the accepted result. A reused identity with different values, a stale version, expiry, revocation, role loss, or a limit changes no record.
- Needs a local interface decision before work starts.

#### SE-21 Spreadsheet destinations

- Connections > Spreadsheet destinations: authorize export separately, choose the destination, period, category, fields, and optional transaction, income, expense, and chart sheets, review, then deliver.
- The selected snapshot gives the exact rows and totals. A partial copy holds only delivered rows; a retry extends one stable copy. An unknown result checks the original identity first; no blind retry. Revocation stops new delivery and keeps external copies. Export publishes no link and invites no one.

#### SE-23 Capture rows under Connections

- Connections has the groups Accounts ("No connected accounts", "Add a connection", footer "A connection is read-only. It needs a supported provider in your country."), Capture ("Apple Pay", "Bank notifications", "Share sheet", each On or Off), and Automation ("Shortcuts and Siri", "Personal data API" with "No tokens").
- Footer of the page: "Records come from entry, import, and capture."

#### SE-27 Setup flow

- First-launch setup is three full-screen steps, each with a docked Button and its reason.
- Common currencies EUR, GEL, RUB, and USD, with nothing selected. Create turns off at the first tap. A failed save keeps the entries.
- Open question in the audit: confirm that the first run starts in example data with "Start with my data".

#### SE-28 Space menu with every space

- The space menu lists every stored space, with a check on the current one, then New space and Join with an invitation, then Settings. The change that makes spaces persist owns the switcher and its reset policy.
- New space: a sheet with Cancel and Create. Create turns off at the first tap. An empty name shows an error.
- Join: a link field with a preview. A link that is empty, not a Veyrandi link, expired, revoked, or already joined shows an alert above the field and changes nothing.

#### SE-29 Rename space

- The audit found no separate mockup row. The requirement is: a space can be renamed.

#### SE-30 More menu commands per root

- Every root: Hide amounts or Show amounts first. Outside Personal, More also holds Members and Space settings.
- Overview: Customize Overview.
- Transactions: Select, Import statement, Export records, Calendar; Trash.
- Planning: Month calendar; Edit budget ("Set a budget" when there is none); Add subscription; Plans; New purchase; New expense or event (writers).
- Capital: Snapshots, Valuation basis; Add account, Reorder accounts.
- Analytics: Compare periods, Categories report, Export report (scope "This report").

#### SE-31 About, Diagnostics, Setup guides, Help

- Help group, in this order: What's new (exists), Setup guides, Diagnostics (value On or Off), About Veyrandi. - Setup guides: Home Screen widgets, Shortcuts and Siri, Apple Pay capture, Shared spaces. - Diagnostics: "Share diagnostics", off by default. Footer: "Off by default. A report has no amounts, names, or notes, and you see it before it is sent." - About: Version, Privacy policy, and the licenses (Geist © Vercel, OFL 1.1; Lucide icons, ISC), and "Exchange rates from the selected public sources."
- The privacy policy and the font license matter for the App Store.

#### SE-32 Appearance: Haptics and App icon

- A "Feedback" group with a "Haptics" switch. Footer: "Native control feedback follows the iPhone setting."
- An "App icon" group: a choice between the primary icon "Dollar sign" and the alternate icon "No sign", each with a preview; the current icon has a mark (owner decision 2026-12-05, change `add-app-icon-choice`, in Git history). Footer: "Text size, bold text, contrast, and motion follow the iPhone settings."

#### SE-36 Settings rows under This space and You here

- This space: Members and sharing; Categories and tags; Payees and rules; Spending commitments; Templates; Trash; Import and export.
- You in this space: Customize Overview (only when the space has records); Default account.

#### SE-37 Author of a shared record

- In a shared space a row ends its line with the author ("Groceries · Family account · Anna"; "You" for the person). The record page has "Added by" (RU «Автор») in the Source and dates group. A private space shows no author.

#### SE-38 Local storage full

- F-072: a save failure for full local storage keeps the entered values, changes no balance, and offers the existing Retry. Temporary edit calculations do not queue uploads.


### Group: System surfaces, visuals and iPad

#### SY-6 Category glyph

- Each category has a glyph. The category tile on every row that shows a recorded category is a 40 x 40 pt rounded rectangle (13 pt corner) filled with the category color mixed into the actual surface at 14% (22% in dark), with the glyph at 22 pt in the category color. The mark scales with Dynamic Type.
- Income: the positive color on a 14% (22% dark) tile. Transfer, Uncategorized, and Other: a fill 3 tile with a label-color glyph.
- A planned row uses a 40 pt circle with a 1.5 pt category-color ring, no fill, and the glyph. The record page uses a 56 pt tile with an 18 pt corner.
- Widget rows show the category glyph, not a generic symbol.

#### SY-15 iPad sheet kinds

- A popover (340 pt wide, at most 420 pt tall, no scrim, no grabber) opens under its control and flips above it near the lower edge. It closes on Escape or an outside tap and returns focus. Popover sheets: the valuation basis, the budget scope, the evidence sheet, why-this-method, the filter picker, and Summary actions.
- A sheet opened from a sheet takes the kind of the first sheet of the chain.
- A large form sheet is 720 pt wide. Full-window Add and Settings hosts take precedence (owner decisions of 2026-10-22 and 2026-10-29).

#### SY-16 Transactions day header with day-total track (proposal)

- A section header with the date (15 pt semibold) and the day total (15 pt medium, monospaced digits) over a 3 pt capsule track with an ink fill. The fill width is the day expense divided by the largest day expense of the month, at least 6 pt. Income stays a separate positive-color amount before the expense. Header row 32 pt.
- The bar is hidden from accessibility; the header label keeps the full date and the total. Hidden mode lists names without day headers.

#### SY-17 Budget warning notification

- Title names one envelope ("Transport envelope", RU «Конверт «Транспорт»»). Body gives one status and one amount ("Over by €66.22 this month.", RU «Перерасход 66,22 € в этом месяце.»). No symbol in the body.
- Amounts only with the Settings permission; hidden mode replaces the amount before delivery.

#### SY-18 Context card on Planning

- The trip context card shows on Overview (Trips and events) and on Planning, below Upcoming.
- Card: 26 pt radius, 8 pt inset, fill 2 (the lead fill in the lead sheet). Cover at least 132 pt high, 18 pt radius, 14 pt top and 16 pt side padding, grows with Dynamic Type. Plan line 15 pt; sub line 13 pt secondary.
- The card is one accessibility element: name, dates, "9 days to start", the plan line, the trip length, and the linked count; it is a button.

#### SY-19 Siri "When is rent due?"

- Answer: one sentence with a date chip and one amount: "Rent of {amount} is due on {date chip} from {account}." (RU «Аренда: срок оплаты — {chip}, {amount} со счёта {acct}.»). The date keeps day and month together. The account is a plain word, because one chip per sentence is the rule.

#### SY-20 In-app notification inbox

- The inbox lists the same messages as the notifications, as rows. The body shows the account chip and the category chip. A glyph on a neutral circle names the message kind. Each chip route is a custom accessibility action.

#### SY-21 Shared-space event notification

- Title names the space or trip; body names the member and the amount ("Anna added €42.00.", RU «Анна добавила 42,00 €.»). The Russian form infers no gender from the name. Action: "Open the trip".
- May need a remote path; no local boundary exists.

#### SY-22 Card to trip zoom transition (proposal)

- The context card opens the trip page with a zoom transition from the card. The cover leads the trip page: a solid deep cover color of the palette, the luggage artwork in the pale cover color, white text at 7:1 or more.
- No `DESIGN.md` rule accepts it yet.

#### SY-23 Trip cover during the trip

- During the trip the cover hero is the day count ("Day 3 of 7"), as the widget and the Live Activity show it.

#### SY-24 Planning lead budget bar and ink bleed

- The main budget block on the Planning lead uses a 14 pt bar. Ink bleed plays on that bar only (owner decision 2026-10-17). Envelope rows (8 pt) update at once, also on Overview.

#### SY-25 Scan sweep on bank file runs

- The scan sweep is accepted for document runs: receipt, photo, and bank file (owner decision 2026-10-17). Text and voice keep the Thinking Orb.

#### SY-27 Digit roll and eye symbol transition

- Headlines other than the Difference card roll their digits on an amount change (spec/10, Amount update).
- Hide and show amounts: hide replaces values and marks at once; show fades the money in over 0.2 s; a hide stops a running show. The toolbar symbol and the More item use `eye` or `eye.slash` with a symbol replace transition over 0.2 s. Reduce Motion: immediate both ways. The toolbar label stays the action ("Hide amounts" or "Show amounts").

#### SY-28 Category strip label

- The Overview category strip (16 pt high, 8 pt radius on the whole strip, 2 pt gaps) shows a label on the leading segment, 12 pt semibold in the on-identity color (at least 4.5:1 on each category color). The label shows only when the segment is at least 90 pt wide and the text fits. The strip is hidden from accessibility; the ranked rows are the equivalent.

#### SY-29 Hidden Flow (proposal)

- In hidden mode the Flow chart shows the same canvas with neutral capsule tracks only: one Income track of the full plot height, equal neutral tracks on the right, and one Difference track whatever its sign. No category names, colors, bands, amounts, or Show as list.

#### SY-30 iPad sidebar space button and Settings

- The sidebar holds the space button (avatar, space name, and its line; it opens the space menu), the five destinations in tab bar order, a separator, and Settings at the bottom. Tab order: sidebar, toolbar, list, detail.
- System sidebar placement was accepted on 2026-10-18; both items also stay reachable through the toolbar avatar.

#### SY-33 Live Activity at larger text

- The banner and the expanded Dynamic Island stay within 160 pt at the default size and drop the track at larger text sizes. Without the permission the figure is masked and "Day 3 of 7" stays.

#### SY-34 Hide updates the snapshot first

- Source stays: spec/12 (Design default). No mockup-only content.

#### SY-35 Overview Upcoming runway (proposal)

- Fourteen non-interactive day tiles under weekday initials, starting today, with 2 pt gaps (26 x 52 pt at a 400 pt content width, 22 pt wide at 375 pt), 9 pt corners, a disc at 72% of the tile width with the glyph at 62%, `+N` under the disc in 9 pt, and the day number at the bottom in 10 pt.
- One accessibility label: "Next 14 days, 24 Sep to 7 Oct", then each day with an item, its count, and its total. The rows below stay the equivalent.
- Not in `DESIGN.md`.

#### SY-36 Request status row

- A row with a neutral 4 pt track and a label-color fill; accessibility value "41 percent received". Hidden mode removes the fill and the amounts.
- The audit found no money-request domain; the row may not apply.

## Protect shared-book keys from a leaked invitation link

The 256-bit secret in a `veyrandi://join` invitation link stays the key-wrapping credential of the member for each later key epoch. The link travels through channels that can keep it, and another app can claim the custom URL scheme and receive it (security audit of 2026-12-04).

Decision to keep: The owner seals each epoch key for the member with the CryptoKit X-Wing HPKE suite (HKDF-SHA256, AES-GCM-256, base mode); the member proves possession of the link secret with an AES-GCM seal over its public key, and the secret ends when the owner confirms the device key. One invitation serves one device (owner confirmation of this limit is pending).

### Requirement: Member device key for shared book keys
Target spec: local-data-services

After a join, a member device SHALL make a key pair on the device and SHALL publish the public key with proof that the device holds the invitation secret. The owner SHALL seal each book key for a member only for a public key with a valid proof. The private key SHALL stay in device-only protected storage.

#### Scenario: Key rotation after confirmation
- **WHEN** the owner rotates the book key after it confirmed the device key of a member
- **THEN** the member device opens the new key with its private key
- **AND** the invitation secret opens no key of the new epoch

#### Scenario: Substituted public key
- **WHEN** a person who holds the book key but not the invitation secret replaces the published public key of a member
- **THEN** the owner seals no key for the replaced public key
- **AND** the owner shows that the member needs a new invitation

### Requirement: Invitation secret ends after the first confirmed join
Target spec: local-data-services

The invitation secret SHALL open book keys only until the owner confirms the device key of the member. After the confirmation the owner SHALL remove the keys that the secret opens, and the member device SHALL delete the secret.

#### Scenario: Old link after confirmation
- **WHEN** a person uses an invitation link after the owner confirmed the device key of its member
- **THEN** the join fails as an invitation that is no longer available
- **AND** no book key opens with the secret of that link

#### Scenario: Join before the owner syncs
- **WHEN** a member joined and the owner did not sync yet
- **THEN** the member reads the book with the keys that the invitation secret opens
- **AND** the device keeps the secret until the first key sealed for its public key opens

### Requirement: Invitation link form
Target spec: local-data-services

An invitation SHALL be a universal link on a domain that the app declares, with the secret in the fragment. The app SHALL NOT accept an invitation through the custom URL scheme.

#### Scenario: Custom scheme invitation
- **WHEN** the app receives a `veyrandi://join` link
- **THEN** it opens no join sheet and changes nothing

#### Scenario: Universal link invitation
- **WHEN** the person opens an invitation link of the declared domain
- **THEN** the app shows the join preview with the space name and the role

### Open tasks
- Confirm the X-Wing HPKE suite and key types against the iOS 27 and macOS 26 SDK interfaces; verify with a package build.
- Add HPKE seal and open for a member grant and the member-key proof to the sync crypto, with a separate HKDF info label for each use of the link secret and the recovery kit. Test a round trip, a wrong private key, a changed info string, and a forged proof.
- Store the member private key in the device-only Keychain (`AfterFirstUnlockThisDeviceOnly`) and delete it when the book leaves the device.
- Get the owner decision on one invitation for one device and record it in a design note or ADR.
- Publish the member key record after a join and at each sync while it is absent; test on the test cloud.
- On the owner sync, check the proof, seal the current epochs with HPKE, remove the secret-opened keys, and mark the invitation confirmed.
- Delete the link secret on the member device when the first HPKE grant opens, and refuse a join with a confirmed invitation.
- Update the "Selected shared-book design" section in docs/architecture/security-and-recovery.md.
- Seal each new epoch for confirmed member keys in rotate and refreshKeys; verify the rotation, removal, and interruption tests with member keys.
- Get the domain for the universal link from the owner, who publishes the apple-app-site-association file.
- Build and parse the https link, add the associated-domains entitlement to the app targets, and stop accepting `veyrandi://join`. Test the link model and the join sheet with one UI test.
- Observe one invitation between two iCloud accounts on devices.

## Revoke a removed sync device with a new key, kit, and iCloud copy

Remove device was cooperative: a device that ignored the removal record kept the book key and the recovery kit and could read later records. The owner chose a full revocation: a new book key, a new recovery kit, and a new iCloud copy, with other devices moving only after the person gives a proof of the new kit. The engine, the grants, the stop and the screens exist; the live iCloud observations and a few interface parts are open.

Decision to keep: A device changes its iCloud copy only when the person gives it a proof of the new kit (the whole kit or the 10-character kit code), never because of a key record in iCloud, because CloudKit gives no trusted order and a removed device on the same Apple Account can still write; each copy holds a parent proof for the copies it continues, and a device enters only a copy that continues its own.

### Requirement: Delete each copy of a book in iCloud
Target spec: local-data-services

The sync settings SHALL offer "Delete each copy of this book in iCloud", which deletes every zone of the book and ends a removal that is not complete on the device. The engine has this operation; no control in the iPhone, iPad, or Mac screens calls it.

#### Scenario: Delete each copy
- **WHEN** the person selects "Delete each copy of this book in iCloud"
- **THEN** the screen shows the number of zones, deletes each zone of the book, and ends a removal that is not complete on this device

### Open tasks
- Observe on real iCloud accounts and record the results: a member account cannot write the key record of the owner; what a device gets after another device deleted its zone and after that zone was made again; a save into a deleted zone; a conditional save of a new record over an existing record; a read after a write of the same device; the cost of the zone list and of the reads from each zone at each sync; that a deleted zone ends its share, and that a participant of a zone share reaches no other zone of the owner. The owner decided on 2026-12-05 that this waits until the release, with no date.
- After those observations, close the tasks that wait for them: a record counts as written only when it is correct in each upload path; Remove device on the owner device; resume and cancel of a removal; the joining removal; the kit proof and its entry; the stored stop, the notice and the question; and shared books. The code and the named tests exist for each.
- Operate the Mac removal and sync-care screens (MacSyncCareView, MacSyncRemovalSheet) in a running app; the Mac UI tests are written but did not run, and the screens were not observed.
- Add the control for "Delete each copy of this book in iCloud" to the sync screens on iPhone, iPad, and Mac.
- Review the open items of the 4.1 review: at 8 other copies, Yes for another copy does nothing and shows no message; the Mac entry field is a SecureField while the iOS field shows the text; the Russian recovery kit name differs between iOS and Mac; decide whether the kit and the kit code use privacySensitive().

## Shorten the full hosted CI run

A full Apple CI run took 218 to 234 minutes because the native group waited for the iOS semantic analysis and the analysis used most of the macOS runner minutes. The workflow now builds the native group independently and analyzes only changed files on weekday nights. Two hosted runs are still needed to confirm the result.

### Open tasks
- Start a manual full CI run with the new job graph and check that it passes; note its wall time, when the native group starts, and the analysis time of iOS part 1 against parts 2 to 4.
- Check that a weekday scheduled run selects only the changed iOS files and the expected number of analysis parts.

## Check widgets with amounts on the Simulator

Widgets now show real amounts and names, and the system mask covers them on a locked device and in hidden mode, as the owner decided on 2026-11-22. One run check is open.

### Open tasks
- Capture the budget accessory on the Simulator Lock Screen, locked and unlocked, and a Home Screen widget with hidden mode on, and compare the captures with the widget scenarios.

## Prove personal book sync between Mac and iPhone on live iCloud

A person can record expenses on both a Mac and an iPhone, so the encrypted personal book sync must work between them. The code and local tests exist; only the live check is open.

### Open tasks
- Verify a live private CloudKit round trip with a provisioned Mac and iPhone on the same test Apple Account. Record only synthetic expense counts and balances. The attempt on 2026-12-05 stopped because CloudKit reported no available account on the iPhone; no record crossed devices.
- Scan the Mac recovery kit QR code with a phone camera. This was not run.

## Verify AI entry and own-key providers on devices and live accounts

AI-assisted entry, the own-key providers, and record attachments are implemented. Their remaining checks need a physical device, real provider keys, or an owner decision.

Decision to keep: Each check records the device or Simulator, the OS, the account kind, the date, and the result; no key, code, or response body is written to the evidence, and a failed check opens a separate change with a test that reproduces it.

### Requirement: Device and live-provider evidence for AI entry

Target spec: test-validation

AI-assisted entry and the own-key providers SHALL count as verified only after device evidence for voice and camera capture and live evidence for each provider are recorded. The evidence SHALL NOT contain a key, a sign-in code, or a response body.

#### Scenario: Live provider check

- **WHEN** the owner runs a capture and an Ask AI request with a real Anthropic key
- **THEN** the evidence names the model, the date, and the result, and contains no key

#### Scenario: Device voice check

- **WHEN** voice entry runs on a physical iPhone in English and Russian
- **THEN** the evidence names the speech module, the locale, and the permission prompts

### Open tasks
- Run voice capture and the speech model download on a physical iPhone in English and Russian; record the module, locale, and prompts.
- Run the document camera, the photo picker, the crop step, and "Keep the image with the record" on a device.
- Run Foundation Models proposals for capture on an eligible device.
- Run capture and Ask AI with real OpenAI, Anthropic, and OpenRouter keys; record the models and results.
- Try OpenRouter sign-in with the `veyrandi://openrouter-auth` callback on a real account.
- Render the entry, review, AI settings, and attachment screens in Russian, dark mode, larger text, iPad, and VoiceOver.
- Decide whether invoices and bills create planned payments.
- Decide whether attachments join the data export.
