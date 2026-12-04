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

## Task 2.1: the staging store and the history tools (2026-12-03)

Base: `main` at `a5dfaaadd`, branch `feat/history-tools`. Logs are in `.local-output/add-agent-history-import/` of the main checkout (`tools-*`).

The store keeps each import in `Automation/Imports/<id>/`: `import.json` (sources and plans), one file in `rows/` for each stage call, and `decision.json`. The files are written atomically, with complete file protection, and are excluded from backup. A stage call names its operation; the same call again returns the stored reply, and a different call with the same operationId fails with `conflict`. The ownership check comes before the replay, so an agent of another grant gets `forbidden`. A row must be of the account that its source declares. The mask replaces each run of 12 or more digits, also with single spaces or dashes between the digits, with `****` and the last four digits. Approval applies the row command and the capital command to the book in memory first, then commits them, and skips capital values that the book already holds, so a failed approval changes nothing and a repeated approval completes.

The scenario "Message and statement of one purchase" now says that the message row is the possible duplicate in either order of staging, as design.md states ("Rows of a statement source are evaluated before rows of a message source").

The tests use the fixture account opening of 2026-09-01, so the boundary rows are 2026-08-31 and 2026-09-01, and the moved opening is 2026-08-01.

| Scenario | Test (`VeyrandiPersistenceTests`) | Result |
| --- | --- | --- |
| Agent stages rows (300 rows; no record found) | `NativeHistoryStageTests.agentStagesRowsWithoutChangingTheBook` | passed |
| Edit grant stages rows | `NativeHistoryStageTests.editGrantStagesRowsForReview` | passed |
| Read grant | `NativeHistoryStageTests.readGrantCannotStage` | passed |
| Undeclared source; quote of 201 characters; one bad amount `12,5O` among 99 valid rows; transfer with one account; unknown category | `NativeHistoryStageTests.rowsFailOneByOne` | passed |
| Row before the opening; row on the opening date; opening moved after the staging | `NativeHistoryStageTests.historyEndsAtTheOpening` | passed |
| Call over the row limit (501 rows); fourth open import | `NativeHistoryStageTests.callsKeepTheLimits` | passed |
| Agent stages after the submit; message with a card number | `NativeHistoryStageTests.submittedImportTakesNoRowsAndMasksDigits` | passed |
| Replay of an operation; another grant cannot stage, check, submit, or list an import | `NativeHistoryStageTests.operationReplaysAndOtherGrantsAreKeptOut` | passed |
| Statement staged two times; statement of an approved import; statement of a removed import | `NativeHistoryApprovalTests.sameSourceLineIsAddedOneTime` | passed |
| Message and statement of one purchase; agent includes a duplicate | `NativeHistoryApprovalTests.likelyDuplicatesAreStagedApart` | passed |
| Closed card of an earlier year; balance after an import of 2,000 rows (500.00 EUR) | `NativeHistoryApprovalTests.approvedPlanAddsAnArchivedAccountWithoutBalance` | passed |
| Rejected import | `NativeHistoryApprovalTests.rejectedImportLeavesTheBook` | passed |
| Net worth of an earlier year; date that has a saved value | `NativeHistoryApprovalTests.approvedCapitalValueIsImported` | passed |
| A capital value saved after the staging stops the approval, and the book stays unchanged | `NativeHistoryApprovalGuardTests.approvalChangesNothingWhenOnePartFails` | passed |
| Statement with balances (difference 5); month without rows (2024-07); source without balances | `NativeHistoryCheckTests.checkReportsBalancesAndEmptyMonths` | passed |

No test stages 50,000 rows; the limit of 50,000 rows for each import is checked in code only.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Package tests | the Swift Testing helper on the complete bundles `VeyrandiCoreTests`, `VeyrandiApplicationTests`, `VeyrandiPersistenceTests`, `VeyrandiCLITests` | 0, 0, 0, 0 | 1956, 1804, 594, and 11 tests passed; Persistence and CLI ran again after the review fixes, which changed only Persistence files | `tools-test-*.log`, `tools-all-checks.log` |
| UI module | `swift build --target VeyrandiUI` | 0 | built before the review fixes | `tools-build-ui.log` |
| Xcode project | `mise exec -- python3 tools/verify-project.py` | 0 | current, after `--write` added the four test files | `tools-verify-project.log` |
| Tool tests | `mise exec -- python3 -m unittest discover -s tools/tests` | 0 | 578 tests passed | `tools-tool-tests.log` |
| Lint | `mise exec -- ./tools/lint.sh` | 0 | passed | `tools-lint.log` |
| Specification | `./tools/openspec.sh validate add-agent-history-import --strict --no-interactive` | 0 | valid | `tools-openspec.log` |
| Review | `reviewer` agent on the patch | n/a | no blocker; fixed: approval that fails in its second part, a row of another account than its source, replay before the ownership check, an operationId used in two imports, transfer to the same account, period bounds, capital values per call, month-end capital dates, names of archived accounts and categories, digit groups with spaces or dashes; left for later tasks: approval in parts (task 3.2), a corrupt import file that stops the import tools of the book, the length of payee and note | n/a |

## Task 2.2: the history import skill and the short rules (2026-12-03)

Base: `main` at `3290e5e4a`, branch `feat/history-skill`. Logs are in `.local-output/add-agent-history-import/` of the main checkout (`skill-*`).

The skill `skill://veyrandi-history-import/SKILL.md` (`NativeAgentGuidance.historyImport`) has the steps scope, map, parse, stage, check, and submit and report, each with a completion criterion, and the errors of the history tools. The instructions get a History section with the five short rules and a pointer to the skill. The CLI host and the Mac host serve both skills and the three history tools; before this task the Mac host did not serve the history tools.

The tool message for the limit of waiting imports now asks for a review by the person, because a submitted import still waits. The link in `docs/ci.md` now points to the archived evidence of the hosted runner change; the tool test for document links failed on `main` without it.

| Scenario | Test (`VeyrandiPersistenceTests`) | Result |
| --- | --- | --- |
| Skill list: both skills, each with the size and digest of its file, equal to `resources/read`; `skills/get` for each | `NativeAgentSkillTests.aClientWithTheSkillsExtensionGetsEachSkillWithTheSizeAndDigestOfItsFile` | passed |
| The instructions state the five short rules; the frontmatter of each skill is valid | `NativeAgentSkillTests.theInstructionsStateEachRuleAndTheSkillNamesToolsOfTheServer` | passed |

The first test run found a summary with `: `, which breaks the YAML frontmatter; the summary was changed.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Package tests | `swift build -Xswiftc -warnings-as-errors --target <bundle>` and the Swift Testing helper on `VeyrandiPersistenceTests` and `VeyrandiCLITests` | 0, 0 | 594 and 11 tests passed | `skill-build-*.log`, `skill-test-*.log` |
| UI module | `swift build --target VeyrandiUI` | 0 | built | `skill-build-ui.log` |
| Mac app | `xcodebuild -scheme VeyrandiMac -destination 'platform=macOS' build` with the local entitlements of docs/testing.md | 0 | built | `skill-build-mac.log` |
| Xcode project | `mise exec -- python3 tools/verify-project.py` | 0 | current | `skill-verify.log` |
| Tool tests | `mise exec -- python3 -m unittest discover -s tools/tests` | 0 | 578 tests passed | `skill-unittest.log` |
| Lint | `mise exec -- ./tools/lint.sh` | 0 | passed | `skill-lint.log` |
| Specification | `./tools/openspec.sh validate add-agent-history-import --strict --no-interactive` | 0 | valid | `skill-openspec.log` |
| Review | `reviewer` agent on the patch | n/a | fixed: a staged possible duplicate cannot be staged again with allowDuplicate (the skill now sets it in the first call), a submit does not free a waiting slot, the Mac host had the skill without the tools, the states excluded and includedByAgent, the errors for a used operationId and the import limit, `skills/get` for the history skill | n/a |

## Task 2.3: the history import through the CLI process (2026-12-03)

Base: `main` at `bffc82c0b`, branch `test/history-cli-process`. Logs are in `.local-output/add-agent-history-import/` of the main checkout (`cli-*`).

`VeyrandiCLIAgentTests.anAgentProcessStagesAStatementOf600RowsInTwoCallsAndSubmitsIt` starts the built `veyrandi mcp` process with a grant of the propose level on a synthetic book that opens on 2026-01-01. It sends one JSON-RPC line at a time and reads one reply line for each, because the second call needs the `importId` of the first reply. It stages a synthetic statement of 600 rows from 2025 in two calls (500 rows, then 100 rows), calls `history_check` and `history_submit`, and reads `proposals`. The test checks the reply id of each call, that each row is `staged`, the total of 600, a check with no row left out, the state `submitted` of the import with 600 rows, exit status 0 after the input closes, and a `LedgerBook` equal to the book before the process started.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| CLI tests | `swift build -Xswiftc -warnings-as-errors --product veyrandi`, the same build of `VeyrandiCLITests`, and the Swift Testing helper on that bundle | 0 | 12 tests passed | `cli-build-*.log`, `cli-test-VeyrandiCLITests.log` |
| Tool tests | `mise exec -- python3 -m unittest discover -s tools/tests` | 0 | passed | `cli-unittest.log` |
| Lint | `mise exec -- ./tools/lint.sh` | 0 | passed | `cli-lint.log` |
| Specification | `./tools/openspec.sh validate add-agent-history-import --strict --no-interactive` | 0 | valid | `cli-openspec.log` |
| Review | `reviewer` agent on the patch | n/a | fixed: the reply id of each call, the total of 600, the empty `notIncluded` list of the check, and the id of the listed import are now checked. Not changed: the line reader has no deadline, and a server that stops without a reply holds the test until the CI job time limit | n/a |

The test changes no product source, so the package tests of other targets, the UI module, and the Mac app were not run again.

## Task 2.4: the agent as an import source in the integrations document (2026-12-03)

Base: `main` at `b0b4ecb8e`, branch `docs/history-agent-source`. Logs are in `.local-output/add-agent-history-import/` of the main checkout (`docs-*`).

`docs/architecture/integrations.md` gets the section "Agent history import" after "One evidence and commit path". It states that the agent is an import source of that path, the three history tools and the skill, why the agent and not the app reads the files, the boundary before the opening date, why history changes no balance, the reuse of the file import types, the origin, the `bankImportRow` key and the unique source labels, the possible duplicate match and the order of statements and messages, transfer rows, capital values, the staging folder, the three limits, the approval and its two commands, the provider and instruction risk and its control, and which parts are implemented and which are planned.

Manual read: the design statements match the sections "History is the period before the opening", "Origin of an import row", "Import rows reuse the file import", "Import staging", "Capital values of earlier years", "History tools and guidance", "Hosts", and "Risks / Trade-offs" of design.md. These statements come from the code and not from design.md: the folder beside `Automation/Proposals` and the backup exclusion (`NativeHistoryImportStore.swift`), the limits of 500 rows for each call, 50,000 for each import, and 3 open or submitted imports for each grant (`NativeHistoryImportStore.swift`, `NativeHistoryStage.swift`), and the approval in one command for the rows and a second for the capital values (`NativeHistoryReview.swift`). No product code calls the approval yet, so the document says that the Mac review page is planned. The section names no list of import states, because the states partly added and added come with task 3.2.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Tool tests, including the document links | `mise exec -- python3 -m unittest discover -s tools/tests` | 0 | 578 tests passed | `docs-unittest.log` |
| Lint | `mise exec -- ./tools/lint.sh` | 0 | passed | `docs-lint.log` |
| Specification | `./tools/openspec.sh validate add-agent-history-import --strict --no-interactive` | 0 | valid | `docs-openspec.log` |
| Review | `reviewer` agent on the patch against design.md and the code | n/a | fixed: the approval was called implemented although only the store operation exists; "agent process" now reads "server process"; the section now states the two approval commands, capital values, transfer rows, the account with no opening, the duplicate targets and the reason for the statement order, the unique source labels, the open or submitted limit, the optional quote, and the provider and instruction risk. The document names no file protection, because its effect on the Mac container was not checked. | n/a |

The change is documentation only, so no Swift build or test ran.

## Task 3.1: the import review on the Mac (2026-12-03)

Base: `origin/main` at `839f8c81b`, branch `feat/history-mac-review`. Logs are in `.local-output/add-agent-history-import/` of the main checkout (`review-*`).

The Review page of the Mac app shows each history import of the open book above the proposals. A submitted import shows its agent and time, the period, the rows to add of all rows, the count of capital values, each source with its account, kind, row count, and balance check, the totals for each category and kind, and the rows. Rows that need attention (possible duplicates with the source of their match, rows the agent or the person kept as separate, rows that cannot be added) come first. Each row has an include switch and, if it is not a transfer, a category menu with the categories that permit its kind; "Inferred" marks a category that the agent inferred. A source switch excludes all rows of a source. Approve is unavailable while the review of the current choices is calculated, and it stores every possible duplicate that the person did not include as excluded. Approve calls `NativeHistoryImportStore.approve` and Reject calls `reject`; an approved or rejected import shows its state. The privacy cover of the window hides the page. English and Russian strings are in the String Catalog.

`NativeHistoryImportReview` (Persistence) builds this model from the stored rows, the decision, and the current book. `NativeHistoryDecision.categories` holds the category corrections; the evaluation applies them before the check and the approval, and a corrected row loses its inferred category mark. `NativeHistoryImportStore.summaries(book:)` reads the rows of submitted imports only, so the page does not read the rows of resolved imports again. The helpers of the Mac agent UI tests moved to `MacAgentTestSupport.swift`. `tools/test-mac.py` stages a synthetic import for each of the two new tests, checks the conflict of a stage call after the submit, and after each decision reads the import state and the records through the grant.

| Scenario | Test |
| --- | --- |
| Person approves a part of an import | `NativeHistoryReviewTests.reviewShowsAttentionRowsFirstAndApprovesTheSourcesThePersonKeeps`; `MacHistoryReviewTests.testThePersonApprovesAPartOfAnImportWithACorrectedCategory` (excludes the message source, approves, reads the Journal; the runner reads two records through the grant) |
| Category corrected in the review | `NativeHistoryReviewTests.categoryCorrectedInTheReviewLeavesNoInferredMark`; the same UI test changes an inferred category and the runner checks the category of each record |
| Person rejects an import | `MacHistoryReviewTests.testAPersonRejectsAnImportInRussianAndTheAgentReadsIt` (the runner reads the `rejected` state and no record); `NativeHistoryApprovalTests.rejectedImportLeavesTheBook` |
| Agent stages after the submit | `tools/test-mac.py` checks the `conflict` of a stage call after the submit; existing stage tests |
| Screen privacy | the approve UI test hides the book and checks that no name, source, quote, count, or amount stays |

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Lint | `mise exec -- ./tools/lint.sh` | 0 | passed | `review-lint-3.log` |
| Tool tests | `mise exec -- python3 -m unittest discover -s tools/tests` | 0 | 578 tests passed | `review-unittest-2.log` |
| Xcode project | `mise exec -- python3 tools/verify-project.py` | 0 | current | `review-verify-2.log` |
| Specification | `./tools/openspec.sh validate add-agent-history-import --strict --no-interactive` | 0 | valid | `review-openspec-2.log` |
| Screen text | `python3 tools/screen_text_lint.py Mac/Localizable.xcstrings` | 0 | passed | `review-screen-text-2.log` |
| Persistence tests | `swift build -Xswiftc -warnings-as-errors --target VeyrandiPersistenceTests` and the Swift Testing helper on that bundle | 0 | 596 tests passed | `review-build-VeyrandiPersistenceTests-3.log`, `review-test-VeyrandiPersistenceTests-3.log` |
| Mac build | `xcodebuild -scheme VeyrandiMac ... build-for-testing` (local entitlements, no team) | 0 | succeeded | `review-build-mac-5.log` |
| Mac UI tests | `python3 tools/test-mac.py .local-output/mac-local/Build/Products/VeyrandiMac_*.xctestrun --results .local-output/mac-tests-review-5` | 65 | both `MacHistoryReviewTests` passed, and 9 of 11 other tests passed. `testExpenseAcrossWindowsAndRelaunch` failed with "Neither element nor any descendant has keyboard focus", and `testReopenedWindowReadsAnExpenseCommittedWithAllWindowsClosed` failed because Command-W did not close the window. The load average of the shared Mac was above 200, and other sessions ran UI tests at the same time. In runs 3 and 4 the first test passed; the second test failed in each run at a different step (setup, level menu, Command-W). This patch does not change the window, the expense entry, or the Agent access panel. | `review-mac-tests-5.log` |
| Screens | the `review`, `review-ru`, and `source-excluded` screenshots of the UI tests, read against DESIGN.md section 1 and the `ios-accessibility` and `ios-localization` checklists of task 9.2 | n/a | attention rows first, each switch has the label "Add" and the row name, each row is one accessibility container, Russian strings are complete, and the screen keeps one action pair | `review-shots/` |
| Review | `reviewer` agent on the patch, two passes | n/a | fixed: the review now waits for the calculation of the current choices before Approve, possible duplicates that the person did not include are stored as excluded, expense totals show as negative, the summaries do not read the rows of resolved imports, the category menu lists only the categories that permit the row kind, the duplicate shows the source of its match, the approve re-read records a failure, and the Russian word for an inferred category. Not changed: the possible duplicates go into `excludedRows`, which is the intended record of the choice | n/a |

## Task 3.2: the addition in parts, its continuation, and the removal (2026-12-03)

Base: `feat/history-mac-review` at `e17f40a27`, branch `feat/history-mac-parts`. Logs are in `.local-output/add-agent-history-import/` of the main checkout (`parts-*`).

`NativeImportCommand.parts` splits the prepared command of the rows into commands of at most 500 events. The first part also holds the accounts and categories that the import plans. The events are in date order, and each part gets an operation id and a digest from the operation id of the whole command and the part number, so a part that is sent again replays and adds no record. The approval stores the parts and the capital command in the folder of the import and sets the state `approved`. `NativeHistoryImportStore.add` commits the parts in order and sets `partlyAdded` after each part and `added` after the last part. The first part also carries the expected revisions of the prepared command. A continue reads the parts in order and skips each part whose operation id the journal holds or a trash purge closed, so it commits only the parts that are missing. An approval writes the parts folder again and removes the parts of an earlier attempt. `NativeImportCommand.remove` moves each active record of the import to the trash in one command, which is one trash group, and the import gets the state `removed`. When no record of the import is active, for example after the person moved them to the trash, the removal commits no command and sets the state `removed`. The removal uses the reason of the bank import undo, so the evaluation does not count the trashed rows as imported, and an agent can stage them again.

The Review page shows "Partly added" with Continue, "Added" with Remove and a confirmation, and "Removed". The Review badge counts an approved or partly added import. A Debug build reads `VEYRANDI_MAC_TEST_PART_LIMIT` to stop after that number of parts, which the UI test uses to stop an addition before it relaunches the app. After an approval, a continue, or a removal, also one that fails, the Mac window reads the book and the imports again.

Deviations from the design: the removal is one command and not commands of at most 500 events, because a trash group is the result of one removal command, and the restore of one group must bring back all the records. The removal keeps the capital values of the import: the ledger has no command that deletes or trashes a capital snapshot, and a snapshot with the same identifier cannot be written again. So the capital history of a removed import stays in the book; a later change can add a capital snapshot removal. A restore brings back the records, and the import keeps the state `removed`.

| Scenario | Test |
| --- | --- |
| App quits during the addition | `NativeImportPartsTests.theContinueActionAfterAStopAddsEachRowOneTime` (4,000 rows in 8 parts in date order, a stop after 1,500, then a replay of all parts gives 4,000 records); `NativeHistoryPartsTests.anAdditionThatStopsIsPartlyAddedThenContinuesAndIsRemoved` (600 rows stop after one part as `partlyAdded`, a part committed with no state saved, then the continue gives 600 records with one row key each); `MacHistoryReviewTests.testAnAdditionStoppedByARelaunchContinuesAndTheImportIsRemoved` (the app stops after one part, relaunches, shows "Partly added", continues, and the runner reads 600 records) |
| Remove and restore | `NativeImportPartsTests.removalTrashesTheRecordsOfTheImportAsOneGroupThatRestores` (2,000 records in one trash group, accounts and categories stay, a second removal makes no command, the restore gives 2,000 records with their origin); the Persistence and UI tests above remove the import and read no active record |
| Removed import in analytics | the removal trashes the records, and analytics read only records with a financial effect; the Persistence test checks that no record of the import has a financial effect. The capital values stay (deviation above) |
| Statement of a removed import | `NativeHistoryPartsTests.anAdditionThatStopsIsPartlyAddedThenContinuesAndIsRemoved` stages three rows of the removed import again and reads `staged` |

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Lint | `mise exec -- ./tools/lint.sh` | 0 | passed | `parts-lint-2.log` |
| Tool tests | `mise exec -- python3 -m unittest discover -s tools/tests` | 0 | 578 tests passed | `parts-unittest-2.log` |
| Xcode project | `mise exec -- python3 tools/verify-project.py` | 0 | current | `parts-verify-2.log` |
| Specification | `./tools/openspec.sh validate add-agent-history-import --strict --no-interactive` | 0 | valid | `parts-openspec-2.log` |
| Screen text | `python3 tools/screen_text_lint.py Mac/Localizable.xcstrings` | 0 | passed | `parts-screen-text.log` |
| Application tests | `swift build -Xswiftc -warnings-as-errors --target VeyrandiApplicationTests` and the Swift Testing helper on that bundle | 0 | 1,812 tests passed | `parts-build-VeyrandiApplicationTests-2.log`, `parts-test-VeyrandiApplicationTests-2.log` |
| Persistence tests | `swift build -Xswiftc -warnings-as-errors --target VeyrandiPersistenceTests` and the Swift Testing helper on that bundle | 0 | 597 tests passed | `parts-build-VeyrandiPersistenceTests-2.log`, `parts-test-VeyrandiPersistenceTests-2.log` |
| Mac build | `xcodebuild -scheme VeyrandiMac ... build-for-testing` (local entitlements, no team) | 0 | succeeded | `parts-build-mac-2.log` |
| Mac UI tests | `python3 tools/test-mac.py .local-output/mac-local/Build/Products/VeyrandiMac_*.xctestrun --results .local-output/mac-results-parts-2` | 65 | the three `MacHistoryReviewTests` passed; the runner read 600 records with one row key each after the continue, and no active record after the removal. 8 of 9 other tests passed. `testReopenedWindowReadsAnExpenseCommittedWithAllWindowsClosed` failed again because Command-W did not close the window, the same step as in the Task 3.1 runs; this patch does not change the window or the Agent access panel | `parts-mac-tests-2.log` |
| Screens | the `partly-added` screenshot of the UI test | n/a | the import row shows "Partly added" with Continue, and the Review badge counts it | `review-shots/parts-partly-added.png` |
| Review | `reviewer` agent on the patch | n/a | fixed: the approval clears the parts of an earlier attempt, the removal works when no record of the import is active, the continue skips committed and purged parts, the first part carries the expected revisions, and the Mac window reads the book and the imports again after a failed action. Not changed: the capital values stay after a removal (deviation above), and the store takes its lock for each part, which keeps a long addition from blocking the review | n/a |

## Task 3.4: the size of a 500-event command in sync (2026-12-03)

Base: `main` at `839f8c81b`, branch `claude/history-sync-size-aeeefe`. Logs are in `.local-output/add-agent-history-import/` of the main checkout (`sync-*`).

The sync unit is one encrypted ledger command. `CloudKitSyncTransport.setCiphertext` keeps a sealed command of at most 700,000 bytes (`NativeSyncEnvelope.inlineLimit`) in the record and sends a larger one as a CloudKit asset. `NativeSyncEnvelope` refuses more than 64 MiB (`NativeSyncEnvelope.assetLimit`, 67,108,864 bytes), so the asset limit is the limit of the transport. The upload sends a command over 1,000,000 bytes (`NativeSyncEngine.batchBytes`) alone in one request.

`HistoryImportSyncTests.anApprovedPartOfFiveHundredEventsFitsTheSyncTransportAndReachesASecondStore` stages 500 rows (`NativeHistoryImportStore.callLimit`) through `history_stage` in one call, submits them, and approves them with `NativeHistoryImportStore.approve` into the SwiftData ledger of a synthetic Mac device. A third of the rows are expenses of a book account, a third are transfers between two book accounts, and a third are expenses of a planned account; the import also plans one category. Each row has the largest number of characters that each limit permits, in Cyrillic (2 bytes in each character): a 60-character agent name and source label, a 100-character reference, a 200-character quote, an 80-character payee, a 500-character note, and all four inferred fields. The device syncs through the test double `NativeSyncTestCloud` with `CryptoKitSyncCrypto`. A second synthetic device joins with the recovery kit, syncs, and holds 500 imported events equal to the events of the first device, with their import origins, and the planned account.

| Value | Bytes |
| --- | --- |
| Plain payload of the command | 1,719,263 |
| Sealed command | 1,719,307 |
| Inline limit | 700,000 |
| Asset limit | 67,108,864 |

The sealed command goes as an asset and uses 2.6% of the asset limit, so the part size stays at 500 events and no constant changes. Task 3.2 can keep commands of at most 500 events. At this size, about 200 events fit in the inline limit. The test records the sizes as the attachment `sync-attachments/history-500-sync-size.txt` and checks that the sealed command is larger than the inline limit and smaller than 5% of the asset limit.

The text limits count characters, not bytes, and one character can hold many combining marks. design.md records this as a risk, and a byte limit on each text at `history_stage` is a follow-up.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Integrations tests | `swift build -Xswiftc -warnings-as-errors --target VeyrandiIntegrationsTests` and the Swift Testing helper on that bundle with `--filter "HistoryImportSyncTests\|PersonalBookRoundTripTests\|NativeSyncEngineTests"` | 0, 0 | 21 tests in 5 suites passed | `sync-build-VeyrandiIntegrationsTests.log`, `sync-test-VeyrandiIntegrationsTests.log` |
| Xcode project | `mise exec -- python3 tools/verify-project.py --write`, then without `--write` | 0, 0 | the new test file joined the project; current | `sync-verify-write.log`, `sync-verify.log` |
| Tool tests | `mise exec -- python3 -m unittest discover -s tools/tests` | 0 | 578 tests passed | `sync-unittest.log` |
| Lint | `mise exec -- ./tools/lint.sh` | 0 | passed | `sync-lint.log` |
| Specification | `./tools/openspec.sh validate add-agent-history-import --strict --no-interactive` | 0 | valid | `sync-openspec.log` |
| Review | `reviewer` agent on the patch | n/a | fixed: the task box was checked before the sizes were in this file; the rows now hold transfers with two movements and a planned account; the test checks the asset path and the headroom instead of the limit that the envelope already enforces; the second device is compared on whole events; the two status checks are separate. Recorded, not fixed: the character limits do not bound bytes (risk in design.md, follow-up). | n/a |

The change adds one test and changes no product source, so the package tests of other targets, the UI module, and the Mac app were not run again.

## Byte limits on history text (2026-12-03)

Base: branch `test/history-sync-size` at `fea726cec` (task 3.4), branch `fix/history-text-bytes`. Logs are in `.local-output/` of the worktree `trusting-heisenberg-1b8f1f` (`bytes-*`).

The character limits did not limit bytes, because one character can hold many combining marks. Each text that `history_stage` accepts now also has a limit in UTF-8 bytes: 4 bytes for each character of its character limit, and 400 bytes for the payee and 2,000 bytes for the note, which have no character limit. The source label and the agent name hold at most 240 bytes, the quote 800, the reference 400, the key of a planned account or category 240, and its name 160. The stage refuses a row over a limit with a row error that names the field and the limit in bytes, and it refuses a source declaration or a plan over a limit for the whole call. A grant name becomes the agent name of each record, so `NativePersonalAPIStore.issue` refuses a name over 240 bytes. `LedgerEventImport` and `LedgerEventOrigin` refuse text over their limits too. The reference does not reach the command (it goes into a hash), and a second account of a transfer that is not an account of the book or the plan stays out of the command. Both have a byte limit (400 and 240) because the stage keeps them. The payee and the note reach the command as one note: the payee, "; ", and the note, cut at 500 characters.

`NativeHistoryStageTests.combiningMarksCountAsBytes` stages rows that each hold one character with combining marks, 1 byte over the limit, in the quote, the payee, the note, the reference, and the second account of a transfer. The stage refuses each row, names the field, and states the limit in bytes. A row with each text exactly at its byte limit is staged. A source label of one character with 450 marks fails the call and names `sources[0].label` and 240 bytes; a planned category name 1 byte over its limit fails the call and names 160 bytes. `LedgerEventOriginTests` checks the byte limits of the source label, the quote, and the agent name at the limit and 1 byte over it. `NativePersonalAPITests.nameBytes` issues a grant with a 60-character name of 240 bytes and refuses a 1-character name of 241 bytes.

`HistoryImportSyncTests` now fills each text to its byte limit, or 1 byte under it, with combining marks, with the character count at each character limit: source label, reference, quote, agent name, and the names of the planned account and category. The payee and the note get 400 and 2,000 bytes in a few characters, so the note of each event holds about 2,400 bytes. This is a large case at the new limits, not the upper bound: The command is JSON, which writes a quotation mark or a backslash in 2 bytes and a control character in 6 bytes. The source label, the quote, and the agent name hold no control character, but the payee and the note can. So the text of one event is at most about 17,000 bytes in the command, and a 500-event command is at most about 9.4 MB with its other data: 14% of the asset limit.

| Value | Bytes |
| --- | --- |
| Plain payload of the command | 2,747,363 |
| Sealed command | 2,747,407 |
| Inline limit | 700,000 |
| Asset limit | 67,108,864 |

The sealed command uses 4.1% of the asset limit, so the test check (less than 5% of the asset limit) holds, and the part size stays at 500 events. The attachment `bytes-attachments/history-500-sync-size.txt` records the sizes.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Test targets | `mise exec -- swift build --jobs 4 -Xswiftc -warnings-as-errors --target <bundle>` for `VeyrandiCoreTests`, `VeyrandiApplicationTests`, `VeyrandiPersistenceTests`, `VeyrandiIntegrationsTests`, `VeyrandiCLITests` | 0, 0, 0, 0, 0 | built with no warning | `bytes2-build-*.log` |
| Package tests | the Swift Testing helper on those bundles with `--filter` `LedgerEventOriginTests\|LedgerHistoryBoundaryTests\|FinancialReportImportedHistoryTests`; `NativePersonalAPI\|NativeImportHistoryRowTests\|NativeRecordEditTests\|NativePlacesReportTests\|NativeAnalyticsReportTests`; `NativeHistory\|NativeAgent\|LedgerWireEventOriginTests`; `HistoryImportSyncTests`; `VeyrandiCLIAgentTests` | 0, 0, 0, 0, 0 | 9, 74, 125, 1, and 6 tests passed | `bytes2-test-*.log`, `bytes-run2.log` |
| Lint | `mise exec -- ./tools/lint.sh` | 0 | passed | `bytes-lint.log` |
| Xcode project | `mise exec -- python3 tools/verify-project.py` | 0 | current | `bytes-verify.log` |
| Tool tests | `mise exec -- python3 -m unittest discover -s tools/tests` | 0 | 578 tests passed | `bytes-unittest.log` |
| Specification | `./tools/openspec.sh validate add-agent-history-import --strict --no-interactive` | 0 | valid | `bytes-openspec.log` |
| Review | `reviewer` agent on the patch | n/a | fixed: the second account of a transfer had no limit; the schema did not state the limits of the reference, the planned key and name, and the second account; the stage test now checks each field 1 byte over its limit and the limit in each reason, the field of the label failure, and a planned name; Core tests check the new guards; the measurement is now called a large case, and the JSON escape bound is stated; the spec has a scenario for a declaration. Recorded, not fixed: some byte limits are literals in the row check, the declaration, and the sync test, as the character limits were before. | n/a |

`swift test --skip-build` cannot run a subset of bundles on this host, because it requires each test bundle of the package, so the helper runs each bundle with `DYLD_FRAMEWORK_PATH` set to the XCTest framework of Xcode. The complete bundles did not run; the filters select the classes that build an import origin, stage history, or issue a grant. The Mac app and the UI module were not built.

## Task 3.3: the history import offer on the Mac (2026-12-03)

Base: `main` at `542e626dd` (after the merge of tasks 3.1 and 3.2), branch `feat/history-mac-setup`. Logs are in `.local-output/add-agent-history-import/` of the main checkout (`setup-*`).

When the book holds accounts and no record with a financial effect, the overview of the Mac window shows the button "Import history…" below the balance. On the Review page the window toolbar has the same entry; like "Agent access", it is not shown while the book is hidden, a panel is open, or an expense is entered. The entry opens a panel that states what the agent does and that the agent sends the files the person gives it and the book data it reads to its model provider. "Make token" makes a grant with the propose level for the open book, named "History import", for 30 days. The panel then shows the token one time, the connect commands for Claude Code and Codex, and a request for the agent with a Copy button. The token and the connect commands come from `MacAgentConnect`, which the Agent access panel now also uses. The panel shows in the window like the Agent access panel, so the privacy cover hides it. English and Russian strings are in the String Catalog. The Copy button of the request has the voice input labels "Copy" and "Copy the request". Each "Make token" makes a new grant; the person revokes the grants they do not use in Agent access.

| Scenario | Test |
| --- | --- |
| New book | `MacHistorySetupTests.testANewBookOffersHistoryImportWithItsDisclosureAndAProposeGrant`: after the first account the overview shows the offer; the test makes the token, reads the connect command and the request, finds the grant "History import" with the level Propose in the same grant row of Agent access, and revokes it; a teardown revokes the grant when the test fails |
| Book with records | `MacHistorySetupTests.testABookWithRecordsKeepsTheEntryOnTheReviewPageOnly`: after one expense the overview shows no offer, and the Review page entry opens the panel |
| Disclosure | the first test reads the disclosure text before it makes the token |

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Lint | `mise exec -- ./tools/lint.sh` | 0 | passed | `setup-lint-8.log` |
| Tool tests | `mise exec -- python3 -m unittest discover -s tools/tests` | 0 | 578 tests passed. The first run had 4 failures in `PackageCheckCommandTests` with "Use Node 26.13.1"; the class alone and the full suite passed again with the same Node 26.13.1 | `setup-unittest-4.log`, `setup-unittest-lanes.log`, `setup-unittest-5.log` |
| Xcode project | `mise exec -- python3 tools/verify-project.py` | 0 | current | `setup-verify-4.log` |
| Specification | `./tools/openspec.sh validate add-agent-history-import --strict --no-interactive` | 0 | valid | `setup-openspec-4.log` |
| Screen text | `python3 tools/screen_text_lint.py Mac/Localizable.xcstrings` | 0 | passed | `setup-screen-text-4.log` |
| Mac build | `xcodebuild -scheme VeyrandiMac ... build-for-testing` (local entitlements, no team) | 0 | succeeded on the previous base (`b0ed26a05`) with the same diff; the build on `main` runs after the push | `setup-build-mac-5.log` |
| Mac UI tests | `python3 tools/test-mac.py .local-output/mac-local/Build/Products/VeyrandiMac_*.xctestrun --results .local-output/mac-results-setup` | 65 | on the previous base: `testABookWithRecordsKeepsTheEntryOnTheReviewPageOnly` and the other tests passed. The grant row check of the first test failed because the row identifier goes to each text of the row; `68cab4c2d` matches the identifier and the text on the same element. `testReopenedWindowReadsAnExpenseCommittedWithAllWindowsClosed` failed at Command-W, the focus failure of tasks 3.1 and 3.2 on the loaded Mac. The owner asked for the push before the UI run on `main`; that run is not complete | `setup-mac-tests-5.log` |
| Review | `reviewer` agent on the patch | n/a | fixed: a teardown revokes the grant when the test fails, the toolbar entry has the same conditions as "Agent access", the test reads the level in the grant row, the Copy button has voice input labels, the Russian request, and no caption under the offer. Accepted: each "Make token" makes a new grant | n/a |

## Task 4.2, part: the history preference and the origin in the record detail (2026-12-04)

Base: `main` at `3f49cfb3b`, branch `feat/history-analytics-detail`. Logs are in `.local-output/add-agent-history-import/` of the worktree `history-sync-size-aeeefe` (`detail-*`). This part does not draw the imported-history mark in charts and tiles: task 4.1 selects its form, and the mark follows after both changes merge. Task 4.2 stays open.

The report option and its statement (`FinancialReportSelection.includesImported`, `FinancialReport.holdsImported`) and their tests come from task 1.4; this part reuses them. The device preference `NativeDevicePreferences.includesImportedHistory` (default on) goes into `NativeAnalyticsInput.includesImported` in `NativeAnalyticsStackScope`, so the analytics report, the places report, and the analytics chart follow it. The Analytics root shows the switch "Include imported history" in its last section when the book holds an active record with an import origin; its footer states that Overview always counts these records. When the switch is off, the lead of Analytics states "Without imported history" under the period. The record detail shows below "Added by agent" the source kind and the source label, the source text (the quote), and the fields that the agent inferred. In hidden mode the source text is not shown, because a quote can hold the amount. English and Russian strings are in the String Catalog of `VeyrandiUI`. The test book (`-native-test-book`) can seed an expense with an import origin (`NativeTestBook.history`).

| Scenario | Test | Result |
| --- | --- | --- |
| History excluded (requirement "Analytics show history and mark it") | `NativeImportedHistoryTests.testExcludedHistoryLeavesTheAnalytics`: a book with an expense of 25 and an imported expense of 40 in the same month; with the switch on, Analytics show 65.00 and no exclusion line; with the switch off, 25.00 and "Without imported history", and the "Reports" row of the imported record says "Excluded from analytics"; the test turns the switch on again. The mark part of the scenario waits for task 4.1. The chart and the places report have no UI assertion; the package tests below cover them | passed |
| Record detail (requirement "Imported records carry their origin") | `NativeImportedHistoryTests.testRecordDetailShowsTheImportOrigin`: the agent name, "Bank statement" with the source label, the source text, and the inferred fields Category and Date; in hidden mode the source text is not shown | passed |
| Person changes an inferred category | `NativeImportedHistoryTests.testChangingAnInferredCategoryKeepsTheOrigin`: the category changes from Food to Home in the record detail; the inferred row goes away, and the origin and the source stay. The Core rule has the task 1.1 tests | passed |
| The report option and the statement | `FinancialReportImportedHistoryTests` (`VeyrandiCoreTests`, 3 tests); `NativeAnalyticsReportTests` and `NativePlacesReportTests` (`VeyrandiApplicationTests`, 36 tests) | passed |

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Package builds | `swift build --target <target> -Xswiftc -warnings-as-errors` for `VeyrandiCoreTests`, `VeyrandiApplicationTests`, `VeyrandiShellTests` | 0, 0, 0 | built | `detail-build-*.log` |
| Package tests | `swiftpm-testing-helper --testing-library swift-testing` on the built bundles with the filters above, and `ShellCatalogTests` | 0, 0, 0 | 3, 36, and 10 tests passed | `detail-test-*.log` |
| iPhone UI tests | `VEYRANDI_SIMULATOR_ID=<iPhone 17 iOS 27.0 history-import> ./tools/test-ios.sh ui VeyrandiUITests/NativeImportedHistoryTests` | 0 | 3 of 3 tests passed (`tests-ui-20261204T084447Z-56647.xcresult`; screenshots in `detail-design-2/`) | `detail-ui-4.log` |
| iPhone UI tests after the owner decision | the same command | 0 | 3 of 3 tests passed on `221043f96`, after the push (`tests-ui-20261204T090035Z-40131.xcresult`) | `detail-ui-5.log` |
| Lint after the owner decision | `mise exec -- ./tools/lint.sh`, then `python3 tools/screen_text_lint.py --check` | 0, 0 | passed on `221043f96`, after the push | `detail-lint-3.log`, `detail-screen-text-2.log` |
| Lint | `mise exec -- ./tools/lint.sh` | 0 | passed | `detail-lint-2.log` |
| Screen text | `python3 tools/screen_text_lint.py --check` | 0 | passed | `detail-screen-text.log` |
| Xcode project | `mise exec -- python3 tools/verify-project.py --write` | 0 | written | `detail-verify-project-write.log` |
| Specification | `./tools/openspec.sh validate add-agent-history-import --strict --no-interactive` | 0 | valid | `detail-openspec.log` |

Earlier UI runs: the first run failed because the test switch helper always taps, so the test turned history off before its first check; the test now taps only when the value differs. A run at a load average of about 130 failed because the tap on the switch had no effect (the last video frame shows the switch still on); the next run at a lower load is the one in the table.

Design review (`design-reviewer` agent; evidence in `detail-design/` and `design-review/`, English, and Russian at a larger text size): fixed the blocker that hidden mode showed the source text, the missing statement on the Analytics lead when history is off, the footer that named only two source kinds, and the stale switch flag after a failed reload. The owner decided (2026-12-04) that the switch stays the last section of the Analytics root, that the preference is for the device, and that the "Reports" row of an imported record says "Excluded from analytics" while the switch is off; design.md records the decision. Open: whether the source label and the quote are selectable.

Code review (`reviewer` agent): fixed the stale flag, the shadowed `preferences` name, the footer, and a wait for the switch before the test scrolls. Accepted: the preference is in the standard user defaults, so it is the same for each test store on a Simulator; the analytics test sets the switch to a known value before each check, and no other UI test seeds imported history. Not in this part: the insights on the Analytics root and the AI analysis read the Overview content and `NativeAnalysisSpending`, which do not take the option; the spec does not name them as analytics values yet.

## Task 4.1: the form of the imported-history mark (2026-12-04)

Base: `main` at `47ee1981f`, branch `docs/history-import-mark`. Logs are in `.local-output/add-agent-history-import/` of the worktree (`mark-*`); the screenshots are in `images/`.

The Lumen lab case "Analytics: the imported-history mark" (`LumenLabHistoryMarkPage.swift`, Debug only) shows three forms on the same synthetic data: a year chart of expense by month (imported January to June 2026, June mixed, recorded from July), a "Year over year" tile that compares November 2026 with an imported November 2025, and a Week tile with no imported record. A switch excludes imported history. Reference research with Appllama gave no pattern from two products (2 queries); Mobbin was not used by the owner rule, and 60fps does not apply, because the question has no motion.

| Form | Chart | Tile | Screenshots |
| --- | --- | --- | --- |
| Word | the status word "Imported: Jan – Jun" under the scope line | the word "Imported" above the figure | `images/history-mark-word.jpg` |
| Span | hollow columns and a bracket with "Imported" | the hollow 2025 column | `images/history-mark-span.jpg` |
| Glyph | a symbol above each imported column | a symbol beside the figure | `images/history-mark-glyph.jpg` |
| Excluded | no mark; January to May show tracks only | "No records in November 2025" and a dashed track | `images/history-mark-excluded.jpg` |

Each sheet shows English light, English dark, Russian light, and Russian dark. The owner selected the span form on 2026-12-04 with the question of this session; design.md ("Form of the imported-history mark") records the reason and the rejected forms, and DESIGN.md section 5 holds the rule.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Simulator build | `build-gate -- mise exec -- ./tools/build.sh` | 0 | Debug build for the Simulator | `mark-build.log` |
| Screenshots | `xcrun simctl launch <udid> dev.po4yka.veyrandi -lumen-lab historyMark -lumen-lab-state <form>[,ru] -lumen-lab-<light/dark> -lumen-lab-still`, then `mise exec -- axe screenshot` | 0 | 14 screenshots on iPhone 18 Pro, iOS 27.0 | `.local-output/history-mark/` |
| VoiceOver labels | `mise exec -- axe describe-ui` for the word form in English and the glyph form in Russian | 0 | each imported month has the value "€1,388.10, imported history" (RU "1 388,10 €, импортированная история"); the tile label ends with "Uses imported history" (RU "Учитывает импортированную историю"); recorded months and the Week tile have no mark | `.local-output/history-mark/ax-*.json` |
| Lint | `mise exec -- ./tools/lint.sh` | 0 | passed | `mark-lint-3.log` |
| Specification | `./tools/openspec.sh validate add-agent-history-import --strict --no-interactive` | 0 | valid | `mark-openspec.log` |

After the selection the owner had the word and glyph forms removed from the lab case; it keeps the span form, the excluded state, and the Russian switch. The screenshots above come from the comparison build.

A screenshot is not VoiceOver or motion validation. The prototype has no selection, hidden mode, Increase Contrast, Reduce Transparency, accessibility text size, or iPad case. The analytics screens did not change; task 4.2 builds the mark.

## Task 4.2: the imported-history mark in Analytics (2026-12-04)

Base: `main` at `b3213d01a` (with PR 50, 52 and 54), branch `feat/history-analytics-mark`. Logs are in `.local-output/add-agent-history-import/` of the worktree `trusting-heisenberg-1b8f1f` (`mark42-*`); the screenshots are in `images/`. This part completes task 4.2: the history preference and the record origin came in PR 50, and the form of the mark in task 4.1.

The mark reads only the report statement `FinancialReport.holdsImported` and the device preference `includesImportedHistory`; it adds no flag or preference. `NativeAnalyticsReport` and `NativeAnalyticsWeekComparison` carry the statement of their reports, and `NativeOverviewDay.holdsImported` says that the expense or refund rows of a day hold an imported record. The owner chose (2026-12-04) a line "Includes imported history" (RU "С импортированной историей") under the period of the Analytics lead and of the Cash flow, Categories, and Week-over-week pages, and the span form only in the day chart of the Cash flow page: hollow columns, a bracket over each run, and one label "Imported" (RU "Импорт") over the longest run. The environment value `marksImportedHistory` is set only by the Cash flow page, so the same chart on Overview has no mark. In hidden mode the chart has no mark. The data points of the chart descriptor of a marked day end with "imported history" (RU "импортированная история"). The spectrum and the share strip do not change; Analytics has no compact tile with a chart. The word and glyph forms left the lab in PR 54.

| Scenario | Test | Result |
| --- | --- | --- |
| First month of use | `NativeImportedHistoryTests.testFirstMonthMarksTheImportedHistory` (Russian): an expense of 25 and an imported expense of 40 today; the lead shows 65 and "С импортированной историей", and the Cash flow page shows the line and the day chart (`images/history-mark-lead-ru.jpg`, `images/history-mark-cash-flow-ru.jpg`: a hollow column with the bracket "Импорт") | passed |
| Period without imported records | `NativeImportedHistoryTests.testPeriodWithoutImportedRecordsHasNoMark`: the imported expense is 40 days back; the month shows 25.00 and no line on the lead or the Cash flow page (`images/history-mark-cash-flow-none.jpg`) | passed |
| History excluded | `NativeImportedHistoryTests.testExcludedHistoryLeavesTheAnalytics`: with the switch on, the lead shows "Includes imported history"; with it off, "Without imported history" and no mark | passed |
| Record detail | `NativeImportedHistoryTests.testRecordDetailShowsTheImportOrigin` and `testChangingAnInferredCategoryKeepsTheOrigin`; `RecordOriginSnapshotTests` (iPhone width, 5 snapshots) | passed |
| Mark rules | `NativeOverviewChartAccessibilityTests.importedRuns`: only the analytics chart marks, never in hidden mode, and a run spans days with no records; `importedHistory`: the English and Russian notes of the data points; `NativeAnalyticsReportTests`: the marked days and the report statement with history on and off | passed |

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| iOS unit tests | `mise exec -- env VEYRANDI_SIMULATOR_ID=<iPhone 17 iOS 27.0 history-import> ./tools/test-ios.sh unit VeyrandiShellTests/NativeOverviewChartAccessibilityTests VeyrandiApplicationTests/NativeAnalyticsReportTests` | 0 | 26 of 26 tests passed (`tests-unit-20261204T100024Z-72153.xcresult`) | `mark42-unit.log` |
| iPhone snapshot test | the same with `snapshot VeyrandiSnapshotTests/RecordOriginSnapshotTests` | 0 | 5 of 5 tests passed in comparison mode (`tests-snapshot-20261204T102442Z-76794.xcresult`) | `mark42-snapshot.log` |
| iPhone UI tests | the same with `ui VeyrandiUITests/NativeImportedHistoryTests`, on `b3213d01a` plus this branch | 0 | 5 of 5 tests passed (`tests-ui-20261204T103338Z-16159.xcresult`) | `mark42-ui-2.log` |
| Lint | `mise exec -- ./tools/lint.sh` | 0 | passed | `mark42-lint-5.log` |
| Screen text | `python3 tools/screen_text_lint.py --check` | 0 | passed | `mark42-screen-text.log` |
| Specification | `./tools/openspec.sh validate add-agent-history-import --strict --no-interactive` | 0 | valid | `mark42-openspec-2.log` |

Earlier runs: the first UI run failed two new tests because a query scoped to the page list found no element in it; the screenshots of that run already showed the line and the hollow column. The tests now wait until the lead of the Analytics root leaves and then query the app. Lint first failed on a closure length, a function parameter count, the closure parameter position, and the text style and spacing ratchets of the bracket label; each is fixed.

Code review (`reviewer` agent): fixed a joined declaration line that stopped the build; one label over the longest run instead of overlapping labels at each run, kept inside the chart; a pure `NativeImportedHistoryMarks` with unit tests for the Overview and hidden mode rules; page waits in the UI tests; the outline follows the column reveal, and the bracket waits for the annotations; no outline on a selected day that shows its category parts; only expense and refund rows mark a day; the default argument of the accessibility model and the unreachable value of each column are removed. Accepted: the bracket is drawn above the plot like the outlier labels, so the scrub lens can clip it while it is active; the report statement is also true for an imported transfer, as in task 1.4; the day derivation reads the events of the book once for each report.

A screenshot is not VoiceOver validation: the descriptor notes have unit tests, and no VoiceOver session ran. Not checked: iPad, accessibility text sizes, Increase Contrast, Reduce Transparency, and dark appearance of the new chart marks.

## Task 5.1: one history import with Claude Code (2026-12-04)

Base: `main` at `e0328a9f1`, branch `chore/history-import-run`. The owner gave the go-ahead on 2026-12-04. Logs are in `.local-output/add-agent-history-import/run-5-1/` of the worktree `trusting-heisenberg-1b8f1f`: `claude-stream.jsonl` (the session of the client), `prompt.txt`, `xcodebuild.log`, `xcodebuild-review.log`, `driver.log`, and the folder of the run. The screenshots are in `images/`.

Folder: `statement-2025-q1.csv`, a synthetic card statement with 12 rows from 2025-01-04 to 2025-03-28, an opening balance of 900.00 EUR and a closing balance of 545.70 EUR, with one refund and one rent transfer; and `messages-2025.txt`, 5 synthetic card notifications: 3 for purchases of the statement and 2 that the statement does not show. Book: a new Debug test book (`VEYRANDI_MAC_TEST_BOOK`) with the account "1" and an opening balance of 100 EUR on 2026-12-04. The Mac app is the `VeyrandiMac` Debug build with `config/MacLocal.entitlements` and no team.

Client: Claude Code 2.1.336 with the model `claude-fable-5-2`, started as `claude -p` with `--strict-mcp-config` and one stdio server, the `mcp` mode of the Debug app with the grant and the test book. The settings source was `project` (no user hooks or servers). The allowed tools were the Veyrandi tools, Read, Glob, and the MCP resource tools; Bash, Write, Edit, and the web tools were denied. The prompt was the request text of the app ("Import my history into Veyrandi from the folder that I name and submit it for my review.") with the folder path and the instruction to use the Veyrandi server and its history import skill.

The Mac side: the background computer-use control could not operate the window, because the window shows the privacy cover while the app is not active, and the requests for full-screen control got no answer. A temporary UI test, which is not committed, operated the app with the identifiers of `MacHistorySetupTests` and `MacHistoryReviewTests`. It made the propose grant from the history offer of the new book and gave the token to the driver through the owner-only FIFO of `handOff`. The driver kept the token in an owner-only file for the server and deleted the file after the run; `rg 'vyr_'` finds no token in the logs of the run.

| Step | Outcome |
| --- | --- |
| Scope and skill | The client called `overview` and `proposals`, read `skill://veyrandi-history-import/SKILL.md`, and read both files. |
| Stage | One `history_stage` call: 2 sources (the statement with its two balances; the messages without balances) and 17 rows, 16 expenses and 1 income. 14 rows `staged`, 3 rows `possibleDuplicate`: the messages of 2025-01-04, 2025-02-14, and 2025-03-19 match statement rows. |
| Check | `history_check`: the statement difference is 0 EUR; the message source has no balance check; no empty months; the 3 duplicates are not included. |
| Submit | `history_submit`: 17 rows, state `submitted`. The session took 12 turns and 54.8 s. The report of the client named the account mapping as its assumption, the 3 duplicates, and the 2 message rows that the statement does not show. |
| Review on the Mac | Review shows "14 of 17", the period Jan 4 – Mar 30, 2025, "Balance matches" for the statement and "No balance check" for the messages; the 3 duplicates are not selected and show "Possible duplicate of statement-2025-q1.csv" (`images/history-run-review.jpg`). |
| Approve a part | The message source is excluded: "12 of 17" (`images/history-run-excluded.jpg`). Approve gives "Added". The Journal shows the 12 statement records of 2025 and no record of a message source, such as BAKERY SOL (`images/history-run-journal.jpg`). |
| Remove | Remove with its confirmation gives "Removed", and the Journal shows "No expenses" (`images/history-run-journal-after.jpg`). |

Observations: the history row has the kinds expense, income, and transfer. The client staged the statement line "REFUND BOOKSHOP AURORA" as income with the inferred kind and counterparty, and the rent transfer as an expense with no payee, because the book has one account; the history skill has no rule for a refund. The first UI test run failed after the review screenshot: its query for the totals found two "No category" rows. The import stayed submitted, and the second run (`testManualClientReview`, passed) continued the review in the same book.

## Task 5.2: the final checks and the scenario map (2026-12-04)

Base: `main` at `e0328a9f1` (with PR 55 and 57), branch `chore/history-import-run`; the branch changes only this document and its images. Logs are in `.local-output/add-agent-history-import/final/` of the worktree `trusting-heisenberg-1b8f1f`; the iPhone result bundles are in `.local-output/`. The iPhone lanes used the dedicated Simulator "iPhone 17 iOS 27.0 history-import".

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Specification | `./tools/openspec.sh validate add-agent-history-import --strict --no-interactive` | 0 | valid | `openspec.log` |
| Package tests | `build-gate -- swift test --jobs 4 --filter "<the 20 classes of package-filter.txt>"` | 0 | 111 tests passed in 5 runs: 30, 1, 9, 6, and 65 | `package.log` |
| Mac build | `build-gate -- xcodebuild -project Veyrandi.xcodeproj -scheme VeyrandiMac -destination 'platform=macOS' -jobs 4 -derivedDataPath .local-output/mac-local VEYRANDI_MAC_ENTITLEMENTS=config/MacLocal.entitlements DEVELOPMENT_TEAM= CODE_SIGN_IDENTITY=- build-for-testing` | 0 | built | `mac-build.log` |
| Mac tests, run 1 | `build-gate -- python3 tools/test-mac.py .local-output/mac-local/Build/Products/VeyrandiMac_*.xctestrun --results .local-output/add-agent-history-import/final/mac-tests` | 65 | 3 logic and 3 window tests passed; 10 of 11 private tests passed, with all 5 history tests; `MacAgentAccessTests.testReopenedWindowReadsAnExpenseCommittedWithAllWindowsClosed` failed: the window did not close in 5 s after Command-W (load average 76) | `mac-tests.log` |
| Mac tests, run 2 | the same with `--results .../mac-tests-2` | 65 | 3 logic and 3 window tests passed; 10 of 11 private tests passed, with the test that failed in run 1; `MacHistoryReviewTests.testAnAdditionStoppedByARelaunchContinuesAndTheImportIsRemoved` failed: "600 of 600" did not show in 30 s (load average 165) | `mac-tests-2.log` |
| iOS unit tests | `mise exec -- env VEYRANDI_SIMULATOR_ID=<history-import> ./tools/test-ios.sh unit VeyrandiShellTests/NativeOverviewChartAccessibilityTests VeyrandiApplicationTests/NativeAnalyticsReportTests` | 0 | 26 of 26 passed (`tests-unit-20261204T120312Z-50573.xcresult`) | `ios-unit.log` |
| iPhone snapshot test | the same with `snapshot VeyrandiSnapshotTests/RecordOriginSnapshotTests` | 0 | 5 of 5 passed in comparison mode (`tests-snapshot-20261204T120832Z-62638.xcresult`) | `ios-snapshot.log` |
| iPhone UI tests, run 1 | the same with `ui VeyrandiUITests/NativeImportedHistoryTests` | 1 | 4 of 5 passed; `testExcludedHistoryLeavesTheAnalytics` failed: the switch read 1 after the tap (load average 76) | `ios-ui.log` |
| iPhone UI tests, run 2 | the same command | 0 | 5 of 5 passed (`tests-ui-20261204T121625Z-96629.xcresult`) | `ios-ui-2.log` |
| Text | `git diff --check` | 0 | passed | — |

The Mac runner has no run with all 17 tests passed. Each test passed in one of the two runs, and both failures are bounded waits of the UI on a Mac with a load average of 76 and 165 from other sessions. The same Command-W failure stopped the Mac runs of tasks 3.1 and 3.2. Run 3, on `main` at `3bfa9deff` (with PR 61) and with a load average of 9, passed all 17 tests: `build-gate -- python3 tools/test-mac.py .local-output/mac-local/Build/Products/VeyrandiMac_*.xctestrun --results .local-output/add-agent-history-import/archive/mac-tests` exited 0 with 3 logic, 3 window, and 11 private tests passed (`archive/mac-tests.log`, after `archive/mac-build.log`, exit 0).

Scenario map. Test files: `Stage`, `Approval`, `Check`, `Review`, `Parts`, and `Skill` are `Tests/VeyrandiPersistenceTests/Agent/NativeHistory*Tests.swift` and `NativeAgentSkillTests.swift`; `MacReview` and `MacSetup` are `MacUITests/MacHistoryReviewTests.swift` and `MacHistorySetupTests.swift`; `runner` is `tools/test-mac.py`, which asserts through the grant; `UI` is `UITests/NativeImportedHistoryTests.swift`.

| Scenario | Test or check | Coverage |
| --- | --- | --- |
| Agent stages rows | `Stage.agentStagesRowsWithoutChangingTheBook`; task 5.1 | full |
| Edit grant stages rows | `Stage.editGrantStagesRowsForReview` | full |
| Read grant | `Stage.readGrantCannotStage` | full |
| Row of an undeclared source | `Stage.rowsFailOneByOne` | full |
| Quote over the limit | `Stage.rowsFailOneByOne`; `LedgerEventOriginTests` | the test asserts the field, not the limit text |
| Text over the byte limit | `Stage.combiningMarksCountAsBytes` | full |
| Declaration over the byte limit | `Stage.combiningMarksCountAsBytes` | no case for a planned key |
| One invalid row among valid rows | `Stage.rowsFailOneByOne` | full |
| Transfer with one account | `Stage.rowsFailOneByOne` | full |
| Unknown category | `Stage.rowsFailOneByOne` | full |
| Row before the opening | `Stage.historyEndsAtTheOpening` | full |
| Row on the opening date | `Stage.historyEndsAtTheOpening`; `LedgerHistoryBoundaryTests`; `NativeImportHistoryRowTests` | full |
| Opening moved after the staging | `Stage.historyEndsAtTheOpening` | `history_check` only; the Mac review is not asserted |
| Balance after an import | `Approval.approvedPlanAddsAnArchivedAccountWithoutBalance`; `LedgerHistoryBoundaryTests` | full |
| Statement staged two times | `Approval.sameSourceLineIsAddedOneTime` | full |
| Statement of an approved import | `Approval.sameSourceLineIsAddedOneTime` | full |
| Statement of a removed import | `Approval.sameSourceLineIsAddedOneTime`; `Parts.anAdditionThatStopsIsPartlyAddedThenContinuesAndIsRemoved` | full |
| Message and statement of one purchase | `Approval.likelyDuplicatesAreStagedApart`; `NativeImportHistoryRowTests`; task 5.1 | full |
| Agent includes a duplicate | `Approval.likelyDuplicatesAreStagedApart` | full |
| Closed card of an earlier year | `Approval.approvedPlanAddsAnArchivedAccountWithoutBalance` | full |
| Rejected import | `Approval.rejectedImportLeavesTheBook` | full |
| Net worth of an earlier year | `Approval.approvedCapitalValueIsImported`; `NativeCapitalSnapshotTests` | the "Imported" label of capital history has no test |
| Date that has a saved value | `Approval.approvedCapitalValueIsImported` | full |
| Statement with balances | `Check.checkReportsBalancesAndEmptyMonths`; task 5.1 | full |
| Month without rows | `Check.checkReportsBalancesAndEmptyMonths` | full |
| Source without balances | `Check.checkReportsBalancesAndEmptyMonths`; task 5.1 | full |
| Approve a part | `Review.reviewShowsAttentionRowsFirstAndApprovesTheSourcesThePersonKeeps`; `MacReview.testThePersonApprovesAPartOfAnImportWithACorrectedCategory` with the runner; task 5.1 | full |
| Category corrected in the review | `Review.categoryCorrectedInTheReviewLeavesNoInferredMark`; the same Mac test with the runner | full |
| Reject | `MacReview.testAPersonRejectsAnImportInRussianAndTheAgentReadsIt` with the runner; `Approval.rejectedImportLeavesTheBook` | full |
| Agent stages after the submit | `Stage.submittedImportTakesNoRowsAndMasksDigits`; the runner `stage_history` | full |
| Screen privacy is on | `MacReview.testThePersonApprovesAPartOfAnImportWithACorrectedCategory` (Hide book) | full |
| Record detail | `UI.testRecordDetailShowsTheImportOrigin`; `RecordOriginSnapshotTests` | full |
| Person changes an inferred category | `UI.testChangingAnInferredCategoryKeepsTheOrigin`; `NativeRecordEditTests`; `LedgerEventOriginTests` | full |
| Message with a card number | `Stage.submittedImportTakesNoRowsAndMasksDigits`; `MacReview` (the review shows `****1111`) | the added record is not asserted |
| First month of use | `UI.testFirstMonthMarksTheImportedHistory`; `FinancialReportImportedHistoryTests`; `NativeAnalyticsReportTests`; `NativeOverviewChartAccessibilityTests` | partial: the test uses the current month, not November 2026 against November 2025, and the category mark is not asserted |
| Period without imported records | `UI.testPeriodWithoutImportedRecordsHasNoMark` | full |
| History excluded | `UI.testExcludedHistoryLeavesTheAnalytics`; `FinancialReportImportedHistoryTests`; `NativeAnalyticsReportTests`; `NativePlacesReportTests` | full |
| Remove and restore | `NativeImportPartsTests.removalTrashesTheRecordsOfTheImportAsOneGroupThatRestores`; `Parts`; `MacReview.testAnAdditionStoppedByARelaunchContinuesAndTheImportIsRemoved` with the runner; task 5.1 | no restore in a UI test, and the 30-day window is not asserted |
| Removed import in analytics | `NativeImportPartsTests` (no active imported record after the removal); the runner `REMOVED` | indirect: no report after a removal; the capital values of an import stay after a removal (task 3.2) |
| Call over the row limit | `Stage.callsKeepTheLimits` | full |
| Fourth open import | `Stage.callsKeepTheLimits` | full |
| App quits during the addition | `NativeImportPartsTests.theContinueActionAfterAStopAddsEachRowOneTime`; `Parts`; `MacReview.testAnAdditionStoppedByARelaunchContinuesAndTheImportIsRemoved` with the runner | full |
| iPhone after a Mac import | `HistoryImportSyncTests.anApprovedPartOfFiveHundredEventsFitsTheSyncTransportAndReachesASecondStore` | partial: a second synthetic store, no iPhone screen, no live iCloud |
| New book | `MacSetup.testANewBookOffersHistoryImportWithItsDisclosureAndAProposeGrant`; task 5.1 | full |
| Book with records | `MacSetup.testABookWithRecordsKeepsTheEntryOnTheReviewPageOnly` | full |
| Disclosure | `MacSetup.testANewBookOffersHistoryImportWithItsDisclosureAndAProposeGrant` | full |
| Skill list | `Skill.aClientWithTheSkillsExtensionGetsEachSkillWithTheSizeAndDigestOfItsFile`; `Skill.theInstructionsStateEachRuleAndTheSkillNamesToolsOfTheServer`; task 5.1 | full |

Not checked: live delivery from the Mac to an iPhone through iCloud, a VoiceOver session, and the items that task 4.2 names (iPad, accessibility text sizes, Increase Contrast, Reduce Transparency, dark appearance of the chart marks).

