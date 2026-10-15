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
