## MODIFIED Requirements

### Requirement: Native bank-file readers
The application SHALL read CSV, TSV, TAB, TXT, XLSX, XLS, OFX, QFX, and QIF files into text tables with stable row identities. A protected workbook, a statement without transactions, a history without records, an empty file, and an unknown type SHALL each fail with their own reason. An OFX account number SHALL NOT be read. A text file that states no character set SHALL be read as UTF-16 when it has a byte order mark or the zero bytes of its ASCII characters on one side of its units, as UTF-8 when its bytes are valid UTF-8, and otherwise in the most likely of Windows-1250, Windows-1251, Windows-1252, Windows-1253 and Windows-1257; the map step SHALL offer each other page that can read the bytes, and another choice SHALL NOT change the row identities. Date cells that fit day first and month first SHALL carry a mark, and the map step SHALL name the other pattern. A workbook sheet SHALL be read up to 100,000 rows and 256 columns: the read SHALL stop at the row limit and give no sheet, and a cell past the column limit SHALL NOT be kept. Each workbook part SHALL inflate as a stream into its reader and SHALL NOT be held as a whole. A sheet that the sheet list of a workbook names again SHALL be read once. A workbook with more than 64 sheets SHALL be unreadable. The rows of all sheets of one workbook, each counted at the width of the widest row of its sheet, SHALL NOT pass 4,000,000 cells: a sheet that does not fit SHALL give no sheet, and the sheets that fit SHALL be read. An XLS workbook stream with more than 4,000,000 records SHALL be unreadable.

#### Scenario: Bank statement with two accounts
- **WHEN** an OFX file holds a savings and a card statement
- **THEN** each transaction is one row with its FITID identity, an ISO date, and its amount
- **AND** the rows get the synthetic accounts `Savings 1` and `Card 2` with the types savings and credit

#### Scenario: Workbook with a title row
- **WHEN** an XLSX or XLS sheet has a title row above the header and date-formatted serial cells
- **THEN** the header is the fullest early row and the date cells read as `yyyy-MM-dd`

#### Scenario: Western text file
- **WHEN** a CSV file holds `Müller Café` in Windows-1252 bytes
- **THEN** the table shows `Müller Café`, and the map step offers the other code pages

#### Scenario: Central European text file
- **WHEN** a CSV file holds `zapłata kartą` in Windows-1250 bytes
- **THEN** the table shows `zapłata kartą`, because `ł` before a letter is a sign in Windows-1252

#### Scenario: Page that the bytes cannot tell apart
- **WHEN** a CSV file holds `Kavinė Žalia` in Windows-1257 bytes
- **THEN** the first reading is Windows-1252, and the choice of Windows-1257 on the map step shows `Kavinė Žalia`

#### Scenario: UTF-16 without a byte order mark
- **WHEN** a CSV file is UTF-16 in either byte order and has no mark
- **THEN** the table shows its text, and the map step offers no other character set

#### Scenario: Large sheet part
- **WHEN** a workbook has a sheet part of 150,000 rows and a second sheet inside the limits
- **THEN** the read leaves the large part at the row limit without inflating its rest, and the table holds the second sheet

#### Scenario: Day and month in either order
- **WHEN** every date cell of a file fits `dd/MM/yyyy` and `MM/dd/yyyy`
- **THEN** the map step names the pattern with the other order next to the proposed one

#### Scenario: Cells without a reference and ISO date cells
- **WHEN** an XLSX sheet lists its cells without the `r` attribute, or holds a cell of type `d` with `2026-10-03T00:00:00Z`
- **THEN** each cell takes the next column of its row, and the date cell reads as `2026-10-03`

#### Scenario: Sheet list that names one sheet many times
- **WHEN** the sheet list of an XLS or XLSX workbook names the same sheet three times
- **THEN** the table holds that sheet once

#### Scenario: Workbook with too many sheets
- **WHEN** a workbook names 65 different sheets
- **THEN** the read fails as unreadable

#### Scenario: Sheet with one cell in a far column
- **WHEN** a sheet has 20,000 rows and one cell in column 256, and a second sheet has two rows and two columns
- **THEN** the first sheet gives no sheet, because its rows at that width are more than 4,000,000 cells
- **AND** the second sheet is read
