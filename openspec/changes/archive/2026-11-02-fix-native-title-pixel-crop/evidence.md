# Evidence

## Public hosted RED

Main18027b1b CI39482273595 attempt1 iPad failure is ShellSheetTests/testRussianManualChooserTextStaysInsideTheSheetAtTheLargestTextSize: actual semantic reading •вручную, expected вручную. Retained diagnostics are under .local-output/main-18027-ci-terminal/failures/ios-failed-test-diagnostics-39482273595-1-ipad/failed-attachments/tests-ipad-47902fe0-1535-4e14-85bb-82fa1330843b/0c82fac13305af6e/.

Original txt/84B799D6-7941-4DD8-95E1-EEDFAFE20D36.txt records •Вручную and its OCR box. txt/1B7F6D9A-AD51-4B96-B294-21FEE20D7259.txt records AX285.5x63.5, image285x63 points, scale2, up orientation and raw570x126 pixels against projected571x127. txt/7D4109CB-3966-4D25-AB1D-19159F78DE52.txt records normalized x0.18038528896672504, width0.819614711033275. txt/218EF773-6940-4D30-82B5-1CEAFF971F4C.txt binds the keyboard icon and exact title. Original png/F0BEE718-57C0-4D87-988E-47BCEF41C29F.png was inspected: complete title remains clear; icon occupies the excluded leading area. No source UI defect or SDK cause is inferred from the extra character.

Official current Vision/Core Graphics documentation was retrieved through Context7 before implementation. The physical-crop hypothesis and deterministic orientation mapping still require actual package/native results. Compiler-backed tests are held until the current owned native producer closes; no candidate GREEN is claimed.


## Candidate static verification

The contract passed `./tools/openspec.sh validate fix-native-title-pixel-crop --strict` before behavior edits. The single shared nativePixelCrop helper and8 new deterministic test functions cover the observed actual-raster mismatch, asymmetric four-pose raw mapping, full captures, one excluded pixel, invalid/overflow/subpixel regions, invalid raster sizes, unsupported mirrored orientation and unchanged extra-bullet failure. These Swift tests have not been compiled or executed yet.

Scoped swift-format and hierarchical SwiftLint passed for all3 owned Swift files; git diff --check passed. Independent noncompiler edge arithmetic maps normalized103/571 through actual width570 to leading103 and width467. This verifies the expected numeric fixture only, not Swift execution or native OCR output. Compiler-backed tests remain held until the active B native4 producer and its owned cleanup close. No native GREEN, SDK attribution, font/pose change or weakened text equality is claimed.

## Executed shared regressions

On2026-10-21, `BUILD_GATE_TIMEOUT=10800 build-gate -- mise exec -- swift test --filter ShellTextReadingTests --jobs 4` first failed compilation because CGRect overloads made unqualified `.nan` ambiguous. This was a fixture compiler failure, not a behavior RED. Explicit `CGFloat.nan` and `CGFloat.infinity` keep the same invalid-input cases. The same command then exited0:31 tests in1 suite passed, including all new native-crop cases. Log: `.local-output/main-title-pixel-unit-typed.log`, SHA256 `e1960d9e4621514b3146720377d472074d04039b371fdbcd1d8d04dfac6cd49d`. Native chooser recognition and final composed gates remain open.

## Native positive result

On2026-10-21, the parent ran `BUILD_GATE_TIMEOUT=10800 build-gate -- mise exec -- python3 .local-output/add-search-current-main-preparation/ipad-menu-title-bound-current-settings/run.py ipad-menu-title`. The unchanged Russian largest chooser method passed in173.088s across its original light/dark and portrait/landscape loops. `.local-output/ipad-menu-title-bound-current-settings/outcome.json` (SHA256 `4da4bb9a99e4d4f071bec2c508cd4f3dad9bcc7fe05d496d2ccc48dc70f2747b`) retains the full result. Native and strict checks exited0 with exactly3 passed methods, no skipped tests, SDK warnings[] and0 matching own-AUT warning events. Original diagnostics and all3 attachment exports exited0. All source, toolchain, product and configuration guards and56 deep-signature checks passed. The owned13-inch M5 was deleted, its lease released and cleanup errors were empty. This does not close final composed source or semantic checks.

Parent review covered all4 original full-screen chooser captures and all4 derived Manual-title crops. The complete word remains visible, with the keyboard icon physically outside the measured title region. All8 recognition captures passed exact text and original canvas checks. Captured raw orientations included left (ImageIO8) and up (ImageIO1); raw126x570 became126x467 and raw570x126 became467x126 with no raster transform. The result establishes this recognition-input fix on the tested iPad profile; it does not establish an SDK defect or broader Settings audit acceptance.

## Current complete source check (2026-10-21)

`BUILD_GATE_TIMEOUT=10800 build-gate -- mise exec -- ./tools/check.sh` completed with terminal0. It ran3156 Python tests in198 workers with0 failed workers/import errors,2789 reported Swift tests across all8 package bundles, and production coverage94.05% (39215/41695), above the unchanged94.02% floor. Full strict specs, archived tasks, lint/format, project, security and color gates passed. Log: `.local-output/current-menu-title-search-source-check-20261021/check.log`, SHA256 `fd5512c0903dc35e16b8643fd0795ec81071b2bfa9b3bd0f6511d24c02d38f9d`. Source6565 inputs stayed equal to the frozen More preparation manifest871b7685… through that command.

The one-line, unsuccessful Settings page-sizing experiment was removed afterwards, restoring AppShell.swift exactly to HEAD. It is outside this fix. That earlier source result does not qualify Settings or financial routes. The current bounded source and semantic gates are recorded below; broader native and CI acceptance remain separate.

## Final bounded source and semantic gates (2026-10-21)

The current `BUILD_GATE_TIMEOUT=10800 build-gate -- mise exec -- ./tools/check.sh` closed0:3156 Python tests in198 workers,0 failed workers/import errors,2795 Swift tests across8 package bundles, and94.05% production coverage against the unchanged94.02% floor. Receipt `.local-output/current-native-bounded-source-gates-20261021/check-outcome.json`; check.log SHA256 `d177e728161345af8ea4c3c295bc69bd8039419fcade260b1aeef97e9eb0fbc2`.

The parent collected full analyze session64586 terminal0. Receipt in the same directory: `analysis-outcome.json`; analysis.log SHA256 `0a7cb97096585b2054c1f97660b9d2d9f196e25ef5c27224d0ea75ef1e156638`. Fresh compiler and full four-group semantic analysis covered all1473 first-party Swift files:1462iOS and11host, with0 violations. Both commands retained HEAD24477 and all6583 source entries unchanged; source-before.json SHA256 `18c663c821bddc556c35e738026a7231b09bc680f308c4c5e35b7990f6b8eebc`. These complete this bounded change's source/semantic tasks; they do not qualify broader composed/CI acceptance, Settings, other financial routes, active-empty-keyboard readability or spoken VoiceOver.
