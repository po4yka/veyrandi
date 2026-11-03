## ADDED Requirements

### Requirement: Native shopping checkout

Shopping checkout SHALL record one reviewed expense with an explicit amount, account, and date, and SHALL keep the list estimate. A retry SHALL NOT create a second expense. Reversal SHALL trash the expense, keep its reason, and reopen the list. An unknown item price SHALL stay unknown.

#### Scenario: Retry after an unknown outcome

- **WHEN** the checkout save outcome is unknown and the person retries
- **THEN** the ledger holds one expense for that checkout

### Requirement: Native weekend windows

A weekend window SHALL show the recorded expense between its dates in its category, and the remaining amount when it has a budget.

#### Scenario: Window spending

- **WHEN** a window from Saturday through Sunday has a 50.00 budget and 32.00 of groceries are recorded on those days
- **THEN** it shows 32.00 recorded and 18.00 remaining

### Requirement: Native plan discovery and wishlist

The Plans page SHALL show All, Purchases, and Expenses views with search, filters, a summary of active and on-hold plans, and empty states. A purchase plan SHALL have wanted, postponed, removed, and bought wishlist states, and bought SHALL need a confirmed record.

#### Scenario: Filtered empty state

- **WHEN** no plan matches the search text
- **THEN** the page says "No matching plans" and offers Clear filters

### Requirement: Native business CSV export

A business context SHALL export its allocations as a local CSV file with quoted cells, neutralized formula text, and exact amounts. Hidden mode SHALL NOT offer the export.

#### Scenario: Formula text

- **WHEN** an allocation label starts with "="
- **THEN** the CSV cell does not start with a formula character

### Requirement: Native investment trade reversal

A trade SHALL be reversible with a reason through one reviewed command that removes its holding effect and its cash record. The reversal SHALL be refused when the holding without the trade is invalid.

#### Scenario: Reverse a buy

- **WHEN** the person reverses a buy of 2 units with the reason "Duplicate entry"
- **THEN** the position quantity drops by 2, the cash record is in Trash, and the trade history shows the trade as reversed with its reason
