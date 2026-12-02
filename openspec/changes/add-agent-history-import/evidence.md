# Evidence

## Task 1.1: origin of an import row (2026-12-02)

Base: `main` at `37d1e09b8`, branch `feat/history-origin`. Logs are in `.local-output/add-mac-agent-access/` of the main checkout (`history-*`).

- `LedgerEventOrigin` gets an optional `imported` value (`LedgerEventImport`): the import identifier, the source kind (statement, message, receipt, other), the source label of at most 60 characters, an optional quote of at most 200 characters, and the set of inferred fields (category, counterparty, kind, date). The archive form is `LedgerWireEventOrigin.imported`; an unknown kind, an unknown field, or a field two times is refused.
- The core keeps the origin of the first save and removes from the inferred set each field whose value a later command of the person changes. A command with an agent receipt keeps the set. The quote folds each run of white space into one space.

| Scenario or rule | Test | Result |
| --- | --- | --- |
| Limits of the label and the quote; folded white space; an empty quote | `LedgerEventOriginTests` "The source label holds at most 60 characters and the quote at most 200" | passed |
| A note change keeps the set; a date change of the person removes `date`; a date change of an agent keeps the set | `LedgerEventOriginTests` "A change of an inferred field removes it from the set and keeps the origin" | passed |
| Person changes an inferred category (spec scenario) | `NativeRecordEditTests.aCategoryChangeOfAnImportedRecordRemovesOnlyTheInferredCategory` | passed |
| An agent category change, then trash and restore, keep the whole origin | `NativeAgentRecordOriginTests.anAgentChangeKeepsTheInferredFieldsAndTrashAndRestoreKeepTheImportOrigin` | passed |
| The archive returns an imported origin and refuses a damaged one | `LedgerWireEventOriginTests` "An imported origin returns with its source, quote, and inferred fields, and a broken one is refused" | passed |

An independent review of the patch found the place of the rule sound and found two points that are fixed: an agent edit removed the inferred mark, and a quote with a line break or a tab was refused. Recorded and not changed: the core refuses a quote with a format character, such as a zero-width joiner or a direction mark; the staging of task 2.1 must clean the quote before it reaches the core, with the card number mask. The import identifier stays opaque, so a restore into a new space keeps it as it is.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Package tests | the Swift Testing helper on the complete bundles `VeyrandiCoreTests`, `VeyrandiApplicationTests`, `VeyrandiPersistenceTests`, `VeyrandiCLITests` | 0, 0, 0, 0 | 1888, 1740, 576, and 11 tests passed | `history-test-*.log`, `history-build-*.log` |
| Mac app | `xcodebuild ... -scheme VeyrandiMac build` with the local entitlements | 0 | built (before the last review fixes, which touch the core and tests only) | `history-mac-build.log` |
| Lint | `mise exec -- ./tools/lint.sh` | 0 | passed | `history-lint.log` |

## Task 1.2: the history boundary (2026-12-02)

Base: `main` at `97b6c2416`, branch `feat/history-boundary`. Logs are in `.local-output/add-mac-agent-access/` of the main checkout (`boundary-*`).

The balance rule of `docs/domain-model.md` already made history safe; this task adds the proof and the text.

| Rule | Test | Result |
| --- | --- | --- |
| An event before the opening of its account changes no balance on any date | `LedgerHistoryBoundaryTests` "An event before the opening of its account changes no balance on any date": three imported expenses before an opening on 2026-11-01; for each of 427 days from 2025-12-01 to 2027-01-31, `balances(asOf:)` and `balance(for:asOf:)` equal those of the book without them; the balance before the opening stays unknown and the balance on 2026-11-02 is 90 | passed |

Documents: `docs/domain-model.md` gets the history boundary in "Dates and balances", the record origin in "Actuals, edits, and classification", and a worked example; `docs/data-model.md` gets the record origin in the row of `LedgerEvent`. A manual read of both documents against `design.md` ("History is the period before the opening", "Origin of an import row") found no conflict.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Core tests | the Swift Testing helper on the complete bundle `VeyrandiCoreTests` | 0 | 1932 tests in 328 suites passed | `boundary-test.log`, `boundary-build.log` |
| Lint | `mise exec -- ./tools/lint.sh` | 0 | passed | `boundary-lint.log` |

## Task 1.3: agent rows in the import types (2026-12-02)

Base: `main` at `1a372b68f`, branch `feat/history-import-rows`. Logs are in `.local-output/add-agent-history-import/` of the main checkout (`rows-*`).

A `NativeImportFile` with source lines is a history file. Each case below is a `NativeImportHistoryRowTests` test in `VeyrandiApplicationTests`.

| Rule | Test | Result |
| --- | --- | --- |
| Each built event carries the origin of its line; history changes no balance | "A history expense keeps its origin and changes no balance" | passed |
| History boundary: a row on or after the opening of its account, or of the second account of a transfer, gets the opening issue | "A row on or after the opening of its account is not history" (2026-09-23 ready; 2026-09-24 and 2026-10-02 fail; a transfer into an account on its opening day fails) | passed |
| A bank file import has no boundary | "A file import has no history boundary" | passed |
| Transfer row with two account units | "A transfer between two accounts of the book moves both and keeps each balance" (one transfer principal, −40 and +40, no split, both balances unchanged) | passed |
| One-sided transfer with the report exclusion | "A transfer to an account outside the book is a payment out of reports" (expense and income, both excluded from reports) | passed |
| A transfer to its own account | "A transfer to its own account fails with the transfer issue" | passed |
| Transfer to a planned account, and to a skipped plan | "A transfer to a planned account moves into it, and a skipped plan makes it one-sided" | passed |
| Statement sources before message sources | "A statement row is staged before a message row of the same purchase" (the message row is the possible duplicate of the statement row; two rows of one source stay ready; the approval adds the statement row only) | passed |
| A transfer in the statements of both accounts | "A transfer in the statements of both accounts is one transfer" | passed |
| A one-sided transfer against an added record | "A one-sided transfer of a later import matches the payment that an earlier import added" | passed |
| Same line and removed import through `bankImportRow` | "A source line is added one time, and a removed import frees it" (the line of an added import is a duplicate, another line with the same values is a possible duplicate of the record, and after the removal both lines are ready and added) | passed |
| The same import after its removal | "The same import after its removal ends its evaluation and holds its rows as added" | passed |

An independent review found a loop without end in the generation of a history file after an undo, a transfer that matched on one account only, a one-sided transfer keyed as a transfer, an extra transfer issue on a row with a failed account, a category check on transfer rows, and a transfer row as a repeat proposal. Each is fixed and has a test above where it changes a row state. The review points that the server owns (a transfer row with no second account, the opening date in the state, unique source labels, the archived zero opening of a planned account) are in `design.md` and task 2.1.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Package tests | the Swift Testing helper on the complete bundles `VeyrandiApplicationTests`, `VeyrandiPersistenceTests`, `VeyrandiCLITests` | 0, 0, 0 | 1791, 576, and 11 tests passed | `rows-test-*.log`, `rows-build-*.log` |
| UI module | `swift build --target VeyrandiUI` (the two new issue texts) | 0 | built | `rows-build-ui.log` |
| Xcode project | `mise exec -- python3 tools/verify-project.py --write`, then without `--write` | 0, 0 | current | `rows-verify-project*.log` |
| Tool tests | `mise exec -- python3 -m unittest discover -s tools/tests` | 0 | 581 tests passed | `rows-tool-tests.log` |
| Lint | `mise exec -- ./tools/lint.sh` | 0 | passed | `rows-lint.log` |
| Specification | `./tools/openspec.sh validate add-agent-history-import --strict --no-interactive` | 0 | valid | `rows-openspec.log` |

## Task 1.4: the report option for imported history (2026-12-02)

Base: `main` at `1bbf62551`, branch `feat/history-report-option`. Logs are in `.local-output/add-agent-history-import/` of the main checkout (`report-*`).

`FinancialReportSelection.includesImported` leaves out each event with an import origin, and `FinancialReport.holdsImported` states that the rows hold such an event. `NativeAnalyticsInput.includesImported` carries the option to the analytics report, the places report, and the analytics chart (`NativeOverviewQuery`).

| Rule | Test | Result |
| --- | --- | --- |
| A report with the option equals the report of a book without the import: rows, totals, complete flow totals, groups by category and by day, gaps | `FinancialReportImportedHistoryTests` "A report without imported history equals the report of a book without the import" (`VeyrandiCoreTests`; with the import the report holds 3 more rows, expenses 57.25, income 1200) | passed |
| A period without an imported record has no statement | "A period without an imported record does not hold imported history" | passed |
| An agent record with no import is not history | "An event with an agent origin and no import is not imported history" | passed |
| The analytics report with the option equals the analytics of the book without the import, also with a category filter | `NativeAnalyticsReportTests.analyticsWithoutImportedHistoryEqualAnalyticsOfTheBookWithoutTheImport` (`VeyrandiApplicationTests`) | passed |
| The analytics chart with the option: days, categories, week, totals equal; with the import the days and the week change | `NativeAnalyticsReportTests.chartWithoutImportedHistoryEqualsTheChartOfTheBookWithoutTheImport` | passed |
| The places report with the option equals the places of the book without the import | `NativePlacesReportTests.placesWithoutImportedHistoryEqualPlacesOfTheBookWithoutTheImport` | passed |

An independent review found that the analytics chart ignored the option; the chart query now carries it. The review also asked for the rule of a current record that refers to an imported one, such as a refund of an imported purchase: the option works on each event, and design.md and the spec requirement limit the equality to a book in which no current record refers to an imported one. A follow-up review found no defect and asked for an imported event inside the chart week; the chart test has one.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Package tests | the Swift Testing helper on the complete bundles `VeyrandiCoreTests`, `VeyrandiApplicationTests`, `VeyrandiPersistenceTests`, `VeyrandiCLITests` | 0, 0, 0, 0 | 1935, 1797, 578, and 11 tests passed | `report-test-*.log` |
| UI module | `swift build --target VeyrandiUI` | 0 | built | `report-build-ui.log` |
| Xcode project | `mise exec -- python3 tools/verify-project.py --write`, then without `--write` | 0, 0 | current | `report-verify-project*.log` |
| Tool tests | `mise exec -- python3 -m unittest discover -s tools/tests` | 0 | 584 tests passed | `report-tool-tests.log` |
| Lint | `mise exec -- ./tools/lint.sh` | 0 | passed | `report-lint.log` |
| Specification | `./tools/openspec.sh validate add-agent-history-import --strict --no-interactive` | 0 | valid | `report-openspec.log` |

## Task 1.5: the imported capital value (2026-12-02)

Base: `main` at `2f421fce4`, branch `feat/history-capital-origin`. Logs are in `.local-output/add-agent-history-import/` of the main checkout (`capital-*`).

`CapitalSnapshotOrigin.imported` has the wire form `imported`. The ledger refuses an imported value on a date that already has a value of any origin. The capital history labels the value "Imported" ("Импортировано").

| Rule | Test | Result |
| --- | --- | --- |
| Round trip: the imported value keeps its origin and figures through the archive and a restore | `NativeCapitalSnapshotTests` "An imported capital value keeps its origin in the archive and does not replace a saved value" (`VeyrandiPersistenceTests`; net worth 12,400.00 EUR on 2024-12-31) | passed |
| An imported value does not replace a saved value, and a second imported value for one date fails | the same test (`duplicateIdentity` for both dates; the book keeps one imported and one saved value) | passed |

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Package tests | the Swift Testing helper on the complete bundles `VeyrandiCoreTests`, `VeyrandiApplicationTests`, `VeyrandiPersistenceTests`, `VeyrandiCLITests` | 0, 0, 0, 0 | 1956, 1804, 579, and 11 tests passed | `capital-test-*.log` |
| UI module | `swift build --target VeyrandiUI` | 0 | built; the capital history row is iOS only, so this macOS build does not compile it, and the iOS build of CI checks it | `capital-build-ui.log` |
| Xcode project | `mise exec -- python3 tools/verify-project.py` | 0 | current | `capital-verify-project.log` |
| Tool tests | `mise exec -- python3 -m unittest discover -s tools/tests` | 0 | 584 tests passed | `capital-tool-tests.log` |
| Lint | `mise exec -- ./tools/lint.sh` | 0 | passed | `capital-lint.log` |
| Specification | `./tools/openspec.sh validate add-agent-history-import --strict --no-interactive` | 0 | valid | `capital-openspec.log` |
