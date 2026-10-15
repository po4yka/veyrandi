# Evidence

Base: 850b89a7b7ddf21ff97600f564d48c0d44a21644.
Source review confirms that NativeInvestmentContrast previously expected Date() after holding save/relaunch while the source position date was immutable. This is a deterministic cross-midnight mismatch; no native midnight failure was run here.

TDD applicability: test-only source-fixture correction, with no production behavior change. Root owns native compile and execution; no native or pixel pass is claimed here.

Observed lightweight checks: strict OpenSpec validation exited 0 before source edits; scoped SwiftLint (`--strict --quiet --no-cache`) and `xcrun swift-format lint --strict` both exited 0. No compiler-backed test or native check was run.

## Fresh Main integration

- Base 571e1a01. A fresh ad hoc Simulator build-for-testing passed. In the subsequent gated `xcodebuild test-without-building` run, `NativeInvestmentTests/testOpeningAndManualPriceKeepOriginalHoldingAndCashAfterRelaunchAndCorrection` passed in 424.017 seconds on dedicated iPhone 17 / iOS 26.5, DCE0DDC9-26FC-4A54-99E2-897D9C59E63D. It ran in a five-method diagnostic batch using `.local-output/NativeDerivedData`; three contrast diagnostics correctly failed before their product fixes. The batch terminal result was 65; this individual method passed.
- The 1,322 frozen Swift source hashes matched after execution. Root exported attachments and inspected the exact accepted date glyphs, October 15, 2026. The original full viewport, OCR and 4.5 contrast assertions were preserved. This is source-date fixture acceptance, not a physical-device or midnight simulation.
- Logs: `.local-output/native-inventory/audit-followup-native/.local-output/baseline-native.log`; result `baseline-native.xcresult`.
