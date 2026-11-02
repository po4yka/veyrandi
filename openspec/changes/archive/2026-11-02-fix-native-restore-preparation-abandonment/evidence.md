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
OpenSpec strict validation succeeded before behavior. Exact owned SwiftLint and swift-format passed after scoped formatting and same-file test helper extraction. NativeBackup adds three failure/retry journeys. Historical composite evidence is recorded below; these journeys remain pending on the fresh current Main composition. No visual/device/full repository acceptance is claimed. Root owns App/graph/device and must apply app-composition-snippet.swift with DEBUG valid isolated UUID gating; pass the same store into NativeDataRestoreServices.store and NativeLocalRestoreRecovery.store. Normal composition remains the real registry.

Direct protocol break: abandonRestore takes the exact original review plus current registry basis; inspectRestorePreparation is required and distinguishes absent/pending/cancelled/accepted/deleted. All current conformers/callers are changed. No schema addition, crypto format change, migration, legacy path, plaintext/key persistence or App/catalog/Git/device mutation.

## Fresh Main reconstruction

- Candidate base Main571e1a01. The direct protocol break, exact absent-intent cancellation marker, checked preparation lookup, original candidate retry/discard and all conformers/callers are reconstructed without connector or archive/provenance DTO changes. Current Main `RestoreRestartFixture` is unchanged.
- App preserves the current Entry draft-read testing wrapper, notification retry adapter, development namespace and all normal services. Only DEBUG UUID-scoped retention fault composition is added. Session and recovery use the same exact store.
- Only three native recovery methods plus their helpers are added to existing Main NativeBackupTests. Existing cases are preserved. Separate fixture dependency: Root's observed File View bounded grid navigation, and `.firstMatch` on the exact discard-confirmation ID. No timeout increase or assertion reduction.
- Prior composite evidence: lost-ack discard passed103.824seconds in native12; before-save native12 failed at its picker/navigation boundary and is not positive product credit. The public integration check has since passed as recorded below; fresh current Main SDK/native checks remain pending. No worker heavy command or device action.

## Exact accepted destination follow-up
- Root observed `Rootreceipt-destination-red.log`: successful 19.56 s build, retry/discard parameter cases failed with exactly four destination-selection/callback issues. Original receipt, ciphertext, source reads, one retention and no repeated financial writes passed.
- Implemented only `NativeDataRestoreSession.openAccepted`: validate unchanged accepted registry and exact receipt destination descriptor; if required, use actual source basis plus existing checked registry selection, then reread and publish only its exact selected destination. Preserve original restore receipt and fresh already-selected opening.
- Child checks: strict OpenSpec validation, scoped strict SwiftLint, strict swift-format, and reverse patch dry-run pass. No child compiler/native/device invocation.
- The fresh Root integration green below supersedes this pending public check.

## Destination selection retry follow-up
- Root `selection-retry-red-2.log`: successful 13.33 s build. Two methods/four parameter cases report four issues only: repeated payload identity in both fault states, before-save original selection receipt missing, and lost-ack callback remaining failed. Other-selected destination cases pass.
- Mirrored Root's compile-only correction: precompute `advancedRevision` with `try` before `#expect`; original assertions remain unchanged.
- Production retains `pendingOpening` before dispatch and retries that exact reviewed selection through registry.select. Retry accepts only the unchanged reviewed registry or the one-revision-ahead exact target state; original stale-publication checks remain when no opening is pending. The adapter validates the original canonical selection receipt. A closing full registry reread precedes callback publication.
- Child strict spec/lint/format and reverse patch dry-run pass. No compiler/device run by child. The fresh Root integration green below supersedes this pending public check.

## Fresh recovery integration green
- Root observed `recovery-integration-green.log` exit0: 30.50 s warnings-as-errors build; 77 methods/23 suites/four bundles, zero issues (Shell26/8, Persistence6/3, Integrations32/7, Application13/5). All Restore preparation, exact destination and two real selection-fault parameter methods passed, alongside Analysis, accepted-space and navigation regressions.
- Accepted-receipt opening error now distinguishes confirmed restore from unconfirmed local-space opening; unsaved restore retains its prior message. One additive EN/RU key is supplied separately in `restore-opening-copy-keys.json`. Copy-only TDD is not applicable; the accepted-plus-failed public state is covered by the real selection fault tests.
- The prior Root SDK build completed with exit 0 on the pre-color-merge captured base. Fresh SDK and native journeys for the current Main composition remain pending. No broader UI, provider or full inventory acceptance is claimed.

## Standalone recovery action

- The new original-preparation Discard action uses the existing action capsule, as required by DESIGN.md for standalone text actions. This is a visual correction to the reviewed recovery control; its confirmation and exact abandonment boundary are unchanged. Native appearance and hit-target acceptance remain in the pending composed recovery journeys.

## Native keyboard-interception regression
The fresh eight-flow run failed all four backup methods before preparation. Actual readiness and AX attachments show Review at(16,481,370,74), default center(201,518), covered by the keyboard accessory at(0,491,402,48). The prior readiness predicate checked only the keyboard beginning at583, so an enabled/hittable button did not establish an unobstructed tap. No decoder defect was established.

The test now taps existing `native.data.restore.inputDone`, awaits both keyboard and accessory disappearance, then uses the original guarded Review action. The same explicit dismissal applies after original-preparation relaunch. All original candidate, immutable-input, discard/confirmation, exact receipt, original retry, financial-read, restored-name privacy and relaunch assertions remain. No production code, failure injection, timeout or assertion changed.

Root observed fresh build-for-testing0, then `restore-keyboard-four.xcresult`0: before-save discard118.749s, hidden restored-space147.983s, lost-ack discard123.453s, lost-ack original review/relaunch156.757s; four tests, zero failures,546.943s. Exact native test file strict SwiftLint and swift-format pass. This establishes synthetic local restore flows on dedicated iPhone17/iOS26.5, not cloud/provider/physical-device acceptance.
