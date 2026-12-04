## MODIFIED Requirements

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

## ADDED Requirements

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
