# Evidence

Checks of 2026-12-04 on branch `fix/mac-security-hardening`, base `2ec528d86`. Logs are in `.local-output/mac-security/` of the worktree.

| Check | Command | Exit | Result |
| --- | --- | --- | --- |
| Package tests | `build-gate -- swift test --jobs 4 --filter 'NativeAgent\|NativeLocalBookCreationRecoveryTests\|NativePersonalAPI\|VeyrandiCLIAgentTests'` (`abd-tests-4.log`) | 0 | 142 tests passed: 119 in 20 agent suites, 6 CLI agent tests, 17 personal API tests. |
| Lint | `mise exec -- ./tools/lint.sh` (`lint.log`) | 0 | passed |
| Screen text | `python3 tools/screen_text_lint.py --check` (`screen-text.log`) | 0 | passed |
| Specification | `./tools/openspec.sh validate harden-mac-security --strict --no-interactive` | 0 | valid |
| Mac build | `build-gate -- xcodebuild -project Veyrandi.xcodeproj -scheme VeyrandiMac -destination 'platform=macOS' ... build-for-testing` with the local entitlements (`mac-build-2.log`) | 0 | TEST BUILD SUCCEEDED |
| Mac UI tests | `build-gate -- python3 tools/test-mac.py .local-output/mac-local/Build/Products/VeyrandiMac_*.xctestrun --results .local-output/mac-security/mac-tests-2` (`mac-tests-2.log`) | 65 | 10 of 11 passed in each of two runs. `MacAgentAccessTests.testReopenedWindowReadsAnExpenseCommittedWithAllWindowsClosed` failed at `MacAgentAccessTests.swift:51` because Command-W did not close the window, before the agent step. `add-agent-history-import/evidence.md` records the same failure at the same step on earlier bases. |

| Scenario | Test | Result |
| --- | --- | --- |
| Edit grant passes 100 entities in one hour; The hour ends | `NativeAgentProposalTests.anEditGrantCommitsOneHundredEntitiesInOneHourAndProposesTheNext` | passed |
| Changed grant file; Unsigned grant file; New token after a refused grant file; Changed proposal; Copied proposal | `NativeAgentProposalTests.aChangedCopiedOrUnsignedGrantOrProposalFileIsRefused` | passed |
| Store file with no class | `NativeLocalBookCreationRecoveryTests.aMacVolumeWithFileProtectionRepairsAnUnprotectedStoreFile` | passed |
| Make a token (check passed) | the Mac UI tests that make a grant, with the debug bypass of the check | passed |

## Generation number of the grant file (second batch, 2026-12-04)

| Check | Command | Exit | Result |
| --- | --- | --- | --- |
| Package tests | `build-gate -- swift test --jobs 4 --filter 'NativeAgent\|NativePersonalAPI\|VeyrandiCLIAgentTests'` (`rollback-tests.log`) | 0 | 133 tests passed. "Earlier grant file": `NativePersonalAPITests` "An earlier signed grant file is refused after a newer one, and the next token replaces it". |
| Package tests after the review | the same command (`rollback-tests-2.log`) | 0 | 134 tests passed, with the new test "A grant file gives no access and takes no change when the generation number cannot be read". |
| Lint | `mise exec -- ./tools/lint.sh` (`lint-3.log`) | 0 | passed |
| Signed Mac build | `build-gate -- xcodebuild -scheme VeyrandiMac -allowProvisioningUpdates build` with the local team (`mac-signed-build.log`) | 65 | failed before compilation: this Mac is not registered in the developer account, so no provisioning profile exists. Tasks 2.3 and 3.3 stay open. |

## Review

An independent reviewer read the patch. Applied: the 20-entity rule counts each affected entity; the owner check passes without a prompt only when the Mac has no password; one owner check runs at a time; a grant file with a wrong tag is replaced at the next token or revocation; a log file that SQLite removes during the protection check does not fail the open.

A second reviewer read the generation number patch. Applied: a read stores a larger number that it finds, so a write after an interrupted write gets a new number; a read takes the Keychain number before the file; a Keychain answer with no data is an error. Not applied: a signed grant file in the format before the generation number is not replaced, because no signed build wrote one.

## Gaps

- When the Keychain write fails after the file write, the person sees an error although the file holds the change. The next read stores the number.

- No test shows the system prompt of the owner check: the desktop UI tests run a debug build with the test book variable, which skips the check. The scenarios "Show a hidden book" and "Show the recovery kit" have no automated test.
- The Keychain key (`NativeAutomationKeychain`) has no test. An ad-hoc local build has no data-protection Keychain, and no signed Mac build was made. The entitlements of the agent-mode process for that Keychain item are not verified.
- "Volume without file protection" has no test; no such volume was mounted.
- `HistoryImportSyncTests` fails on the base commit in CI run 47305817661 and is outside this change.
