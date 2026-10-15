# Restore preparation recovery fix

Base: b0d5cdc63919b6f5aa711dd54d0758d55f9570db. Only owned paths in owned-paths.json are frozen.

## Observed public behavior
All commands used `build-gate -- mise exec -- swift test --jobs 4 -Xswiftc -warnings-as-errors` in the existing durable-delivery-check scratch.
- `restore-preparation-abandon-red.log`: successful89.19s build,4 methods/1suite,16 actual issues.
- `restore-preparation-abandon-red-2.log`:5 methods/1suite,19 actual issues, including wrong canonical payload.
- `restore-preparation-resume-red-2.log`:7 methods/1suite,2 actual issues; another pending operation replaced the candidate.
- `restore-preparation-retry-red.log`:9 methods/1suite,5 actual issues; repeat prepare did not recover saved ciphertext.
- `restore-preparation-inspection-red.log`:11 methods/1suite,7 actual issues, including unavailable inspection scaffold.
- Final `restore-preparation-freeze-green.log`: exit0,9.95s build; Shell3methods/1suite (.005s), Persistence4methods/1suite (.522s), Integrations25methods/5suites (.887s):32 methods/7suites, no issues or compiler warnings.
Final filter: `NativeRestorePreparationAbandonmentTests|NativeDataRestoreSessionTests|NativeRestoreRecoverySafetyTests|NativeRestoreProcessInterruptionTests|NativeRestoreRestartTests|NativeRestoreDeletionRecoveryTests|NativePendingRestoreCaptureTests`.

Actual temporary SwiftData ledger/registry/intent stores, CryptoKit backup and protected intent, and real file reader prove before-save failure, lost acknowledgement, exact original discard, absent cancellation marker, wrong digest/scope/access rejection, readonly blocked discard, accepted/deleted receipt reconciliation, unrelated-intent preservation, same original resume, before-save repeat retention, saved identical carrier/ciphertext repeat and relaunch, wrong recovery code, lookup unavailability and cancelled original no reseal. No financial restore is dispatched by preparation.

Compiler-only failures (defining imports and actor test-expression access) earned no behavior credit. The readonly cancellation test now switches to readonly after reaching actual failed retention; its original assertions remain. The first resume-guard log had no new test because an edit script failed; it is only earlier authority regression evidence.

## Source checks and pending native acceptance
OpenSpec strict validation succeeded before behavior. Exact owned SwiftLint and swift-format passed after scoped formatting and same-file test helper extraction. NativeBackup adds3 actual failure/retry journeys but they have not compiled or run on Simulator. No visual/device/full repository acceptance is claimed. Root owns App/graph/device and must apply app-composition-snippet.swift with DEBUG valid isolated UUID gating; pass the same store into NativeDataRestoreServices.store and NativeLocalRestoreRecovery.store. Normal composition remains the real registry.

Direct protocol break: abandonRestore takes the exact original review plus current registry basis; inspectRestorePreparation is required and distinguishes absent/pending/cancelled/accepted/deleted. All current conformers/callers are changed. No schema addition, crypto format change, migration, legacy path, plaintext/key persistence or App/catalog/Git/device mutation.

## Fresh Main reconstruction

- Candidate base Main571e1a01. The direct protocol break, exact absent-intent cancellation marker, checked preparation lookup, original candidate retry/discard and all conformers/callers are reconstructed without connector or archive/provenance DTO changes. Current Main `RestoreRestartFixture` is unchanged.
- App preserves the current Entry draft-read testing wrapper, notification retry adapter, development namespace and all normal services. Only DEBUG UUID-scoped retention fault composition is added. Session and recovery use the same exact store.
- Only three native recovery methods plus their helpers are added to existing Main NativeBackupTests. Existing cases are preserved. Separate fixture dependency: Root's observed File View bounded grid navigation, and `.firstMatch` on the exact discard-confirmation ID. No timeout increase or assertion reduction.
- Prior composite evidence: lost-ack discard passed103.824seconds in native12; before-save native12 failed at its picker/navigation boundary and is not positive product credit. The complete fresh Main integration still needs Root's public/SDK/native checks. No worker heavy command or device action.

## Exact accepted destination

- Root observed real-store red for both retry and discard when another local book was selected: four wrong-destination assertions failed. The exact receipt destination now passes both cases in `recovery-integration-green.log` (77 methods, 23 suites, four bundles, terminal 0). Explicit Open selects through the checked registry boundary and re-reads the entire accepted registry. Receipt identity and financial values remain unchanged. Current Main native rerun remains pending.
