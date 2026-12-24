# 0025. Decisions in Import

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiApplication: Bank file import

- `NativeDelimitedReader` picks the delimiter that gives the highest column count shared by the first five lines. A quoted field can hold the delimiter, a doubled quote, and a line break. (`Sources/VeyrandiApplication/Import/NativeDelimitedReader.swift`)
- `decode` uses the chosen character set, or the most likely one. Bytes that fit no offered set, or not the chosen one, are not a table. (`Sources/VeyrandiApplication/Import/NativeDelimitedReader.swift`)
- A row goes to the open account its Account value names, to a planned account, or to the target account. A row never converts: its currency must be a currency unit of the account. No rate is invented. (`Sources/VeyrandiApplication/Import/NativeImportAccountResolution.swift`)
- `balanceLines` follows the ledger balance rule. A row dated before the opening or after the cutoff does not move the balance. An account without a known balance has no line. (`Sources/VeyrandiApplication/Import/NativeImportBalance.swift`)
- A category is `Group:Category` in one cell, or a Category cell with a Group column. An existing category is used as it is. A group applies to new categories only. (`Sources/VeyrandiApplication/Import/NativeImportCatalogPlanner.swift`)
- `NativeImportCatalogPlanner` reads ready rows first. A failed or excluded row never decides the name or the group. (`Sources/VeyrandiApplication/Import/NativeImportCatalogPlanner.swift`)
- `NativeImportCommand` builds one ledger command for all ready rows. The selection commits as a whole or not at all. (`Sources/VeyrandiApplication/Import/NativeImportCommand.swift`)
- The operation identity follows the payload. A prepared import keeps one identity across retries. (`Sources/VeyrandiApplication/Import/NativeImportCommand.swift`)
- `NativeImportCommand` applies all Core rules before it keeps the review. The repository repeats them at acceptance. (`Sources/VeyrandiApplication/Import/NativeImportCommand.swift`)
- Accounts, groups, categories, and record parts get new identities for each prepared command. Records keep the file-derived identity that finds duplicates. (`Sources/VeyrandiApplication/Import/NativeImportCommand.swift`)
- `generation(of:)` starts a new generation when one Trash group holds every record of an import, as Undo import does. A record moved to Trash alone keeps its generation, so another import does not bring it back. Restore from Trash or Keep both brings it back. (`Sources/VeyrandiApplication/Import/NativeImportEvaluation.swift`)
- `ambiguousDateFormats` lists every pattern that reads all date cells when patterns differ only in day and month order. `03/04/2026` is 3 April or 4 March. (`Sources/VeyrandiApplication/Import/NativeImportModels.swift`)
- A category name is unique in a book. `Car:Insurance` and `Home:Insurance` make one category under `group`. (`Sources/VeyrandiApplication/Import/NativeImportPlans.swift`)
- `NativeImportIdentity` derives stable identities from the space, the file digest, and a role. A retry gives the same records, so a second import finds its rows as already imported. (`Sources/VeyrandiApplication/Import/NativeImportPlans.swift`)
- `firstDate` is the next cadence date after the row date that is on or after today. A row dated today does not repeat itself. (`Sources/VeyrandiApplication/Import/NativeImportRepeats.swift`)
- `schedule` keeps the day of the row. A missing day moves to the last day of the month. (`Sources/VeyrandiApplication/Import/NativeImportRepeats.swift`)
- `repeatOperations` puts the repeating payments in the same command as the records. A failed save creates no payment. (`Sources/VeyrandiApplication/Import/NativeImportRepeats.swift`)
- The most frequent currency wins. A tie goes to the first code in alphabetical order, so every run agrees. (`Sources/VeyrandiApplication/Import/NativeImportRowResolution.swift`)
- An earlier import saved the payee as a counterparty name or inside the note. Duplicate matching checks both. (`Sources/VeyrandiApplication/Import/NativeImportRowResolution.swift`)
- The date formatter also reads another separator. Only another order of the parts is an ambiguity. (`Sources/VeyrandiApplication/Import/NativeImportSuggestion.swift`)
- `undo` puts the records of the import in one Trash group. It archives the created accounts, categories, and repeating payments unless another record, category, or payment now uses them. (`Sources/VeyrandiApplication/Import/NativeImportUndo.swift`)
- Undo import trashes a refund of an imported purchase together with it, as Trash does. (`Sources/VeyrandiApplication/Import/NativeImportUndo.swift`)
- A cell parses with the chosen convention or the row fails. Nothing is guessed per row. (`Sources/VeyrandiApplication/Import/NativeImportValues.swift`)
- `amount` takes the other separator as a group separator. It accepts spaces, apostrophes, a leading plus, a trailing minus, and accounting parentheses. Letters and currency symbols fail. (`Sources/VeyrandiApplication/Import/NativeImportValues.swift`)
- Accounting parentheses already mean negative. A sign inside them is ambiguous, so the row fails. (`Sources/VeyrandiApplication/Import/NativeImportValues.swift`)
- Two signs in one amount are ambiguous, so the row fails. (`Sources/VeyrandiApplication/Import/NativeImportValues.swift`)
- `date` uses a strict formatter. `31.02.2026` fails. (`Sources/VeyrandiApplication/Import/NativeImportValues.swift`)
- `dateFormats` lists patterns in map step order. The formatter takes any separator, so `03/04/2026` also fits `dd.MM.yyyy`. (`Sources/VeyrandiApplication/Import/NativeImportValues.swift`)
- `decimalSeparator` takes the last mark as decimal when a cell has both. A lone comma with one or two digits after it is decimal. A full stop wins a tie. (`Sources/VeyrandiApplication/Import/NativeImportValues.swift`)
- `NativeOFXReader` reads one row per `STMTTRN` with `FITID` as the row identity. It never reads the account number. A file with several statements gets Account columns with synthetic names. (`Sources/VeyrandiApplication/Import/NativeOFXReader.swift`)
- `decode` reads non-UTF-8 text in the header character set. `CHARSET:1252` is Western text, so `Café` does not become Cyrillic. Such a file leaves no choice, so its encoding is nil. (`Sources/VeyrandiApplication/Import/NativeOFXReader.swift`)
- `CURRENCY` states the currency of `TRNAMT`. `ORIGCURRENCY` states a source currency while `TRNAMT` stays in `CURDEF`. (`Sources/VeyrandiApplication/Import/NativeOFXReader.swift`)
- Each QIF split line is one row with the note `Split {i} of {n}`. A `[Account]` category is a transfer. A file with several account blocks gets Account columns. (`Sources/VeyrandiApplication/Import/NativeQIFReader.swift`)
- QIF dates are month first. A file is day first when one date has a first part above 12, and then the whole file is day first. A two-digit year after an apostrophe or below 70 is in the 2000s. Text that is not a date stays as read. (`Sources/VeyrandiApplication/Import/NativeQIFValues.swift`)
- With both separators, the last one is the decimal mark. A lone comma is a group mark only before groups of three digits. (`Sources/VeyrandiApplication/Import/NativeQIFValues.swift`)
- `NativeTextEncoding` offers Windows code pages for Central Europe, Cyrillic, Western Europe, Greek, and Baltic. Georgian bank files are Unicode, because no Windows code page holds Georgian letters. (`Sources/VeyrandiApplication/Import/NativeTextEncoding.swift`)
- `choices(for:)` lists the character sets that can read the bytes. UTF-16 and valid UTF-8 leave no choice. Other bytes are a Windows code page, which no byte states, so each page that can read them is offered. (`Sources/VeyrandiApplication/Import/NativeTextEncoding.swift`)
- `looksLikeWords` tells Cyrillic and Greek from Latin. Cyrillic and Greek bytes above 0x7F form words. Latin text has single accented letters between ASCII letters. (`Sources/VeyrandiApplication/Import/NativeTextEncoding.swift`)
- A run of n high letters adds 2(n - 1) to `joined`, so a file of two-letter words gives exactly 1. (`Sources/VeyrandiApplication/Import/NativeTextEncoding.swift`)
- A Greek accented vowel (0xDC to 0xDF) follows a small letter. In Windows-1251 these bytes are capitals that do not follow a small letter. Greek in capitals only gives no such sign. (`Sources/VeyrandiApplication/Import/NativeTextEncoding.swift`)
- `looksCentralEuropean` finds Polish or Slovak letters that Windows-1252 reads as signs. Czech, Hungarian, and Baltic letters are also Western letters, so only the person can tell those pages apart. (`Sources/VeyrandiApplication/Import/NativeTextEncoding.swift`)
- `unmarkedWide` detects UTF-16 without a mark. Table text is mostly ASCII, so at least one unit in five has a zero byte, and the zeros stand on one side. (`Sources/VeyrandiApplication/Import/NativeTextEncoding.swift`)
- Binary 16-bit values can have the zeros of UTF-16. Text has no control character except tab and line ends, so such data is rejected. (`Sources/VeyrandiApplication/Import/NativeTextEncoding.swift`)
- A number cell gives a plain decimal with a full stop, so `-25` stays `-25` whatever the cell format shows. A date cell gives an ISO date. (`Sources/VeyrandiApplication/Import/NativeWorkbookGrid.swift`)
- A workbook stores binary doubles, and 15 significant digits is their exact decimal reach. `%g` can write exponent form, which the amount parser refuses, so the text is expanded to plain digits. (`Sources/VeyrandiApplication/Import/NativeWorkbookGrid.swift`)
- Excel serial days count from 1899-12-30, which absorbs the 1900 leap-year error, or from 1904-01-01. The time of day is dropped. (`Sources/VeyrandiApplication/Import/NativeWorkbookGrid.swift`)
- In a format code, `\d` and `_d` are a literal and a padding character, not a day part. (`Sources/VeyrandiApplication/Import/NativeWorkbookGrid.swift`)
- `NativeWorkbookGrid` skips title rows above the table. The header is the first row with the highest count of filled cells among the first twenty rows. (`Sources/VeyrandiApplication/Import/NativeWorkbookGrid.swift`)
- A bank export is far below the row and column limits. A sheet with more rows gives no sheet. A cell past the column limit is not kept. (`Sources/VeyrandiApplication/Import/NativeWorkbookGrid.swift`)
- `maximumRecords` bounds memory. A stream of empty records would otherwise take many times its size in memory. (`Sources/VeyrandiApplication/Import/NativeXLSReader.swift`)
- `NativeBIFFReader` reads a record and its CONTINUE records as one sequence. Unicode runs that cross into a CONTINUE record start again with a new option byte. (`Sources/VeyrandiApplication/Import/NativeXLSReader.swift`)
- `cells` reads a sheet part as a stream and stops at the row limit, so a large sheet never fills memory first. It returns nil for a sheet over the row limit. (`Sources/VeyrandiApplication/Import/NativeXLSXCells.swift`)
- The cell reference is optional in the XLSX format. A writer that omits it lists the cells in order. (`Sources/VeyrandiApplication/Import/NativeXLSXCells.swift`)
- An ISO 8601 date cell uses the first ten characters as the day. A time of day is dropped. (`Sources/VeyrandiApplication/Import/NativeXLSXCells.swift`)
- `NativeXLSXReader` inflates each part as a stream into the XML parser. It never holds an inflated part. A password-protected workbook is an OLE file, not a ZIP archive. (`Sources/VeyrandiApplication/Import/NativeXLSXReader.swift`)
- `read` stops the parser when `each` returns false. A large part is never held as a list of events, and a part over a limit is not read to its end. (`Sources/VeyrandiApplication/Import/NativeXMLEvents.swift`)
- `NativeZipArchive` reads stored and deflated entries only. An encrypted entry or a ZIP64 archive is unreadable. It holds the file bytes once and inflates an entry through a stream. (`Sources/VeyrandiApplication/Import/NativeZipArchive.swift`)
- `directoryReach` bounds the tail read. A directory that starts before this reach has more entries than a workbook has. (`Sources/VeyrandiApplication/Import/NativeZipArchive.swift`)
- `NativeZipEntryStream` inflates into the reader buffer, so memory is that buffer and not the entry size. The declared size bounds the output. A stream that ends with fewer bytes is an error. (`Sources/VeyrandiApplication/Import/NativeZipArchive.swift`)

### VeyrandiApplication: Design rules

- `plain` removes emoji from imported names and notes. The app draws no imported emoji (DESIGN.md section 2). (`Sources/VeyrandiApplication/Import/NativeImportValues.swift`)

### VeyrandiApplication: Security

- `NativeXMLEvent` parsing never resolves external entities. (`Sources/VeyrandiApplication/Import/NativeXMLEvents.swift`)

### VeyrandiApplication: XLS import

- An RK value is a 30-bit integer or the high 30 bits of a double. It can be divided by 100. (`Sources/VeyrandiApplication/Import/NativeBIFFSheet.swift`)

### VeyrandiUI: Bank import

- A category name is unique. One name under two groups makes one category, so the review lists the other groups. (`Sources/VeyrandiUI/Import/NativeBankImportAccounts.swift`)
- The review lists the first 300 rows only. The counts and the import cover every row. (`Sources/VeyrandiUI/Import/NativeBankImportReview.swift`)
- Choosing, mapping and reviewing create nothing. Only the import button commits. (`Sources/VeyrandiPresentation/Import/NativeBankImportSession.swift`)
- A map choice that changed during the check has its own evaluation. The person reviews the rows of that evaluation. (`Sources/VeyrandiPresentation/Import/NativeBankImportSession.swift`)
- The commit writes only what the person reviewed. A changed book shows the new rows first. (`Sources/VeyrandiPresentation/Import/NativeBankImportSession.swift`)

## Checks

[Rules and their checks](../rules.md) maps the rules of this document to these checks:
[`xml-external-entities`](../rules.md#source-rules).
