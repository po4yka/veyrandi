# Evidence

Date: 2026-11-02. Logs are in `.local-output/` (not tracked).

## Scenario coverage

| Scenario | Check |
| --- | --- |
| Later launch keeps the identity | `NativeLocalStoreIdentityTests.freshRootKeepsItsIdentity` |
| Store without its identity file | `NativeLocalStoreIdentityTests.existingStoreWithoutIdentityFailsClosed` |
| Damaged identity file | `NativeLocalStoreIdentityTests.damagedIdentityIsRejected` |
| Book deletion removes every store | `NativeLocalRegistryDeletionRecoveryTests.lastBookNeverRecreatesItsRetiredNamespace` seeds every listed store and its log files |
| Read before any writer | `NativeLedgerRecoveryTests.readOnlyReadLeavesIdentityUnwritten` (writes disabled and storage saves disabled) |
| Reminder follows the device; legacy abbreviation | `NativeNotificationServiceTests.deviceTimeZoneChangeMovesAFollowingReminderToTheSameLocalTime` |
| Explicit zone stays | `NativeNotificationServiceTests.deviceTimeZoneChangeKeepsAnExplicitlyChosenZone` |
| Day of an instant; legacy abbreviation in a review clock | `DateRolesTests.localDayOfAnInstant`; existing review clock tests such as `NativeGoalFundingClockTests` |

## Commands

| Command | Result |
| --- | --- |
| `swift test --filter 'NativeNotification\|DateRolesTests\|NativeLocalStoreIdentityTests\|NativeLedgerRecoveryTests'` | exit 0 |
| `swift test --filter NativeLocalRegistryDeletion` | exit 0 |
| `swift test --jobs 4 -Xswiftc -warnings-as-errors` | exit 1: one wall-clock assertion, `FXTransportTests.hugeBodyInChunksIsReturnedQuickly` (`elapsed < 1 s`), failed while a release benchmark ran on the same machine; the other seven test runs passed, and the failing run had 289 tests with only that issue |
| `swift test --filter FXTransportTests` | exit 0 (17 tests), unchanged code |
| `./tools/lint.sh` | exit 0 |
| `python3 tools/verify-project.py --write`, then `./tools/build.sh` | project regenerated for the new test file; unsigned Simulator build exit 0 |
| `openspec validate fix-local-store-identity-and-time-zones --strict --no-interactive` | valid |

## Gaps

- The app wiring (store root, identity file in the app container, `NSSystemTimeZoneDidChange` observation and the
  launch-time zone check) is compiled but not exercised on a Simulator or device.
- Existing development installs under `Veyrandi/subscription-source-native/` are not read; a fresh store starts.
