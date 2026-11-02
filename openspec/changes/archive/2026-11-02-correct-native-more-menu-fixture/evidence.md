## Observed RED

Main 18027b1b, hosted run 39482273595 attempt 1 UI2: ShellPrivacyTests/testMoreMenuHoldsOnlyHideAmountsOnEveryRoot failed in 29.677 seconds at line 123: two cells instead of one on Overview. The retained summary is .local-output/main-18027-ci-terminal/failures/ios-failed-test-diagnostics-39482273595-1-ui-2/tests-ui-2-6be211a3-470e-4648-aa6e-e2315f21e2cc-summary.json. This lane also retains one Invalid frame dimension warning; it is not attributed to this method by the aggregate summary.

MoreMenu.swift exposes Customize Overview on Overview; root-screens.handoff.md, More table, requires that command. The exported PNG/TXT attachments for this failed selector cover setup only. No failing-menu pixels or AX are claimed. No production behavior is changed; the hosted fixture failure supplies the public RED. Current corrected native results and composed checks remain pending.

## Fixture implementation

Strict validation passed before the test edit. The existing selector now checks exact cell counts, order, unique IDs and complete labels: Overview has Hide amounts then Customize Overview; other roots have only Hide amounts. Existing first-item privacy and dismissal checks remain.

Observed scoped commands, all exit 0: mise exec -- xcrun swift-format lint --strict UITests/ShellPrivacyTests.swift UITests/ShellUITestSupport.swift; mise exec -- swiftlint lint --strict --quiet --no-cache UITests/ShellPrivacyTests.swift UITests/ShellUITestSupport.swift; git diff --check. These are static checks, not native GREEN. Current native inventory and privacy-choice journeys, compiler/composed checks and aggregate acceptance remain open.

## Current native results

The original all-root inventory method passed in82.118s, checking exact ordered commands on all5 roots. The separate unchanged privacy-choice journey remains to be run; task1.3 remains open. Result: `.local-output/ipad-menu-title-bound-current-settings/outcome.json` (SHA256 `4da4bb9a99e4d4f071bec2c508cd4f3dad9bcc7fe05d496d2ccc48dc70f2747b`). Native and strict checks exited0 with exactly3 passed methods, no skipped tests, SDK warnings[] and0 matching own-AUT warning events. Original diagnostics and all3 attachment exports exited0. All source, toolchain, product and configuration guards and56 deep-signature checks passed. The owned13-inch M5 was deleted, its lease released and cleanup errors were empty. This does not close final composed source or semantic checks.

## Current complete source check (2026-10-21)

`BUILD_GATE_TIMEOUT=10800 build-gate -- mise exec -- ./tools/check.sh` completed with terminal0. It ran3156 Python tests in198 workers with0 failed workers/import errors,2789 reported Swift tests across all8 package bundles, and production coverage94.05% (39215/41695), above the unchanged94.02% floor. Full strict specs, archived tasks, lint/format, project, security and color gates passed. Log: `.local-output/current-menu-title-search-source-check-20261021/check.log`, SHA256 `fd5512c0903dc35e16b8643fd0795ec81071b2bfa9b3bd0f6511d24c02d38f9d`. Source6565 inputs stayed equal to the frozen More preparation manifest871b7685… through that command.

The one-line, unsuccessful Settings page-sizing experiment was removed afterwards, restoring AppShell.swift exactly to HEAD. It is outside this fix. Final full semantic analysis and remaining named native checks are still open; this source result does not qualify Settings or financial routes.

## Complete current privacy-choice regression (2026-10-21)

The parent ran `BUILD_GATE_TIMEOUT=10800 build-gate -- mise exec -- python3 .local-output/more-privacy-choice-current-preparation/run.py more-choice`. The unchanged `ShellPrivacyTests/testChoosingHideAmountsInMoreClosesTheMenuAndFlipsTheItemOnEveryRoot` passed in 137.488 seconds on an owned 13-inch M5, iOS 27.0/24A434, Xcode 27.1/27A9275. Both the original method and native-command limits remained 600 seconds. All five roots alternated the original Hide/Show labels and symbols, every choice closed the menu, and the final Show amounts menu was dismissed on every root.

Receipt `.local-output/more-privacy-choice-current/outcome.json`, SHA256 `4f2636d3cbf6ac74b7ac9aa9fd140d1e2beb56ddd9ca3bd93f1df9d6a011a4e4`: coordinator, native and strict exits 0, exactly one pass, no skips or failures, runtime warnings [], own-AUT matching warning events 0. The normal signed build passed in 83.264 seconds, full eleven-target discovery passed, diagnostic and attachment exports passed, and all source, toolchain, product, configuration and 56 deep-signature checks passed. The owned Simulator was deleted, its lease released and cleanup errors were empty. Frozen Main source: 6565 inputs, SHA256 `4255925c156ab2bea7028ce06bea3f9f0160ce77eb2f661c198874798b6d8f21`, at HEAD `b64712b1b6e16ca01afc96a1a90adc6fe66ce2d1`. Settings used its original sheet; the unsuccessful page-sizing candidate was absent.

The parent inspected all five original pre-dismissal screenshots and corresponding full hierarchies/geometry. Overview kept Show amounts followed by Customize Overview; the other roots kept only Show amounts. Each single outside point at x631.75 or x632.25, y688 lay outside the complete collection and every command, and the original ten-second disappearance assertion passed. Products SHA256 `76c349b59498d25abe087bfa707469e24adab604b430cdf366a21a6aa9c03f3f` and xctestrun SHA256 `912b683b0c40fee4daecac86f71b19a645c661f3ac6fd09b709c2204ef4caed1` stayed equal through the run.

The previously recorded full source check covers the identical fixture edits. These test-only fixes add no import, compiler setting, concurrency, module or graph change; the source check, current signed test build and relevant native regressions cover their bounded acceptance under docs/testing.md. The separate OCR/API semantic check, Settings accessibility finding and financial runtime-warning qualifications remain open. These results do not establish aggregate application acceptance.

## Archive note (2026-11-02)

- The red selector `ShellPrivacyTests/testMoreMenuHoldsOnlyHideAmountsOnEveryRoot`
  was renamed in this change to
  `testMoreMenuKeepsPrivacyFirstAndOnlyOverviewAddsCustomization` (commit `24477adb`).
