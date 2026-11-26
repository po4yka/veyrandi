## ADDED Requirements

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
