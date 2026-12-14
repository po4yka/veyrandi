# Evidence

## Task 4.2: security and recovery document (2026-12-05)

Base revision `ac349f5e1` (design version 11). Documents only: `docs/architecture/security-and-recovery.md` gets the section "Device removal" (threat model, the anchor, the construction, the limits) and loses "It is not a key rotation" and the removal record text; `docs/architecture/storage-and-sync.md` gets a pointer to it. Both state that the implementation is in progress. Logs are in `.local-output/task-4.2/` of the worktree.

| Command | Exit code |
| --- | --- |
| `./tools/openspec.sh validate revoke-removed-sync-devices --strict --no-interactive` | 0 |
| `mise exec -- ./tools/lint.sh` | 0 |
| `python3 -m unittest tools.tests.test_repository_rules.RepositoryRuleTests.test_document_links` (`doc-links`) | 0 |

The rule `insecure-crypto`, which the document links, checks Swift sources only; no Swift file changed.

Logs are in `.local-output/revoke-devices/` of the worktree `life-tables-sources-b4b503` (branch `claude/revoke-devices-keys-crypto-50fbda`). These logs are local and are not in Git.

## Section 1: keys and crypto

### Documentation checks

| Item | Source | Result |
| --- | --- | --- |
| PBKDF2 (task 1.2) | Apple documentation search for PBKDF2 in CryptoKit; macOS SDK header `CommonCrypto/CommonKeyDerivation.h` | CryptoKit has no PBKDF2. `CCKeyDerivationPBKDF` exists with `kCCPRFHmacAlgSHA256`. The source rule `insecure-crypto` (`tools/swift_rules.py`) and the module rule refuse `import CommonCrypto` in `VeyrandiIntegrations`. Thus `CryptoKitSyncCrypto.kitCode(of:)` makes PBKDF2-HMAC-SHA256 (RFC 8018, one block, 600,000 rounds) with `HMAC<SHA256>` of CryptoKit. The result is the same as `CCKeyDerivationPBKDF`; the fixed value below shows it. Design decision 3 names CommonCrypto; the planning text must change to CryptoKit HMAC. |
| `HMAC<SHA256>` (task 1.2) | Apple documentation of CryptoKit `HMAC` | `authenticationCode(for:using:)` and `isValidAuthenticationCode(_:authenticating:using:)` exist; the check of a parent proof uses the second, which compares in constant time. |
| HPKE (task 1.1) | Apple documentation of CryptoKit `HPKE` | `HPKE.Ciphersuite.Curve25519_SHA256_ChachaPoly`, `HPKE.Sender(recipientKey:ciphersuite:info:)`, and `HPKE.Recipient(privateKey:ciphersuite:info:encapsulatedKey:)` exist. |

### Fixed values

Python 3 `hashlib.pbkdf2_hmac`, `hmac`, and `hashlib.sha256`, independent of the Swift code, gave these values for the book `6F9619FF-8B86-D011-B42D-00C04FC964FF` and the kit bytes 1 to 32:

- kit code `KSWRZ-401S7` (PBKDF2-HMAC-SHA256, 600,000 rounds, salt `veyrandi-sync-kit-code-1|<book>`);
- copy check `ENV8GC2P` (HKDF-SHA256, label `veyrandi-sync-copy-check-1`);
- sync ID `CC6W-TAB6-RGSP-D48J` for the public key bytes 0 to 31.

`CryptoKitSyncKitTests.aFixedKitGivesAFixedCodeAndCopyCheck` and `aSyncIDIsTheHashOfThePublicKey` compare with these values.

### Commands

Each command ran in the worktree root.

| Command | Exit | Log | Result |
| --- | --- | --- | --- |
| `build-gate -- swift build` (Sources) | 0 | `build-src-3.log` | The changed modules build. |
| `build-gate -- swift test --jobs 4 --filter 'Sync\|Sharing\|CryptoKit\|CloudKit\|NativeDataDeletionCopiesTests\|NativeLongevityBoundaryTests\|HistoryImport\|PersonalBook'` | 1 | `test-3.log` | 1 issue: the test `copyCheckIsNoInput` expected an error for a valid 10-character input. The test was wrong; that expectation is removed. The check that the code does not match stays. |
| same | 0 | `test-4.log` | 225 tests in 34 suites, 22, 28, and 29 tests: all pass (PBKDF2 of CommonCrypto). |
| `mise exec -- ./tools/lint.sh` | 1 | `lint-2.log` | `import CommonCrypto` and one `try?`. Fixed: PBKDF2 with CryptoKit HMAC; the sync ID check has no `try?`. |
| `mise exec -- ./tools/lint.sh` | 0 | `lint-6.log` | Pass before the review fixes. |
| `mise exec -- ./tools/lint.sh` | 0 | `lint-7.log` | Pass after the review fixes. |
| `build-gate -- swift test …` (same filter) | 1 | `test-5.log` | The build started while the review fixes were in progress and compiled a test before its source change. Not a result of the final code. |
| `build-gate -- swift test …` (same filter), final code | 0 | `test-6.log` | 228 tests in 34 suites, 22, 28, and 29 tests: all pass, with the CryptoKit PBKDF2 and the review fixes. `aFixedKitGivesAFixedCodeAndCopyCheck` passes. One warning (an unneeded `try` in `NativeSyncDeviceRecordTests.swift:59`) is fixed after this run; see the final run below. |
| `build-gate -- swift test …` (same filter), final code with the warning fixed | 0 | `test-7.log` | 228 tests in 34 suites, 22, 28, and 29 tests: all pass. No compiler warnings in the log. |
| `mise exec -- ./tools/lint.sh`, after the author fix | 0 | `lint-9.log` | Pass. |
| `build-gate -- swift test …` (same filter), after the author fix | 1 | `test-9.log` | 229 tests: 228 pass. The new test expected one damaged record and found two, because the sync of the other account writes a second record that the first device does not read. The test now checks the refused device record by its ID. |
| `build-gate -- swift test --jobs 4 --filter NativeSyncDeviceRecordTests` | 0 | `test-10.log` | 6 tests pass, no warnings. |
| `mise exec -- ./tools/lint.sh`, after the contested-author rule | 0 | `lint-10.log` | Pass. |
| `build-gate -- swift test --jobs 4 --filter NativeSyncDeviceRecordTests` | 0 | `test-11.log` | 6 tests pass, no warnings. |
| `build-gate -- swift test …` (same filter), contested-author rule (replaced) | 0 | `test-12.log` | 229 tests in 34 suites, 22, 28, and 29 tests: all pass. No compiler warnings. |
| `mise exec -- ./tools/lint.sh`, holder rule | 0 | `lint-11.log` | Pass. |
| `build-gate -- swift test --jobs 4 --filter NativeSyncDeviceRecordTests` | 0 | `test-13.log` | 7 tests pass, no warnings. |
| `build-gate -- swift test …` (same filter), holder rule | 0 | `test-14.log` | 230 tests in 34 suites, 22, 28, and 29 tests: all pass. No compiler warnings. |
| `./tools/openspec.sh validate revoke-removed-sync-devices --strict --no-interactive` | 0 | `openspec-2.log` | The change is valid. |

### Independent review

A separate reviewer agent read the patch (`review.patch`), the acceptance criteria of tasks 1.1 to 1.4, and the check results. These findings were fixed:

- The own participant of the status compared a sync record ID with a ledger author ID. `NativeSyncStatus.ownParticipant` gives it now; `NativeSyncDevicesTests` checks it.
- A turn on that met another key record removed the keys of the earlier item and the grant key. It writes the earlier item back now and removes the grant key only when this turn on made it. Test: `aTurnOnThatMeetsAnotherKeyRecordKeepsTheItem`.
- Turn on ignored a stored stop. It refuses with `stopStored` now. Test: `syncOffDuringAStop`.
- An entry into a new copy kept the count of stops. It sets the count to 0 now. An entry into the own last copy again keeps the date of entry, the parent list, and the carried keys. Test: `aDeviceThatEntersItsOwnLastCopyAgainKeepsTheDateOfEntry`.
- A decoded parent key, parent proof, or sync ID skipped the length checks. Test: `aDecodedValueOfTheWrongLengthIsRefused`.
- A write of an item from an earlier read replaced a later item. A write now refuses with `operationConflict` when the counter of the item is not the counter of the stored item. Test: `anInterruptedWriteLeavesTheOldOrTheNewItem`.
- The list of first reads kept the sync IDs of devices that the copy does not list. It keeps only listed devices and devices with a deleted record now.
- The kit code had `==`, which is not constant time. `NativeSyncKitCode` has only `matches(_:)` now.
- `openGrant` did not check the length of the salt.
- Three automated security reviews looked at the author of a device record. Because each device record now has its own record ID, a record of another account can name the author of a device. "The first claim wins" depends on the order of the fetch. "Two accounts make an author contested" lets a later record hide the participant name and block a removal. The rule now: the holder of an author is the account of the record that this device read first (the stored date of the first read). A later claim of another account changes nothing. When the earliest records tie (a new device reads both at once) or have no known account, the author has no holder and gives no participant name and no removal target. A removal acts only on the records of the holder and needs the holder as writer. Tests: `anAuthorStaysWithTheAccountThatThisDeviceReadFirst`, `aDeviceThatReadsTwoClaimsAtOnceNamesNoParticipant`. Devices of the same account stay trusted until their removal (design, Limits).

These findings are open:

- Task 1.4 says that each list of the item keeps at most 200 entries. Design decision 15 limits the refused zones, the refused records, and the list of first reads. The kit marks, the left copies, and the other copies have no limit, because a limit on the kit marks makes a held kit look new. The planning text must select one rule.
- One slot that does not decode makes the item unreadable, also when the other slot is correct. The code does not use the other slot, because that is a fallback to an earlier state.
- A removal record that names an author removes each device record of the same account with that author. Task 2.2 retires the removal record.
- A device record that was read when the account identity was not available stays not listed until the record changes.
- `parentList` does not limit the other copies to 8. Section 2 makes the lists.

### Task 1.5

Task 1.5 is not done. Its text says that task 2.4 passes first: task 2.4 records what iCloud returns for a changed record, a deleted record, and a conflict. Without these observations the rule "a record counts as written only when it is correct" has no tested base.

## Section 1: owner decisions (2026-12-05)

Logs are in `.local-output/revoke-decisions/` of the worktree `life-tables-sources-b4b503` (branch `claude/revoke-devices-keys-decisions`).

- PBKDF2: `CryptoKitSyncCrypto.kitCode(of:)` uses `CCKeyDerivationPBKDF` (PBKDF2-HMAC-SHA256, 600,000 rounds), as decision 3 says; the loop with CryptoKit HMAC is removed. The SDK headers of iPhoneOS27.2 and MacOSX27.2 declare it with `API_AVAILABLE(macos(10.7), ios(5.0))` and no deprecation; the Apple documentation search has no page for it (design.md, the table of facts). The rule `insecure-crypto` permits `import CommonCrypto`, `CCKeyDerivationPBKDF(`, and its two argument types in `CryptoKitSyncCrypto.swift` only; it now also refuses each other CommonCrypto call (`CC` followed by a capital letter), in that file too. `config/module-imports.json` permits CommonCrypto in that one file. Tests: `pbkdf2GivesThePublishedValues` (RFC 7914, section 11, both PBKDF2-HMAC-SHA256 vectors, checked again with Python `hashlib`) and `aFixedKitGivesAFixedCodeAndCopyCheck` (the code `KSWRZ-401S7` of the earlier implementation does not change); `test_insecure_crypto_permits_only_pbkdf2_in_the_sync_crypto_file`.
- List limit: the kit marks, the left copies, and the other copies hold at most 200 entries each. When a list is full, `NativeSyncVault.enter(...)` and `addOtherCopy(_:)` add no entry, keep the old entries, and return `false`; the engine records `storageFull`. Decision 15 states it. Tests: `fullListsOfKitMarksAndLeftCopiesAddNoEntry`, `aFullListOfOtherCopiesAddsNoEntry`.
- Task 2.4, and the part of task 1.5 that depends on it, wait until the release (tasks.md).

| Command | Exit | Log | Result |
| --- | --- | --- | --- |
| `python3 -m unittest tools.tests.test_swift_rules` | 0 | `rules-2.log` | 34 tests pass. |
| `mise exec -- ./tools/lint.sh` | 1 | `lint-1.log` | The broader pattern also found the two argument types of the permitted call. They are now permitted in that file only. |
| `mise exec -- ./tools/lint.sh` | 0 | `lint-2.log` | Pass. |
| `build-gate -- swift test --jobs 4 --filter 'Sync\|Sharing\|CryptoKit\|CloudKit\|NativeDataDeletionCopiesTests\|NativeLongevityBoundaryTests\|HistoryImport\|PersonalBook'` | 0 | `test-1.log` | 233 tests in 34 suites, 22, 28, and 29 tests: all pass. No compiler warnings. |
| `./tools/openspec.sh validate revoke-removed-sync-devices --strict --no-interactive` | 0 | `openspec-1.log` | The change is valid. |

## Section 2: copies, turn on, and removal

Branch `claude/brave-curie-301022`. Logs are in `.local-output/revoke-devices/` of the worktree `brave-curie-301022`. These logs are local and are not in Git.

Task 2.1 is done. Tasks 1.5, 2.2, and 2.3 have their code and named tests, and stay open until task 2.4 records its observations (owner decision 2026-12-05). Task 2.4 has no date; no observation on real iCloud accounts was made. Task 2.5 belongs to the session of section 3.

### iCloud assumptions that task 2.4 must observe

The fake transport of the tests (`Tests/VeyrandiIntegrationsTests/Sync/NativeSyncFixture.swift`) follows each assumption below. If an observation does not agree, the code to change is in the place named, and the fake must change with it.

| Assumption | Code that depends on it |
| --- | --- |
| A save with `ifServerRecordUnchanged` of a new record under a name that the zone already holds fails with `serverRecordChanged`, per record, and saves nothing. | `CloudKitSyncDecisions.acknowledged` (the `changed` set) and `keySave`; `CloudKitSyncTransport.upload`, `replace`, `writeZoneKeyRecord`, `saveAccountKeyRecord` |
| A save with `ifServerRecordUnchanged` over the system fields of a read record (`encodeSystemFields`, then `CKRecord(coder:)`) succeeds only when no write came between. | `CloudKitSyncTransport.restored`, `replace`, `saveAccountKeyRecord` |
| A member account cannot write or replace the key record in the default zone of the owner. | `NativeSyncEngine+Stop.checkedCopy` (a key record of another copy stores a stop) |
| A read right after a successful write returns that write (the key record, the zone key record, a grant, a command). | `NativeSyncEngine+RemovalSteps.continuedRemoval` (a lost reply is found by a read); `NativeSyncEngine+Entry.finishTurnOn` |
| A save into a deleted zone fails with `zoneNotFound` or `userDeletedZone`; a deleted zone is absent from `allRecordZones`. | `CloudKitSyncTransport.writeZoneKeyRecord`, `upload`, `zoneSalts`; `NativeSyncEngine+RemovalSteps.continuedRemoval` (`.noZone` makes the zone again) |
| `recordZoneChanges` reports a deleted record of the zone as a deletion, and a replaced record as a change. | `NativeSyncEngine+Download.download` (a deleted or unreadable command is sent again) |
| A zone deletion also ends the change token of that zone; the next fetch of a new zone starts from no token. | `NativeSyncEngine+RemovalSteps.carryState` (fresh state with no token) |
| A removed device of the same account can delete the new zone, and the removing device then reads no zone under that name. | `NativeSyncEngine+RemovalSteps.continuedRemoval` (`.noZone` after step 6 started makes the zone and its records again) |

Each assumption is in the transport or in one function of the engine, so a failed observation changes one place.

### Checks

The checks ran on the branch after the merge of main at `e1030ba07`, with the review fixes below. Each test command builds with `-Xswiftc -warnings-as-errors`.

| Command | Exit | Log | Result |
| --- | --- | --- | --- |
| `BUILD_GATE_TIMEOUT=0 build-gate -- swift test --jobs 4 -Xswiftc -warnings-as-errors --filter 'Sync\|Sharing\|CryptoKit\|CloudKit\|NativeDataDeletionCopiesTests\|PersonalBook\|HistoryImport\|NativeLongevityBoundaryTests'` | 0 | `test-10.log` | 350 tests in 55 suites (22, 271, 28, and 29 per test bundle): all pass. |
| `BUILD_GATE_TIMEOUT=0 build-gate -- swift test --jobs 4 -Xswiftc -warnings-as-errors --filter 'NativeSyncRemoval\|NativeSyncChangedRecord\|NativeSyncCopyDeletion\|NativeSyncTurnOn'` | 0 | `test-9.log` | 67 tests in 7 suites: all pass. |
| `mise exec -- ./tools/lint.sh` | 0 | `lint-5.log` | Pass. |
| `python3 tools/screen_text_lint.py --check` | 0 | `screen-text-3.log` | Pass. |
| `./tools/openspec.sh validate revoke-removed-sync-devices --strict --no-interactive` | 0 | `openspec-3.log` | The change is valid. |

No UI test ran. The screens of the removal are task 4.1; this change only removed the old Remove device action and its texts.

### Independent review

A reviewer read the removal, entry, and vault code against decisions 6, 7, 8, 9, 14, 15, and 17. It did not read the upload, download, device, copy deletion, keychain, and test files. Fixed findings:

- Step 7 ran only while the vault held the old copy. An interruption after the entry left the old zone. The deletion of the old zone and the move of the sync state now run at each resume until the signal. Test: `oldZoneThatWasNotDeletedIsDeletedAtTheNextSync`.
- Sync off stopped when a removal after step 6 could not complete. It now tries 3 times, then enters the new copy, ends the pending removal, turns sync off, and reports `removalNotComplete`. Sync off with a pending removal runs on the engine queue. Test: `syncOffWhenTheRemovalCannotComplete`.
- A resume after step 6 with the new zone still there filled the zone again and wrote each remaining device record without its date of entry. It now writes only the zone key record. Test: `aDeviceThatEnteredStaysConfirmedWhenTheRemovalResumes`.
- The own device record could get a random device ID. It now refuses with `notEnabled`.
- A transport failure of the signal made a complete removal fail. The signal now counts as not written.

Open findings:

- A zone key record in the new zone that is not the one of this removal stops each resume with `keyRecordChanged`, and cancel is refused after step 6. Sync off now ends this state. A conditional save over the read zone key record needs a transport call, and its behavior is an assumption of task 2.4.
- A full list (kit marks, left copies, other copies, first reads) goes to the failure log only. The message to the person belongs to the screens of task 4.1.
- Fill seals commands made during the removal into the new zone, not after step 7 (design 6.1). They reach the new copy only, so nothing leaks to the old copy.


## Section 3: the other devices, and task 2.5

Branch `claude/charming-maxwell-a9e829`, on main at `837ae9c53` (main with section 2). Logs are in `.local-output/revoke-s3/` of the worktree `charming-maxwell-a9e829`. These logs are local and are not in Git.

Tasks 2.5, 3.1, 3.2, and 3.3 have their code and named tests, and stay open until task 2.4 records its observations (owner decision 2026-12-05). Task 2.5 has the engine part only; its screen is task 4.1. Task 3.3 depends on two assumptions in the table below, so it stays open too.

### iCloud assumptions that task 2.4 must observe

The fake transport (`NativeSyncFixture.swift`) and the fake share authority (`NativeSharingTestCloud.swift`) follow each assumption below. If an observation does not agree, the code to change is in the place named.

| Assumption | Code that depends on it |
| --- | --- |
| `allRecordZones` lists each zone of the book, and a read of a zone key record or a grant in a zone of the same account returns it, so a device finds the copies that it can enter. | `NativeSyncEngine+KitProof.kitCandidate` and `codeCandidate`; `NativeSyncEngine+Stop.scannedZones` |
| The cost of a read of the zone list and of at most 400 zones at each sync is acceptable. | `NativeSyncEngine+Stop.scannedZones` (`zoneReadLimit`) |
| A key record in the default zone that CloudKit cannot decode reaches the engine as `damaged`, not as an absent record. | `NativeSyncEngine+Stop.checkedAccount` (stores the stop `undecodable`) |
| A conditional save of the account key record over the read record fails with `keyRecordChanged` when another write came between. | `NativeSyncEngine+Stop.answeredNo` (notice `keyRecordNotWritten`) and `wroteKeyRecords` |
| A deleted zone deletes its zone-wide share, and the participants lose access to it. | `NativeSyncEngine+RemovalSteps.continuedRemoval` (the deletion of the old zone ends sharing) |
| A participant of a zone share reaches no other zone of the owner, so a member has no access to the new copy until a new invitation. | `CloudKitSharingAuthority.zone` (the owner share follows the zone of the key record); `NativeSharingService.storeJoinedKeys` (a new zone restarts the sync state) |

### Checks

The checks ran on the branch with all changes of this section. Each test command builds with `-Xswiftc -warnings-as-errors`.

| Command | Exit | Log | Result |
| --- | --- | --- | --- |
| `BUILD_GATE_TIMEOUT=0 build-gate -- swift test --jobs 4 -Xswiftc -warnings-as-errors --filter 'Sync\|Sharing\|CryptoKit\|CloudKit\|NativeDataDeletionCopiesTests\|PersonalBook\|HistoryImport\|NativeLongevityBoundaryTests'` | 0 | `test-7.log` | 404 tests (325, 22, 28, and 29 per test bundle): all pass. |
| `mise exec -- ./tools/lint.sh` | 0 | `lint-3.log` | Pass. |
| `python3 tools/screen_text_lint.py --check` | 0 | `screen-text-1.log` | Pass. |
| `./tools/openspec.sh validate revoke-removed-sync-devices --strict --no-interactive` | 0 | `openspec-2.log` | The change is valid. |

No UI test ran, and no check ran on real iCloud accounts. The new errors (`wrongKitCode`, `wholeKitNeeded`, `twoCopies`, `copyNotOpen`, `notContinued`) show the generic join message until the screens of task 4.1.

Section 1 tests that joined a copy with no parent proof now make the new copy with a device of the old copy (join, sync off, delete the copy, turn on), because decision 2 refuses a copy that does not continue the last copy. A join into a zone with no zone key record now reports `copyNotOpen`. A sync whose zone and key record are both gone stores a stop; after the answer "No" it reports `cloudCopyRemoved`.

### Independent review

A reviewer subagent read the source files of the patch against decisions 2, 3, 8, 9, 11, and 12. It stopped at its turn limit before it read the test files, `NativeSyncStateDisk.swift`, `NativeSyncSettings.swift`, the ADR, and the spec. Fixed findings, with tests:

- An undecodable zone key record or grant in any zone failed each sync, each kit proof, and the answer "No". A record that does not decode now counts as no copy in that zone, and as another zone key record in the own zone. Test: `damagedZoneOfAnotherCopy`.
- The answer "No" to an undecodable key record in the default zone stored the same stop again at the next sync. The answer now covers an undecodable record until a record decodes; then a notice shows. Test: `noForADamagedKeyRecordEndsTheStop`.
- A refused key record in the preparing or retired phase stored a stop again. The refusal is now checked before the phase. Test: `refusedRecordInTheRetiredPhase`.
- A joining removal that sync off ended after step 6 did not mark the kits of the other copies. It now marks them before the entry.
- The mark "new in this copy" used the vault from before the sync of the removal, so devices that this sync read first were not marked. The vault is read again after the sync.
- `startRemoval(joining:)` returned an earlier pending removal and dropped the other copies. A different set of other copies now ends a pending removal that has not made its key, and is refused after that.
- A kit code that does not parse counted as a wrong code. It now does not count. The tests `wrongKitCode` and `tenWrongKitCodes` use a well-formed code of another kit.

### Open items

- Review, low: the kits of the other copies are marked after the zone key record write, not when step 6 starts. A stop between the two leaves the marks to the resume of the removal.
- Review, low: `enterCopy` completes a pending removal with the deletion of the old zone and the signal, so a failure of either fails the kit proof.
- Review, question: a member whose access record is gone and whose sync state stays keeps that state at a join of another shared zone. A removal keeps the access record (standing `removed`), so the test of task 3.3 does not reach this case.
- Review, question: `enterCopy` with sync off makes a sync state without the checks of Join (rebuildable ledger, pending removal).
- Review, question: the lost-copy state ends when the zone exists again, also with another zone key record; a notice then shows.
- An undecodable key record in the default zone after the answer "No" gives a notice and no stop, also when it is a new record of a removed device, because two undecodable records cannot be told apart.
- The scenario "Removed device restores the key record before a device syncs" names the kit code, but the removed device deleted the grant. The test checks that the code needs the whole kit (`wholeKitNeeded`) and that the whole kit enters.
- The engine no longer throws `cloudRecoveryKeyUnavailable`; a missing or other key record stores a stop.
- The owner sharing authority finds its zone through the account key record. While a refused or left key record is in the default zone, sharing reads the zone of that record.
- `writeKeyRecords` stores no stop when a read after a failed save gives a new key record; it fails with `keyRecordChanged` after 3 saves.
- The answer "No" with sync off ends the stop and writes nothing to iCloud.

## Task 4.1: the screens on iPhone, iPad, and Mac

Branch `claude/elegant-burnell-3badd7`, on main at `cbde450b0`. Logs are in `.local-output/t41/` of the worktree `elegant-burnell-3badd7`. These logs are local and are not in Git.

Task 4.1 stays open. Each element was rendered and operated on iPhone and iPad in English and Russian. Only the Mac screens were not observed (see "Rendered evidence").

### What the change adds

- `NativeSyncCare` (VeyrandiApplication) is one `@MainActor @Observable` flow model for iOS and the Mac. The Mac target does not link VeyrandiUI, so the model is in VeyrandiApplication. It holds the question, the pending removal, the removal steps (list, kit, done), the devices that did not confirm, the other copies and the joining removal, the earlier copies, and the last failure.
- iOS and iPadOS: `NativeSyncCareSections`, `NativeSyncRemovalSheet`, `NativeSyncEntrySheet`, and `NativeSyncStartAgain` in the existing sync settings screen (`LumenForm`, sections, sheets, confirmation dialogs). No new surface style.
- Mac: `MacSyncCareView` and `MacSyncRemovalSheet` in the existing book sync panel. Each entry to a removal (Remove device, Continue the removal, the joining Remove) passes `MacOwnerCheck` first. "Show recovery kit" keeps its owner check and now shows the kit code and the copy check.
- The sync ID (16 characters) shows under each device name in the device list, the removal list, and the list of devices that did not confirm.
- Each new engine error has its own message (`wrongKitCode`, `wholeKitNeeded`, `twoCopies`, `copyNotOpen`, `heldKit`, `removalNotDone`, and the default for `notContinued`).
- `status()` adds the notices `listFull` (a vault list has 200 entries) and `manyDevices` (more than 200 device records). The notice text tells the user what to do.
- English and Russian text for each new string in both String Catalogs.

### Checks

| Command | Exit | Log | Result |
| --- | --- | --- | --- |
| `build-gate -- ./tools/build.sh` (iOS) | 0 | `ios-build.out`, `.local-output/build.log` | BUILD SUCCEEDED. |
| `build-gate -- xcodebuild -scheme VeyrandiMac ... SWIFT_TREAT_WARNINGS_AS_ERRORS=YES build-for-testing` (local Mac entitlements, no signing team) | 0 | `mac-build.log` | TEST BUILD SUCCEEDED, warnings as errors. |
| `BUILD_GATE_TIMEOUT=0 build-gate -- swift test --jobs 4 -Xswiftc -warnings-as-errors --filter 'Sync\|Sharing\|CryptoKit\|CloudKit\|NativeDataDeletionCopiesTests\|PersonalBook'` | 0 | `test.log` | 404 tests (28, 22, 328, and 26 per test bundle): all pass, with the 4 tests of `NativeSyncCareTests`. |
| `mise exec -- ./tools/lint.sh` | 0 | `lint-2.log` | Pass. The first run (`lint.log`) refused the Observation import of `NativeSyncCare.swift`; `config/module-imports.json` now allows it for that file, as for `NativeAccessSession.swift`, because the Mac target shares the model. |
| `python3 tools/screen_text_lint.py --check` | 0 | `screen-text.log` | Pass. |
| `./tools/openspec.sh validate revoke-removed-sync-devices --strict --no-interactive` | 0 | `openspec.log` | The change is valid. |

New test `NativeSyncCareTests` (4 tests): the removal through the flow model (list, kit, done, unconfirmed device, then the kit code entry on that device with a wrong code, a broken kit, and the right code), a cancelled removal that says the kit is not valid, a pending removal that continues at the kit that it showed, and start again after sync off.

### Rendered evidence

Branch `claude/dazzling-kalam-1e222b`. Logs and result bundles are in `.local-output/` of the worktree `brave-curie-301022`; they are local and are not in Git. The images are in [images/](images/) and come from the runs at `814a9b4b7`.

#### The synthetic scene (DEBUG only)

- `App/NativeSyncSyntheticScene.swift` builds a `NativeSyncEngine` over an in-memory iCloud transport and in-memory keys, and joins three synthetic devices ("Synthetic iPhone", "Synthetic iPad", "Synthetic Mac") with their own temporary ledgers. The whole file is in `#if DEBUG`; all data is synthetic.
- The launch argument `-native-test-sync-care <stage>` (or the environment value `VEYRANDI_TEST_SYNC_CARE`) selects the stage. iOS uses it only for an isolated test store; the Mac uses it only with `VEYRANDI_MAC_TEST_BOOK`.
  - `remover`: sync is on with three other devices.
  - `bystander`: another device removed a device, and the earlier copy stays in iCloud. This device is stopped and has the new kit code on the pasteboard (local only, 10 minutes).
  - `twoCopies`: this device removed one device, and another device made a second removal. This device is stopped and has the kit code of the other copy on the pasteboard.
  - `notice`: another device removed a device, this device entered the kit code, and then the earlier account key record came back to iCloud. This device shows the `leftKeyRecord` notice and "Write the key records of this copy", with no question.
- `UITests/NativeSyncCareTests` (8 tests: 4 flows in English and Russian) and `MacUITests/MacSyncCareTests` (the same 4 flows) open and operate each element.

#### Fixes that the render found

- The section identifiers in `NativeSyncCareSections` replaced the identifiers of their buttons, so the Yes and No buttons had no identifier. Each identifier is now on one text of its section.
- `NativeSyncCare.run` called the change handler while `working` was still true, so `load` skipped the status reload: after a kit code entry, "Earlier copies in iCloud" did not show until the next status change. The package test `enteredKitCodeShowsTheEarlierCopy` failed before the fix and passes after it. Main fixed the same fault in `e36c1ca96` (a load during an action runs after the action); the merge keeps the fix of main and this test.
- In Russian the removal sheet title "Удалить устройство" was cut on iPhone, and its confirm button said "Убрать" (the shared key "Remove", which other screens use for "Убрать"). The sheet now has its own keys `sync.removal.title` (English "Remove device", Russian "Удалить") and `sync.removal.confirm` (English "Remove", Russian "Удалить"): one verb, and the title fits. The list header "Устройства для удаления" names the object.
- The entry sheet title "Enter a new kit or kit code" was cut on iPhone in both languages. The sheet title is now `sync.entry.title` (English "Kit or kit code", Russian "Ключ или код"); the Enter button carries the verb. The settings row keeps "Enter a new kit or kit code".
- On iPad the "Show recovery kit" sheet used the small form sheet size, so the last-6 field was below the fold. The sheet now uses `nativeLargeFormSheet()` (page sizing) of the design system, as entry and review sheets do (DESIGN.md section 11). The UI test asserts that the field is hittable with no scroll in a regular width.
- The Mac needs no text change: its removal title "Удалить устройство" has room on the Mac sheet, its confirm button already says "Удалить", and "Enter a new kit or kit code" is a button there, not a sheet title.

#### Runs at `814a9b4b7`

| Command | Exit | Log | Result |
| --- | --- | --- | --- |
| `VEYRANDI_SIMULATOR_ID=<iPhone 17, iOS 27.0> ./tools/test-ios.sh ui VeyrandiUITests/NativeSyncCareTests` | 0 | `notice/iphone.log`, `tests-ui-20261206T125516Z-57489.log` | 8/8 pass; `tests-ui-20261206T125516Z-57489.xcresult` |
| `VEYRANDI_SIMULATOR_ID=<iPad Air 11-inch (M4), iOS 27.0> ./tools/test-ios.sh ui VeyrandiUITests/NativeSyncCareTests` | 0 | `notice/ipad.log`, `tests-ui-20261206T130446Z-79499.log` | 8/8 pass; `tests-ui-20261206T130446Z-79499.xcresult` |
| `build-gate -- swift test --jobs 4 -Xswiftc -warnings-as-errors --filter 'NativeSyncCareTests\|NativeSyncStopTests'` | 0 | `notice/pkg.log` | 25 tests in 2 suites pass. |
| `build-gate -- xcodebuild -scheme VeyrandiMac ... SWIFT_TREAT_WARNINGS_AS_ERRORS=YES build-for-testing` (local Mac entitlements) | 0 | `notice/mac-build.log` | The Mac app and its UI tests build with warnings as errors. |
| `mise exec -- ./tools/lint.sh` | 0 | `sync-care-lint-8.log` | Pass. |
| `python3 tools/screen_text_lint.py --check` | 0 | `sync-care-screen-text-2.log` | Pass. |

Earlier runs of the same class passed at `0f85dbd88` (6/6 on iPhone and iPad, after the merge of main). Runs before that failed on test timing (a scroll, a paste menu, a wait); the test changes after each failure are in the branch history. The package test `enteredKitCodeShowsTheEarlierCopy` failed before the care fix (`care-pkg-red.log`).

| Mac run | Revision | Exit | Log |
| --- | --- | --- | --- |
| `xcodebuild test-without-building ... -only-testing:VeyrandiMacUITests/MacSyncCareTests` | `a12c76d10` | 65 | `mac-sync-care-1.log`: "Timed out while enabling automation mode." |

#### What was observed

Each image name is `<device>-<language>-<element>.png`, for `iphone` and `ipad`, in `en` and `ru`.

| Element | Images | Observed |
| --- | --- | --- |
| The removal list with the sync ID of each device | `*-removal-list.png` | Three switches; each device shows its 16-character sync ID, last sync, and first seen. The title is "Remove device" in English and "Удалить" in Russian. |
| The removal limits text | `*-removal-limits.png` | The limits text under "Each other device needs the recovery kit". |
| The new kit and kit code | `*-new-kit.png`, `*-kit-code.png` | The kit, the kit code, the last-6 check, and after the confirm button ("Remove", "Удалить") the kit code to enter on each other device. |
| Devices that did not confirm | `*-unconfirmed.png` | The section lists the devices with their sync IDs. |
| The kit code in "Show recovery kit" | `*-recovery-kit.png` | The kit code and the copy check show with the kit. On iPad the last-6 field shows with no scroll; on iPhone it is below the QR code and the kit. |
| "Start again on this device" | `*-start-again.png` | After "Turn off on this device", Start again asks for a confirmation and turns sync off with no failure. |
| The question on a stopped device | `*-question.png` | The question, the count of stops, and Yes and No. Yes opens the kit entry. |
| "Enter a new kit or kit code" | `*-wrong-code.png` | The sheet title fits ("Kit or kit code", "Ключ или код"). A wrong code shows its message; the right code (pasted) ends the stop. |
| "Delete the earlier copies" | `*-earlier-copies.png` | "Earlier copies in iCloud: 1" and the red Delete; Delete asks for a confirmation and then the section closes. |
| The other copy | `*-other-copy.png` | "Another copy in iCloud" with the copy check and Yes and No. |
| The joining removal | `*-joining-removal.png` | After Yes, "Selected for the removal" and Remove device. Remove opens the removal list; Next, the kit check, and the confirm button complete it. |
| The notice on another device | `*-notice.png`, `*-notice-written.png` | The key record notice, "Write the key records of this copy", and the Apple Account note, with no question. After the write the notice section closes with no failure. |

#### Not observed

- The Mac. The test build passes, but the UI test runner did not start: macOS asks for user authentication to turn on Automation Mode, and the request timed out. The owner chose to skip the Mac. To run it, turn on Automation Mode (`automationmodetool enable-automationmode-without-authentication`, which asks for a password), then run `xcodebuild test-without-building -xctestrun .local-output/mac-local/Build/Products/VeyrandiMac_*.xctestrun -only-testing:VeyrandiMacUITests/MacSyncCareTests` (8 tests).

Each element of task 4.1 is observed on iPhone and iPad in English and Russian. Only the Mac observation is missing, so task 4.1 stays unchecked.

### Independent review

- Security review (Mac owner check): the Mac removal entries had no owner check. Fixed: each entry passes `MacOwnerCheck` first.
- Code review, fixed: the removal sheet showed Cancel after the removal was confirmed (now Close); the joining Remove was active while a removal was pending; `read()` cleared the lists on an error (now it keeps them); `load` ran during an action and replaced its failure; kit or kit code was chosen by length (now by the kit prefix); an entry that found another copy did not close the sheet; the kit code derivation ran on the main actor (now `@concurrent`); `manyDevices` showed at exactly 200; the start-again test had no assertions.
- Design review (source only, no render), fixed: Close after confirmation; progress indicators during each action; the removal sheet cannot be swiped away after the kit shows; fonts follow the text styles (no Headline, no bold, Footnote for details); the duplicate Remove device is disabled; Yes and No have VoiceOver labels that state the answer; the entry sheet clears an earlier failure.
- Full lint, fixed: the 2-point stack spacing (now 4), the bold Title 2 header on the Mac sheet, and a `try?` on the kit codes (a failure now shows as a message).

### Open items

- Task 4.1 needs the Mac screens operated (Automation Mode needs the owner) before it is checked.
- "Delete each copy of this book in iCloud" has no control in these screens.
- The iOS text says "ключ" and the Mac text says "комплект" for the recovery kit in Russian. This difference was there before this change.
- The iOS and Mac screens have separate text sources (the Mac target does not link VeyrandiUI).
- The Mac entry field is a `SecureField`; the iOS field shows the text.
- At 8 other copies, Yes for another copy does nothing and shows no message.
- The last-6 confirmation of the new kit is case-sensitive, as at turn on.
- The set of copies to join stays after the sheet closes without a removal, until a removal completes.
- Owner questions: should the kit and the kit code use `privacySensitive()`, and should the removal sheet allow text selection of the kit (it does now, as the turn-on sheet does)?
- The UI tests cover the iOS views; the Mac UI tests are written but did not run.

## Task 5.1: final checks and review of the whole change (2026-12-06)

Branch `claude/stoic-lehmann-573b4f`, on main at `b714f9260` (main with pull request 93). Logs are in `.local-output/revoke-final/` of the worktree `charming-maxwell-a9e829`. These logs are local and are not in Git.

The coverage tests and the last `./tools/check.sh` run are on branch `docs/revoke-final-check`, with main at `f7d0e4616` merged in. `./tools/check.sh` passes there, so task 5.1 is done.

### Checks

| Command | Revision | Exit | Log | Result |
| --- | --- | --- | --- | --- |
| `python3 tools/screen_text_lint.py --check` | `ad1065abb` | 0 | `screen-text-2.log` | Pass. |
| `./tools/openspec.sh validate revoke-removed-sync-devices --strict --no-interactive` | `ad1065abb` | 0 | `openspec-2.log` | The change is valid. |
| `mise exec -- ./tools/lint.sh` | `e36c1ca96` | 2 | `lint-2.log` | One line of `Mac/MacSyncCareView.swift` had 121 characters. Fixed in `ad1065abb`. |
| `mise exec -- ./tools/lint.sh` | `ad1065abb` | 0 | `lint-3.log` | Pass. |
| `BUILD_GATE_TIMEOUT=0 build-gate -- swift test --jobs 4 -Xswiftc -warnings-as-errors --filter 'NativeSyncCareTests\|NativeSyncRemovalRecoveryTests\|NativeSyncStopTests'` | `e36c1ca96` | 0 | `targeted-2.log` | 29 tests in 3 suites pass, with the 4 new tests. `ad1065abb` changes only a Mac file, which the package does not build. |
| `BUILD_GATE_TIMEOUT=0 build-gate -- swift test --jobs 4 -Xswiftc -warnings-as-errors --filter 'Sync\|Sharing\|CryptoKit\|CloudKit\|NativeDataDeletionCopiesTests\|PersonalBook\|HistoryImport\|NativeLongevityBoundaryTests'` | `ad1065abb` | 1 | `sync-tests-3.log` | 2 issues: the guard for device IDs that are not in the list (see "Open findings"). The guard was reverted in `179237fa2`. |
| The same sync package test command | `179237fa2` | 0 | `sync-tests-4.log` | 411 tests (28, 22, 332, and 29 per test bundle): all pass. |
| `build-gate -- xcodebuild -project Veyrandi.xcodeproj -scheme VeyrandiMac -destination 'platform=macOS' -jobs 4 -derivedDataPath .local-output/mac-local VEYRANDI_MAC_ENTITLEMENTS=config/MacLocal.entitlements DEVELOPMENT_TEAM= CODE_SIGN_IDENTITY=- SWIFT_TREAT_WARNINGS_AS_ERRORS=YES build-for-testing` | `179237fa2` | 0 | `mac-build.log` | TEST BUILD SUCCEEDED, warnings as errors. |
| `BUILD_GATE_TIMEOUT=0 mise exec -- ./tools/check.sh` | `4732ee6f3` (same tree as main at `91cdf5c8c`) | 1 | `check-logs-2/` (`check-2.log` was overwritten by a later run) | Each source check and each package test passes, with the String Catalog tests (940, 607, 139, 867, 1974, 112, 12, and 1860 tests per test bundle, and 8 Python tests). The coverage gate fails: production line coverage 95.51% (92110 of 96445 lines) is below the floor 95.75%. |
| `BUILD_GATE_TIMEOUT=0 build-gate -- swift test --jobs 4 -Xswiftc -warnings-as-errors --filter 'CloudKitSyncRecordTests\|NativeSyncKeychainRoundTripTests\|NativeSyncCareTests\|NativeSyncTurnOnTests\|NativeSharingTests'` | `79dd81586` | 0 | `targeted-3.log` | 82 tests in 7 suites pass, with the 16 new coverage tests. |
| `BUILD_GATE_TIMEOUT=0 mise exec -- ./tools/check.sh` | `79dd81586` | 1 | `check-logs-3/` | The Xcode project did not list the new test file, and the new test file had 3 lint errors. Fixed in `d396d7e76`. |
| `BUILD_GATE_TIMEOUT=0 mise exec -- ./tools/check.sh` | `d396d7e76` | 1 | `check-4.log`, `check-logs-4/` | Each test passes. The coverage gate fails: 95.63% (92385 of 96604 lines). |
| `BUILD_GATE_TIMEOUT=0 mise exec -- ./tools/check.sh` | `277088111` (main at `f7d0e4616` merged) | 0 | `check-6.log`, `check-logs-6/` | Each source check and each test passes (940, 607, 139, 885, 1974, 115, 12, and 1878 tests per test bundle, and 8 Python tests). Production line coverage 95.81% (92560 of 96608 lines) meets the floor 95.75%. |

### Checks that did not run

- The first two runs of the sync package tests gave no result: one was stopped because sources changed during its build, and one (`sync-tests-2.log`, exit 1) stopped in the compiler with `error: other(28)` (no space left on the device).

### Coverage floor

The change added `Sources/VeyrandiIntegrations/Sync/CloudKitSyncTransport+Records.swift`, an extension of `CloudKitSyncTransport`, and the floor file did not name it, so `./tools/check.sh` failed at 95.51%. Main fixed the floor scope in `a24e4a760` (pull request 94): the floor file now excludes this file as a live-service adapter, like `CloudKitSyncTransport.swift`.

Owner decision (2026-12-06): add tests for real behavior until the floor passes, and do not add an exclusion in this task. An exclusion that this task tried (`40a86c4b7`) was reverted in `d46e2e58f`. The new tests are in `79dd81586` and `d396d7e76`:

- `CloudKitSyncRecordTests`: the static record helpers read an active, a retired, and a damaged key record; a zone key record reads only with its format and salt; a zone name gives back its salt only for its book; retire clears the key only for its generation.
- `aPendingRemovalIsSavedReadAndRemovedForItsBookOnly`: the pending removal in the Keychain.
- `turnOnThatCannotSaveTheKeyRecordLeavesNoKeys`: turn on removes its keys when the key record cannot be saved, and a later turn on works.
- `joinThatCannotSaveItsKeys`: a join that cannot save its keys leaves no key, no access record, and no iCloud access.
- `NativeSyncCareTests`: another copy is joined and refused; sync off clears the copies; a pending removal without a kit continues at the list; the answer No ends the stop, and a failure can be cleared.

### Independent review

A separate reviewer agent read the patch (`review.patch`), the acceptance criteria of tasks 1.1 to 1.4, and the check results. These findings were fixed:

- The own participant of the status compared a sync record ID with a ledger author ID. `NativeSyncStatus.ownParticipant` gives it now; `NativeSyncDevicesTests` checks it.
- A turn on that met another key record removed the keys of the earlier item and the grant key. It writes the earlier item back now and removes the grant key only when this turn on made it. Test: `aTurnOnThatMeetsAnotherKeyRecordKeepsTheItem`.
- Turn on ignored a stored stop. It refuses with `stopStored` now. Test: `syncOffDuringAStop`.
- An entry into a new copy kept the count of stops. It sets the count to 0 now. An entry into the own last copy again keeps the date of entry, the parent list, and the carried keys. Test: `aDeviceThatEntersItsOwnLastCopyAgainKeepsTheDateOfEntry`.
- A decoded parent key, parent proof, or sync ID skipped the length checks. Test: `aDecodedValueOfTheWrongLengthIsRefused`.
- A write of an item from an earlier read replaced a later item. A write now refuses with `operationConflict` when the counter of the item is not the counter of the stored item. Test: `anInterruptedWriteLeavesTheOldOrTheNewItem`.
- The list of first reads kept the sync IDs of devices that the copy does not list. It keeps only listed devices and devices with a deleted record now.
- The kit code had `==`, which is not constant time. `NativeSyncKitCode` has only `matches(_:)` now.
- `openGrant` did not check the length of the salt.
- Three automated security reviews looked at the author of a device record. Because each device record now has its own record ID, a record of another account can name the author of a device. "The first claim wins" depends on the order of the fetch. "Two accounts make an author contested" lets a later record hide the participant name and block a removal. The rule now: the holder of an author is the account of the record that this device read first (the stored date of the first read). A later claim of another account changes nothing. When the earliest records tie (a new device reads both at once) or have no known account, the author has no holder and gives no participant name and no removal target. A removal acts only on the records of the holder and needs the holder as writer. Tests: `anAuthorStaysWithTheAccountThatThisDeviceReadFirst`, `aDeviceThatReadsTwoClaimsAtOnceNamesNoParticipant`. Devices of the same account stay trusted until their removal (design, Limits).

These findings are open:

- Task 1.4 says that each list of the item keeps at most 200 entries. Design decision 15 limits the refused zones, the refused records, and the list of first reads. The kit marks, the left copies, and the other copies have no limit, because a limit on the kit marks makes a held kit look new. The planning text must select one rule.
- One slot that does not decode makes the item unreadable, also when the other slot is correct. The code does not use the other slot, because that is a fallback to an earlier state.
- A removal record that names an author removes each device record of the same account with that author. Task 2.2 retires the removal record.
- A device record that was read when the account identity was not available stays not listed until the record changes.
- `parentList` does not limit the other copies to 8. Section 2 makes the lists.

### Task 1.5

Task 1.5 is not done. Its text says that task 2.4 passes first: task 2.4 records what iCloud returns for a changed record, a deleted record, and a conflict. Without these observations the rule "a record counts as written only when it is correct" has no tested base.

## Section 1: owner decisions (2026-12-05)

Logs are in `.local-output/revoke-decisions/` of the worktree `life-tables-sources-b4b503` (branch `claude/revoke-devices-keys-decisions`).

- PBKDF2: `CryptoKitSyncCrypto.kitCode(of:)` uses `CCKeyDerivationPBKDF` (PBKDF2-HMAC-SHA256, 600,000 rounds), as decision 3 says; the loop with CryptoKit HMAC is removed. The SDK headers of iPhoneOS27.2 and MacOSX27.2 declare it with `API_AVAILABLE(macos(10.7), ios(5.0))` and no deprecation; the Apple documentation search has no page for it (design.md, the table of facts). The rule `insecure-crypto` permits `import CommonCrypto`, `CCKeyDerivationPBKDF(`, and its two argument types in `CryptoKitSyncCrypto.swift` only; it now also refuses each other CommonCrypto call (`CC` followed by a capital letter), in that file too. `config/module-imports.json` permits CommonCrypto in that one file. Tests: `pbkdf2GivesThePublishedValues` (RFC 7914, section 11, both PBKDF2-HMAC-SHA256 vectors, checked again with Python `hashlib`) and `aFixedKitGivesAFixedCodeAndCopyCheck` (the code `KSWRZ-401S7` of the earlier implementation does not change); `test_insecure_crypto_permits_only_pbkdf2_in_the_sync_crypto_file`.
- List limit: the kit marks, the left copies, and the other copies hold at most 200 entries each. When a list is full, `NativeSyncVault.enter(...)` and `addOtherCopy(_:)` add no entry, keep the old entries, and return `false`; the engine records `storageFull`. Decision 15 states it. Tests: `fullListsOfKitMarksAndLeftCopiesAddNoEntry`, `aFullListOfOtherCopiesAddsNoEntry`.
- Task 2.4, and the part of task 1.5 that depends on it, wait until the release (tasks.md).

| Command | Exit | Log | Result |
| --- | --- | --- | --- |
| `python3 -m unittest tools.tests.test_swift_rules` | 0 | `rules-2.log` | 34 tests pass. |
| `mise exec -- ./tools/lint.sh` | 1 | `lint-1.log` | The broader pattern also found the two argument types of the permitted call. They are now permitted in that file only. |
| `mise exec -- ./tools/lint.sh` | 0 | `lint-2.log` | Pass. |
| `build-gate -- swift test --jobs 4 --filter 'Sync\|Sharing\|CryptoKit\|CloudKit\|NativeDataDeletionCopiesTests\|NativeLongevityBoundaryTests\|HistoryImport\|PersonalBook'` | 0 | `test-1.log` | 233 tests in 34 suites, 22, 28, and 29 tests: all pass. No compiler warnings. |
| `./tools/openspec.sh validate revoke-removed-sync-devices --strict --no-interactive` | 0 | `openspec-1.log` | The change is valid. |

## Section 2: copies, turn on, and removal

Branch `claude/brave-curie-301022`. Logs are in `.local-output/revoke-devices/` of the worktree `brave-curie-301022`. These logs are local and are not in Git.

Task 2.1 is done. Tasks 1.5, 2.2, and 2.3 have their code and named tests, and stay open until task 2.4 records its observations (owner decision 2026-12-05). Task 2.4 has no date; no observation on real iCloud accounts was made. Task 2.5 belongs to the session of section 3.

### iCloud assumptions that task 2.4 must observe

The fake transport of the tests (`Tests/VeyrandiIntegrationsTests/Sync/NativeSyncFixture.swift`) follows each assumption below. If an observation does not agree, the code to change is in the place named, and the fake must change with it.

| Assumption | Code that depends on it |
| --- | --- |
| A save with `ifServerRecordUnchanged` of a new record under a name that the zone already holds fails with `serverRecordChanged`, per record, and saves nothing. | `CloudKitSyncDecisions.acknowledged` (the `changed` set) and `keySave`; `CloudKitSyncTransport.upload`, `replace`, `writeZoneKeyRecord`, `saveAccountKeyRecord` |
| A save with `ifServerRecordUnchanged` over the system fields of a read record (`encodeSystemFields`, then `CKRecord(coder:)`) succeeds only when no write came between. | `CloudKitSyncTransport.restored`, `replace`, `saveAccountKeyRecord` |
| A member account cannot write or replace the key record in the default zone of the owner. | `NativeSyncEngine+Stop.checkedCopy` (a key record of another copy stores a stop) |
| A read right after a successful write returns that write (the key record, the zone key record, a grant, a command). | `NativeSyncEngine+RemovalSteps.continuedRemoval` (a lost reply is found by a read); `NativeSyncEngine+Entry.finishTurnOn` |
| A save into a deleted zone fails with `zoneNotFound` or `userDeletedZone`; a deleted zone is absent from `allRecordZones`. | `CloudKitSyncTransport.writeZoneKeyRecord`, `upload`, `zoneSalts`; `NativeSyncEngine+RemovalSteps.continuedRemoval` (`.noZone` makes the zone again) |
| `recordZoneChanges` reports a deleted record of the zone as a deletion, and a replaced record as a change. | `NativeSyncEngine+Download.download` (a deleted or unreadable command is sent again) |
| A zone deletion also ends the change token of that zone; the next fetch of a new zone starts from no token. | `NativeSyncEngine+RemovalSteps.carryState` (fresh state with no token) |
| A removed device of the same account can delete the new zone, and the removing device then reads no zone under that name. | `NativeSyncEngine+RemovalSteps.continuedRemoval` (`.noZone` after step 6 started makes the zone and its records again) |

Each assumption is in the transport or in one function of the engine, so a failed observation changes one place.

### Checks

The checks ran on the branch after the merge of main at `e1030ba07`, with the review fixes below. Each test command builds with `-Xswiftc -warnings-as-errors`.

| Command | Exit | Log | Result |
| --- | --- | --- | --- |
| `BUILD_GATE_TIMEOUT=0 build-gate -- swift test --jobs 4 -Xswiftc -warnings-as-errors --filter 'Sync\|Sharing\|CryptoKit\|CloudKit\|NativeDataDeletionCopiesTests\|PersonalBook\|HistoryImport\|NativeLongevityBoundaryTests'` | 0 | `test-10.log` | 350 tests in 55 suites (22, 271, 28, and 29 per test bundle): all pass. |
| `BUILD_GATE_TIMEOUT=0 build-gate -- swift test --jobs 4 -Xswiftc -warnings-as-errors --filter 'NativeSyncRemoval\|NativeSyncChangedRecord\|NativeSyncCopyDeletion\|NativeSyncTurnOn'` | 0 | `test-9.log` | 67 tests in 7 suites: all pass. |
| `mise exec -- ./tools/lint.sh` | 0 | `lint-5.log` | Pass. |
| `python3 tools/screen_text_lint.py --check` | 0 | `screen-text-3.log` | Pass. |
| `./tools/openspec.sh validate revoke-removed-sync-devices --strict --no-interactive` | 0 | `openspec-3.log` | The change is valid. |

No UI test ran. The screens of the removal are task 4.1; this change only removed the old Remove device action and its texts.

### Independent review

A reviewer read the removal, entry, and vault code against decisions 6, 7, 8, 9, 14, 15, and 17. It did not read the upload, download, device, copy deletion, keychain, and test files. Fixed findings:

- Step 7 ran only while the vault held the old copy. An interruption after the entry left the old zone. The deletion of the old zone and the move of the sync state now run at each resume until the signal. Test: `oldZoneThatWasNotDeletedIsDeletedAtTheNextSync`.
- Sync off stopped when a removal after step 6 could not complete. It now tries 3 times, then enters the new copy, ends the pending removal, turns sync off, and reports `removalNotComplete`. Sync off with a pending removal runs on the engine queue. Test: `syncOffWhenTheRemovalCannotComplete`.
- A resume after step 6 with the new zone still there filled the zone again and wrote each remaining device record without its date of entry. It now writes only the zone key record. Test: `aDeviceThatEnteredStaysConfirmedWhenTheRemovalResumes`.
- The own device record could get a random device ID. It now refuses with `notEnabled`.
- A transport failure of the signal made a complete removal fail. The signal now counts as not written.

Open findings:

- A zone key record in the new zone that is not the one of this removal stops each resume with `keyRecordChanged`, and cancel is refused after step 6. Sync off now ends this state. A conditional save over the read zone key record needs a transport call, and its behavior is an assumption of task 2.4.
- A full list (kit marks, left copies, other copies, first reads) goes to the failure log only. The message to the person belongs to the screens of task 4.1.
- Fill seals commands made during the removal into the new zone, not after step 7 (design 6.1). They reach the new copy only, so nothing leaks to the old copy.


## Section 3: the other devices, and task 2.5

Branch `claude/charming-maxwell-a9e829`, on main at `837ae9c53` (main with section 2). Logs are in `.local-output/revoke-s3/` of the worktree `charming-maxwell-a9e829`. These logs are local and are not in Git.

Tasks 2.5, 3.1, 3.2, and 3.3 have their code and named tests, and stay open until task 2.4 records its observations (owner decision 2026-12-05). Task 2.5 has the engine part only; its screen is task 4.1. Task 3.3 depends on two assumptions in the table below, so it stays open too.

### iCloud assumptions that task 2.4 must observe

The fake transport (`NativeSyncFixture.swift`) and the fake share authority (`NativeSharingTestCloud.swift`) follow each assumption below. If an observation does not agree, the code to change is in the place named.

| Assumption | Code that depends on it |
| --- | --- |
| `allRecordZones` lists each zone of the book, and a read of a zone key record or a grant in a zone of the same account returns it, so a device finds the copies that it can enter. | `NativeSyncEngine+KitProof.kitCandidate` and `codeCandidate`; `NativeSyncEngine+Stop.scannedZones` |
| The cost of a read of the zone list and of at most 400 zones at each sync is acceptable. | `NativeSyncEngine+Stop.scannedZones` (`zoneReadLimit`) |
| A key record in the default zone that CloudKit cannot decode reaches the engine as `damaged`, not as an absent record. | `NativeSyncEngine+Stop.checkedAccount` (stores the stop `undecodable`) |
| A conditional save of the account key record over the read record fails with `keyRecordChanged` when another write came between. | `NativeSyncEngine+Stop.answeredNo` (notice `keyRecordNotWritten`) and `wroteKeyRecords` |
| A deleted zone deletes its zone-wide share, and the participants lose access to it. | `NativeSyncEngine+RemovalSteps.continuedRemoval` (the deletion of the old zone ends sharing) |
| A participant of a zone share reaches no other zone of the owner, so a member has no access to the new copy until a new invitation. | `CloudKitSharingAuthority.zone` (the owner share follows the zone of the key record); `NativeSharingService.storeJoinedKeys` (a new zone restarts the sync state) |

### Checks

The checks ran on the branch with all changes of this section. Each test command builds with `-Xswiftc -warnings-as-errors`.

| Command | Exit | Log | Result |
| --- | --- | --- | --- |
| `BUILD_GATE_TIMEOUT=0 build-gate -- swift test --jobs 4 -Xswiftc -warnings-as-errors --filter 'Sync\|Sharing\|CryptoKit\|CloudKit\|NativeDataDeletionCopiesTests\|PersonalBook\|HistoryImport\|NativeLongevityBoundaryTests'` | 0 | `test-7.log` | 404 tests (325, 22, 28, and 29 per test bundle): all pass. |
| `mise exec -- ./tools/lint.sh` | 0 | `lint-3.log` | Pass. |
| `python3 tools/screen_text_lint.py --check` | 0 | `screen-text-1.log` | Pass. |
| `./tools/openspec.sh validate revoke-removed-sync-devices --strict --no-interactive` | 0 | `openspec-2.log` | The change is valid. |

No UI test ran, and no check ran on real iCloud accounts. The new errors (`wrongKitCode`, `wholeKitNeeded`, `twoCopies`, `copyNotOpen`, `notContinued`) show the generic join message until the screens of task 4.1.

Section 1 tests that joined a copy with no parent proof now make the new copy with a device of the old copy (join, sync off, delete the copy, turn on), because decision 2 refuses a copy that does not continue the last copy. A join into a zone with no zone key record now reports `copyNotOpen`. A sync whose zone and key record are both gone stores a stop; after the answer "No" it reports `cloudCopyRemoved`.

### Independent review

A reviewer subagent read the source files of the patch against decisions 2, 3, 8, 9, 11, and 12. It stopped at its turn limit before it read the test files, `NativeSyncStateDisk.swift`, `NativeSyncSettings.swift`, the ADR, and the spec. Fixed findings, with tests:

- An undecodable zone key record or grant in any zone failed each sync, each kit proof, and the answer "No". A record that does not decode now counts as no copy in that zone, and as another zone key record in the own zone. Test: `damagedZoneOfAnotherCopy`.
- The answer "No" to an undecodable key record in the default zone stored the same stop again at the next sync. The answer now covers an undecodable record until a record decodes; then a notice shows. Test: `noForADamagedKeyRecordEndsTheStop`.
- A refused key record in the preparing or retired phase stored a stop again. The refusal is now checked before the phase. Test: `refusedRecordInTheRetiredPhase`.
- A joining removal that sync off ended after step 6 did not mark the kits of the other copies. It now marks them before the entry.
- The mark "new in this copy" used the vault from before the sync of the removal, so devices that this sync read first were not marked. The vault is read again after the sync.
- `startRemoval(joining:)` returned an earlier pending removal and dropped the other copies. A different set of other copies now ends a pending removal that has not made its key, and is refused after that.
- A kit code that does not parse counted as a wrong code. It now does not count. The tests `wrongKitCode` and `tenWrongKitCodes` use a well-formed code of another kit.

### Open items

- Review, low: the kits of the other copies are marked after the zone key record write, not when step 6 starts. A stop between the two leaves the marks to the resume of the removal.
- Review, low: `enterCopy` completes a pending removal with the deletion of the old zone and the signal, so a failure of either fails the kit proof.
- Review, question: a member whose access record is gone and whose sync state stays keeps that state at a join of another shared zone. A removal keeps the access record (standing `removed`), so the test of task 3.3 does not reach this case.
- Review, question: `enterCopy` with sync off makes a sync state without the checks of Join (rebuildable ledger, pending removal).
- Review, question: the lost-copy state ends when the zone exists again, also with another zone key record; a notice then shows.
- An undecodable key record in the default zone after the answer "No" gives a notice and no stop, also when it is a new record of a removed device, because two undecodable records cannot be told apart.
- The scenario "Removed device restores the key record before a device syncs" names the kit code, but the removed device deleted the grant. The test checks that the code needs the whole kit (`wholeKitNeeded`) and that the whole kit enters.
- The engine no longer throws `cloudRecoveryKeyUnavailable`; a missing or other key record stores a stop.
- The owner sharing authority finds its zone through the account key record. While a refused or left key record is in the default zone, sharing reads the zone of that record.
- `writeKeyRecords` stores no stop when a read after a failed save gives a new key record; it fails with `keyRecordChanged` after 3 saves.
- The answer "No" with sync off ends the stop and writes nothing to iCloud.

## Task 4.1: the screens on iPhone, iPad, and Mac

Branch `claude/elegant-burnell-3badd7`, on main at `cbde450b0`. Logs are in `.local-output/t41/` of the worktree `elegant-burnell-3badd7`. These logs are local and are not in Git.

Task 4.1 stays open. Each element is in the code and the shared flow has a package test, but no element was observed in a running build (see "Rendered evidence").

### What the change adds

- `NativeSyncCare` (VeyrandiApplication) is one `@MainActor @Observable` flow model for iOS and the Mac. The Mac target does not link VeyrandiUI, so the model is in VeyrandiApplication. It holds the question, the pending removal, the removal steps (list, kit, done), the devices that did not confirm, the other copies and the joining removal, the earlier copies, and the last failure.
- iOS and iPadOS: `NativeSyncCareSections`, `NativeSyncRemovalSheet`, `NativeSyncEntrySheet`, and `NativeSyncStartAgain` in the existing sync settings screen (`LumenForm`, sections, sheets, confirmation dialogs). No new surface style.
- Mac: `MacSyncCareView` and `MacSyncRemovalSheet` in the existing book sync panel. Each entry to a removal (Remove device, Continue the removal, the joining Remove) passes `MacOwnerCheck` first. "Show recovery kit" keeps its owner check and now shows the kit code and the copy check.
- The sync ID (16 characters) shows under each device name in the device list, the removal list, and the list of devices that did not confirm.
- Each new engine error has its own message (`wrongKitCode`, `wholeKitNeeded`, `twoCopies`, `copyNotOpen`, `heldKit`, `removalNotDone`, and the default for `notContinued`).
- `status()` adds the notices `listFull` (a vault list has 200 entries) and `manyDevices` (more than 200 device records). The notice text tells the user what to do.
- English and Russian text for each new string in both String Catalogs.

### Checks

| Command | Exit | Log | Result |
| --- | --- | --- | --- |
| `build-gate -- ./tools/build.sh` (iOS) | 0 | `ios-build.out`, `.local-output/build.log` | BUILD SUCCEEDED. |
| `build-gate -- xcodebuild -scheme VeyrandiMac ... SWIFT_TREAT_WARNINGS_AS_ERRORS=YES build-for-testing` (local Mac entitlements, no signing team) | 0 | `mac-build.log` | TEST BUILD SUCCEEDED, warnings as errors. |
| `BUILD_GATE_TIMEOUT=0 build-gate -- swift test --jobs 4 -Xswiftc -warnings-as-errors --filter 'Sync\|Sharing\|CryptoKit\|CloudKit\|NativeDataDeletionCopiesTests\|PersonalBook'` | 0 | `test.log` | 404 tests (28, 22, 328, and 26 per test bundle): all pass, with the 4 tests of `NativeSyncCareTests`. |
| `mise exec -- ./tools/lint.sh` | 0 | `lint-2.log` | Pass. The first run (`lint.log`) refused the Observation import of `NativeSyncCare.swift`; `config/module-imports.json` now allows it for that file, as for `NativeAccessSession.swift`, because the Mac target shares the model. |
| `python3 tools/screen_text_lint.py --check` | 0 | `screen-text.log` | Pass. |
| `./tools/openspec.sh validate revoke-removed-sync-devices --strict --no-interactive` | 0 | `openspec.log` | The change is valid. |

New test `NativeSyncCareTests` (4 tests): the removal through the flow model (list, kit, done, unconfirmed device, then the kit code entry on that device with a wrong code, a broken kit, and the right code), a cancelled removal that says the kit is not valid, a pending removal that continues at the kit that it showed, and start again after sync off.

### Rendered evidence

None. The sync screens cannot be rendered or operated in a local build:

- The iOS Simulator has no iCloud account, and the UI test composition makes no sync session for an isolated store, so the sync section does not show.
- The local Mac build uses `config/MacLocal.entitlements`, which has no iCloud entitlement, so the sync panel shows only the unavailable state.

No UI test covers these screens, so no UI test ran. To observe each element, a DEBUG composition needs a synthetic two-device sync over the fake transport (`NativeSyncFixture`), or a signed build on two devices with real iCloud accounts (task 2.4).

### Independent review

- Security review (Mac owner check): the Mac removal entries had no owner check. Fixed: each entry passes `MacOwnerCheck` first.
- Code review, fixed: the removal sheet showed Cancel after the removal was confirmed (now Close); the joining Remove was active while a removal was pending; `read()` cleared the lists on an error (now it keeps them); `load` ran during an action and replaced its failure; kit or kit code was chosen by length (now by the kit prefix); an entry that found another copy did not close the sheet; the kit code derivation ran on the main actor (now `@concurrent`); `manyDevices` showed at exactly 200; the start-again test had no assertions.
- Design review (source only, no render), fixed: Close after confirmation; progress indicators during each action; the removal sheet cannot be swiped away after the kit shows; fonts follow the text styles (no Headline, no bold, Footnote for details); the duplicate Remove device is disabled; Yes and No have VoiceOver labels that state the answer; the entry sheet clears an earlier failure.
- Full lint, fixed: the 2-point stack spacing (now 4), the bold Title 2 header on the Mac sheet, and a `try?` on the kit codes (a failure now shows as a message).

### Open items

- Task 4.1 needs rendered and operated evidence on iPhone, iPad, and Mac before it is checked.
- "Delete each copy of this book in iCloud" has no control in these screens.
- The iOS text says "ключ" and the Mac text says "комплект" for the recovery kit in Russian. This difference was there before this change.
- The iOS and Mac screens have separate text sources (the Mac target does not link VeyrandiUI).
- The Mac entry field is a `SecureField`; the iOS field shows the text.
- At 8 other copies, Yes for another copy does nothing and shows no message.
- The last-6 confirmation of the new kit is case-sensitive, as at turn on.
- The set of copies to join stays after the sheet closes without a removal, until a removal completes.
- Owner questions: should the kit and the kit code use `privacySensitive()`, and should the removal sheet allow text selection of the kit (it does now, as the turn-on sheet does)?
- No test covers the views; the logic tests cover `NativeSyncCare` only.

## Task 5.1: final checks and review of the whole change (2026-12-06)

Branch `claude/stoic-lehmann-573b4f`, on main at `b714f9260` (main with pull request 93). Logs are in `.local-output/revoke-final/` of the worktree `charming-maxwell-a9e829`. These logs are local and are not in Git.

The coverage tests and the last `./tools/check.sh` run are on branch `docs/revoke-final-check`, with main at `f7d0e4616` merged in. `./tools/check.sh` passes there, so task 5.1 is done.

### Checks

| Command | Revision | Exit | Log | Result |
| --- | --- | --- | --- | --- |
| `python3 tools/screen_text_lint.py --check` | `ad1065abb` | 0 | `screen-text-2.log` | Pass. |
| `./tools/openspec.sh validate revoke-removed-sync-devices --strict --no-interactive` | `ad1065abb` | 0 | `openspec-2.log` | The change is valid. |
| `mise exec -- ./tools/lint.sh` | `e36c1ca96` | 2 | `lint-2.log` | One line of `Mac/MacSyncCareView.swift` had 121 characters. Fixed in `ad1065abb`. |
| `mise exec -- ./tools/lint.sh` | `ad1065abb` | 0 | `lint-3.log` | Pass. |
| `BUILD_GATE_TIMEOUT=0 build-gate -- swift test --jobs 4 -Xswiftc -warnings-as-errors --filter 'NativeSyncCareTests\|NativeSyncRemovalRecoveryTests\|NativeSyncStopTests'` | `e36c1ca96` | 0 | `targeted-2.log` | 29 tests in 3 suites pass, with the 4 new tests. `ad1065abb` changes only a Mac file, which the package does not build. |
| `BUILD_GATE_TIMEOUT=0 build-gate -- swift test --jobs 4 -Xswiftc -warnings-as-errors --filter 'Sync\|Sharing\|CryptoKit\|CloudKit\|NativeDataDeletionCopiesTests\|PersonalBook\|HistoryImport\|NativeLongevityBoundaryTests'` | `ad1065abb` | 1 | `sync-tests-3.log` | 2 issues: the guard for device IDs that are not in the list (see "Open findings"). The guard was reverted in `179237fa2`. |
| The same sync package test command | `179237fa2` | 0 | `sync-tests-4.log` | 411 tests (28, 22, 332, and 29 per test bundle): all pass. |
| `build-gate -- xcodebuild -project Veyrandi.xcodeproj -scheme VeyrandiMac -destination 'platform=macOS' -jobs 4 -derivedDataPath .local-output/mac-local VEYRANDI_MAC_ENTITLEMENTS=config/MacLocal.entitlements DEVELOPMENT_TEAM= CODE_SIGN_IDENTITY=- SWIFT_TREAT_WARNINGS_AS_ERRORS=YES build-for-testing` | `179237fa2` | 0 | `mac-build.log` | TEST BUILD SUCCEEDED, warnings as errors. |
| `BUILD_GATE_TIMEOUT=0 mise exec -- ./tools/check.sh` | `4732ee6f3` (same tree as main at `91cdf5c8c`) | 1 | `check-logs-2/` (`check-2.log` was overwritten by a later run) | Each source check and each package test passes, with the String Catalog tests (940, 607, 139, 867, 1974, 112, 12, and 1860 tests per test bundle, and 8 Python tests). The coverage gate fails: production line coverage 95.51% (92110 of 96445 lines) is below the floor 95.75%. |
| `BUILD_GATE_TIMEOUT=0 build-gate -- swift test --jobs 4 -Xswiftc -warnings-as-errors --filter 'CloudKitSyncRecordTests\|NativeSyncKeychainRoundTripTests\|NativeSyncCareTests\|NativeSyncTurnOnTests\|NativeSharingTests'` | `79dd81586` | 0 | `targeted-3.log` | 82 tests in 7 suites pass, with the 16 new coverage tests. |
| `BUILD_GATE_TIMEOUT=0 mise exec -- ./tools/check.sh` | `79dd81586` | 1 | `check-logs-3/` | The Xcode project did not list the new test file, and the new test file had 3 lint errors. Fixed in `d396d7e76`. |
| `BUILD_GATE_TIMEOUT=0 mise exec -- ./tools/check.sh` | `d396d7e76` | 1 | `check-4.log`, `check-logs-4/` | Each test passes. The coverage gate fails: 95.63% (92385 of 96604 lines). |
| `BUILD_GATE_TIMEOUT=0 mise exec -- ./tools/check.sh` | `277088111` (main at `f7d0e4616` merged) | 0 | `check-6.log`, `check-logs-6/` | Each source check and each test passes (940, 607, 139, 885, 1974, 115, 12, and 1878 tests per test bundle, and 8 Python tests). Production line coverage 95.81% (92560 of 96608 lines) meets the floor 95.75%. |

### Checks that did not run

- The first two runs of the sync package tests gave no result: one was stopped because sources changed during its build, and one (`sync-tests-2.log`, exit 1) stopped in the compiler with `error: other(28)` (no space left on the device).

### Coverage floor

The change added `Sources/VeyrandiIntegrations/Sync/CloudKitSyncTransport+Records.swift`, an extension of `CloudKitSyncTransport`. Most of its functions call CloudKit; its static record helpers (`account`, `zoneKey(in:)`, `salt(of:)`, `retire`, `key(in:)`, `systemFields`, `restored`) map `CKRecord` values and can be tested with local records. Package tests do not reach it: 267 of its 285 lines are not covered. `config/coverage-floor.json` already excludes `CloudKitSyncTransport.swift` as a live-service adapter, but not this extension. Without this file the measured coverage is 95.77% (92092 of 96160 lines), above the floor. `docs/testing.md` permits the exclusion of such an adapter and does not permit an exclusion only to make a change pass, so the choice waits for an owner decision: tests for the record helpers, a move of the helpers to a tested file and an exclusion of the remaining adapter, or both. The other files of the change miss 416 lines; the most are in `NativeSyncCare.swift` (50 of 178) and `NativeSyncEngine.swift` (27 of 245). The CI job "Check Apple source and package tests" of pull request 97 also failed; its log was not read (GitHub could not be reached).

### Independent review

Four reviewer subagents read the code diff of pull requests 76, 78, 85, 88, and 93 in separate scopes: crypto, Keychain, vault, and transport; removal, resume, copies, upload, and download; stop, kit proof, entry, joining removal, and sharing; the screens, `NativeSyncCare`, and the Mac panel. Each stopped at its turn limit and reported from the parts it read; none of them read all test files. A `spec-verifier` mapped 96 of the 101 scenarios to a test of the same name; for the 5 others see "Scenarios".

Fixed findings, with tests:

- Major: a resume after the entry into the new copy deleted the old zone without a check of the new zone. When the removed device had deleted the new zone, no copy stayed in iCloud. The resume now writes the removal copy at each resume (decision 7 makes the new zone again) and enters only once. Test: `newZoneDeletedAfterTheEntryIsMadeAgainBeforeTheOldZoneIsDeleted`.
- Major: on the Mac, the load task and the removal sheet were on a `Group`, so each row ran the load and presented the sheet. They are now on the form.
- Major: `NativeSyncCare` skipped a load that came during an action, so the earlier copies and the other copies stayed stale. The skipped load now runs when the action ends. Test: `aLoadDuringAnActionRunsAfterTheAction`.
- Minor: on the Mac, Cancel the removal, No, Delete the earlier copies, and Start again had no owner check. They now pass `MacOwnerCheck` ("change the sync of this book").

Open findings (not fixed in this task):

- Major, review: while a pending removal is not confirmed (the list or kit step), each sync returns the status and does nothing, with no error. The screens show the pending removal with Continue and Cancel. Decision 7 has no rule for this state.
- Major, review: in the lost-copy state, `checkedZone` throws `cloudCopyRemoved` before the account key record and the zone scan, so a later grant stores no stop (decision 8). It fails closed: the device does not sync.
- Major, review, design question: `zoneKeyRecord` maps `userDeletedZone` to `.noZone`, so a resume after step 6 and the end of turn on make a zone again that the person deleted in Settings. Decision 7 makes a missing new zone again; decision 14 says a device does not make a deleted zone again.
- Minor: the answer "No" writes the vault without the stop before the account key record save; a save error other than `keyRecordChanged` starts no new sync state.
- Minor: "Write the key records" fails with `damaged` while the key record in the default zone does not decode.
- Minor: a left key record is matched by its salt only, not byte for byte (decision 8).
- Minor: a held kit whose zone is gone gives `wrongRecoveryKit`, not `heldKit`.
- Minor: "No" on another copy refuses the record that it reads at the answer, which can differ from the shown copy (fails toward refusal).
- Minor: an abandoned turn on keeps a copy that was never written as the last copy; only "Start again" ends it.
- Minor: "Delete iCloud copy" ends a pending removal without the kit mark of the pending kit.
- Minor: a plain removal returns an earlier joining removal when it has no other copies.
- Minor: `makeRemoval` accepts device IDs that are not in the list, so a selection of only such IDs makes a removal that removes nothing. A guard was tried (`e36c1ca96`) and reverted (`179237fa2`): `removalFromAnotherAccountListsNoDevice` and `removalOnADeviceThatDidNotReadAnEarlierRemoval` remove a device that is not listed on purpose (`sync-tests-3.log`, exit 1, 2 issues). A rule for this case needs a design decision.
- Minor: sync off and Cancel fail with no network after the key is made, because the zone deletion comes first.
- Minor: `disable()` reads the pending removal outside the engine queue, so it can race with the start of a removal.
- Minor: `carryState` keeps the old copy target when the account identity is not known.
- Minor: a failed delete of the old Keychain slot reports a vault write that is already done as failed; one undecodable slot hides the readable slot.
- Minor: `dataZone` sets the cached active zone to each salt that it gets.
- Minor: `NativeSyncCare.otherCopies` keeps copies that are gone, and `read()` keeps old values after an error.
- Minor: after a failed `completeRemoval`, the sheet shows only Close; a swipe of the list step cancels the removal; Cancel at the kit step (Esc on the Mac) has no confirmation.
- Nits: the device record in the new zone has an earlier date of entry than the vault; refusal digests have no length framing; record types are not checked at read; `NativeSyncOtherCopy` carries the kit bytes to the UI; `wroteKeyRecords` says `stopStored` with sync off; progress indicators have no label.

### Scenarios

- "Key that never arrives" and "Key that arrives later": `aRecordWithoutItsKeyHoldsTheChangeTokenForThreeSyncsOnly` covers both (the tests of today that task 1.5 keeps).
- "Copy deleted and turned on again": new test `copyDeletedAndTurnedOnAgain`.
- "Grant for another device": the crypto tests `aGrantOpensOnlyWithTheKeyOfItsDevice` and `aGrantForAnotherSyncIDDoesNotOpen` only.
- "Removal confirmation states the limit": screen text; it belongs to task 4.1.
- `parentListThatARemovedDeviceWritesAgain` checks the outcome and the salt only.

### Not tested

- Real iCloud accounts (task 2.4, deferred to the release).
- Rendered screens: the render of task 4.1 belongs to the session "Render the device removal screens with a synthetic sync".
