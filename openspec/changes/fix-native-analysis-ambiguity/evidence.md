# Hidden same-currency AI account context

This is an independent UI-policy fix. No fact, history, consent, provider or archive schema change. Full accepted source read determines whether a selected currency has multiple active units; partial facts and history are not used to invent attribution.

- Strict OpenSpec validation passed before behavior: `./tools/openspec.sh validate fix-native-analysis-review-recovery --strict --no-interactive`.
- First compile failed on an unused public import; no red credit. Corrected import only.
- Actual RED: `build-gate -- mise exec -- swift test --jobs 4 -Xswiftc -warnings-as-errors --filter NativeAnalysisAmbiguousAccountTests`, log `b/analysis-ambiguity-red-2.log`: successful build; ambiguous two-EUR test failed seven assertions. One-EUR/EUR+USD cases passed.
- Final GREEN: same gated command with filter `NativeAnalysisAmbiguousAccountTests|NativeAnalysisSessionTests|NativeAnalysisNextRequestTests|NativeAnalysisPrivacyTests`, log `b/analysis-ambiguity-final-green.log`: exit 0, 5.23-second build, 8 methods / 4 suites passed in 0.011 seconds. Parameterized cases additionally cover one-EUR and EUR+USD.
- Public fixture accepts two actual Core setup commands and asserts journal count two; it selects the second original unit ID, refuses hidden review and generation, preserves prepared facts and saved history, and uses the actual ShellState privacy action for explicit reveal. The model is a controlled independent boundary, not live model proof.
- Exact five-path formatter and strict SwiftLint passed after the final native fixture changes.
- Required API break: `review(_:disclosure:)`, `performReviewed(disclosure:)`; all current owned callers updated. Disclosure is derived from the full accepted FinancialEngineRead and must match the trusted prepared basis. Existing busy checks, source rereads and cancellation remain.
- Native fixture `NativeAnalysisAmbiguousAccountTests/testTwoEURAccountsRequireExplicitRevealBeforeContextSelection` creates two real EUR accounts in an isolated UUID store, checks both hidden choices disabled/no completed result, explicitly reveals, selects Beta, reviews its exact EUR 200.50 and generates. It is not yet compiled or run on iOS. Root owns graph/catalog/Simulator validation.
- Additive copy keys are in `copy-keys.json`; no live or full catalog file was changed.
- Native EN/RU/larger type/iPad/VoiceOver and analyzer acceptance remain unobserved for this fix.

## Atomic preparation on current Main

Prepared from committed Main `a574167456cb980c2d1d826690e03a96a44e428d` in an independent local clone. The initial ambiguity patch was merged with current Main Ask AI styles; all three existing `actionCapsule` controls are preserved. The one EN/RU explanation key was added to the current catalog, and `python3 tools/verify-project.py --write` regenerated the current graph. Strict OpenSpec, scoped SwiftLint/swift-format and diff checks passed. No compiler, device or new runtime result is claimed for this atomic candidate. Current Main SDK/native checks remain open.

## Fresh Main reconstruction

- Candidate base Mainea3f5371. Five owned Swift paths reconstructed directly. Existing AI contrast, history/time/source facts and current Main backup picker remain intact. No App/Data/provider/schema/graph/catalog file is changed. One existing composite EN/RU explanation key is supplied in copy-keys.json for Root's additive merge.
- Current strict gate is `./tools/openspec.sh validate fix-native-analysis-ambiguity --strict --no-interactive`; the earlier evidence entry named a sibling review-recovery change. This reconstruction validates its own exact delta before source edits.
- Historical installed composite proof: `audit-expanded-positive-diagnostics-1.log`, `NativeAnalysisAmbiguousAccountTests/testTwoEURAccountsRequireExplicitRevealBeforeContextSelection`, passed61.249seconds. Actual two-EUR accounts, disabled hidden choices, explicit reveal, exact second-account200.50 review and controlled-model completion were exercised. This is not a fresh Main SDK result or live model proof.
- Root public selectors: `NativeAnalysisAmbiguousAccountTests|NativeAnalysisSessionTests|NativeAnalysisNextRequestTests|NativeAnalysisPrivacyTests|NativeAnalysisHistoryDetailTests|NativeAnalysisHistoryTimestampTests`. Worker runs no heavy compiler/build/device checks.

## Visible source rejection follow-up

Strict validation of the added source-generation/authority rejection scenarios passed before test edits. Added test-only `NativeAnalysisStaleDisclosureTests` through the public Session boundary. The fixture advances the accepted source with an actual Core account command and checks the original request/history and model call count. Store/principal/access cases use explicit controlled source reads. Scoped strict SwiftLint and swift-format passed. Production Session is byte-identical to the pre-test snapshot; no compiler or runtime result is claimed.

Root red command: `build-gate -- mise exec -- swift test --jobs 4 -Xswiftc -warnings-as-errors --filter NativeAnalysisStaleDisclosureTests`. Expected current failure: `.failure` is nil after rejected generation or mismatched preparation; exact request/history and no-dispatch assertions remain. Three methods include three parameterized authority cases. Do not credit this as observed red until Root runs it.

## Observed rejection red and production correction

Root's actual full package run in `audit-followup-native/.local-output/integrated-check.log` observed `NativeAnalysisStaleDisclosureTests`: three methods / five cases, five expected issues. Both generation tests and all store/principal/access cases found `failure == nil` instead of `staleReview` / `accessChanged`. The Shell bundle reported 193 tests / 41 suites with only these five issues in 0.255 seconds; the original request/history/model-call assertions did not fail. This is observed public red, not a fresh complete gate pass.

The production-only correction retains exact prepared/disclosure equality, busy guards and selected-unit checks. It reports staleReview for generation-only mismatch and accessChanged for changed space/store/principal/access. Rejected generation leaves the original request, facts and history untouched; the model dispatch path is unchanged. A rejected preparation never publishes the mismatched candidate. No API, schema, copy, App or graph change.

Strict spec validation passed again before production edits. Final two-file SwiftLint strict and swift-format strict passed. An initial helper brace-layout lint issue was corrected with a guard-based comparison; no compiler result is credited. B ran no heavy check. Root subsequently observed the targeted integration green below; fresh current Main SDK/native and complete integrated gates remain pending.

## Retained public green for the stale feedback slice

Root observed `recovery-integration-green.log` exit 0 after a 30.50-second warnings-as-errors build: 77 methods / 23 suites / four bundles, zero issues (Shell26/8, Persistence6/3, Integrations32/7, Application13/5). It includes the Analysis ambiguity and source-rejection cases, plus Restore, accepted-space and navigation regressions. The original full-package Shell193/41 failure with five AI source-rejection issues is the red baseline, not a whole-check pass.

This second atomic candidate contains only the Session feedback correction, public regression additions and scoped OpenSpec changes relative to the initial ambiguity snapshot. It preserves the initial catalog/graph and current Main Ask AI capsule styles byte-identically. Strict OpenSpec, scoped SwiftLint/swift-format and diff checks passed. No new compiler or device run was performed for this candidate; fresh current Main SDK/native checks remain open.


## Current Main terminal acceptance

Root `audit-followup-final-main/.local-output/current-main-check-4.log` completed with exit 0: 2,705 Python tests / 170 worker batches, zero failed workers or import errors; all eight Swift bundles passed 2,664 methods / 542 suites, zero issues (Typography 7/1, Shell 193/41, Persistence 177/85, UI 41/9, Integrations 275/45, Core 1710/285, Calculations 68/17, Application 193/59). Production line coverage is 93.87% (37,155/39,583), meeting the unchanged 93.08% floor. Root compared 1,418 tracked compiler/resource inputs against current Main: no content difference except semantically equal catalog JSON key order. The fresh Main history scan covered 1,621 commits with zero leaks. These terminal observations supersede earlier pending full-check status; earlier failed commands remain failed evidence.

The composed unsigned SDK build passed. The current native eight-flow run passed `NativeAnalysisAmbiguousAccountTests/testTwoEURAccountsRequireExplicitRevealBeforeContextSelection` in 62.500 seconds. It exercised the real two-EUR account/reveal/explicit second-account review route; the model boundary remains controlled, not live provider proof. Root inspected the installed result. The earlier actual 77-method / 23-suite recovery integration and current full package run cover the ambiguity and stale source-feedback public regressions with no issues. Task 3 is complete for its focused current-Main public/SDK/native boundary. Full Russian/largest type/iPad/spoken VoiceOver and current full semantic acceptance remain separate open checks.

Root current strict OpenSpec validation passed 91/91 changes. A foreign orphaned ignored `rebuild-color-system/__pycache__/candidate-generator.cpython-315.pyc` was preserved under `.local-output/native-inventory/archived-openspec-cache`; no file was deleted and that preservation made no Git changes. This is validation hygiene, not feature acceptance.


## Subsequent composition and terminal follow-up

The completed fullcheck4 and bounded native results above accept their captured source and remain valid historical positives. The later complete 1,365-file semantic run reported six unused imports. Main commit `8a3365282678a6f0d268b82581e9bb7e80afc8be` removes those imports. The separate connector Host/replay correction is committed as `5aaed40614184a99bb44db58e7755cb379ebe274`. Root verified the other 1,357 Swift files byte-identical; the documented changed-since-15e8 scope selected exactly eight existing Swift files.

Changed semantic session 75704 completed with exit 0: fresh full compilation/compiler coverage 1,365, exactly eight iOS semantic inputs, four two-file all-rules groups with zero violations, and verifier success. That result was a scoped eight-file pass. Full retry session 93969 was interrupted before completion and has no full-run acceptance. Fullcheck session 20380 completed with exit 1: 2,705 Python tests / 170 worker batches, two failed workers and zero import errors. These interrupted and failed runs remain historical failures.

The restarted full fresh semantic run, session 87183, subsequently completed with exit 0. Log: `connector-concurrent-authorization/.local-output/concurrent-authorization/full-final-analyze-2.log`. Fresh unsigned SDK/test and host builds passed; compiler and semantic verifiers cover all 1,365 first-party Swift files. All eight groups reported zero violations: iOS 339/339/338/338 and host 3/3/3/2. This is one complete fresh semantic pass, superseding the earlier pending full-semantic status.

The complete standalone package run passed with exit 0: 2,672 tests / 542 suites / eight bundles. Merged production line coverage is 93.86% (37,242/39,677), above the unchanged 93.08% floor. These component results do not establish a complete current repository check. At this handoff, current fullcheck session 91383 on committed Main `ea584e83` remains pending separately. The earlier bounded native task closures remain valid for their recorded source and tested boundary; no wider appearance, device, provider or complete current fullcheck acceptance is claimed here. This update changes no task checkbox.
