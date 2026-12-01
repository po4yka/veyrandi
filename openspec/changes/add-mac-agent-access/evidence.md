# Evidence

Logs are in `.local-output/add-mac-agent-access/`. The revision is the working tree on `main` at `9fd9b5e9e` plus the uncommitted change of `Mac/VeyrandiMacApp.swift`.

## 1.1 Sandbox spike (2026-11-27)

Outcome: passed for a Debug build with an ad-hoc signature. The app executable, started from a shell, applies its own sandbox and gets the container of the app.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Build | `build-gate -- xcodebuild -project Veyrandi.xcodeproj -scheme VeyrandiMac -configuration Debug -destination 'platform=macOS' -jobs 4 -derivedDataPath .local-output/mac-local VEYRANDI_MAC_ENTITLEMENTS=config/MacLocal.entitlements DEVELOPMENT_TEAM= CODE_SIGN_IDENTITY=- build` | 0 | BUILD SUCCEEDED | `mac-build-1.log` |
| Signature | `codesign -d --entitlements - Veyrandi.app` | 0 | `com.apple.security.app-sandbox` true, ad-hoc | not saved |
| Agent mode | two JSON-RPC lines on stdin of `Veyrandi.app/Contents/MacOS/Veyrandi mcp`, with `VEYRANDI_MAC_TEST_BOOK` set to a new identifier | 0 | stdout: one discover result and one `-32601` error, one line each. stderr: sandbox `dev.po4yka.veyrandi.mac`, home `~/Library/Containers/dev.po4yka.veyrandi.mac/Data`, book store ready. The process exited at end of input | `spike-1.stdout`, `spike-1.stderr`, `spike-1.meta` |
| No window, no listener | the same process with stdin held open for 8 seconds; `lsappinfo list`, `lsof -nP -p <pid>` | 0 | 0 app entries, 0 listening sockets; exit 0 after stdin closed | `spike-2.stdout`, `spike-2.stderr` |
| Sandbox denials | `/usr/bin/log show --last 20m` for Sandbox, sandboxd, and kernel messages that name Veyrandi | 0 | 0 deny lines; the kernel logged the ad-hoc signature of the executable | `spike-sandbox-log.txt` |
| Normal start | `Veyrandi.app/Contents/MacOS/Veyrandi` with no argument on the test book, stopped by its process identifier after 6 seconds | 143 (SIGTERM) | the process stayed alive and `lsappinfo list` held 1 entry for `dev.po4yka.veyrandi.mac` | `gui-1.stdout`, `gui-1.stderr` |
| Lint | `swiftlint lint --strict --quiet Mac/VeyrandiMacApp.swift`, `python3 tools/swift_comments.py check`, `xcrun swift-format lint --strict Mac/VeyrandiMacApp.swift` | 0, 0, 0 | no finding | `lint-1.log` |

The spike used a test book of the Debug build, so it made no change to the personal book.

Gaps:

- Not checked: a Release build, a Developer ID or App Store signature, and the hardened runtime.
- Not checked: Claude Code and Codex as the parent process. The parent here was the shell of an agent session; whether that shell is sandboxed is not known.
- Not checked: agent mode while the window of the same app is open.
- The first log query failed because `log` is a zsh builtin; the table holds the second query with `/usr/bin/log`.

## 2. Protocol core (2026-11-27)

Outcome: passed. `NativeAgentServer`, `NativeAgentTool`, and `NativeAgentJSON` are in `Sources/VeyrandiPersistence/Agent`. No tool is registered yet; each tool enters with its own task.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Build | `build-gate -- swift build --jobs 4 --target VeyrandiPersistenceTests` | 0 | Build complete | `persistence-build-2.log` |
| Tests | `build-gate -- swift test --skip-build --filter NativeAgentServerTests` | 0 | 14 tests in 1 suite passed | `agent-server-tests-2.log` |
| Lint | `swiftlint lint --strict --quiet` on the four new files, `python3 tools/swift_comments.py check`, `xcrun swift-format lint --strict` on the four new files | 2, 0, 0 | no finding in the new files; SwiftLint reports one file length finding in `Sources/VeyrandiUI/AI/NativeAISettings.swift`, which this change does not touch | `lint-3.log` |

Scenario map:

| Scenario | Test |
| --- | --- |
| Stateless request without a handshake; Tool list on the stateless revision | `aStatelessToolListNeedsNoHandshake` |
| Legacy handshake | `aLegacyHandshakeServesToolsWithoutModernFields` |
| Unsupported revision | `anUnsupportedRevisionNamesTheSupportedOnes` |
| Missing revision in a stateless request | `aRequestWithoutRevisionAndHandshakeFails` |
| Agent starts the server (reply content only) | `discoverNamesRevisionsCapabilitiesAndInstructions` |
| Two list requests; Read grant lists the tools | `theToolListIsStableAndFollowsTheLevel` |
| Annotations (by effect; the real tools follow in their tasks) | `annotationsFollowTheEffectOfATool` |
| Read grant calls a write tool (the forbidden result) | `aToolAboveTheLevelIsForbiddenAndNotCalled` |

Gaps:

- The first lint run found two findings in `NativeAgentServer.swift` (function length and complexity); the function was split and the build, tests, and lint were repeated. `lint-2.log` holds the first run.
- The whole-package `swift test` and `./tools/check.sh` were not run: this host has no Metal toolchain.
- A request is handled to its end before the next line is read, so `notifications/cancelled` is accepted and changes nothing. The test checks that it gets no reply.
- The grant check is a closure of the host in this group. The token, the levels of a grant, and the refusal reasons follow in group 3.

## 3. Grants (2026-11-27)

Outcome: passed. The grant model holds the propose and edit levels, a book, and the last request time; `NativeAgentAccess` checks the token on each request.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Build | `build-gate -- swift build --jobs 4 --target VeyrandiPersistenceTests`, then the same for `VeyrandiApplicationTests` | 0, 0 | Build complete | `persistence-build-3.log`, `application-build-1.log` |
| Tests | `build-gate -- swift test --skip-build --filter "NativeAgentAccessTests\|NativeAgentServerTests\|NativePersonalAPITests"` | 0 | 23 tests in 3 suites passed (14, 5, 4) | `grant-tests-1.log` |
| Lint | `swiftlint lint --strict --quiet`, `python3 tools/swift_comments.py check`, `xcrun swift-format lint --strict` on the four changed Swift files | 2, 0, 0 | no finding in the changed files; the same finding in `NativeAISettings.swift` as in group 2 | `lint-4.log` |
| iPhone page | `git diff --stat -- Sources/VeyrandiUI/Automation/NativePersonalAPIPage.swift` | 0 | no change | not saved |
| Documents | `git diff --check -- docs` and a manual read of the five changed documents against the spec | 0 | no whitespace finding | not saved |

Scenario map:

| Scenario | Test |
| --- | --- |
| Valid token | `eachGrantLevelGivesItsAgentLevel` |
| Absent token; Grant expires between two requests | `anAbsentUnknownExpiredOrRevokedTokenIsRefusedWithItsReason` |
| Revoked grant; Revoke during agent requests | `aRevocationDuringAgentRequestsStays` |
| Last request time (the stored time; the page follows in 9.2) | `eachRequestRecordsItsTimeAndLeavesTheGrantFileAlone` |
| A grant reaches one book (the refusal; the hosts follow in 8.1 and 9.1) | `aGrantOfAnotherBookOrOfNoBookIsRefused` |

Gaps:

- `VeyrandiUI` and the iPhone app were not compiled on this host. `NativePersonalAPIPage` calls `issue` without the new `book` argument, which has a default value.
- The documents describe decisions; agent mode in the Mac app is still the spike stub of task 1.1, and the security document marks the agent paragraph as in work.

## 4. Read tools (2026-11-27)

Outcome: passed. Six read tools are registered: `overview`, `search_records`, `list`, `get`, `report`, and `parse_text`.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Build | `build-gate -- swift build --jobs 4 --target VeyrandiPersistenceTests` | 0 | Build complete | `persistence-build-9.log` |
| Tests | `build-gate -- swift test --skip-build --filter "NativeAgent"` | 0 | 34 tests in 4 suites passed | `read-group-tests-final.log` |
| Lint | `swiftlint lint --strict --quiet`, `python3 tools/swift_comments.py check`, `xcrun swift-format lint --strict` on each agent source and test file | 2, 0, 0 | no finding in the agent files; the same finding in `NativeAISettings.swift` as before | `lint-9.log` |

Scenario map (`agent-access`):

| Scenario | Test |
| --- | --- |
| Summary of an empty book | `theOverviewOfAnEmptyBookHoldsNoAccountAndNoBalance` |
| Read tools return exact book data (balances) | `theOverviewGivesExactBalancesAsDecimalStrings` |
| Record search by date range | `aSearchByDateRangeReturnsOnlyRecordsOfThatRange` |
| Record search with no match | `aSearchFiltersByCategoryAccountAndText` |
| Search over the default page; Book changes between two pages | `aSearchPagesWithACursorThatSurvivesABookChange` (60 records, not 450) |
| Limit over the maximum | `invalidSearchArgumentsNameTheirField` |
| Unknown identifier | `anUnknownIdentifierOrKindIsAnInvalidCallThatNamesIt` |
| Grant data is not readable (kinds outside the list are refused) | `anUnknownIdentifierOrKindIsAnInvalidCallThatNamesIt`, `listAndGetReturnCanonicalEntitiesWithIdentifierAndRevision` |
| Spending by category | `aReportGivesTheTotalsOfThePeriodByCategoryAndAccount`, with totals worked out by hand |
| Total not available | `aPeriodWithAnAbsentRateHoldsNoCombinedTotalAndStatesTheReason` |
| Note that reads as an instruction | `recordTextIsOnlyTheValueOfADataField` |
| Read grant lists the tools | `theReadLevelListsEveryReadTool` |

Each tool result in these tests is checked against the output schema of its tool with a small schema check in the fixture (type, required, properties, items).

Gaps:

- Three intermediate runs failed and were repeated after a fix: a line length and a `String(decoding:)` lint finding, a nested `#require` that did not compile, and a typed-throws error in `parse_text`. One test run in between used the binary of the earlier build and is not counted; `read-tools-tests-2.log` holds it.
- The paging test uses 60 records with the default page and a page of 25. The spec scenario names 450 records.
- `report` takes the reporting currency from the agent and passes no rate list, because the Mac app has no rate source. A period in two currencies gives no total.
- `list` does not page. A book with many entities of one kind returns them in one reply.
- `list` and `get` encode the whole book for each call. A large book makes these calls slower; no measurement was made.

## 5. Write tools, first part (2026-11-27)

Outcome: task 5.1 passed. `add_records`, `update_records`, `trash_records`, and `restore` commit through the app builders. Tasks 5.2 to 5.6 are open.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Build | `build-gate -- swift build --jobs 4 --target VeyrandiPersistenceTests` | 0 | Build complete | `persistence-build-16.log` |
| Tests | `build-gate -- swift test --skip-build --filter "NativeAgent"` | 0 | 45 tests in 5 suites passed | `write-group-tests-final.log` |
| Lint | `swiftlint lint --strict --quiet`, `python3 tools/swift_comments.py check`, `xcrun swift-format lint --strict` on each agent source and test file | 2, 0, 0 | no finding in the agent files; the same finding in `NativeAISettings.swift` as before | `lint-12.log` |

Scenario map (`agent-access`):

| Scenario | Test |
| --- | --- |
| Add an expense; Agent commits with a reason | `anAddedExpenseIsInTheBookWithItsGrantAndReason` |
| Invalid amount text; Account without the currency; Transfer between two currencies | `invalidRowsNameTheirRowAndFieldAndAddNothing` |
| Category change on a split record | `aCategoryChangeOnASplitRecordFailsAndChangesNoRecordOfTheCall` |
| Change of a record in the trash; Trash and restore | `trashedRecordsLeaveTheSearchAndComeBackWithTheirValues` |
| Preview of an add; Preview of an invalid call | `aPreviewShowsTheResultAndChangesNothing` |
| Request sent again; Identifier used for a different input | `aRepeatedWriteChangesNothingAndADifferentInputConflicts` |
| Entity changed in the Mac window; Unrelated change in the Mac window | `aCategoryChangeNeedsTheCurrentRevisionOfEachRecord` (the second writer is the same server, not a window) |
| Statement imported two times; Intended duplicate; Permission for one row only | `likelyDuplicatesStopAnAddUnlessARowAllowsIt` |
| Write rate; Call over the entity limit | `aCallOverALimitFailsAndNamesTheLimit` |
| Read grant calls a write tool | `aGrantBelowTheEditLevelCannotWrite` |

Unfinished states, marked so that they do not read as done:

- Refusal only: a write under a propose grant, and a change of more than 20 entities under an edit grant. Both fail today; task 6.1 adds the proposal that the spec requires.
- Task 5.2: `apply` is not written.
- Task 5.3: no test for a purged identifier and none for two processes.
- Task 5.4: the duplicate check does not cover transfers, because `NativeEntryDuplicate.match` skips them.
- Task 5.5: the limit of 50 waiting proposals waits for the proposal store.
- Task 5.6: a record that an agent created holds no mark yet.

Gaps:

- Intermediate failures that were fixed and repeated: a missing import, a transfer between two currencies that needed the rate basis of the app, and a closure layout lint finding. `write-tools-tests-1.log` holds the failed run.
- `update_records` changes the category, the tags, or the account unit. It does not change a date, an amount, or a note.
- The 500-row limit is checked on the row count before the build; the test sends 501 rows.

## 5 and 6. Proposals and apply (2026-11-27)

Outcome: tasks 5.2, 5.5, and 6.1 passed. A write under a propose grant, and a change of more than 20 entities under an edit grant, now becomes a proposal. The two refusal-only states of the earlier section are gone.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Build | `build-gate -- swift build --jobs 4 --target VeyrandiPersistenceTests` | 0 | Build complete | `persistence-build-22.log` |
| Tests | `build-gate -- swift test --skip-build --filter "NativeAgent"` | 0 | 58 tests in 7 suites passed | `agent-tests-final-3.log` |
| Lint | `swiftlint lint --strict --quiet`, `python3 tools/swift_comments.py check`, `xcrun swift-format lint --strict` on each agent file and the two changed core files | 2, 0, 0 | no finding in these files; the same finding in `NativeAISettings.swift` as before | `lint-15.log` |

Scenario map (`agent-access`):

| Scenario | Test |
| --- | --- |
| Propose grant adds a record; Proposal sent again | `aWriteUnderAProposeGrantWaitsForReviewAndChangesNoBook` |
| Edit grant changes 20 records; Edit grant changes 21 records | `anEditGrantCommitsTwentyEntitiesAndProposesTwentyOne` (with added records, not a category change) |
| Approve; Agent reads the state | `anApprovedProposalIsInTheBookWithItsGrantAndTheAgentReadsItsState` |
| Reject | `aRejectedProposalLeavesTheBookAndTheAgentReadsItsState` |
| Record changed before the review; Unrelated change before the review | `aProposalIsOutdatedWhenItsRecordChangedAndStaysValidAfterAnUnrelatedChange` |
| Waiting proposals | `aGrantHoldsAtMostFiftyWaitingProposals` |
| Grant revoked with waiting proposals (the store part) | `resolvedProposalsLeaveAfterSevenDaysAndARevokedGrantRejectsItsWaitingOnes` |
| Save a category and a tag | `applySavesANewEntityAndChangesAnExistingOneWithItsRevision` |
| Review-bound operation | `eachOperationKindIsEitherForApplyOrRefusedByName` |
| One invalid operation in a list | `oneInvalidOperationStopsEveryOperationOfTheCall` |
| Entity of another book | `applyRefusesAnEntityOfAnotherBook` |
| Read grant calls a write tool | `aReadGrantCannotWrite` |

Changes outside the agent folder:

- `LedgerCommandOperation.directTarget`, `LedgerBook.commandTargets(_:)`, and `LedgerBook.metadata(for:)` in `VeyrandiCore` are now public. The code of the three is unchanged.
- The spec scenario for apply names a category and a tag. It named a budget before; no test builds a budget.

Open:

- Task 5.3: no test for a purged identifier and none for two processes.
- Task 5.4: the duplicate check does not cover transfers.
- Task 5.6: a record that an agent created holds no mark yet.
- The review of a proposal has no screen yet. `NativeAgentProposalReview` gives the preview, the approval, and the outdated state for task 9.3.
- `apply` was tested with categories, a tag, and a record. The other 19 kinds were tested only for their accept or reject class, with a value that is not valid.

## 8. Command-line host and live check with Claude Code (2026-11-27)

Outcome: tasks 8.1 and 8.2 passed. Task 8.3 is half done: Claude Code passed, Codex was not run. The live check used a synthetic book in the session scratchpad and no setting of the person changed.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Build | `build-gate -- swift build --jobs 4 --target VeyrandiCLITests`, then `--product veyrandi` | 0, 0 | Build complete | `cli-tests-build-2.log` |
| Tests | `build-gate -- swift test --skip-build --filter "VeyrandiCLI\|NativeAgent\|NativePersonalAPITests"` | 0 | 73 tests passed: 58 agent, 11 command-line, 4 grant | `host-tests-final.log` |
| Lint | `swiftlint lint --strict --quiet`, `python3 tools/swift_comments.py check`, `xcrun swift-format lint --strict` on the four command-line and guidance files | 2, 0, 0 | no finding in these files after one fix (a tuple of four members); the same finding in `NativeAISettings.swift` as before | `lint-16.log` |
| Skill integrity | `python3 tools/verify-skills.py` | 0 | Verified 44 skills | not saved |
| Seed through `apply` | one `apply` call with an account, a unit, and an opening, then `overview`, on stdin of `veyrandi mcp` | 0 | committed; balance 500 EUR, basis anchored | `live/seed.jsonl`, `live/seed.out.jsonl` |
| Claude Code, edit grant | `claude -p ... --mcp-config mcp-edit.json --strict-mcp-config --setting-sources local --tools "" --allowedTools mcp__veyrandi__overview mcp__veyrandi__add_records mcp__veyrandi__search_records --no-session-persistence --output-format json` | 0 | 5 turns. Balance 500, preview status preview with balance 487.5, add status committed, 1 record with amount 12.5 | `live/claude-edit.json`, `live/edit.in.jsonl`, `live/edit.out.jsonl` |
| Claude Code, propose grant | the same command with `mcp-propose.json` and the `proposals` tool | 0 | 5 turns. Add status proposed, proposal state waiting, 1 record in the book (the earlier one), and the agent told the person that the change waits in the app | `live/claude-propose.json`, `live/propose.in.jsonl`, `live/propose.out.jsonl` |

Facts from the recorded requests of Claude Code 2.1.332:

- It sent `server/discover` first, with revision 2026-07-28 in the request metadata, and no `initialize`.
- Each later request carried the revision, the client information, and the client capabilities.
- It declared elicitation with the form and URL modes, and the Tasks extension. It did not declare the Skills extension in this headless run.
- The server wrote nothing to standard error in both runs.

Scenario map:

| Scenario | Test or check |
| --- | --- |
| Agent starts the server; Input closes; Diagnostic text during a request; Failed write (logs) | `theProcessWritesOnlyProtocolLinesAndExitsWhenItsInputCloses` |
| Two agent processes | `twoAgentProcessesBothAddTheirRecords` |
| Absent token; a grant of a different book | `aRequestWithoutATokenOrWithAGrantOfAnotherBookIsRefused` |
| Add an expense through a host | `anAgentWithAnEditGrantAddsARecordThroughTheHost` |

Gaps:

- The first run of the command-line tests waited more than 10 minutes for the shared build gate, which two other sessions held. The tests then passed.
- Codex 0.172.0 is installed and was not run. A run sends the synthetic book to a second model provider, so it waits for the go-ahead of the owner.
- The `claude mcp add` line of the skill was not run, because it changes the configuration of the person. The headless run used `--mcp-config` instead.
- `apply` now has a real run for an account, a unit, and an opening, besides categories, a tag, and a record. The other 16 kinds have no run with a valid value.
- Task 5.3 has its two-process test. The test for a purged identifier is still open.
- Task 7.1 has its instructions text. The skill is not written.

## 8.3 Live check with Codex, and the handshake revision (2026-11-27)

Outcome: task 8.3 passed for both clients. Codex ran on the same synthetic book with the go-ahead of the owner. No configuration of the person changed: the run used `--ignore-user-config` and `-c` overrides.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Codex, edit grant | `codex exec --skip-git-repo-check --ephemeral --ignore-user-config -s read-only -C <dir> -c mcp_servers.veyrandi.command=<wrapper> -c mcp_servers.veyrandi.default_tools_approval_mode="approve" "<request>"` | 0 | Balance 487.5, preview status preview with balance 479.1, add status committed, 2 records | `live/codex-edit.out.txt`, `live/codex-edit.log`, `live/codex-edit.in.jsonl`, `live/codex-edit.out.jsonl` (the two record files hold the later recheck) |
| Codex, propose grant | the same command with the propose wrapper | 0 | Add status proposed, proposal state waiting. Codex searched for the proposed record only and found 0, which is correct | `live/codex-propose.out.txt`, `live/codex-propose.log`, `live/codex-propose.in.jsonl`, `live/codex-propose.out.jsonl` |
| Build and tests after the handshake change | `build-gate -- swift build` for `VeyrandiPersistenceTests`, `VeyrandiCLITests`, and `veyrandi`, then `build-gate -- swift test --skip-build --filter "VeyrandiCLI\|NativeAgent\|NativePersonalAPITests"` | 0 | 74 tests passed: 59 agent, 11 command-line, 4 grant | `persistence-build-23.log`, `host-tests-final-2.log` |
| Lint | `swiftlint lint --strict --quiet`, `python3 tools/swift_comments.py check`, `xcrun swift-format lint --strict` on the server and its test file | 2, 0, 0 | no finding in the two files; the same finding in `NativeAISettings.swift` as before | `lint-17.log` |
| Codex recheck | one `overview` call through the rebuilt tool | 0 | requested revision 2025-06-18, answered revision 2025-06-18; balance 479.1, 2 records | `live/codex-recheck.out.txt`, `live/codex-recheck.log` |

Facts from the recorded requests of Codex 0.172.0 (model gpt-6.2-sol in this run):

- It sent `initialize` for revision 2025-06-18, then `notifications/initialized`, `tools/list`, and the tool calls, with no request metadata.
- It declared elicitation with the form and URL modes and one experimental capability of its own.
- The first run got revision 2025-11-25 in the handshake reply and continued. The server now answers with the requested revision when it is 2025-11-25 or 2025-06-18; the spec requirement and a test hold this.
- In the non-interactive run the approval mode of the tools was set to approve, so no prompt appeared. The prompts of an interactive Codex session by tool annotation were not observed.
- The server wrote nothing to standard error.

Scenario map:

| Scenario | Test or check |
| --- | --- |
| Legacy handshake; Handshake for an earlier revision | `aLegacyHandshakeServesToolsWithoutModernFields`, `aHandshakeAnswersWithTheRequestedRevisionWhenTheServerHasIt`, and the Codex recheck |
| Stateless request without a handshake | the Claude Code runs of the section before |

Gaps:

- The approval prompts of both clients in an interactive session were not observed. Both runs were non-interactive with the tools allowed.
- Each client ran each grant level one time. No run used `update_records`, `trash_records`, `restore`, `apply`, or `report` through a client.

## 9. Mac host and grant page (2026-11-27)

Outcome: written and built, not accepted. Tasks 9.1, 9.2, and 9.4 stay open, because the UI test that checks them did not start. This Mac needs the person to authenticate before a UI test can enable Automation Mode, and nobody answered the system request within its 60 seconds.

What exists:

- Agent mode of the Mac app is the real server. It reads the grant before it opens the book store, serves the book of the grant, and posts a change signal after a commit or a proposal. The spike stub and its diagnostic line are gone.
- The window has an Agent access panel: the grants of the open book with their level, expiry, and last request; a form with name, level (propose selected), and lifetime; the disclosure statement; the token shown once with one command for Claude Code and one for Codex; and Revoke with a confirmation, which also rejects the waiting proposals of the grant.
- The window reads the book again on the change signal.
- 26 strings have a Russian translation in `Mac/Localizable.xcstrings`.
- `MacUITests/MacAgentAccessTests.swift` checks the whole path: disclosure, default level, edit grant, token and commands, an expense from an agent process, the expense in the journal of the open window, revocation, and the refused request after it.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Project | `python3 tools/verify-project.py --write`, then `python3 tools/verify-project.py` | 0, 0 | Xcode project matches project.yml | not saved |
| Mac build with tests | `build-gate -- xcodebuild -project Veyrandi.xcodeproj -scheme VeyrandiMac -configuration Debug -destination 'platform=macOS' -jobs 4 -derivedDataPath .local-output/mac-local VEYRANDI_MAC_ENTITLEMENTS=config/MacLocal.entitlements DEVELOPMENT_TEAM= CODE_SIGN_IDENTITY=- build-for-testing` | 0 | TEST BUILD SUCCEEDED | `mac-build-5.log` |
| UI test | the same command with `test-without-building -only-testing:VeyrandiMacUITests/MacAgentAccessTests` | 65 | did not start: "Timed out while enabling automation mode" | `mac-agent-ui-1.log` |
| Automation Mode | `automationmodetool` | 0 | "Automation Mode is disabled. This device requires user authentication to enable Automation Mode." | not saved |
| Agent mode without a grant | one `tools/list` line on stdin of `Veyrandi.app/Contents/MacOS/Veyrandi mcp` with a new test book, with no token and with an unknown token | 0, 0 | refused with the reasons `token-absent` and `token-unknown`; nothing on standard error | `mac-agent-absent.out`, `mac-agent-unknown.out` |
| No window, no listener | the same process with stdin held open; `lsappinfo list`, `lsof -nP -p <pid>` | 0 | 0 app entries, 0 listening sockets; exit 0 after stdin closed | not saved |
| Package tests after the change callback | `build-gate -- swift test --skip-build --filter "VeyrandiCLI\|NativeAgent\|NativePersonalAPITests"` after the three builds | 0 | 74 tests passed | `persistence-build-24.log`, `host-tests-final-3.log` |
| Lint | `swiftlint lint --strict --quiet`, `python3 tools/swift_comments.py check`, `xcrun swift-format lint --strict` on the Mac files, the UI test, and the two changed agent files | 2, 0, 0 | no finding in these files after two fixes (import order and a long test function); the same finding in `NativeAISettings.swift` as before | `lint-18.log` |

Not verified, because the UI test did not run:

- The panel on screen, its texts, and its accessibility in a running window.
- An expense of an agent process that appears in the open window (the change signal between two sandboxed processes).
- Agent mode with a valid grant in the Mac store, a different book in the window, and a deleted book.
- The revocation through the panel.

Other gaps:

- Three builds failed before the last one: a missing `notify` import, a missing `VeyrandiCore` import, and then the lint findings. The logs `mac-build-2.log` to `mac-build-4.log` hold them.
- The grant page is a panel of the window, not a Settings scene. design.md and task 9.2 now say so.
- Task 9.5: the new code uses no required-reason API, and the entitlements and the privacy manifest have no change. The review with the `ios-privacy` skill is not done.
- The screen text test of DESIGN.md and the `ios-accessibility` and `ios-localization` skills were not applied to the panel yet.
- The existing Mac UI tests were not run, for the same Automation Mode reason.

## 9. UI test runs with Automation Mode enabled (2026-11-27)

Outcome: not accepted. The person enabled Automation Mode, and the UI test started two times. Both runs failed at the same step. This section first named input from the person as the cause. That reading was wrong: the section after this one gives the probable cause, the keyboard layout.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| UI test, run 2 | `test-without-building -only-testing:VeyrandiMacUITests/MacAgentAccessTests` | 65 | failed after 15.9 s: no `agentMake` button | `mac-agent-ui-2.log` |
| UI test, run 3, after the level choice was scoped to its pop-up menu | the same command after `build-for-testing` | 65 | failed after 14.0 s at the same step | `mac-build-6.log`, `mac-agent-ui-3.log` |

What the screen recording of run 3 showed:

- At 10.8 s the Agent access panel was on screen with its title, the name field, the level Edit with the text for that level, the expiry choice, the disclosure statement, the disabled Make token button, and Done. The steps before it passed: the disclosure text, the propose level as the default, and the change to Edit.
- At 11.3 s, while the test typed the grant name, a second Veyrandi window was in front. The test then looked for the button in that window.
- The account of the test book held text from the clipboard of the person as its name, not the name that the test typed.
- Both facts fit key presses with the Command key: select all and paste in the name field, and a new window. The person did not make them. The test made them when it typed Latin letters while a different keyboard layout was active.

Handling of the recording:

- The recording showed the whole screen of the person and that clipboard text. The exported frames, the recording, and the three result bundles were deleted. No log and no repository file holds the text.
- The text is still the name of an account in one throwaway test book in the app container. This session cannot read or delete that folder.

Still not verified: everything in the list of the section before this one.

## 9. UI test runs 4 to 6, and the two causes of the earlier failures (2026-11-27)

Outcome: both UI tests pass in run 6. Task 9.2 is accepted. Tasks 9.1 and 9.4 are accepted in part; the open parts are in the list at the end of this section.

All logs are in `.local-output/add-mac-agent-access/`. The test command is `build-gate -- xcodebuild -project Veyrandi.xcodeproj -scheme VeyrandiMac -configuration Debug -destination 'platform=macOS' -jobs 4 -derivedDataPath .local-output/mac-local VEYRANDI_MAC_ENTITLEMENTS=config/MacLocal.entitlements DEVELOPMENT_TEAM= CODE_SIGN_IDENTITY=- test-without-building -only-testing:VeyrandiMacUITests/MacAgentAccessTests`, on the working tree with no commit.

| Check | Exit | Result | Log |
| --- | --- | --- | --- |
| Run 4: one test that started the agent process from the test runner | 65 | the grant was made; the agent process ended with status 5 | `mac-agent-ui-4.log` |
| Run 5: two tests, the agent started by an outside driver | 65 | the first test failed at the Make token button; the second test was skipped | `mac-agent-ui-5.log` |
| Build with digits as typed text, the flushed handoff line, and the revocation step | 0 | `TEST BUILD SUCCEEDED` | `mac-build-10.log` |
| Run 6: the same two tests, `TEST_RUNNER_VEYRANDI_AGENT_HANDOFF=1` in the environment of `xcodebuild` | 0 | 2 tests, 0 failures, 49.986 s | `mac-agent-ui-6.log` |
| Agent request with the token after the revocation in run 6, from a terminal | 0 | error -32600 with the reason `token-revoked`; stderr is empty | `mac-agent-revoked.json`, `mac-agent-revoked.stderr` |

Cause of run 4, a crash of the agent process: the test runner of a sandboxed app is sandboxed. A child that it starts stops in the sandbox initialization (`_libsecinit_appsandbox`) before `main`, with a trace trap. The person saw this as a crash report of Veyrandi. The app in normal use is not affected: the sandbox spike of section 1.1 and both live checks started the agent from a process without App Sandbox. `ENABLE_APP_SANDBOX: "NO"` on the UI test target had no effect and is not in `project.yml`. design.md now holds this limit as a risk.

Probable cause of runs 2, 3, and 5: the Russian keyboard layout was the selected input source (`defaults read com.apple.HIToolbox AppleSelectedInputSources` after run 5). A UI test that types Latin letters under that layout sends key presses with the Command key. This fits each observation: the account name held clipboard text (select all, then paste), a second window opened (new window), the digits of the amount arrived correctly, and run 4 passed this step. No controlled run with each layout was made, so this cause is probable, not proven. The tests now type digits only. Before run 6 the selected layout was ABC, so run 6 does not prove that digits arrive correctly under the Russian layout.

Cause of the skipped test in run 5: `TEST_RUNNER_VEYRANDI_AGENT_HANDOFF=1` was an argument of `xcodebuild`. It must be a variable in the environment of the `xcodebuild` process.

What run 6 proves:

- Grant page: the disclosure statement, the propose level as the default, the text of the edit level, the token with the prefix `vyr_` shown one time, both connect commands, the grant in the list after Done, and the revocation with its confirmation (`testAGrantShowsItsTokenOnceAndCanBeRevoked`).
- The window follows an agent: a process outside the test runner started `Veyrandi.app/Contents/MacOS/Veyrandi mcp` with the token of the test, read the overview, and added an expense with the note Agent expense. Both calls ended with exit 0 and an empty stderr, and the write returned `committed`. The open window showed the expense in the Journal with no action in the window (`testAnOpenWindowShowsAnExpenseOfAnAgentProcess`).
- Revocation: after the test revoked the grant in the panel, the same token was refused with `token-revoked`.

Handling of test data:

- The token of run 6 is removed from `mac-agent-ui-6.log`. The grant is revoked, and its book is a throwaway test book.
- The result bundles of runs 4 and 6 are deleted, because a result bundle can hold a recording of the whole screen. The four window screenshots of run 6 are in `mac-agent-ui-6-shots/`. They show only the app window with synthetic data and two revoked tokens.

Review of the grant page against the screen text test of DESIGN.md section 1, with the screenshots of run 6:

- Each remaining text is a title, a field label, a choice, a state, a value, an action, or a content caption. The level text states the consequence of the choice, and the disclosure statement states a privacy effect.
- One helper sentence was removed: "Copy a command and run it in a terminal." The token view now states only that the token shows only now.

Review with the `ios-accessibility` skill, from the source and the screenshots:

- The page uses system controls and semantic colors only. The cover of the window hides the page and removes it from accessibility.
- Done answers the Escape key, and Done of the token view answers the Return key. The revocation is a destructive action with a confirmation.
- The Copy buttons now hold "Copy" as an input label for Voice Control beside their full spoken label.
- Not checked: VoiceOver speech, larger text sizes, Increase Contrast, and Reduce Transparency in the running Mac app.

Review with the `ios-localization` skill:

- Each of the 26 new keys has an English and a Russian value with the same placeholders. No value holds an exclamation mark or an emoji. The dates are system formats inside one phrase.
- The Russian values were read in the catalog. The Russian page was not rendered.

Changes after run 6, compiled in `mac-build-11.log` (exit 0, `TEST BUILD SUCCEEDED`) and not run: the helper sentence is removed, the Copy buttons hold the input label, and the level of the form returns to Propose after a token is made, with a new assertion in the UI test. Automation Mode was disabled again after run 6, and a run needs the authentication of the person.

Open parts:

- Task 9.1: the search while the window shows a different book, and the refusal for a grant of a deleted book. The check for no listening socket was made with a refused token only (section 9, Mac host).
- Task 9.4: the scenario of a new proposal needs the Review page of task 9.3. The sync test double is not written.
- Tasks 9.3 and 9.5.
- The existing Mac UI tests in `MacLedgerWindowTests` were not run after the window changes.

## Checks before publication (2026-11-27)

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Project file with the pinned XcodeGen 2.46.0 | `mise exec -- python3 tools/verify-project.py --write`, then the same command without `--write` | 0 | `Xcode project matches project.yml.` | none |
| Mac app and UI tests from that project | `build-for-testing` with the arguments of section 9 | 0 | `TEST BUILD SUCCEEDED` | `mac-build-12.log` |
| SwiftLint on the 38 changed Swift files | `swiftlint lint --strict --quiet <files>` | 0 | no finding | `pr-swiftlint.log` |
| Format of the same files | `xcrun swift-format lint --strict <files>` | 0 | no finding | `pr-format.log` |
| Comment check | `python3 tools/swift_comments.py check` | 0 | passed | `pr-comments.log` |
| Change validation | `./tools/openspec.sh validate add-mac-agent-access --strict --no-interactive` | 0 | valid | none |
| Package tests of the agent, the command-line host, and the grants, on the last sources | `build-gate -- swift build --jobs 4 --target <target>` for `VeyrandiPersistenceTests`, `VeyrandiCLITests`, and `VeyrandiApplicationTests`, `--product veyrandi`, then `build-gate -- swift test --skip-build --filter "VeyrandiCLI\|NativeAgent\|NativePersonalAPITests"` | 0 | 59, 11, and 4 tests passed: 74. The run is after the review fixes. | `pr-package-tests-2.log` |
| Skill lock | `python3 tools/verify-skills.py` | 1 | `Skill content differs from lock: ipados-adaptive` | `pr-skills.log` |

Gaps:

- An earlier `--write` used XcodeGen 2.49.0 from Homebrew and added one line to each of the three scheme files. The pinned version removed those lines. The UI tests of run 6 used the project of the earlier version; the project file has the same 52 added lines in both.
- The skill lock failure is not from this change: commit `a3d1f47b4` changed the `ipados-adaptive` skill without its lock entry. The entry of `veyrandi-cli` holds the hashes of this change. The source check of CI stopped on that entry for the pull request (run 46005372612), so a separate commit of the pull request updates it; after that, `python3 tools/verify-skills.py` verified 44 skills and `mise exec -- python3 tools/run-python-tests.py` ran 498 tests with no failure, both in a clean checkout of the branch.
- The whole package test suite did not run: it fails on this host for a reason outside this change (no Metal toolchain). CI runs it.
- The UI tests did not run on the last build.

Independent static review before publication:

- The reviewer read `NativeAgentServer.swift`, `NativeAgentAccess.swift`, `NativeAgentWrite.swift`, and the agent-access spec completely, and parts of `NativePersonalAPI.swift` and the ledger command files. It did not read the other files of the change, and it ran nothing.
- Fixed: the limit of 500 entities now applies before a preview (the row limits made this case not reachable, so no test changed); an approved proposal counts one time in the write rate; valid JSON that is not an object gets error -32600, with a new expectation in `NativeAgentServerTests`.
- Not a defect, checked in the code: a stale revision names its record and the current revision in the builders of `NativeAgentRecordWrites.swift` and `NativeAgentApply.swift`; the input digest uses sorted keys; an approved proposal replays from the journal before the proposal state is read.
- At this revision, before the review fixes below, the write rate counts by the grant name in the reason, so two grants with one name share it; the limit of waiting proposals is not atomic between two agent processes of one grant; the grant file has no lock, and one process writes it; an error text can hold the description of a validation error, which holds code text and identifiers and no name or amount of the book; `ping` is served after a handshake only; a request whose use time cannot be recorded is refused.
- The Mac app was not built again after these three fixes. The package build compiled the changed files.

CI after the publication:

- The source check of CI (run 46006679137) stopped in the package test build: `NativeAgentFixture.swift` held a `#require` that checked nothing, and CI builds with `-warnings-as-errors`. The local builds before the publication did not use that flag. The helper now binds a non-optional value.
- After the fix, `build-gate -- swift build --jobs 4 --target <target> -Xswiftc -warnings-as-errors` ended with exit 0 for `VeyrandiPersistenceTests`, `VeyrandiCLITests`, `VeyrandiApplicationTests`, and the product `veyrandi`, in a clean checkout of the branch (`pr-wt-werror.log`). The 74 tests passed again in the main checkout (`pr-package-tests-3.log`).

## PR 32 review regressions

- The package tests use synthetic books. Build each test product with `swift build --jobs 4 --target <target> -Xswiftc -warnings-as-errors`, then run `swift test --skip-build --disable-xctest --test-product <target> --filter <filter>` under the build gate.
- `VeyrandiPersistenceTests`, filter `NativeAgent`: 75 passed. The cases exercise malformed preview and edit fields, replay after further edits, a lost response, an unchanged operation, canonical apply previews, stale account and category orders, an open connection after book removal, competing requests for one proposal slot, revocation before creation or approval, and removal of proposal files on day seven.
- `VeyrandiCLITests`, filter `VeyrandiCLI`: 11 passed. `VeyrandiApplicationTests`, filter `NativePersonalAPITests`: 5 passed, including concurrent grant creation and revocation.
- The desktop runner in `docs/testing.md` ran three window tests and two grant tests with zero failures. The window tests cover the deferred refresh, expense entry in two windows, and relaunch. A separate agent process added an expense with the issued token and received `token-revoked` after revocation.
- A forced failure with an active grant exercised the test teardown and the subsequent refusal of the token. The Mac runner keeps the grant test result bundle in a private temporary directory. Only result and test counts are retained.
- The instrumented agent suite checks mixed valid and invalid record references, tag and account edits, transfer validation, preview receipt handling, and a retry after receipt or proposal data becomes readable again. It covered 39 additional production lines compared with the prior CI report.

## 9.3 Review page on the Mac (2026-11-27)

Outcome: accepted on 2026-11-28, after run 7 of the Mac runner. The first part of this section records the state of 2026-11-27, when no run reached the page; the part "Mac runs 4 to 7" at the end of the section holds the acceptance.

Revision: the working tree of the branch `feat/mac-agent-review` from `main` at `25f8ce446`, with no commit. The logs are in `.local-output/add-mac-agent-access/` of the main checkout.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Package build with warnings as errors | `build-gate -- swift build --jobs 4 --target VeyrandiPersistenceTests -Xswiftc -warnings-as-errors` | 0 | built, after the review fixes | `review-build-6.log` |
| Agent package tests | `build-gate -- swift test --skip-build --filter "NativeAgent"` | 0 | 82 tests in 13 suites passed, with the 4 tests of `NativeAgentReviewTests`, after the review fixes | `review-tests-4.log` |
| Mac app and UI tests | `build-for-testing` with the arguments of `docs/testing.md` | 0 | `TEST BUILD SUCCEEDED`, after the review fixes | `review-mac-build-4.log` |
| Mac runner, run 1 | `build-gate -- python3 tools/test-mac.py <xctestrun> --results .local-output/mac-tests-review-1` | 1 | 3 window tests and 2 grant tests passed; the runner stopped in the new test, because its three proposed rows held one amount and the agent refused them as duplicates | `review-ui-1.log` |
| Mac runner, run 2, with one amount for each row | the same command with a new results folder | 65 | 3 window tests and 2 grant tests passed; the new test failed before the handoff: the Agent access panel did not open after the click | `review-ui-2.log` |
| Mac runner, run 3, after the helper waits for the complete toolbar | the same command with a new results folder | 65 | no test ran: Automation Mode was not enabled in time, two times | `review-ui-3.log` |
| SwiftLint and format on the changed Swift files | `swiftlint lint --strict --quiet <files>`, `xcrun swift-format lint --strict <files>` | 0 | no finding | `review-swiftlint.log`, `review-format.log` |
| Project, skills, comments, screen text | `mise exec -- python3 tools/verify-project.py`, `python3 tools/verify-skills.py`, `python3 tools/swift_comments.py check`, `python3 tools/screen_text_lint.py --check` | 0 | passed | `review-screen-text.log` |
| Python tool tests | `mise exec -- python3 tools/run-python-tests.py` | 0 | 498 tests, 0 failed workers | `review-python-tests.log` |

What the package tests prove:

- A proposal of three new records shows each record with its note, date, account name, and exact signed amount, and no state before.
- A category change shows the record before and after. An unrelated new expense leaves the proposal current. A change of the same record makes it outdated with no change rows.
- A removal shows the record as active before and not active after.
- A renamed category shows its kind, its new name, and the field `name` with both values.
- The approve, reject, replay, and revoked-grant paths of the store are the tests of `NativeAgentProposalTests`, which did not change.

What the Mac runs prove, and what they do not:

- The three window tests passed two times with the new sidebar entry and the changed ledger, and the two grant tests passed two times with the shared handoff helper and the changed runner.
- No run reached the Review page. The approval and the rejection in the window, the cover over the page, the count in the sidebar, and the Journal after an approval are not verified in the running app.
- The cause of the failure in run 2 is probable, not proven: the click came while the toolbar changed after the account was saved. The same step passed in run 1 and in the other two tests of run 2.

Gaps:

- The page was not rendered for a review of its design. The screen text test of DESIGN.md section 1 and the `ios-accessibility` and `ios-localization` checks of task 9.3 are not done. The 18 new Russian values were not read in a rendered page.
- A book with no account shows no sidebar, so its Review page cannot open. design.md holds this as a risk.
- The review of a proposal runs the command against the book each time the page draws. No measurement with 50 proposals or a large book was made.

Independent static review of the page:

- The reviewer read `NativeAgentReview.swift`, `MacAgentReviewView.swift`, `MacLedger.swift`, `MacLedgerWindow.swift`, and parts of `NativeAgentProposals.swift`. It did not read the tests, the runner, the spec, or the design, and it ran nothing.
- Fixed in the model: a changed entity of a kind with no canonical section now shows as a row and is not dropped, so an approval changes nothing that the page hides; the state of an entity (active, archived) now shows as a field, and only the identifier of the entity itself is left out; one target shows one time.
- Fixed in the store: an approval marks the proposal as approved only when the commit result is committed.
- Fixed in the Mac ledger and the page: a late read of the proposal list does not write the list of a different book; approve checks the book of the proposal; reject does not run during a book operation; a failed action reads the book again; the two actions are off while one runs; a record that has the same shown values before and after shows as one row; the review of a proposal is calculated one time for each read of the book and not at each draw.
- Text change: the outdated caption no longer names a cause that can be wrong.
- Accepted and not changed: an entity that is not a record shows the field paths of its canonical form and the word Item for most kinds; the window title holds the page name while the cover is on.
- The three Mac runs of this section were before these fixes. After the fixes the Mac target only built. The package tests ran after the fixes; no test was added for the three model fixes.

Mac runs 4 to 7 (2026-11-28), with the same runner command and a new results folder for each run:

| Run | Exit | Result | Log |
| --- | --- | --- | --- |
| 4, the build after the review fixes | 65 | 5 tests passed; the review test reached the page and did not find the proposals in 120 s | `review-ui-4.log` |
| 5, after the test reads each text as its own element | 0 | 6 tests passed, with two proposals | `review-mac-build-5.log`, `review-ui-5.log` |
| 6, with the unrelated expense and the revocation with a waiting proposal | 0 | 6 tests passed | `review-mac-build-6.log`, `review-ui-6.log` |
| 7, with the outdated proposal | 0 | 6 tests passed: 3 window tests and 3 grant tests; `grants.json` holds Passed, 3 passed, 0 failed, 0 skipped | `review-mac-build-7.log`, `review-ui-7.log` |

Cause of run 4: the page held the proposals. The two proposal files were in the test book with the book identifier of the ledger. The test looked for the reason in the label of a combined element, and on the Mac the text of a static text element is its value. The header of a proposal is now plain text, each record row holds the identifier `reviewRecord`, and the test matches whole texts.

What run 7 proves in the running app, for each scenario of "Review queue on the Mac", with five proposals that a process outside the test runner made under a propose grant:

- Approve: the approval of the proposal with three records puts the three records in the Journal, and the proposal shows as approved with no action.
- Reject: the rejected proposal shows as rejected, and its record is not in the Journal.
- Record changed before the review: two proposals remove the same expense. After the approval of the first, the second shows as outdated with no approve action.
- Unrelated change before the review: after the person saves a new expense in the window, each of the five proposals keeps its approve action.
- Screen privacy is on: with the book hidden, no proposal reason and no approve action is in the accessibility tree.
- Grant revoked with waiting proposals: after the revocation, the two waiting proposals show as rejected, and the page holds no approve or reject action.

It also proves the second scenario of "The Mac window follows agent activity": the open Review page shows a new proposal with no action in the window. The first scenario is the test `testAnOpenWindowShowsAnExpenseOfAnAgentProcess`. The sync test double of task 9.4 is not written, so task 9.4 stays open.

The final revision passed these checks after run 7: SwiftLint strict and swift-format strict on the changed Swift files, the comment check, the project file check with the pinned XcodeGen, the skill lock, the screen text check, and 498 Python tool tests. No package source changed after the run of the 82 agent tests in `review-tests-4.log`.

Checks of task 9.3 that are from the source and the strings only, because the runner keeps no screenshot of the grant tests:

- Screen text test of DESIGN.md section 1: each text of the page is a title, a value, a state, an action, or a content caption. The outdated caption states a consequence.
- `ios-accessibility`: system controls and semantic colors; each state has a word and a symbol; Reject is a destructive action; a record row is one element that starts with its state word. The label column of a record row has a fixed width of 110 points; larger text was not checked.
- `ios-localization`: 19 new keys with an English and a Russian value, no placeholder, no exclamation mark. The Russian page was not rendered.

Still open for the page: a review of the rendered page by a person or with a screenshot, VoiceOver speech, larger text, and the Russian layout.

Before the publication (2026-11-28):

- The three commits moved onto `main` at `5f9c24400` with no conflict. `main` changed no file under `Mac`, `MacUITests`, `Sources/VeyrandiPersistence/Agent`, or `tools/test-mac.py` in between. On the new base the package test target built with warnings as errors, the 82 agent tests passed, and the Mac target built (`pr3-build.log`, `pr3-tests.log`, `pr3-mac-build.log`).
- A check of the first commit found that the review of a changed record showed only its summary fields, so a change of a different field, such as the counterparty or the exclusion from reports, was not visible before an approval. A changed record now lists the changed fields of its canonical form, and the summary shows the counterparty and the exclusion from reports. One expectation in `NativeAgentReviewTests` checks that a category change holds the new category identifier as a changed field.
- After that fix: the package test target built with warnings as errors, the 82 agent tests passed, and the Mac target built (`pr3-build-2.log`, `pr3-tests-2.log`, `pr3-mac-build-2.log`). The Mac runner did not run again; its last run is run 7, before the move onto the new base and before this fix.

CI after the publication of the Review page (2026-11-28):

- The source check of CI (run 46126700035) stopped in the lint gate: `tools/swift_rules.py` counts each `try?`, and the change added one in `Mac` and two in `Sources/VeyrandiPersistence`. The local checks before the publication ran SwiftLint and swift-format on the changed files and not the lint script, so they did not run this gate.
- The three places now handle the error. A failed read of the proposals keeps the last list and shows a line on the Review page.
- After the fix: `mise exec -- ./tools/lint.sh` ended with exit 0 (`pr34-lint.log`), the package test target built with warnings as errors, the 82 agent tests passed, and the Mac target built (`pr34-build.log`, `pr34-tests.log`, `pr34-mac-build.log`). The Mac runner did not run again.

### Review queue regressions on PR 34

- The persistence test target and CLI test target built with warnings as errors. The agent filter passed 87 tests and the CLI filter passed 11 tests. They cover interrupted approvals on both sides of the durable save, exact proposal matching after identifier reuse, grant expiry, debt fees, record field values, typed identifiers and account and category order.
- The native Mac runner passed all three window tests and all four private grant tests. A separate agent proposed the first account in an empty book. A damaged proposal file hid the decision controls. After file removal, Retry restored the proposal and approval produced an opening balance of EUR 15.00. The tests also exercised the privacy cover, application deactivation, revocation, outdated changes and the Journal after approval.
- The English Mac queue was captured on a synthetic book after the token screen closed. Local evidence includes `.local-output/mac-review.png`, `.local-output/mac-tests/grants.json` and `.local-output/review34/agent-tests.log`. VoiceOver and the Russian layout were not exercised in this run.
- All 524 Python tool tests passed on a stable checkout with its Git LFS files available. Strict Swift lint, the Xcode project check, screen text and strict validation of this OpenSpec change passed.

## Mac host: book of the grant, deleted book, sync, and privacy (2026-11-30)

Base: `main` at `f0a9589a3`, branch `feat/mac-agent-host`. The builds and the terminal check ran one revision earlier; the two revisions differ in documents only. This batch changes no file under `Mac`, `MacUITests`, or `Sources`. Logs are in `.local-output/add-mac-agent-access/` of the main checkout.

### Task 9.1: terminal check of the Mac executable

A scratch package test made a synthetic store with two books in the test location of the Mac app (`VEYRANDI_MAC_TEST_BOOK`), with the same calls as `MacBookStore.open`. Each book got one account and one edit grant. The Debug build of the Mac app (`host-mac-build.log`, exit 0) ran in agent mode from a terminal. The scratch test and the check script are kept beside the logs (`host-seed.swift.txt`, `host-check.py.txt`) and are not in the repository. The store and its tokens were removed after the check; no log holds a token.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Search returns the records of the book of the grant | `search_records` through `Veyrandi mcp` with the grant of the book that the registry does not select, after one `add_records` in each book | 0 | one record, the record of the book of the grant; the record of the selected book is absent; `overview` names the book of the grant | `host-terminal-before.log` |
| No listener with a valid grant | the open agent process after one `overview` answer: `lsof -nP -p <pid>`, `lsof -nP -a -p <pid> -i`, `lsappinfo list` | 0 | 19 open files, 0 network files, 0 listening sockets, 0 app entries; exit 0 after end of input; nothing on standard error | `host-terminal-before.log` |
| Grant of a deleted book | a registry deletion of one book with the other book as its replacement, then `search_records` through the grant of the deleted book | 0 | refused with the reason `book-absent`; the grant of the other book still returns its record | `host-seed-delete.log`, `host-terminal-after.log` |

Limits of this check:

- No window was open. "The window shows a different book" is here the selected book of the registry, which is the book that `MacLedger.load` opens. The agent host does not read the selection (`MacAgentMode.makeServer` finds the book by the identifier of the grant).
- The Mac window has no action that creates or deletes a book. A second book comes to the Mac only from an iCloud join. For that reason the store came from the registry functions and not from the window.
- The registry deletes only the selected book and needs a replacement when a different book stays. The deleted book of the check was thus the selected book.
- The package test `anOpenServerRefusesRequestsAfterTheGrantedBookIsDeleted` covers the refusal by a server that was open before the deletion.

### Task 9.4: the open app sends a change of the agent process

- Both scenarios of "The Mac window follows agent activity" pass in the Mac runner: the open Journal shows an expense that the agent committed, and the open Review page shows a new proposal (run 7 and the run of "Review queue regressions on PR 34").
- New test `NativeSyncSecondProcessTests/openAppSendsTheCommitOfASecondProcess`: a second handle on the store files of a device commits an expense, as the agent process does. The sync engine of the first handle reports the expense as waiting, sends it through the in-memory transport with production encryption, and a second device receives it.
- Command: `VEYRANDI_SIMULATOR_ID=<dedicated Simulator> mise exec -- ./tools/test-ios.sh unit VeyrandiIntegrationsTests/NativeSyncSecondProcessTests`, exit 0, 1 of 1 tests passed (`host-sync-test.log`, `host-sync-test-xcodebuild.log`). The package command of `docs/testing.md` does not build on this Mac, because the test target links `VeyrandiUI`.
- The window part of the chain is source only in this batch: `MacLedgerWindow` calls `reload` for each signal, and `reload` ends with the sync cycle. No Mac test runs with iCloud, so no test observes the window start the cycle.

### Task 9.5: privacy review of the Mac target

The privacy reviewer read the source with the `ios-privacy` skill and found no blocker.

- Entitlements (`Mac/VeyrandiMac.entitlements`): app sandbox, network client, and the CloudKit container. There is no network server entitlement and no file access entitlement. The change needs no new entitlement and no usage description.
- Privacy manifest (`Mac/PrivacyInfo.xcprivacy`): valid (`plutil -lint`, exit 0). `UserDefaults` with the reason `CA92.1` covers `@AppStorage` in the Mac target and the `UserDefaults` use in the linked modules. A scan of `Mac` and the four linked modules with the patterns of the `privacy-reasons` rule finds no other required-reason API.
- Fixed: the Mac manifest was outside the manifest lint of `tools/check.sh` and outside the `privacy-reasons` rule, so a new required-reason API in the Mac target could pass CI with no declaration. Both checks now include the Mac manifest with the folder `Mac` and the four linked modules. The two single files that the Mac target takes from `App` and `Widgets/Shared` stay under the manifests of their own folders only.
- Logs: agent mode writes one constant line to standard error on an input failure. `Mac`, `Sources/VeyrandiPersistence/Agent`, and `Sources/VeyrandiApplication/Automation` have no `print`, `Logger`, or `os_log` call. The failure log gets a stage, an error domain, and a code.
- Token: the grant file holds a SHA-256 digest and not the token. The token shows one time. The copy action marks the pasteboard item as concealed. Agent mode opens no socket; the Darwin notification has no payload.
- Disclosure: the statement is in the form before the "Make token" action, in English and Russian, for each level.
- File modes, measured on the synthetic store (`host-file-modes.log`): files 0644 and folders 0755 in the store, and 0700 on the container of the Mac app and its `Data` folder. A different local account cannot reach the grant file, the proposal files, or the ledger of the Mac app. The command-line host writes into a folder that the person selects, and its agent files get the same default mode as the ledger file in that folder.

Recorded and not changed:

- An operation receipt (`Automation/AgentOperations`) holds a grant identifier and a digest of the request, and has no retention limit, because the replay check needs it. A proposal leaves seven days after its resolution.
- The connect command with the token stays on the pasteboard until a different copy replaces it, and the agent client stores the token in its own configuration.
- The error text of a refused write holds field names from the domain error. The test of task 4.3 checks that no error text holds a note or a name from the book.
- The digest comparison is not constant-time. The token has 256 random bits and the access is local.

Not checked: the entitlements of a signed build, the App Store privacy answers, and the current Apple page of required-reason categories (the review used the five categories that the `privacy-reasons` rule holds).

## Write checks: repeated writes, stale entities, and duplicate transfers (2026-12-01)

Base: `main` at `d87537d1b`, branch `feat/agent-write-checks`. Logs are in `.local-output/add-mac-agent-access/` of the main checkout.

### Task 5.4: duplicate check for transfers

`NativeEntryDuplicate.match` returned no match for a transfer. It now compares a transfer with the active transfers of the same date and amount that take the money out of the same account. The return transfer, an expense of the same amount, and the fee of a transfer are not matches. The entry form of the app uses the same function, so its duplicate hint now also shows for a transfer; the hint does not block Save. `docs/adr/0022-entry.md` holds the rule.

| Scenario | Test | Result |
| --- | --- | --- |
| Transfer match of the function | `NativeEntryDuplicateTests.aSameDaySameAmountTransferFromTheAccountIsAPossibleDuplicate` | passed |
| Statement imported two times: ten rows, ten records named, ten records in the book | `NativeAgentWriteToolsTests.likelyDuplicatesStopAnAddUnlessARowAllowsIt` | passed |
| Intended duplicate | the same test, and for a transfer `NativeAgentWriteGuardTests.aRepeatedTransferIsADuplicateAndTheReturnTransferIsNot` | passed |
| Permission for one row only: the error names the second row | `NativeAgentWriteToolsTests.likelyDuplicatesStopAnAddUnlessARowAllowsIt` | passed |
| A transfer sent two times: the error names the row and its record; the return transfer commits | `NativeAgentWriteGuardTests.aRepeatedTransferIsADuplicateAndTheReturnTransferIsNot` | passed |

The check reads the book of the commit attempt: `NativeAgentWrite` builds the add again from a new read after a conflict of the read basis.

### Task 5.3: repeated writes and stale entities

| Scenario | Test | Result |
| --- | --- | --- |
| Request sent again; identifier used for a different input | `NativeAgentWriteToolsTests.aRepeatedWriteChangesNothingAndADifferentInputConflicts` | passed |
| Identifier that the book purged: conflict on `operationId`, and the message tells the agent to use a new identifier | `NativeAgentWriteReceiptTests.reopeningAfterALostCommitReplyRecoversTheResultUntilPurge` | passed |
| Entity changed in the Mac window: the conflict names the record and its current revision, and the record holds the edit of the person | `NativeAgentWriteGuardTests.anEditOfThePersonStopsAStaleWriteAndAnUnrelatedChangeDoesNot` | passed |
| Unrelated change in the Mac window: the change of the agent commits | the same test | passed |
| Two agent processes: the book holds both records | `VeyrandiCLIAgentTests.twoAgentProcessesBothAddTheirRecords`, with two `veyrandi mcp` processes | passed |

In the new stale-entity test the agent server has its own handle on the store files, and the edits of the person go through a second handle, as the Mac window and an agent process do. The Mac window itself was not open in a test.

### Commands

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Package builds | `swift build --target` for `VeyrandiApplicationTests`, `VeyrandiPersistenceTests`, `VeyrandiCLITests`, and `swift build --product veyrandi` | 0, 0, 0, 0 | built | `writes-build-*.log` |
| Duplicate match | the Swift Testing helper on `VeyrandiApplicationTests` with the filter `NativeEntryDuplicateTests\|NativeEntryRepeatSourceTests` | 0 | 8 tests in 2 suites passed | `writes-test-VeyrandiApplicationTests.log` |
| Agent server | the same helper on `VeyrandiPersistenceTests` with the filter `NativeAgent` | 0 | 89 tests in 16 suites passed | `writes-test-VeyrandiPersistenceTests.log` |
| Command-line host | the same helper on `VeyrandiCLITests` with the filter `VeyrandiCLIAgentTests` | 0 | 5 tests in 1 suite passed | `writes-test-VeyrandiCLITests.log` |
| Lint | `mise exec -- ./tools/lint.sh` | 0 | passed | `writes-lint.log` |
| Tool tests | `mise exec -- python3 tools/run-python-tests.py` | 0 | 537 tests, no failure | `writes-python-tests.log` |
| Project | `mise exec -- python3 tools/verify-project.py` | 0 | `Xcode project matches project.yml.` | none |

Each bundle ran through `swiftpm-testing-helper` of the selected Xcode, because `swift test` builds each test target and `VeyrandiUI` does not build with the package tools on this Mac.

Not checked: the duplicate hint of a transfer on a Simulator, and the complete `VeyrandiApplicationTests` bundle.

## Origin of a record that an agent added (2026-12-01)

Base: `main` at `f9a355e80`, branch `feat/agent-record-origin`. Logs are in `.local-output/add-mac-agent-access/` of the main checkout.

### Task 5.6: what changed

- `LedgerEvent` holds `origin: LedgerEventOrigin?` with the grant name, a label of at most 60 characters. Its archive form is `LedgerWireEvent.origin`. An event of the person has no origin.
- The book keeps the origin of the first save in `rebasedEvent`, so the builders of the app that rebuild an event do not carry it. `LedgerRestoreRecords`, the refund link removal, and the deposit return correction pass it on.
- `add_records` sets the origin through `NativeEntryDraft.origin`. `apply` replaces the origin of each event in its input with the grant name.
- The record detail shows the row "Added by agent" with the grant name (`NativeRecordOriginRow`), in English and Russian.

| Scenario or rule | Test | Result |
| --- | --- | --- |
| Agent adds a record: the stored record holds the grant name after the store opens again | `NativeAgentRecordOriginTests.aRecordThatAnAgentAddedHoldsTheGrantNameAndAChangedRecordOfThePersonDoesNot` | passed |
| Agent changes a record of the person: no origin, and the command history holds the grant name | the same test | passed |
| A record of an approved proposal holds the grant name | `NativeAgentProposalTests.anApprovedProposalIsInTheBookWithItsGrantAndTheAgentReadsItsState` | passed |
| The origin stays after an edit of the person and after trash and restore | `NativeAgentRecordOriginTests.theOriginStaysAfterAnEditOfThePersonAndAfterTrashAndRestore` | passed |
| `apply` gives a new record the grant name, ignores a different name in its input, and cannot mark a record of the person | `NativeAgentRecordOriginTests.applyGivesANewRecordTheGrantNameAndCannotMarkARecordOfThePerson` | passed |
| Limits of the name; an edit keeps the origin of the first save; a restored book keeps it | `LedgerEventOriginTests`, three cases | passed |
| The archive returns an event with its origin and refuses an invalid name | `LedgerWireEventOriginTests.originReturnsFromTheArchive` | passed |
| The record detail row: light, dark, Russian, a long name, and the long name at AX3 | `RecordOriginSnapshotTests`, five images of the profile `xcode27.1-ios27.0` | passed in comparison mode |

### Review findings and their outcomes

An independent review of the patch found no blocker. Fixed from it:

- `apply` accepts the kind `event`, so an agent could add a record with no origin or with a different name. `apply` now sets the origin from the grant.
- The deposit return correction of a restore from the trash built its event with no origin and no `bankImportRow`. It now passes the two values. No test covers this path.

The design review of the row (`design-reviewer`, with the five images in `.local-output/add-mac-agent-access/origin-design/`) found no blocker. Fixed from it: the row is a `LabeledContent` as its neighbors are, and has no layout of its own. The first render of the row found the reason to check this: a long name at AX3 was cut outside a list; in a list the system layout puts the name below the label and wraps it.

Recorded and not changed:

- The label and the name of the row have the secondary ink, as the "Added by" row above it. The other rows of the detail give the secondary ink to the value only. One decision is necessary for the two rows.
- The spec names an "AI-handled mark". The row with the text is the mark; the design documents define no symbol for it.
- In a shared book, a record of an agent of a different member can show the "Added by" row and the "Added by agent" row.
- On the Mac review page, the changed fields of a proposed record now have the line `origin.agent`.
- The canonical form of the `get` tool now holds the origin of a record.

### Commands

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Package tests | the Swift Testing helper on the complete bundles `VeyrandiCoreTests`, `VeyrandiApplicationTests`, `VeyrandiPersistenceTests`, `VeyrandiCLITests` | 0, 0, 0, 0 | 1885, 1735, 561, and 11 tests passed | `origin-test-*.log`, `origin-build-*.log` |
| Snapshot candidates | `./tools/record-snapshots.sh` on the dedicated Simulator | 0 | 84 candidates verified; the 79 earlier images did not change | `origin-record-5.log` |
| Snapshot comparison | `./tools/test-ios.sh snapshot VeyrandiSnapshotTests/RecordOriginSnapshotTests` | 0 | 5 of 5 tests passed | `origin-snapshot-compare.log` |
| Lint | `mise exec -- ./tools/lint.sh` | 0 | passed | `origin-lint.log` |
| Project | `mise exec -- python3 tools/verify-project.py` | 0 | `Xcode project matches project.yml.` | none |

`mise exec -- python3 tools/run-python-tests.py` exits with 1 on this base (`origin-python-tests.log`). The failures are the rule `action-pins` and the generator version of the OpenSpec skills. The two come from the dependency updates `9cdcf8cde` and `e6eee1a04` on `main`; this change has no edit in those files. The tests of the recording inventory pass.

Not checked: the row in the record detail of the installed app (no UI test adds a record of an agent to a test book), VoiceOver, the xxL text size, a long Cyrillic name, a device, the Mac UI tests, and a sync between two devices with an origin.

### Owner decisions on the open points (2026-12-01)

The owner answered the open points of this change in the session:

| Point | Decision | Outcome |
| --- | --- | --- |
| Ink of the rows "Added by" and "Added by agent" | Only the name has the secondary ink | Changed in the two rows; the five record origin images are recorded again |
| Symbol for the mark of a record of an agent | Add a symbol | New task 5.7: a prototype compares the forms and the owner selects one |
| Shared book: the member row and the agent row | Two rows | No change |
| Hidden mode | The two rows stay visible | No change |
| Terminal check of task 9.1 with no window | Not sufficient; check with the open window | New task 9.6: a Mac UI test with two books |
| History import, groups 10 to 14 | Move them to a separate change | After task 7.1; then this change can be checked against its scenarios and archived |
| Mac UI tests on the current `main` | One run before the archive | Needs the Automation Mode authentication of the owner |

The design decisions are also in `docs/design/decision-log.md`.

## Guidance for the agent: instructions and the bookkeeping skill (2026-12-01)

Base: `main` at `7bb91c43b`, branch `feat/agent-guidance`. Logs are in `.local-output/add-mac-agent-access/` of the main checkout.

### Task 7.1: what changed

- The instructions of the discover and initialize replies keep their short rules and get one pointer to the skill and one rule for a rejected change.
- The skill `skill://veyrandi-bookkeeping/SKILL.md` holds the procedure (read, plan, preview, write, report) and the cases: values, kinds, statuses, errors, change and remove, totals. It is a text constant of the module (`NativeAgentGuidance.bookkeeping`).
- On revision 2026-07-28 the server declares the `resources` capability and the extension `io.modelcontextprotocol/skills`, and answers `skills/list`, `skills/get`, `resources/list`, `resources/templates/list`, and `resources/read`. The two hosts pass the skill to the server.
- The wire forms follow the Skills extension overview and SEP-2640 of the MCP documentation, read on 2026-12-01.

| Scenario or rule | Test | Result |
| --- | --- | --- |
| Client with the Skills extension: the list holds the skill with its file, size, and digest, and a read returns content with that size and digest | `NativeAgentSkillTests.aClientWithTheSkillsExtensionGetsTheSkillWithTheSizeAndDigestOfItsFile` | passed |
| Client without the Skills extension: the discover reply holds the instructions, and `skills/list` and `skills/get` fail | `NativeAgentSkillTests.aClientWithoutTheSkillsExtensionGetsTheInstructionsAndNoSkillList` | passed |
| A legacy handshake gets the instructions and no skill method | `NativeAgentSkillTests.aLegacyHandshakeOffersNoSkill` | passed |
| The instructions state the amount, date, transfer, revision, duplicate, and review rules; the SKILL.md text starts with its frontmatter; each tool that the skill names is a tool of the server | `NativeAgentSkillTests.theInstructionsStateEachRuleAndTheSkillNamesToolsOfTheServer` | passed |
| A server with no skill has no resource method | `NativeAgentServerTests.malformedAndUnknownRequestsFailWithProtocolCodes` | passed |
| The command-line host declares the extension | `VeyrandiCLIAgentTests.anAgentWithAnEditGrantAddsARecordThroughTheHost` | passed |

### Review findings and their outcomes

An independent review found the protocol part correct and no blocker. Fixed from it in the skill text:

- The text told the agent to compare the balance of a preview with the closing balance of a statement and to find the row behind a difference. A preview gives the balances of today, so a correct import of an earlier month has a difference, and the agent could change rows to remove it. The text now states what the balances are, and tells the agent to give the two values to the person and keep the rows of the source.
- The status `rejected` and the reply of a repeated call for a proposal were absent.
- Three errors have no items; one conflict means "send the same call again"; `update_records` refuses a call for five reasons and not only for a split; `unavailable` is not always temporary; a null total has more causes than a missing rate.
- The text let the agent move a record that looks wrong to the trash. It now limits the trash to a record that the agent added in the task or that the person named.

Also fixed: the client declaration of the extension must be an object.

Recorded and not changed:

- The Skills extension pages define no client declaration. The server reads the `extensions` map of the client capabilities; the scenario of the spec needs a client without the extension to fail.
- The instructions name the skill also for a legacy client, with the condition "when your client has skills".
- The tests of the instructions check key words, not sentences.

### Commands

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Package tests | the Swift Testing helper on the complete bundles `VeyrandiCoreTests`, `VeyrandiApplicationTests`, `VeyrandiPersistenceTests`, `VeyrandiCLITests` | 0, 0, 0, 0 | 1885, 1735, 565, and 11 tests passed | `guidance-test-*.log`, `guidance-build-*.log` |
| Mac target | `xcodebuild ... -scheme VeyrandiMac build-for-testing` with the local entitlements | 0 | `TEST BUILD SUCCEEDED` | `guidance-mac-build.log` |
| Lint | `mise exec -- ./tools/lint.sh` | 0 | passed | `guidance-lint.log` |
| Project | `mise exec -- python3 tools/verify-project.py` | 0 | `Xcode project matches project.yml.` | none |

The Core and Application bundles ran before the last edits of the skill text and the server; those edits are in `VeyrandiPersistence` only, and its bundle and the command-line bundle ran after them.

Not checked: the Mac host at run time (the Mac runner did not run), a real client with the Skills extension, and an agent that works from the skill text on a synthetic book.

## Book of a grant with the open window: the test is written, not run (2026-12-01)

Base: `main` at `f00393fe1`, branch `test/mac-agent-two-books`. Task 9.6 stays open.

- `MacAgentAccessTests.testAnAgentReadsTheBookOfItsGrantWhileTheWindowShowsADifferentBook` makes a grant in one book and selects the other book with the picker of the sync panel. The runner step `read_other_book` of `tools/test-mac.py` then reads the overview, adds one expense, and searches through the grant. It fails when the overview does not hold the account of the book of the grant or when the search does not hold exactly its two records. It confirms to the test through a second FIFO. The test checks that the window still shows the other book, selects the first book again, and sees the expense of the agent.
- A Debug build adds the second book to an isolated test store when the test sets `VEYRANDI_MAC_TEST_SECOND_BOOK` (`Mac/MacBookStore.swift`). The picker of the sync panel has the identifier `bookPicker`.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Mac target with its UI tests | `xcodebuild ... -scheme VeyrandiMac build-for-testing` with the local entitlements | 0 | built | `twobooks-mac-build.log` |
| Lint | `mise exec -- ./tools/lint.sh` | 0 | passed | `twobooks-lint.log` |
| Tool tests | `mise exec -- python3 tools/run-python-tests.py` | 0 | 537 tests, no failure | `twobooks-python-tests.log` |

Not run: the Mac runner. Automation Mode on this Mac is off and needs the authentication of the owner; the owner decided on 2026-12-01 to open the pull request without the run. The new test, the test hook, and the runner step are thus not verified at run time. The run before the archive of this change verifies them and closes task 9.6.

## Symbol of a record that an agent added (2026-12-01)

Base: `main` at `6ce16a496`, branch `feat/agent-record-symbol`. Logs are in `.local-output/add-mac-agent-access/` of the main checkout; the comparison images are in `.local-output/origin-symbol/` of the worktree of the session.

### Task 5.7: comparison and selection

A SwiftUI prototype in the snapshot test target rendered the row in four forms and four environments (light, dark, Russian, and a long name at the AX3 text size): 16 images. The prototype code is not in the repository; a copy is next to its images.

| Form | Helps | Cost |
| --- | --- | --- |
| No symbol (the row before) | A clean row | An agent record differs from a member record by the label text only |
| `sparkles` on the label | A known mark for AI | It suggests an AI feature more than a grant, and differs from the Mac button |
| `terminal` on the label | The symbol of the "Agent access" button of the Mac app | The row text moves right by the icon width; at AX3 the label breaks after its first word |
| `sparkles` next to the name | The label keeps its place | At AX3 the symbol is in the middle of a block of five lines |

Owner decision (2026-12-01): `terminal` on the label, and no symbol at an accessibility text size. `docs/design/decision-log.md` holds the decision.

The production row (`NativeRecordOriginRow`) has the selected form. The symbol is hidden from VoiceOver; the row stays one element with its text.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Prototype render | `./tools/test-ios.sh snapshot VeyrandiSnapshotTests/RecordOriginSymbolPrototypeTests` | 0 | 1 of 1 test passed; 16 images | `origin-symbol-run.log` in the worktree |
| Snapshot candidates | `./tools/record-snapshots.sh` on the dedicated Simulator | 0 | 84 candidates verified; only four record origin images changed, and the AX3 image did not | `symbol-record.log` |
| Snapshot comparison | `./tools/test-ios.sh snapshot VeyrandiSnapshotTests/RecordOriginSnapshotTests` | 0 | 5 of 5 tests passed | `symbol-snapshot-compare.log` |
| Lint | `mise exec -- ./tools/lint.sh` | 0 | passed | `symbol-lint.log` |

Not checked: VoiceOver, the row in the record detail of the installed app, a device, and the text sizes between large and AX3. The prototype did not use the design reference research of the prototype skill, because the question was the choice between three system symbols.

The owner also decided to move the history import to the change `add-agent-history-import`; a separate pull request holds that move.

## Scenario check before the archive (2026-12-01)

Base: `main` at `c2a590ee5`, branch `test/agent-access-scenarios`. The history import moved to `add-agent-history-import` and is not part of this check. Logs are in `.local-output/add-mac-agent-access/` of the main checkout.

A read-only check mapped each of the 87 scenarios of `specs/agent-access/spec.md` to the test or record that proves it. Before this branch: 68 covered, 17 partial, 1 not run, 1 missing. This branch adds the tests that a package test can hold:

| Scenario | Test | Gap that it closes |
| --- | --- | --- |
| Annotations | `NativeAgentScenarioTests.eachToolOfAnEditGrantCarriesTheAnnotationOfItsEffect` | The annotations of the real tool list, not of stub tools |
| Grant data is not readable | `NativeAgentScenarioTests.noListedKindHoldsAGrantATokenOrItsDigest` | Each offered kind is listed, and no reply holds a token, a grant identifier, or a stored digest |
| Note that reads as an instruction | `NativeAgentScenarioTests.aNoteThatReadsAsAnInstructionChangesNeitherTheToolsNorTheInstructions` | The tool list and the instructions are equal before and after the note |
| Edit grant changes 20 records; Edit grant changes 21 records | `NativeAgentScenarioTests.anEditGrantCommitsACategoryChangeOfTwentyRecordsAndProposesOneOfTwentyOne` | A category change of existing records at the boundary |
| Search over the default page | `NativeAgentScenarioTests.aSearchOfFourHundredFiftyRecordsGivesFiftyAndACursorToTheNextFifty` | 450 records; the second page holds the next 50 |
| Spending by category | `NativeAgentScenarioTests.eachCategoryTotalOfTheReportEqualsTheAppCalculation` | The reply against `NativeAnalyticsProjection.calculate`, not against numbers worked out by hand; also task 4.2 |
| Category change on a split record | `NativeAgentWriteToolsTests.aCategoryChangeOnASplitRecordFailsAndChangesNoRecordOfTheCall` | The item names the record |
| Change of a record in the trash | `NativeAgentWriteToolsTests.trashedRecordsLeaveTheSearchAndComeBackWithTheirValues` | The items name the records |
| Write rate | `NativeAgentWriteToolsTests.aCallOverALimitFailsAndNamesTheLimit` | The message names the wait time |
| Review-bound operation | `NativeAgentApplyTests.eachOperationKindIsEitherForApplyOrRefusedByName` | The book and the queue are unchanged after the refusals |
| Grant expires with waiting proposals | `NativeAgentApprovalRecoveryTests.theQueueResolvesAWaitingProposalWhenItsGrantExpires` | The seven-day retention starts at the expiry |

The scenario "Screen privacy is on" of "Protected data stays outside agent access" had no proof. The Mac test of task 9.6 now hides the book before the agent reads, and its runner step checks the amounts of the search (`tools/test-mac.py`, `read_other_book`). That test has not run.

After this branch: 80 covered, 5 partial, 2 not run, 0 missing. Nine of the covered scenarios have their proof in a Mac UI test that has no run on the current revision (first account, unreadable queue, review privacy, make a grant, revoke a grant, disclosure, default level, the window shows an expense, the window shows a proposal).

Partial, with the reason that they stay partial:

- Agent starts the server: the absence of a window and of a listener for the Mac executable is a terminal check ("Task 9.1"); the test runner cannot start the sandboxed app as a child process.
- Diagnostic text during a request: no host writes a diagnostic during a request that a test can cause; the Mac host writes one constant line on an input failure. The process test checks that standard output holds only protocol lines.
- Last request time: the grant store records the time (`NativeAgentAccessTests`); no test reads the row of the grant page.
- Agent adds a record: the stored origin and the row view have tests; no test opens the record detail of a record that an agent added.
- Failed write: the process test checks that standard error holds no token, amount, or note of a failed write; the rules `console-log` and `log-public-value` of `docs/rules.md` check the log calls in source. No test reads the unified log.

Done tasks with a weak record: 2.3 (the manual read of the architecture document is not recorded) and 8.2 (the documented connect command was not run against a synthetic book). Task 4.2 now has its comparison with the app calculation.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Persistence tests | the Swift Testing helper on the complete bundle `VeyrandiPersistenceTests` | 0 | 572 tests in 172 suites passed | `scenarios-test.log`, `scenarios-build.log` |
| Mac target with its UI tests | `xcodebuild ... -scheme VeyrandiMac build-for-testing` with the local entitlements | 0 | built | `scenarios-mac-build.log` |
| Lint | `mise exec -- ./tools/lint.sh` | 0 | passed | `scenarios-lint.log` |

The archive waits for one run of the Mac runner (`tools/test-mac.py`) with the Automation Mode authentication of the owner. That run closes task 9.6 and gives the eleven Mac UI scenarios a run on the current revision.

## Mac runner before the archive (2026-12-01)

Base: `main` at `c2a590ee5` with the commits of branch `test/agent-access-scenarios`. The owner authenticated Automation Mode. Logs are in `.local-output/add-mac-agent-access/` of the main checkout.

The first run failed in two grant tests:

- `testFirstAccountCanBeApprovedInAnEmptyBook`: the runner got `invalid` with "The record metadata could not be made." from `apply`. Cause: the refactor `9005a9604` (2026-11-28) replaced `try?` in the decoder of `NativeAgentJSON` with a check for a type mismatch. A JSON number with a fraction, such as a time with a fraction of a second, cannot be read as an `Int`; `JSONDecoder` then fails the whole value and not only the attempt. `apply` writes the metadata of a new entity with the current time, so each `apply` that made a new entity failed on a real clock. The package tests did not see it, because their clock stands on a whole second. The same call through `veyrandi mcp` on a synthetic book gave the same error, and gave `proposed` after the fix. Fix: the decoder reads a number as a `Double` and keeps a whole value as an integer (`Sources/VeyrandiPersistence/Agent/NativeAgentJSON.swift`). Tests: `NativeAgentInputTests.aFractionalNumberIsReadAsANumberAndAWholeNumberAsAnInteger` and `NativeAgentInputTests.applyMakesANewEntityAtAnInstantWithAFractionOfASecond`.
- `testAnAgentReadsTheBookOfItsGrantWhileTheWindowShowsADifferentBook` (new, task 9.6): two errors of the test. After the save of an expense the window shows the Journal page, so the test waited for the account field of the Overview page; and a click of "Journal" matched the window title and the sidebar item. A dump of the window tree at each failure showed both. The test now checks "No expenses" of the empty book and has no Journal click. The app needed no change.

| Check | Command | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| Persistence tests with the fix | the Swift Testing helper on the complete bundle `VeyrandiPersistenceTests` | 0 | 574 tests passed | `json-test-VeyrandiPersistenceTests.log` |
| Command-line tests with the fix | the same helper on `VeyrandiCLITests` | 0 | 11 tests passed | `json-test-VeyrandiCLITests.log` |
| Mac runner | `build-gate -- python3 tools/test-mac.py .local-output/mac-local/Build/Products/VeyrandiMac_macosx27.2-arm64.xctestrun --results .local-output/mac-tests-20261201T174133Z` | 0 | window tests 3 of 3 passed; grant tests 6 of 6 passed; the app refused each revoked grant | `runner-final.log`, `runner-final-grants.json` |
| Lint | `mise exec -- ./tools/lint.sh` | 0 | passed | `runner-lint.log` |

The two-book test proved the book of the grant with the window on a different book, and the amounts of a search while the window hides the book. Task 9.6 is done.

After this run the scenario check stands at 82 covered, 5 partial, 0 not run, 0 missing. The eleven scenarios that only a Mac UI test proves have a run on this revision.
