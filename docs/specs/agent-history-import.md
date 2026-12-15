---
paths:
  - Sources/VeyrandiPersistence/Agent/NativeHistoryCheck.swift
  - Sources/VeyrandiPersistence/Agent/NativeHistoryDeclaration.swift
  - Sources/VeyrandiPersistence/Agent/NativeHistoryEvaluation.swift
  - Sources/VeyrandiPersistence/Agent/NativeHistoryGuidance.swift
  - Sources/VeyrandiPersistence/Agent/NativeHistoryImport.swift
  - Sources/VeyrandiPersistence/Agent/NativeHistoryImportReview.swift
  - Sources/VeyrandiPersistence/Agent/NativeHistoryImportStore.swift
  - Sources/VeyrandiPersistence/Agent/NativeHistoryReview.swift
  - Sources/VeyrandiPersistence/Agent/NativeHistoryRowCheck.swift
  - Sources/VeyrandiPersistence/Agent/NativeHistorySchemas.swift
  - Sources/VeyrandiPersistence/Agent/NativeHistorySheet.swift
  - Sources/VeyrandiPersistence/Agent/NativeHistoryStage.swift
  - Sources/VeyrandiPersistence/Agent/NativeHistoryTools.swift
  - Sources/VeyrandiPersistence/Agent/NativeAgentWriteTools.swift
  - Mac/MacHistoryImportView.swift
  - Mac/MacHistoryReviewView.swift
---
# agent-history-import Specification

## Purpose

Let a local agent bring the earlier financial history of a person, from statements and messages, into the personal book as marked AI-handled history that the person reviews, so that analytics has past periods and the account balances stay exact.

## Requirements

### Requirement: History enters through a staged import

An agent with a propose or edit grant SHALL add history only through an import: it stages rows, checks them, and submits the import for review. A staged import SHALL NOT change the book. A read grant SHALL NOT stage rows.

#### Scenario: Agent stages rows

- **WHEN** an agent stages 300 rows in a new import
- **THEN** the reply holds the import identifier and the state of each row
- **AND** a record search returns none of the rows

#### Scenario: Edit grant stages rows

- **WHEN** an agent with an edit grant stages rows
- **THEN** the rows wait for review in the same way as under a propose grant

#### Scenario: Another book or grant owns the import identifier

- **WHEN** an agent starts or extends an import with an identifier that another book or grant owns
- **THEN** the app refuses the call and preserves the original import and its rows

#### Scenario: Read grant

- **WHEN** an agent with a read grant stages rows
- **THEN** the tool returns a forbidden error

### Requirement: A row states its source

An import SHALL declare each source with a kind (statement, message, receipt, or other), a label, and its account. Each row SHALL name one declared source and a reference that is unique in that source. A row MAY hold a quote of at most 200 characters from the source text.

#### Scenario: Row of an undeclared source

- **WHEN** a row names a source that the import did not declare
- **THEN** the row is not staged and its state names the source field

#### Scenario: Quote over the limit

- **WHEN** a row holds a quote of 201 characters
- **THEN** the row is not staged and its state names the quote field and the limit

#### Scenario: Text over the byte limit

- **WHEN** a row holds a quote, payee, note, reference, or second account of a transfer of few characters with many combining marks, and the text has more UTF-8 bytes than the limit of its field (quote 800, payee 400, note 2,000, reference 400, second account 240)
- **THEN** the row is not staged and its state names the field and the limit in bytes

#### Scenario: Declaration over the byte limit

- **WHEN** a call declares a source label of more than 240 bytes, or a planned key of more than 240 bytes or a planned name of more than 160 bytes
- **THEN** the call fails, and the failure names the field and the limit in bytes

### Requirement: Rows are valid one by one

A stage call SHALL stage each valid row and SHALL return the state of each row: staged, possible duplicate, or not staged with the field and the reason. An invalid row SHALL NOT stop the valid rows of the call. A row SHALL hold a date, a kind (expense, income, refund, or transfer), an amount as a decimal string, a currency, and an account.

#### Scenario: One invalid row among valid rows

- **WHEN** a call holds 100 rows and one row has the amount 12,5O
- **THEN** 99 rows are staged
- **AND** the state of the invalid row names the amount field

#### Scenario: Transfer with one account

- **WHEN** a transfer row names no second account
- **THEN** the row is not staged and its state names the second account

#### Scenario: Unknown category

- **WHEN** a row names a category that the book and the import plan do not hold
- **THEN** the row is not staged and its state names the category field

#### Scenario: Refund row

- **WHEN** a row has the kind refund
- **THEN** the row is staged
- **AND** the balance check counts its amount as money into its account

### Requirement: History ends where the account balance starts

A row SHALL be staged only when its date is before the opening date of its account. A row on or after that date SHALL NOT be staged, and its state SHALL name the opening date and the tool for current records. A row of an account with no opening SHALL NOT be staged.

#### Scenario: Row before the opening

- **WHEN** an account has its opening on 2026-11-01 and a row has the date 2026-10-31
- **THEN** the row is staged

#### Scenario: Row on the opening date

- **WHEN** a row has the date 2026-11-01
- **THEN** the row is not staged
- **AND** its state names the opening date 2026-11-01 and the tool that adds current records

#### Scenario: Opening moved after the staging

- **WHEN** the person moves the opening to 2026-10-01 after a row of 2026-10-15 was staged
- **THEN** the review shows that row as not addable and names the opening date

### Requirement: History does not change balances

A record that a history import added SHALL NOT change an account balance, on any date.

#### Scenario: Balance after an import

- **WHEN** an account has a balance of 500.00 EUR and the person approves an import of 2,000 rows for that account
- **THEN** the balance is 500.00 EUR

#### Scenario: Opening moved after approval

- **WHEN** the person moves a 500.00 EUR opening to a date before an imported expense of 55.00 EUR
- **THEN** the expense stays in history and the account balance stays 500.00 EUR

### Requirement: The same source line is added one time

A row whose source and reference match a row of the same import, or a record that an earlier import added, SHALL NOT be staged a second time. The state SHALL name the row or the record.

#### Scenario: Statement staged two times

- **WHEN** an agent stages the same 300 rows two times in one import
- **THEN** the import holds 300 rows

#### Scenario: Statement of an approved import

- **WHEN** an agent stages, in a new import, a row that an approved import added
- **THEN** the row is not staged and its state names the record

#### Scenario: Statement of a removed import

- **WHEN** the person removed an import and an agent stages its rows again
- **THEN** the rows are staged

### Requirement: Likely duplicates are staged apart

A row with the same account, date, amount, and kind as a record of the book, or as a staged row of a different source, SHALL be staged as a possible duplicate that names its match. A possible duplicate SHALL be excluded from the import until the person or the agent includes it.

#### Scenario: Message and statement of one purchase

- **WHEN** a message row and a statement row have the same account, date, amount, and kind
- **THEN** the message row is a possible duplicate of the statement row, in either order of staging
- **AND** an approval without a change adds one record

#### Scenario: Agent includes a duplicate

- **WHEN** an agent states that a possible duplicate is a separate purchase
- **THEN** the row is included and the review shows that the agent included it

### Requirement: An import can plan accounts and categories

An import MAY plan an account for a source that has no account in the book, and MAY plan categories. The book SHALL get a planned account or category only when the person approves the import. A planned account SHALL be archived, with a zero opening on the approval date.

#### Scenario: Closed card of an earlier year

- **WHEN** an import plans the account Old card in EUR and the person approves the import
- **THEN** the book holds the archived account Old card with the history rows and a balance of 0.00 EUR

#### Scenario: A planned account receives a transfer

- **WHEN** an approved transfer names a planned credit account only as its destination
- **THEN** the book holds that archived credit account and a transfer with both movements
- **AND** a transfer to an account outside the book and the plan keeps only the local movement, excluded from reports

#### Scenario: A row uses a different currency from a planned account

- **WHEN** a row in USD names a planned EUR account as the source or destination
- **THEN** staging rejects the row with a currency error and keeps the account in EUR
- **AND** other valid rows can enter the same import

#### Scenario: Rejected import

- **WHEN** the person rejects an import that plans two categories
- **THEN** the book holds neither category

### Requirement: An import can hold month-end capital values

An import MAY hold capital values for month ends before the first opening of the book, each with a date, a currency, and assets, liabilities, or net worth. An approved value SHALL be saved as a capital value with the imported origin and SHALL NOT replace a value that the app or the person saved.

#### Scenario: Net worth of an earlier year

- **WHEN** an approved import holds the net worth 12,400.00 EUR for 2024-12-31
- **THEN** the capital history shows that value on that date with the imported mark

#### Scenario: Date that has a saved value

- **WHEN** an import holds a capital value for a date that has a saved value
- **THEN** the value is not staged and its state names the saved value

### Requirement: The check reports the quality of an import

The check SHALL return, for one import: the row count for each source and month, the totals for each category and currency, the rows that are not included with their reasons, and each month without rows inside the period that a source declared. For a source that declared its opening and closing balance, the check SHALL state whether the rows explain the difference, and by what amount they do not.

#### Scenario: Statement with balances

- **WHEN** a source declares an opening balance of 100.00 EUR and a closing balance of 40.00 EUR, and its rows total 55.00 EUR of expenses
- **THEN** the check states a difference of 5.00 EUR for that source

#### Scenario: Month without rows

- **WHEN** a source declares the period 2024-01 through 2024-12 and holds no row in 2024-07
- **THEN** the check names 2024-07 for that source

#### Scenario: Source without balances

- **WHEN** a message source declares no balance
- **THEN** the check states that no balance check is available for that source

### Requirement: The person reviews an import on the Mac

After the agent submits an import, the Mac app SHALL show it with its sources, period, row counts, totals for each category and currency, the result of each balance check, and the rows that need attention before the other rows. The person SHALL be able to exclude a row or a source, include a possible duplicate, change the category of a row, approve the included rows, or reject the import. An agent SHALL NOT change a submitted import.

#### Scenario: Review capital snapshots

- **WHEN** an import has capital snapshots
- **THEN** the review shows each date, currency and supplied value for assets, liabilities and net worth before approval

#### Scenario: Approve a part

- **WHEN** the person excludes one source and approves
- **THEN** the book holds the rows of the other sources only

#### Scenario: Category corrected in the review

- **WHEN** the person changes the category of a row and approves
- **THEN** the record holds the category of the person and no inferred mark for the category

#### Scenario: Reject

- **WHEN** the person rejects an import
- **THEN** the book is unchanged
- **AND** the agent reads the import as rejected

#### Scenario: Agent stages after the submit

- **WHEN** an agent stages a row in a submitted import
- **THEN** the tool returns a conflict error that names the state of the import

#### Scenario: Screen privacy is on

- **WHEN** the Mac window hides the book
- **THEN** the import review shows no amount, name, or quote

### Requirement: Imported records carry their origin

Each record that a history import added SHALL hold the AI-handled mark, the import, the grant name, the source kind and label, the quote, and the set of fields that the agent inferred instead of read. The origin SHALL stay when the record changes. When the person changes an inferred field, that field SHALL leave the set.

#### Scenario: Record detail

- **WHEN** the person opens a record of a history import
- **THEN** the detail shows that an agent added it, the source label, the quote, and each inferred field

#### Scenario: Person changes an inferred category

- **WHEN** the person changes the category of a record whose category was inferred
- **THEN** the record holds no inferred mark for the category and keeps its origin

### Requirement: A quote holds no complete card number

The app SHALL replace each run of 12 or more digits in a quote or a note of a staged row with its last four digits and a mask, before it stores the row.

#### Scenario: Message with a card number

- **WHEN** a quote holds the digits 4111111111111111
- **THEN** the staged row and the added record hold a mask and the digits 1111 only

### Requirement: Analytics show history and mark it

Analytics SHALL count the records of an approved history import in their periods. A value whose period holds such records SHALL show the imported-history mark. The person SHALL be able to exclude imported history from analytics; then each value SHALL equal the value of a book without the imports, when no current record refers to an imported one.

#### Scenario: First month of use

- **WHEN** a book that opened on 2026-11-01 holds an approved import for 2025
- **THEN** the analytics for 2025 show spending by category with the imported-history mark
- **AND** a comparison of November 2026 with November 2025 holds a value for both months

#### Scenario: Period without imported records

- **WHEN** a period holds no record of an import
- **THEN** its values show no imported-history mark

#### Scenario: History excluded

- **WHEN** the person excludes imported history from analytics
- **THEN** the analytics for 2025 hold no value from the import and show no mark

### Requirement: An import can be removed

The person SHALL be able to remove an approved import. The removal SHALL move each record of the import to the trash as one group and SHALL be restorable for 30 days. The removal SHALL NOT remove an account or a category that the import planned.

#### Scenario: An interrupted import cannot continue

- **WHEN** an approved import stops because a part is missing
- **THEN** the Mac review offers both Continue and Remove
- **AND** Remove moves the committed part to one trash group or leaves the book unchanged if no part was added

#### Scenario: Remove and restore

- **WHEN** the person removes an import of 2,000 records and restores it within 30 days
- **THEN** the book holds the 2,000 records with their origin

#### Scenario: Remove a restored import again

- **WHEN** the person restores the records or capital snapshots of a removed import
- **THEN** the Mac review and the agent list show the import as added
- **AND** the person can remove the restored group again in the same Mac window without a restart

#### Scenario: Remove imported capital

- **WHEN** the person removes an import with capital snapshots, with or without transactions
- **THEN** one trash group holds the snapshots and transactions of that import
- **AND** the capital history excludes the removed snapshots and permits another import for the same dates
- **AND** restore returns the entire group or refuses it if a snapshot date is now in use
- **AND** after 30 days the purge removes the group and its retained values

#### Scenario: Remove the local copies

- **WHEN** the app removes an import
- **THEN** it deletes the staged rows, capital values, source details, review choices and saved commands
- **AND** the import list keeps the removal status while the trash group holds the data for restore

#### Scenario: The app stops during removal

- **WHEN** the app reopens an import after an interrupted removal
- **THEN** it checks the removal operation in the book before it reads the staged data
- **AND** a committed removal clears the local copies even if the trash group has expired
- **AND** an operation that did not commit leaves the import and its saved commands available

#### Scenario: Removed import in analytics

- **WHEN** the person removes an import
- **THEN** analytics hold no value from that import

### Requirement: Import limits

A stage call SHALL hold at most 500 rows. An import SHALL hold at most 50,000 rows. A grant SHALL hold at most three imports that are not approved, rejected, or removed. A call over a limit SHALL fail with an error that names the limit.

#### Scenario: Call over the row limit

- **WHEN** a stage call holds 501 rows
- **THEN** the tool returns an invalid error that names the limit of 500 and stages no row

#### Scenario: Fourth open import

- **WHEN** a grant holds three open imports and its agent starts one more
- **THEN** the tool returns a rate error that names the open imports

### Requirement: A large import is added in parts and continues

The app SHALL add an approved import in parts. When the app stops before the last part, the import SHALL show as partly added, and a continue action SHALL add the remaining rows with no row added two times.

#### Scenario: App quits during the addition

- **WHEN** the app quits after it added 1,500 of 4,000 rows
- **THEN** the next launch shows the import as partly added
- **AND** the continue action brings the book to 4,000 records of that import

### Requirement: History reaches the other devices with its marks

When personal book sync is on, each record of an approved import and its origin SHALL reach the other devices of the person. Analytics and the record detail on those devices SHALL show the same marks.

#### Scenario: iPhone after a Mac import

- **WHEN** the person approves an import on the Mac and the iPhone syncs
- **THEN** the iPhone analytics for the imported periods show values with the imported-history mark

### Requirement: The Mac offers history import during setup

When the book holds accounts and no record, the Mac window SHALL offer history import. The offer SHALL make a propose grant after the disclosure, and SHALL show the connect command and a starter request for the agent. The offer SHALL state that the agent sends the files that the person gives it to its model provider. The same entry SHALL stay available after setup.

#### Scenario: New book

- **WHEN** the person saved the first account and the book holds no record
- **THEN** the window offers history import

#### Scenario: Book with records

- **WHEN** the book holds records
- **THEN** the window shows no setup offer and the Review page holds the entry to history import

#### Scenario: Disclosure

- **WHEN** the person opens the offer
- **THEN** it states that the agent sends the files and the book data it reads to its model provider

### Requirement: Guidance for history import

On revision 2026-07-28 the server SHALL offer a history import skill to a client that declares the Skills extension. The instructions of the server SHALL state the short rules: stage before the opening date only, one row for one source line, statements before messages, mark each inferred field, and never stage a message that holds no transaction.

#### Scenario: Skill list

- **WHEN** a client that declares the Skills extension lists the skills
- **THEN** the reply holds the history import skill with its size and digest

### Requirement: A refund row becomes an unlinked refund

Approval SHALL add a refund row as a record with one refund component and a positive movement into its account. A category of a refund row SHALL be an expense category; a planned category that only refund and expense rows use SHALL be an expense category. The record SHALL have no link to a purchase. A refund row SHALL NOT be a possible duplicate of an expense or an income with the same account, date, and amount.

#### Scenario: Refund of a purchase

- **WHEN** the person approves an import that holds an expense of 21.00 and a refund of 21.00 in the planned category Books
- **THEN** the book holds an expense record and a refund record with the category Books
- **AND** Books is an expense category
- **AND** the refund record has no link to a purchase

#### Scenario: Refund and expense on the same day

- **WHEN** a refund row and an expense row have the same account, date, and amount
- **THEN** both rows are staged, and neither is a possible duplicate

### Requirement: Review an import only while its grant is valid

The app SHALL refuse approval of a waiting history import if its grant expired or was revoked. A grant that ends SHALL preserve the history the person already approved.

#### Scenario: Revoke a grant with a waiting import

- **WHEN** the person revokes the grant for a submitted import
- **THEN** the import cannot be approved
- **AND** the import adds no entries to the book

#### Scenario: Grant expires before approval

- **WHEN** the grant expires before the person approves a submitted import
- **THEN** the app refuses approval
- **AND** the import adds no entries to the book
