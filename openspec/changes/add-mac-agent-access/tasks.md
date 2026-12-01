# Tasks

Host note: whole-package `swift test` fails on this host. Build one test target, then run it with `--skip-build --filter`. Keep full logs in `.local-output/add-mac-agent-access/`.

## 1. Sandbox spike

- [x] 1.1 Add agent mode to the Mac entry point with a stub that replies to a discover request, build the signed Mac app, and start its executable from a terminal. Verify that the process opens the book of the app container, reads and writes standard streams, and shows no window; record the container path, the denial log check, and the outcome in `evidence.md`. When the process gets no container access, stop and report to the owner; the XPC bridge path needs a design revision first.

## 2. Protocol core

- [x] 2.1 Add `NativeAgentServer` in `Sources/VeyrandiPersistence/Agent` with the message entry, `server/discover`, `initialize`, the revision check, the result type, the cache fields, `notifications/cancelled`, and the JSON-RPC errors. Verify with new tests in `Tests/VeyrandiPersistenceTests` for the revision and result-field scenarios.
- [x] 2.2 Add the tool catalog mechanism: a tool holds its name, schemas, level, effect, and handler, the list keeps the registration order and follows the grant level, and the effect gives the annotations. Each tool enters the catalog in the task that implements it, with a test that its result matches its output schema. Verify with tests that two `tools/list` replies are equal, that the annotations follow the effect, that a read level gets no write tool, and that a tool above the level is forbidden.
- [x] 2.3 Add the agent server to `docs/architecture.md`. Verify with a manual read against design.md.

## 3. Grants

- [x] 3.1 Add the propose and edit levels, the book identifier, and the last request time to the grant model. The iPhone page is compiled for iOS only and does not change. Verify with a `NativePersonalAPITests` case for the new levels, the book, and the last request time, and with `git diff` that `NativePersonalAPIPage.swift` is unchanged.
- [x] 3.2 Add `NativeAgentAccess`: check the token on each request, refuse a grant without the served book, map the grant level to the agent level, and record the last request time. Verify with `NativeAgentAccessTests` for the valid, absent, unknown, expired, revoked, other-book, last-request, and revoke-during-requests cases. The hosts read the token from `VEYRANDI_AGENT_TOKEN` and select the book; tasks 8.1 and 9.1 verify the deleted-book and different-window-book scenarios.
- [x] 3.3 Update `docs/architecture/security-and-recovery.md`, `docs/architecture/ai-and-insights.md`, the three rows of `docs/product-decisions.md`, and `docs/adr/0008-automation.md`. Verify with `git diff --check` and a manual read of each text against the spec.

## 4. Read tools

- [x] 4.1 Implement `overview`, `search_records` with its filters, the 50-row default, the 200-row maximum and the keyset cursor, `list` with trash groups, and `get`. Verify with server tests for the date range, no match, paging, limit, changed-book cursor, unknown identifier, and empty book scenarios.
- [x] 4.2 Implement `report` on `NativeAnalyticsProjection.calculate` and `parse_text` on `NativeCaptureParser.parse`. Verify with server tests that a category total equals the direct calculation and that an absent rate gives no combined total and a reason.
- [x] 4.3 Return record text only in data fields. Verify with a server test for the instruction-like note scenario and with a test that no error text holds a note or a name from the book.

## 5. Write tools

- [x] 5.1 Implement the write flow of design.md for `add_records`, `update_records`, `trash_records`, and `restore` on the app builders, with the preview flag. Verify with server tests for each scenario of "Write tools build complete commands" and "A preview changes nothing".
- [x] 5.2 Implement `apply` for the 22 entity kinds and reject the other kinds. Verify with server tests for the category-and-budget, review-bound, book-mismatch, and invalid-third-operation scenarios, and with one test that walks each operation kind and checks its accept or reject outcome.
- [x] 5.3 Verify the replay, different-input, purged-identifier, stale-entity, unrelated-change, and two-process scenarios with server tests and one `VeyrandiCLITests` process test.
- [x] 5.4 Extend `NativeEntryDuplicate.match` to transfers and use it for each row of an add. Verify with `VeyrandiApplicationTests` cases for transfers and with server tests for the three duplicate scenarios.
- [x] 5.5 Record the grant name and reason in the command and enforce the three write limits from the journal and the proposal store. Verify with server tests for the reason, write rate, entity limit, and waiting proposal scenarios.

- [x] 5.6 Add `origin` to `LedgerEvent` with its wire form, set it with the grant name in `add_records`, and show it in the record detail of `VeyrandiUI`. Verify with `VeyrandiCoreTests` and `VeyrandiPersistenceTests` cases for the value and its round trip, server tests for both scenarios of "Records that an agent created are marked", and the record detail snapshot.
- [x] 5.7 Compare forms of a symbol for the mark of a record that an agent added with the `ios-ui-prototype` skill, and show the selected symbol in the record detail row (owner decision of 2026-12-01). Verify with the recorded decision of the owner and the record origin snapshots.

## 6. Proposals

- [x] 6.1 Add the proposal store with one file for each operation identifier and the `proposals` tool, and store a proposal for a propose grant and for an edit grant over 20 entities. Verify with server tests for the propose, 20, 21, repeated proposal, and state scenarios, and with a store test that a resolved proposal leaves after seven days.

## 7. Guidance

- [x] 7.1 Write the instructions text and the bundled `SKILL.md` with the `writing-for-agents` skill, and serve `skills/list`, `skills/get`, and the skill file read. Verify with server tests that the manifest size and digest match the served bytes and that a client without the extension gets an error for the skill list.

## 8. Command-line host

- [x] 8.1 Add `veyrandi mcp [--book DIR]` with the stdio loop and the grant and proposal files in the book folder. Verify with `VeyrandiCLITests` process tests: a discover and an add on stdin, only protocol lines on stdout, diagnostic text on stderr with no amount, account name, note, or token, and exit at end of input. Add a process test that a grant of a different book is refused.
- [x] 8.2 Update `.agents/skills/veyrandi-cli/SKILL.md` and its row in `docs/skills.md` with the new verb. Verify with a run of the documented command against a synthetic book.
- [x] 8.3 With the go-ahead of the owner, connect Claude Code and Codex to `veyrandi mcp` on a synthetic book only, and run one read, one add, one preview, and one proposal from each. Record the client versions, the negotiated revision, the approval prompts that each client showed, and the outcome in `evidence.md`.

## 9. Mac host

- [x] 9.1 Replace the stub of 1.1 with the server, opened through `MacBookStore.repository(for:)` for the book of the grant. Verify from a terminal that a search returns the records of the book of the grant while the window shows a different book, that a grant of a deleted book is refused, and that the process listens on no port (`lsof -nP -p <pid>` shows no listening socket); record both in `evidence.md`.
- [x] 9.2 Add the grant page as a panel of the window with the three levels, propose selected, the disclosure statement, the one-time token, and the two connect commands, in English and Russian. Apply the screen text test of `DESIGN.md` section 1, and the `ios-accessibility` and `ios-localization` skills. Verify with a Mac UI test for the make, revoke, disclosure, and default level scenarios.
- [x] 9.3 Add the Review page to the sidebar with the waiting count, the changes with values before and after, approve, reject, the outdated state, and the cover that hides the book. Apply the same design, accessibility, and localization checks. Verify with a Mac UI test for each scenario of "Review queue on the Mac".
- [x] 9.4 Post the change signal after a commit and after a new proposal, and reload `MacLedger` and start its sync cycle on it. Verify with a Mac UI test for both scenarios of "The Mac window follows agent activity" and with a sync test double that the open app sends a change that the agent process committed.
- [x] 9.5 Review the Mac privacy manifest and entitlements against the change with the `ios-privacy` skill and record the result in `evidence.md`.
- [ ] 9.6 Add a Mac UI test with two books and the open window: a search through the grant of the book that the window does not show returns the records of the book of the grant (owner decision of 2026-12-01: the terminal check of 9.1 with no window is not sufficient). Verify with the Mac runner.

## 10. History model

- [ ] 10.1 Extend the origin with the import identifier, source kind, source label, quote, and inferred fields, and remove a field from the inferred set in `NativeRecordEdit` and the entry edit. Verify with `VeyrandiCoreTests` and `VeyrandiApplicationTests` cases for the limits and for the changed-category scenario.
- [ ] 10.2 Add a test that an event before the opening date of its account changes no balance on any date, and update `docs/domain-model.md` and `docs/data-model.md` with the history boundary and the origin. Verify with the new `VeyrandiCoreTests` case and a manual read of both documents.
- [ ] 10.3 Extend the import types for agent rows: the transfer row, the origin on each built event, the history boundary issue, the one-sided transfer with the report exclusion, and statement sources before message sources. Verify with `VeyrandiApplicationTests` cases for each, and for the same-line and removed-import scenarios through `bankImportRow`.
- [ ] 10.4 Add the report option that leaves out imported events and the statement of the report that its rows hold such events, and carry the option through `NativeAnalyticsInput` from one analytics preference. Verify with `VeyrandiCoreTests` cases that a report with the option equals the report of a book without the import.
- [ ] 10.5 Add the imported case to `CapitalSnapshotOrigin` with its wire form. Verify with a round-trip test and a test that an imported value does not replace a saved value.

## 11. History tools

- [ ] 11.1 Add the import staging store and the tools `history_stage`, `history_check`, and `history_submit`, with the row states, the digit mask, and the three limits, and return imports from `proposals`. Verify with server tests for each scenario of the staging, source, row, boundary, same-line, duplicate, plan, capital value, check, and limit requirements.
- [ ] 11.2 Write the history import skill with the `writing-for-agents` skill and add the short rules to the instructions. Verify with a server test for the skill list scenario.
- [ ] 11.3 Add one `VeyrandiCLITests` process test that stages a synthetic statement of 600 rows in two calls, checks it, and submits it. Verify that the book is unchanged and the import is submitted.
- [ ] 11.4 Update `docs/architecture/integrations.md` with the agent as an import source. Verify with a manual read against design.md.

## 12. History on the Mac

- [ ] 12.1 Add the import review to the Review page: sources, period, counts, totals, balance checks, attention rows first, exclude, include, category change, approve, and reject, with the cover that hides the book, in English and Russian. Apply the design, accessibility, and localization checks of 9.2. Verify with a Mac UI test for each scenario of "The person reviews an import on the Mac".
- [ ] 12.2 Add the addition in parts, the partly added state, the continue action, and the removal of an import. Verify with `VeyrandiApplicationTests` cases for the continue and removal scenarios and a Mac UI test that relaunches during an addition.
- [ ] 12.3 Add the history import offer to the window of a book with accounts and no record, and the entry on the Review page. Verify with a Mac UI test for the three scenarios of "The Mac offers history import during setup".
- [ ] 12.4 Measure the encrypted size of a 500-event command against the sync transport limit and lower the part size when needed; verify with a sync test double that the records and their origin reach a second store. Record the sizes in `evidence.md`.

## 13. History in analytics

- [ ] 13.1 Compare forms of the imported-history mark for charts and tiles with the `ios-ui-prototype` skill against DESIGN.md sections 4 and 5, and record the selected form in design.md. Verify with the recorded decision of the owner.
- [ ] 13.2 Show the mark in the analytics screens of `VeyrandiUI`, add the preference that excludes imported history, and show the import origin in the record detail, in English and Russian. Apply the `ios-charts`, `ios-accessibility`, and `ios-localization` skills. Verify with the iPhone snapshot and UI lanes for the three scenarios of "Analytics show history and mark it" and for the record detail scenario.

## 14. Integration

- [ ] 14.1 With the go-ahead of the owner, run one history import with Claude Code from a folder of synthetic statements and messages into a synthetic book: stage, check, submit, review on the Mac, approve a part, and remove. Record the client version, the row counts, and the outcome in `evidence.md`.
- [ ] 14.2 Run `./tools/openspec.sh validate add-mac-agent-access --strict --no-interactive`, the selected checks of `docs/testing.md`, the Mac scheme tests of its Mac ledger section, and the iPhone lanes that the analytics change selects. Record each command, exit code, and log path in `evidence.md`, and map each scenario of both specs to its test or manual check.
