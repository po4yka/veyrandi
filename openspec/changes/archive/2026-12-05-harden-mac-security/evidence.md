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
| Signed Mac build, second run | the same command with `-allowProvisioningDeviceRegistration`, after the owner agreed to register this Mac (`mac-signed-build-2.log`) | 0 | BUILD SUCCEEDED; the app has an Apple Development signature, the sandbox, and an application identifier. |

## Signed build, operated on 2026-12-04

The signed debug build ran with no test book variable, on the Personal book of this Mac (no account, sync off). The owner answered each system prompt.

| Step | Observed |
| --- | --- |
| "Hide book", then "Show book" | The app lost focus to a system authentication process and the book stayed hidden. After the owner answered, the book was shown. |
| "Make token" for a Propose grant | The same system process took focus. No grant file existed before the answer; after it, `Personal/Automation/api-grants.json` existed (316 bytes, generation 1) and the app showed the token. |
| Agent-mode process of the same build with that token (`initialize`, `tools/list`) | Both calls returned results, and the app then showed "Last request" for the grant. A false token got `token-unknown`. The app and the agent-mode process use one Keychain key. |
| Revoke the grant in the app | Generation 2; the token got `token-revoked`. |
| Put back the grant file from before the revocation (`rollback-live.log`) | The token got `token-unknown`: the earlier signed file was refused with the Keychain number. The file after the revocation was then restored, and the token got `token-revoked` again. |
| "Hide book", "Show book", and the owner cancelled the prompt | The book stayed hidden with the "Show book" button. After the app was stopped and started again, the book was still hidden. |
| "Make token" for a Propose grant, and the owner cancelled the prompt | The page kept the typed name, the grant list had no new grant, and the grant file did not change (646 bytes, the same change time before and after). |

Not observed: the text of the system prompt (the screen capture hides system processes), "Show recovery kit" (sync is off, and to turn it on uploads the book), and the release configuration.

## Release build, operated on 2026-12-05

Build: `build-gate -- xcodebuild -project Veyrandi.xcodeproj -scheme VeyrandiMac -configuration Release -destination 'platform=macOS' -allowProvisioningUpdates build` on `origin/main` `06e96e4c1`, exit 0 (`.local-output/mac-release/build.log`). The app has an Apple Development signature, the sandbox, and the container `iCloud.dev.po4yka.veyrandi`. In this configuration the test book variable and the debug bypass of the owner check do not exist, so the app opened the Personal book of this Mac. With the owner's agreement, the book got a synthetic account (Test, 100.00 EUR) and sync was turned on. The owner answered each system prompt.

| Control | Cancel | Pass |
| --- | --- | --- |
| "Show book" after "Hide book" | The app lost focus to the system prompt. After the cancel, the book stayed hidden with the "Show book" button. | The book was shown. |
| "Make token" for a Propose grant | The typed name stayed, no grant was added, and `api-grants.json` did not change (646 bytes, same change time). | The app showed the token; the file became 920 bytes with a new change time. The grant was then revoked in the app. |
| "Show recovery kit" with sync on | The kit was not shown. | The kit was shown with its confirmation field. |

Not observed: the text of the system prompt. The screen capture hides the system process, and the owner gave no text.

Seen in passing, outside this change: after each owner check the sync panel showed "Could not sync. Check the connection and try again." for some seconds, then a new "Last sync" time. The recovery kit text can be selected but not copied, so a person must type 97 characters on the other device.

## Review

An independent reviewer read the patch. Applied: the 20-entity rule counts each affected entity; the owner check passes without a prompt only when the Mac has no password; one owner check runs at a time; a grant file with a wrong tag is replaced at the next token or revocation; a log file that SQLite removes during the protection check does not fail the open.

A second reviewer read the generation number patch. Applied: a read stores a larger number that it finds, so a write after an interrupted write gets a new number; a read takes the Keychain number before the file; a Keychain answer with no data is an error. Not applied: a signed grant file in the format before the generation number is not replaced, because no signed build wrote one.

## Gaps

- When the Keychain write fails after the file write, the person sees an error although the file holds the change. The next read stores the number.

- No test shows the system prompt of the owner check: the desktop UI tests run a debug build with the test book variable, which skips the check. The scenarios "Show a hidden book" and "Show the recovery kit" have no automated test.
- The Keychain key (`NativeAutomationKeychain`) has no automated test, because an ad-hoc local build has no data-protection Keychain. The signed build above is its only check.
- "Volume without file protection" has no test; no such volume was mounted.
- `HistoryImportSyncTests` fails on the base commit in CI run 47305817661 and is outside this change.
