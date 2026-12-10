# Evidence

## Package and source checks

- `build-gate -- swift test --jobs 4 --experimental-maximum-parallelization-width 4` passed 6,630 tests. The last source changes after this run affect a Mac app import and an iOS-only location timeout test and its clock.
- `NativeSyncRelatedTests` interrupted copy and upload tests show that the old zone remains available on a partial failure and a retry carries the remote attachment and private documents. `NativeSyncCareTests` covers cancellation before the new key record starts.
- `NativeLocalBookCreationRecoveryTests` verifies a new local store for a kept space ID. `NativeOperationalProtectionTests` verifies that stale encrypted exports remain inaccessible after a space ID is reused. The sync, sharing, Keychain, and paired transfer suites passed.
- `NativeHistoryPartsTests`, grant and CLI suites, and the connect script test cover revoked or expired imports, grant integrity, and argument handling. The script test uses a synthetic local registration.
- Core, shell, application, and integration suites cover large chart coordinates, exact time-use hours, profile levels, recurring dates, numeric workbook cells, ZIP completion, AI accounting, and the clock change for backups.
- Lint, structure, strict OpenSpec, project generation verification, source privacy property lists, and the selected Python checks passed.

## Native checks

- The iOS and Mac test builds passed. The built app manifests declare file-metadata reason C617.1. The built widget test bundle has its test identifier and no extension declaration.
- The Add and Settings dismissal and focus test passed on the configured iPhone 17 Simulator. The Settings lock and record split tests stopped before the behavior under review because the software keyboard was below the window. The [previous UI run](../archive/2026-11-15-complete-native-ui-inventory/evidence.md) records the same Simulator state.
- The two blocked UI tests also failed before their lock and split assertions after a Simulator restart.
- The targeted iOS unit lane passed 14 tests for late voice callbacks, location access and timeout, and notification capacity and cleanup. The Mac test build and three Mac unit tests passed. One Mac UI test verified that agent refresh resumes after a book operation. The Mac multiwindow and grant UI runs were interrupted by accessibility query timeouts.
- The local StoreKit suite loaded the offers. The first purchase opened the Simulator Apple Account dialog. Cancelling the dialog stopped the purchase before it returned a transaction, and the run was stopped when the next purchase requested sign-in again.

## Additional regression coverage

- The first complete repository check passed all package tests. Production line coverage was 95.65% against the 95.75% floor. Additional tests cover copy and enrollment failures, malformed Keychain slots, a closed CLI output pipe, concurrent token registration, grant rollback, notification capacity and revocation, invalid AI token replies, and cancellation of a refresh waiter.
- `build-gate -- mise exec -- ./tools/check.sh` then passed. It ran 6,646 package tests and measured 95.81% production line coverage (93,625 of 97,719 lines) against the 95.75% floor.
- Scoped semantic analysis found two unnecessary imports in the Mac agent and CLI. The follow-up removes the imports and the CLI import-rule exception.

## Remaining local and CI checks

### iOS Simulator

Use the dedicated iPhone 17 Simulator with iOS 27.0 and the repository's selected Xcode. Check that the software keyboard appears inside the window while a field has focus. If necessary, use Device Hub > Device > Keyboard > Toggle Software Keyboard or select another dedicated Simulator with the same test profile. Run the original methods and retain the result bundle. Both methods must reach their assertions and pass.

```sh
build-gate -- ./tools/test-ios.sh ui \
  VeyrandiUITests/NativeLockTests/testAuthenticatedPreferencePersistsAndLockCoversTheSettingsSheet \
  VeyrandiUITests/NativeRecordPageTests/testSplitInPlaceCategoryAndUndoSurviveRelaunch
```

### Mac desktop

Use an unlocked macOS desktop session and the [Mac ledger build and runner](../../../docs/testing.md#mac-ledger) with a fresh results directory. The runner sets up isolated books and the private grant channel for `MacAgentAccessTests`. Verify that the multiwindow and relaunch case and the grant issue and revoke case reach their assertions and pass. Keep the window result bundle and the runner's `grants.json` summary.

### StoreKit in Xcode

Use the dedicated Simulator and run `build-gate -- ./tools/test-storekit.sh`. The hosted test target uses `VeyrandiLocal.storekit` and requires no Apple Account, distribution signing, or App Store Connect access. If a purchase prompts for an Apple Account, check that the test session is active in the local StoreKit environment before retrying. Closure requires a result bundle with all 13 tests passed, including the verified and unverified purchase cases. [Apple StoreKit testing setup](https://developer.apple.com/documentation/xcode/setting-up-storekit-testing-in-xcode)

### Source and hosted checks

Complete `build-gate -- mise exec -- ./tools/analyze.sh --changed-since origin/main` on the PR source and keep the iOS and host analyzer results. When the PR moves to Ready for review, verify that the GitHub Merge gate passes for its head commit. The [CI guide](../../../docs/ci.md#merge-gate) defines the checks for Ready pull requests.

## Remaining release verification

### Live CloudKit

Use the Development environment of `iCloud.dev.po4yka.veyrandi` with signed test builds and profiles that grant access to that container. Use two test Apple Accounts, one owner and one participant. Use two independent client installations for the owner and another for the participant. Use signed Simulator or macOS test clients that can read and write the container. Confirm iCloud access and sync one synthetic record before attempting removal.

Sync a synthetic book and share it with the participant. Include an attachment that is in CloudKit and absent from the client that starts removal. Interrupt removal before the new key record is published and verify that the source is still available. Resume and verify that the retained copy contains the records, attachment and related data, and that the original zone is retired only after the required writes succeed.

Verify that the removed client loses access and that the owner can reconnect a kept copy after local deletion. After the owner shares the retained copy, verify that the participant can remove their local copy and reconnect through the valid share. Record private zone owner resolution and the observations required by task 2.4. Keep account details, keys and Recovery Kits out of the evidence. [Device removal tasks](../revoke-removed-sync-devices/tasks.md#2-copies-turn-on-and-removal) · [Apple CloudKit setup](https://developer.apple.com/documentation/cloudkit/enabling-cloudkit-in-your-app)

### App Store Connect

Use the Veyrandi Apple Developer team, distribution signing for the app and its extensions, and access to the iOS app record in App Store Connect. Archive the Release build for generic iOS, inspect the packaged privacy manifests, and run **Validate App** in Xcode Organizer. Record the archive build number and Apple's validation result. If an upload is separately authorized for release, also record the App Store Connect processing result and any privacy-manifest diagnostics. [Apple archive validation](https://developer.apple.com/documentation/xcode/distributing-your-app-for-beta-testing-and-releases)
