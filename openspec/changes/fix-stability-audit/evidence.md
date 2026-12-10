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

## Remaining release verification

The copy tests use independent local stores and a test transport. Two real iCloud accounts, private zone owner resolution, shared book re-entry on iCloud, and App Store Connect validation remain release checks. A physical iPhone is needed to observe audio route change and Photo library behavior.
