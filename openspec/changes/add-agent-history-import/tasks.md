# Tasks

Host note: whole-package `swift test` fails on this host. Build one test target, then run it with `--skip-build --filter`. Keep full logs in `.local-output/add-agent-history-import/`.

## 1. History model

- [x] 1.1 Extend the origin with the import identifier, source kind, source label, quote, and inferred fields, and remove a field from the inferred set in `NativeRecordEdit` and the entry edit. Verify with `VeyrandiCoreTests` and `VeyrandiApplicationTests` cases for the limits and for the changed-category scenario.
- [x] 1.2 Add a test that an event before the opening date of its account changes no balance on any date, and update `docs/domain-model.md` and `docs/data-model.md` with the history boundary and the origin. Verify with the new `VeyrandiCoreTests` case and a manual read of both documents.
- [x] 1.3 Extend the import types for agent rows: the transfer row, the origin on each built event, the history boundary issue, the one-sided transfer with the report exclusion, and statement sources before message sources. Verify with `VeyrandiApplicationTests` cases for each, and for the same-line and removed-import scenarios through `bankImportRow`.
- [x] 1.4 Add the report option that leaves out imported events and the statement of the report that its rows hold such events, and carry the option through `NativeAnalyticsInput` from one analytics preference. Verify with `VeyrandiCoreTests` cases that a report with the option equals the report of a book without the import.
- [x] 1.5 Add the imported case to `CapitalSnapshotOrigin` with its wire form. Verify with a round-trip test and a test that an imported value does not replace a saved value.

## 2. History tools

- [ ] 2.1 Add the import staging store and the tools `history_stage`, `history_check`, and `history_submit`, with the archived zero opening of a planned account on the approval date, the row states, the digit mask, and the three limits, and return imports from `proposals`. Verify with server tests for each scenario of the staging, source, row, boundary, same-line, duplicate, plan, capital value, check, and limit requirements.
- [ ] 2.2 Write the history import skill with the `writing-for-agents` skill and add the short rules to the instructions. Verify with a server test for the skill list scenario.
- [ ] 2.3 Add one `VeyrandiCLITests` process test that stages a synthetic statement of 600 rows in two calls, checks it, and submits it. Verify that the book is unchanged and the import is submitted.
- [ ] 2.4 Update `docs/architecture/integrations.md` with the agent as an import source. Verify with a manual read against design.md.

## 3. History on the Mac

- [ ] 3.1 Add the import review to the Review page: sources, period, counts, totals, balance checks, attention rows first, exclude, include, category change, approve, and reject, with the cover that hides the book, in English and Russian. Apply the design, accessibility, and localization checks of task 9.2 of `add-mac-agent-access`. Verify with a Mac UI test for each scenario of "The person reviews an import on the Mac".
- [ ] 3.2 Add the addition in parts, the partly added state, the continue action, and the removal of an import. Verify with `VeyrandiApplicationTests` cases for the continue and removal scenarios and a Mac UI test that relaunches during an addition.
- [ ] 3.3 Add the history import offer to the window of a book with accounts and no record, and the entry on the Review page. Verify with a Mac UI test for the three scenarios of "The Mac offers history import during setup".
- [ ] 3.4 Measure the encrypted size of a 500-event command against the sync transport limit and lower the part size when needed; verify with a sync test double that the records and their origin reach a second store. Record the sizes in `evidence.md`.

## 4. History in analytics

- [ ] 4.1 Compare forms of the imported-history mark for charts and tiles with the `ios-ui-prototype` skill against DESIGN.md sections 4 and 5, and record the selected form in design.md. Verify with the recorded decision of the owner.
- [ ] 4.2 Show the mark in the analytics screens of `VeyrandiUI`, add the preference that excludes imported history, and show the import origin in the record detail, in English and Russian. Apply the `ios-charts`, `ios-accessibility`, and `ios-localization` skills. Verify with the iPhone snapshot and UI lanes for the three scenarios of "Analytics show history and mark it" and for the record detail scenario.

## 5. Integration

- [ ] 5.1 With the go-ahead of the owner, run one history import with Claude Code from a folder of synthetic statements and messages into a synthetic book: stage, check, submit, review on the Mac, approve a part, and remove. Record the client version, the row counts, and the outcome in `evidence.md`.
- [ ] 5.2 Run `./tools/openspec.sh validate add-agent-history-import --strict --no-interactive`, the selected checks of `docs/testing.md`, the Mac scheme tests of its Mac ledger section, and the iPhone lanes that the analytics change selects. Record each command, exit code, and log path in `evidence.md`, and map each scenario of the spec to its test or manual check.
