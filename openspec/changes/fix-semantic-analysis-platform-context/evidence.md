# Evidence

Base: `571e1a012e626d304d8d955c1cb73a3b9ed793e9`. Candidate is an archive only, not an independent Git checkout. No parent index, live source, device or compiler action was changed.

## Red

`python3 -m unittest discover -s tools/tests -p test_analysis_scope.py`: 21 tests, 1 expected failure: no host build recorded by the real shell entry point. `.local-analysis-red.log`.

## Green

Same 21 tests passed. `test_analysis_platforms.py`: 13 tests passed, including composite conditions, target/SDK mismatch, missing/cyclic actual response lists, source diagnostics and exact selected union. Combined non-compiler tool regression: 47 tests passed (`.local-tools-final-green.log`).

Both OpenSpec changes passed strict validation before production edits.

## Remaining acceptance

At the initial isolated candidate handoff, fresh iOS + host compilation and real SourceKit semantic analysis had not run. Later integrated results below supersede that initial limitation. Complete real semantic acceptance remains pending. Mixed files receive host semantic analysis plus iOS compilation, not semantic coverage of every inactive branch.

## Actual host argument follow-up

Root's `audit-followup-final-main/.local-output/current-main-analyze.log` reached a successful host build in 130.72 seconds, then failed while opening `loader_path`. The actual host log forwards all four runtime paths through `-Xlinker`. Its 47 host driver invocations use `arm64-apple-macos26.0`; the unrelated manifest invocation uses `macosx14.0`.

In the isolated `analysis-loader-fix` candidate, strict validation of the added scenarios passed before production edits. Actual parser red: `python3 -m unittest discover -s tools/tests -p test_analysis_compiler.py`, five tests, two failures and two errors. The forwarded runtime path and linker file list caused file lookup errors, a linker operand falsely counted as Swift input, and a missing forwarding operand did not fail. The genuine missing Swift response test remained green. `test_analysis_platforms.py` reported 14 tests with one failure for the actual `macos26.0` target spelling. Logs: `.local-output/loader-red.log` and `target-red.log`. An earlier fixture used an unresolved temporary-directory symlink; it was corrected before these recorded reds.

The correction keeps each `-Xlinker` operand opaque to Swift response expansion and source/target/SDK evidence. Genuine Swift response files and driver file lists still expand; missing and cyclic files still fail. Both `macos` and `macosx` target spellings require a MacOSX SDK. No platform fallback, missing-input allowance or diagnostic filter was added.

`PYTHONPATH=tools/tests python3 -m unittest test_analysis_scope test_analysis_platforms test_analysis_compiler test_chrome_profile_isolation test_xcode_workers` passed 51 tests in 9.405 seconds. This is the actual current focused suite count; no compiler or browser application was launched. Log: `.local-output/focused-green.log`.

The corrected `analysis_platforms.py` was run with a separate copied scope against Root's existing `static-analysis.aXI5dG/build.log` and `host-build.log`, using the original frozen source root. It exited 0 and planned exactly 1365 selected files: 11 host and 1354 iOS, with full iOS compiler inventory 1365. Output: `.local-output/actual-evidence/platform-plan.log`. This validates parsing and partitioning of real compiler evidence only. It does not run SourceKit, establish source freshness after later edits, or close the full semantic gate. Root must integrate the patch and observe the complete fresh analyzer result.


## Current integrated semantic run and progress diagnosis

Root's fresh `static-analysis.bMD8qV` build and platform plan cover all 1365 current frozen first-party files (1354 iOS and 11 host semantic inputs). The iOS groups were explicitly stopped before completion; the host group then passed 11 files and the complete-lane coverage verifier correctly rejected 11/1365. This is interrupted analysis, not a missing-invocation result and not a passed gate.

The observed `/159` progress denominator was a per-configuration subgroup. SwiftLint 0.65.1 groups files by effective root/nested test configuration, and resets its visit counter for each group. In selected iOS group 0, root production configuration contributes 180 files and test configuration contributes 159; the selected union is 339. Source/App can appear after the test subgroup because configuration dictionary order is not a stable execution order. The stopped log ended at test 76/159, before the next subgroup.

Bounded controls in `native-inventory/analyzer-invocation-diagnostic` used the exact retained compiler log and group selection. Actual root-config syntax lint covered 339 files with zero violations and printed separate `/180` and `/159` progress counters. An own temporary configuration with `only_rules: []` and `analyzer_rules: []` covered all 339 files in about 0.56 seconds. Absolute-path single-source controls also matched the original log and a minimal swiftc invocation. These controls establish input matching only; they do not run or replace the required semantic rules. No response-file omission, root exclusion defect, or compiler-log normalization requirement was established. No tooling behavior was changed for this diagnosis.

The documented retry command selected after that interrupted run was:

```sh
build-gate -- ./tools/analyze.sh --changed-since a574167456cb980c2d1d826690e03a96a44e428d
```

In this frozen integration, the existing scope policy selects **all 1365 files** for that command, because `Veyrandi.xcodeproj/project.pbxproj`, `tools/analysis_compiler.py`, `tools/analysis_platforms.py`, `tools/analysis_scope.py`, `tools/analyze.sh`, and `tools/verify-analysis.py` changed since the revision. Breakdown: App 9, Sources 709, Tests 567, UITests 71, SnapshotTests 6, E2ETests 3. This intentionally includes all earlier changed tests and production fixes. It is not a reduced semantic scope. The current separate primary checkout also contains an unrelated untracked `NativeAppearanceTests.swift`; its 1366-file inventory is not this frozen integration's inventory.

At that handoff, fresh full compilation and real semantic completion for the command above were pending. The subsequent actual six-finding red is recorded below; it does not close tasks 1.4 or 2.4. Do not weaken the selected union, modify compiler logs, disable analyzer rules, or infer completion from a per-configuration progress denominator.


## Actual current all-rules unused-import findings

The real all-rules `static-analysis.RklEMD` run reached root production and nested test configuration groups. It has reported these six exact unused imports in the frozen source:

| File | Original line | Unused module | Analyzer log |
| --- | --- | --- | --- |
| Sources/VeyrandiPersistence/Data/NativeConnectorEvidenceWire.swift | 3 | VeyrandiCore | ios/analyze-0.log |
| Sources/VeyrandiPersistence/Data/NativeConnectorProvenanceWire.swift | 3 | VeyrandiCore | ios/analyze-1.log |
| Tests/VeyrandiIntegrationsTests/Data/NativeRestoreRecoverySafetyTests.swift | 5 | VeyrandiIntegrations | ios/analyze-0.log |
| Tests/VeyrandiPersistenceTests/Data/PendingRestoreReadBoundary.swift | 3 | VeyrandiCore | ios/analyze-0.log |
| Tests/VeyrandiIntegrationsTests/Data/NativeRestorePreparationAbandonmentTests.swift | 5 | VeyrandiIntegrations | ios/analyze-2.log |
| Tests/VeyrandiPersistenceTests/Data/NativeConnectorDataCaptureTests.swift | 4 | VeyrandiCore | ios/analyze-2.log |

At the final artifact capture, all eight analyzer groups had printed terminal summaries. iOS groups covered 339, 339, 338 and 338 files with 3, 1, 2 and 0 violations; host groups covered 3, 3, 3 and 2 files with zero violations. The groups total all 1,365 selected files and exactly the six unused-import diagnostics above. These are actual all-rules semantic reds, not missing Source/App invocations. Root subsequently confirmed the wrapper completed with exit 1 after all eight groups covered 1,365 files and reported exactly these six unused imports. No green or gate acceptance is claimed.

The bounded `connector-evidence-import-fix` snapshot removes exactly one compiler-reported unused import from each of these six existing Swift files. All source preimages are Main `15e8f8c16eea7ee8211da00af5ff214e1b41b1c5` and remain byte-identical in current Main at preparation. No serialized field, test assertion, validation, authority, financial behavior, dependency, graph, target or runtime path changes. TDD is not applicable to compiler-observed import-only maintenance; the actual analyzer diagnostics are the red evidence. At that cleanup handoff, fresh compilation and real semantic rechecks remained pending Root integration with the final connector Host and authorization replay tests. The later scoped green below supersedes that pending recheck status; no task closure is recorded.


## Final eight-file composition and scoped semantic green

Root verified that all other 1,357 Swift files are byte-identical between the completed 1,365-file all-rules red source and the final candidate. Exactly eight existing Swift files changed: the six import-only corrections above plus NativeConnectorHost and NativeConnectorAuthorizationReplayTests. The documented `./tools/analyze.sh --changed-since 15e8f8c16eea7ee8211da00af5ff214e1b41b1c5` selects those eight for real semantic rechecks while still performing fresh full compilation and requiring complete first-party compiler coverage. No graph change or rule/exclusion reduction is involved.

Root changed-analysis session 75704 subsequently completed with exit 0. Log: `connector-concurrent-authorization/.local-output/concurrent-authorization/final-analyze.log`. Its fresh unsigned SDK/test build and host build passed; compiler evidence covers all 1,365 first-party files. The platform plan selected exactly eight iOS semantic inputs and zero host semantic inputs. All four two-file all-rules analyzer groups passed with zero violations, and the final coverage verifier passed. The log ends `Unsigned test build and Swift semantic analysis passed.` No compiler argument, semantic rule, exclusion or coverage threshold was weakened.

Together with Root's verified byte equality for the other 1,357 files, this provides scoped current-candidate semantic evidence composed from the complete prior all-rules run and the fresh eight-file recheck. It is not a new single-run semantic green on all 1,365 files, and does not erase the earlier full-run six-finding red. At that scoped handoff, task 2.4 remained open and session 20380 was still running. The complete later semantic result below closes task 2.4; integrated fullcheck task 1.4 remains open. The earlier fullcheck4 green applies to its earlier captured composition, not automatically to this later candidate.


## Historical interrupted semantic retry

Root launched a new full fresh all-1,365-file retry in session 93969 with `build-gate -- mise exec -- ./tools/analyze.sh`. Log: `connector-concurrent-authorization/.local-output/concurrent-authorization/full-final-analyze.log`. Source is frozen and Root verified exact equality of all 1,482 tracked compiler/resource inputs against integrated Main. This is the full command without changed-file scoping; it does not reuse the previous eight-file semantic selection.

At that handoff, the run was active. It was subsequently interrupted and is not accepted. The replacement complete run below closes task 2.4. Task 1.4 remains open after integrated fullcheck session 20380 subsequently failed. The earlier full-1,365 six-finding red, corrected-import evidence and scoped eight-file green above remain separate observations.

## Interrupted full retry and current acceptance

Session 93969 stopped during the user interruption before any full semantic terminal result. Its 270 entered files do not constitute a complete passed group or full-run acceptance. Root restarted the unchanged 1,365-file candidate with `build-gate -- mise exec -- ./tools/analyze.sh`, log `full-final-analyze-2.log`, session 87183. At that point this retry was active; its terminal pass is recorded below. Session 20380 actually ended with two failed Python workers; it is not pending or passed. Its deterministic fixture and printed-diagnostic corrections are under aggregate validation. The restarted full package command passed: eight summaries, 2,672 tests / 542 suites, exit 0. At that point both tasks remained open. The terminal result below closes only task 2.4; task 1.4 remains open for the integrated gate.

## Full frozen-source terminal acceptance

`build-gate -- mise exec -- ./tools/analyze.sh` completed with exit 0 in the isolated `connector-concurrent-authorization` candidate. Log: `.local-output/concurrent-authorization/full-final-analyze-2.log`; raw evidence: `.local-output/static-analysis.yO3OC3`. Fresh unsigned SDK/test and host builds passed. The compiler and semantic verifiers cover all 1,365 first-party Swift files. All eight groups finished with zero violations: iOS 339/339/338/338; host 3/3/3/2. This is one complete fresh run, superseding the earlier pending and interrupted retry status. Historical red and interrupted runs remain unaccepted.

Current Main `ea584e83` and this frozen candidate match byte-for-byte for all 1,397 tracked Swift, catalog and asset-JSON inputs. The 14 later foreign commits changed design, mockup and Python-test files, not those native inputs. The standalone package run passed 2,672 tests / 542 suites / eight bundles; merged production line coverage is 93.86% (37,242/39,677), above the unchanged 93.08% floor. Lint/format, project parity, 44 skill resources, color tokens, six token matrices and the privacy manifest also passed. The current combined repository check is separate and remains pending; no complete current `check.sh` pass is implied by these component results.
