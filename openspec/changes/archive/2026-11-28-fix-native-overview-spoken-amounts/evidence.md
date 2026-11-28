# Evidence

Before production edits, the closed diagnostic `native-path-write-file-current/.local-output/path-write-file/run-1/candidate.xcresult` reported `SpaceMenuRegionDiagnosticTests/testEnglishNormalEffectiveRegion()` failed at the unchanged four-type accessibility audit: `Label not human-readable`. The exported complete issue names a non-human-readable accessibility label; its element image is the exact daily-average `€0.00`, with frame `(40,539.5,81.5,33.5)` in the retained pre-activation hierarchy. Parent inspected that element and the complete Overview capture. The target's ordinary center activation opened the real Menu before this audit failure.

The diagnostic altered only ShellState instrumentation in its frozen source; no amount formatter, Overview source or audit type was changed. This is native behavior red evidence, not acceptance of the instrumentation or a cause for the unrelated state-update warning. Exports remain under `.local-output/path-write-file/failure-export-1/` in that isolated checkout. No native green or spoken-audio result is claimed yet.

`build-gate -- swift test --jobs 4 --filter NativeSpokenMoneyTests` compiled the shared formatter and ran eight EN/RU cases. The first run had one test-expectation error: the unchanged English-US visible JPY formatter writes `¥123`, while the new test expected `JP¥123`. All eight spoken expectations passed. Correcting only that visible expectation preserved the original display contract; the identical command then passed all eight cases (2.38-second incremental build, 0.003-second test). This fixture correction is not behavior-red credit. Native and complete source checks remain pending.

Strict OpenSpec validation passed before production edits. Targeted strict Swift formatting, SwiftLint, generated-project verification and `git diff --check` passed after implementation. The new test is registered by regenerating the existing XcodeGen project. The formatter keeps Decimal input, pinned minor units, signs and visible output; only the Overview spoken call site chooses full currency names.

## Ten-case composed check

The next frozen candidate (`4ac73bb289ad6e8690619d7748f8cc406846323edb94e2936883f95a5b600ebd`, 4,159 inputs) completed `./tools/check.sh` with exit 1. All 2,969 Python tests passed across 186 workers, with no import errors. Swift compilation completed; NativeSpokenMoneyTests recorded one issue in the new en_US_POSIX visible-format expectation. The actual original visible formatter returns `€\u{00A0}0.00`; the test had incorrectly expected `€0.00`. The POSIX spoken `0.00 euros` expectation passed. This was a test golden error, not a production formatting change.

The parent corrected only that expected string to retain the existing locale-specific nonbreaking space. No formatter, sign, precision or assertion was removed. The original failed output is retained under `native-menu-current-fixture-preparation-v5/.local-output/native-menu-current-qualification-v5/` in the protected audit checkout. Its native, semantic, unsigned-build and coverage phases did not run. The corrected ten-case test and complete source/native checks remain pending.

The corrected V6 frozen source (`853d17e0748c204b1aaa7fdee6141cb2f7074523bcc1d9421f99df6704560985`, 4,159 inputs) then passed the fresh-scratch command `build-gate -- mise exec -- swift test --jobs 4 --experimental-maximum-parallelization-width 4 -Xswiftc -warnings-as-errors --filter NativeSpokenMoneyTests`. All ten exact visible/spoken cases passed, with no warnings or issues. The owned command completed with exit 0 in 100.569 seconds; source inventory remained unchanged. The receipt is `native-menu-current-fixture-preparation-v6/.local-output/spoken-unit-v6/outcome.json` (SHA-256 `00200d97168974443c9ada53abc8096693f444b5fdfe63264749e9caa94a5a38`). This qualifies the formatter boundary, not native accessibility or VoiceOver audio.

## Installed native semantic result

The same V6 source passed the fresh signed `xcodebuild build-for-testing` and the six-method Header phase on its dedicated iPad Pro 13-inch, iOS 27.0. The unchanged four-type audits passed in all four EN/RU default/largest-text region methods; both accepted-root Toolbar methods also passed. Native exit and exact-inventory verifier exit were 0, with six passed, zero failed and zero skipped. Method execution took 526.967 seconds; the complete native command, including SDK diagnostics, took 1,149.638 seconds. All 4,159 source inputs and shared signed products stayed unchanged; owned shutdown, deletion and lease release completed.

The exported original hierarchy gives the daily-average label as `0.00 euros` in English and `0,00 евро` in Russian. The parent and independent reviewer inspected the English normal full-device open Menu image, the Russian largest full-device closed Menu image and all four before/center/eighth-probe header crops. The visible amount retains the original symbol form and no affected clipping was found. Exports and exact image/hierarchy paths are retained under `native-menu-current-fixture-preparation-v6/.local-output/header-review/`; `review.json` SHA-256 is `80298689b1aa35fe76a06e4b3761d868b16e97e34e163a27b032db4890d85bdf`.

Six state-update runtime warnings remain recorded and unresolved. They did not fail the unchanged semantic audits or exact test-inventory verifier. This result closes the accessible-amount regression only. It does not prove VoiceOver audio, the broader current source/compiler checks or the unfiltered full Simulator gate; task 1.4 remains open.

## Spoken currency-name punctuation regression

Strict validation passed before the bounded sign-normalization change. The public `NativeSpokenMoneyTests.currencyNameRetainsItsHyphen` adds positive and negative signed English BAM examples; all original ten visible/spoken examples remain unchanged. The owned supervisor ran `swift test --jobs 4 --experimental-maximum-parallelization-width 4 -Xswiftc -warnings-as-errors --filter NativeSpokenMoneyTests` under `build-gate -- mise exec -- python3 -`, with a 1,800-second compiler/test bound and a Main cache-ownership check.

The original formatter compiled without warnings, then failed exactly the two new expectations: actual `+12.34 Bosnia−Herzegovina convertible marks` and `−12.34 Bosnia−Herzegovina convertible marks` replaced the currency-name hyphen with U+2212. Expected names retain `Bosnia-Herzegovina`; the negative numeric sign remains U+2212. The original ten cases passed. The command returned 1 in 83.865 seconds with two methods, twelve argument cases and two issues; source fingerprints stayed unchanged. Logs and actual outcome are `.local-output/spoken-bam-minus/red.log` and `red-outcome.json`. This is a confirmed public behavior red, not a golden or setup error.

The candidate applies `.anchored` only to the spoken formatter's minus replacement. Visible formatters and currency styles are unchanged. The identical compiler/test command returned 0 in 14.274 seconds: both public methods and all twelve argument cases passed without warnings or issues. The numeric minus remains U+2212 and the country-name hyphen is preserved. Relevant source fingerprints remained unchanged before/after each phase; no other Main package compiler owned this cache at admission. Logs and actual outcome are `.local-output/spoken-bam-minus/green.log` and `green-outcome.json`. Strict specification validation, strict Swift formatting, scoped SwiftLint and whitespace checks passed. Broader current native, semantic and full-gate acceptance remains separate; task 1.4 remains open.

## Final check (2026-11-28)

Source: branch `claude/close-stalled-changes-bc2d49` at `1cb37ccc7`. Destination: dedicated
iPhone 17 `54BE9129-5CD3-4539-9E81-A63BF92CA2E2`, iOS 27.0 (24A434), Xcode 27.2 (27B52).
Logs are in `.local-output/close-stalled/`.

- `./tools/lint.sh`: exit 0.
- `build-gate -- swift test --jobs 4 --filter 'NativeSpokenMoneyTests|ShellFrameContainmentTests|ShellCatalogTests|NativeNotification|ShellMenuGeometryTests|NativeInvestmentPriceOriginLabelTests'`: exit 0; 104 tests in 17 suites passed. `NativeSpokenMoneyTests` passed.
- `build-gate -- ./tools/test-ios.sh ui` with the classes of eleven stalled changes (result `.local-output/tests-ui-20261128T090842Z-46334.xcresult`): exit 1; 26 of 33 tests passed. The Overview audits of this change passed: `ShellAccessibilityTests/testEveryRootPassesTheAudit` (24 s) and `ShellAccessibilityTests/testPopulatedOverviewAndCustomizationPassTheAudit` (15 s). The failures in that run are in other changes' classes.

Gap: the largest-text Overview audit was not run (owner decision of 2026-11-28 for the `large-text` cases). This change did not add a runtime-warning requirement; each test of the run reported the shared SDK warning `Modifying state during view update`.
