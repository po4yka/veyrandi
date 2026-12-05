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
| A member account cannot write or replace the key record in the default zone of the owner. | `NativeSyncEngine.requireCurrentKey` (a key record of another copy stores a stop) |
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

