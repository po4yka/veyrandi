## ADDED Requirements

### Requirement: Native bank-file readers
The application SHALL read CSV, TSV, TAB, TXT, XLSX, XLS, OFX, QFX, and QIF files into text tables with stable row identities. A protected workbook, a statement without transactions, a history without records, an empty file, and an unknown type SHALL each fail with their own reason. An OFX account number SHALL NOT be read.

#### Scenario: Bank statement with two accounts
- **WHEN** an OFX file holds a savings and a card statement
- **THEN** each transaction is one row with its FITID identity, an ISO date, and its amount
- **AND** the rows get the synthetic accounts `Savings 1` and `Card 2` with the types savings and credit

#### Scenario: Workbook with a title row
- **WHEN** an XLSX or XLS sheet has a title row above the header and date-formatted serial cells
- **THEN** the header is the fullest early row and the date cells read as `yyyy-MM-dd`

### Requirement: Native import evaluation
Mapping and evaluation SHALL create nothing. Each row SHALL be ready, excluded, skipped, a duplicate of an earlier import of the same file, or failed with reasons. A row SHALL go only to an account unit in its own currency. An Account value that matches no open account SHALL plan a new account that the person can create, import into the target account, or skip.

#### Scenario: Currency without an account unit
- **WHEN** a row names an open EUR-only account and the currency USD
- **THEN** the row fails with the currency reason and no rate is used

#### Scenario: Planned account
- **WHEN** two GEL rows name the unknown account `Travel card` of type `card`
- **THEN** one planned credit account in GEL with a zero opening balance on the day before the earliest row is shown

### Requirement: Native import category groups
A category cell `Group:Category` or a Group column SHALL put a new category under the named group. An existing group SHALL be used by name; a missing group SHALL be created as a parent category. An existing category SHALL keep its parent.

#### Scenario: New category under a new group
- **WHEN** a row has the category `Travel > Taxi` and neither name exists
- **THEN** the commit creates the group `Travel` and the category `Taxi` under it

### Requirement: Atomic native import commit
The selected ready rows, their new accounts, groups, and categories SHALL commit in one reviewed ledger command or not at all. A planned account name that is empty, longer than 40 characters, or equal to another open or planned account SHALL block the commit. A second import of the same file SHALL show its rows as already imported.

#### Scenario: Import the same file twice
- **WHEN** a file is committed and then opened again
- **THEN** every committed row is already imported and nothing can be committed again
