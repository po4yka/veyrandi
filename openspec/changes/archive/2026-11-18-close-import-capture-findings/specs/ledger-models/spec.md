## MODIFIED Requirements

### Requirement: Native bank-file readers
The application SHALL read CSV, TSV, TAB, TXT, XLSX, XLS, OFX, QFX, and QIF files into text tables with stable row identities. A protected workbook, a statement without transactions, a history without records, an empty file, and an unknown type SHALL each fail with their own reason. An OFX account number SHALL NOT be read. A text file that states no character set SHALL be read as UTF-16 when it has a byte order mark, as UTF-8 when its bytes are valid UTF-8, and otherwise in the more likely of Windows-1251 and Windows-1252; the map step SHALL offer the other one, and another choice SHALL NOT change the row identities. Date cells that fit day first and month first SHALL carry a mark, and the map step SHALL name the other pattern. A workbook sheet SHALL be read up to 100,000 rows and 256 columns: the read SHALL stop at the row limit and give no sheet, and a cell past the column limit SHALL NOT be kept.

#### Scenario: Bank statement with two accounts
- **WHEN** an OFX file holds a savings and a card statement
- **THEN** each transaction is one row with its FITID identity, an ISO date, and its amount
- **AND** the rows get the synthetic accounts `Savings 1` and `Card 2` with the types savings and credit

#### Scenario: Workbook with a title row
- **WHEN** an XLSX or XLS sheet has a title row above the header and date-formatted serial cells
- **THEN** the header is the fullest early row and the date cells read as `yyyy-MM-dd`

#### Scenario: Western text file
- **WHEN** a CSV file holds `Müller Café` in Windows-1252 bytes
- **THEN** the table shows `Müller Café`, and the map step offers Windows-1251 as the other choice

#### Scenario: Day and month in either order
- **WHEN** every date cell of a file fits `dd/MM/yyyy` and `MM/dd/yyyy`
- **THEN** the map step names the pattern with the other order next to the proposed one

#### Scenario: Cells without a reference and ISO date cells
- **WHEN** an XLSX sheet lists its cells without the `r` attribute, or holds a cell of type `d` with `2026-10-03T00:00:00Z`
- **THEN** each cell takes the next column of its row, and the date cell reads as `2026-10-03`

### Requirement: Native import category groups
A category cell `Group:Category` or a Group column SHALL put a new category under the named group. An existing group SHALL be used by name; a missing group SHALL be created as a parent category. An existing category SHALL keep its parent. A new category name that ready rows put under two or more groups SHALL make one category under the group of its first ready row, and the map step SHALL name the other groups.

#### Scenario: New category under a new group
- **WHEN** a row has the category `Travel > Taxi` and neither name exists
- **THEN** the commit creates the group `Travel` and the category `Taxi` under it

#### Scenario: One name under two groups
- **WHEN** ready rows have the new categories `Car:Insurance` and `Home:Insurance`
- **THEN** the plan holds one category `Insurance` under `Car`, and the map step names `Home` as its other group

### Requirement: Atomic native import commit
The selected ready rows, their new accounts, groups, and categories SHALL commit in one reviewed ledger command or not at all. A planned account name that is empty, longer than 40 characters, or equal to another open or planned account SHALL block the commit. A second import of the same file SHALL show its rows as already imported. The rows SHALL import again with new identities only after one Trash group took every record of the earlier import, as Undo import does. Records that the person moved to Trash one by one SHALL stay imported.

#### Scenario: Import the same file twice
- **WHEN** a file is committed and then opened again
- **THEN** every committed row is already imported and nothing can be committed again

#### Scenario: Every record moved to Trash one by one
- **WHEN** the person moves each record of an import to Trash alone and opens the file again
- **THEN** every row is already imported
