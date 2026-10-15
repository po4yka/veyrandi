# Evidence

Base: `15e8f8c16eea7ee8211da00af5ff214e1b41b1c5` in an isolated shared clone. Only Host, the existing authorization test file and this change belong to this snapshot. Six unrelated import removals in the candidate belong to Root/A and are excluded.

## Scope

This proves the provider-neutral local contract using controlled adapters and actual temporary SwiftData ledger and connection stores. No live provider, native OAuth, device, remote revocation or financial ingestion result is claimed. The production registry remains empty.

## Red before behavior

Root's initial gated run on the unchanged Host built in 114.89 s and exited 1. One method failed with two issues: duplicate adapter call count and a caught conflict. Its 300 ms admission window was observational and could false-green under delayed scheduling; it was replaced rather than accepted as deterministic evidence.

The replacement waits for both callers to obtain actual authorizing connection snapshots under the real store basis gate before releasing the adapter. A separate case completes the owner while the duplicate's current read is paused.

Root's deterministic run exited 1 after a successful 5.05 s build: two tests in one suite ran in 0.057 s and failed with three issues (duplicate dispatch and two caught conflicts). Log: `.local-output/concurrent-authorization/deterministic-red.log`. The production Host was unchanged. Actual Root command:

```sh
build-gate -- mise exec -- swift test --package-path "$PWD" --scratch-path /Users/po4yka/GitRep/veyrandi/.local-output/native-inventory/audit-followup-final-main/.build --jobs 4 -Xswiftc -warnings-as-errors --filter 'NativeConnectorAuthorizationReplayTests/(concurrentIdenticalAuthorizationCallsDispatchOnceAndShareOriginalReceipt|ownerResultSurvivesCompletionWhileDuplicateAuthorityReadIsPaused)'
```

Root ran this command in the candidate package. Root authorized implementation only after this result.

## Focused green

Root's warnings-as-errors build succeeded in 57.48 s. The focused connector run exited 0: 31 tests in 11 suites passed in 0.228 s. Log: `.local-output/concurrent-authorization/focused-green.log`. Actual Root command:

```sh
build-gate -- mise exec -- swift test --package-path "$PWD" --scratch-path /Users/po4yka/GitRep/veyrandi/.local-output/native-inventory/audit-followup-final-main/.build --jobs 4 -Xswiftc -warnings-as-errors --filter 'NativeConnector(AuthorizationReplay|LateCallback|Clock|Generation|ManifestRace|Boundary|Contract|BindingBoundary|PermissionInspection|Provenance|DecodedManifest)Tests'
```

The selected families cover:

- Two identical concurrent callers: one dispatch, canonical equal receipts, actual reopen and unchanged financial facts.
- Owner completion while a duplicate's actual current read remains paused.
- Conflicting callback, completion operation and another valid pending receipt.
- Duplicate cancellation during the authority read; owner cancellation before acceptance; owner error cleanup and explicit original retry.
- Current financial-generation rejection and reentrant local cancellation while joined authorization awaits.
- Same-host and reopened lost-ack receipt reconciliation without a new adapter call.
- Existing manifest, binding, scope, clock, permission, provenance and late-callback regressions.

Independent A review found no actionable production issue. It checked pre-await ownership, exact aliases, captured promise lifetime, waiter registration/cancellation/resolve serialization and original closing guards. A did not run tests. Runtime cancellation evidence covers a duplicate cancelled during its authority read, before promise waiter registration. Cancellation of an already registered waiter is not deterministically reproduced; source review supports that remaining ordering, not a separate runtime claim.

## Lightweight validation

`./tools/openspec.sh validate fix-native-connector-concurrent-authorization --strict --no-interactive`: exit 0 before production edits and after the focused result. Scoped `swift-format lint --strict`, `swiftlint lint --strict --quiet --no-cache` and `git diff --check`: exit 0 for the two owned Swift files.

## Historical pending integration

At the initial handoff, Root full check session 20380 and fresh changed-file analysis session 75704 were pending. Root's source comparison reports 1,365 selected baseline files: 1,357 byte-identical and eight changed files (the two owned files plus six separate import removals). This is scope evidence, not a claimed terminal analysis result. Task 2.4 remains open until Root records actual integration compiler, semantic and SDK outcomes.

## Root scoped integration

The fresh gated `mise exec -- ./tools/analyze.sh --changed-since 15e8f8c16eea7ee8211da00af5ff214e1b41b1c5` completed with exit 0. Fresh iOS test and host builds passed, compiler evidence covered all 1,365 files, and the four two-file semantic groups had zero diagnostics. All eight changed files were checked; the other 1,357 baseline Swift files are byte-identical. This is scoped semantic acceptance, not a fresh single-run full-inventory green. At that scoped handoff, full repository check session 20380 was pending. It subsequently failed; the separate complete compiler/semantic/SDK acceptance below closes task 2.4.

## Root integration compiler and SDK acceptance

The complete frozen-source analysis finished with exit 0: fresh unsigned Simulator test build, host build, exact compiler coverage and all-rules semantic analysis for all 1,365 first-party Swift files. Eight groups reported zero violations (iOS 339/339/338/338; host 3/3/3/2). Log: `connector-concurrent-authorization/.local-output/concurrent-authorization/full-final-analyze-2.log`. Current Main through `ea584e83` matches every one of the 1,397 tracked Swift, catalog and asset-JSON inputs. The completed full package run passed 2,672 tests in 542 suites; coverage 93.86% meets the unchanged 93.08% floor. This closes the compiler/semantic/SDK task; the separate current repository check and live provider acceptance remain unclaimed.
