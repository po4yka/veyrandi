# Native lifecycle fixture evidence

The original combined change, correct-adaptive-lifecycle-fixtures, was strictly validated before its fixture edits. This change separates its completed lifecycle work from the unresolved adaptive search case. The lifecycle sources are byte-identical to the tested composition.

At base df73a976, the six-case native run on dedicated iPhone 17 B02ABC36-F51E-4F69-B40C-E16CBC78DC94, iOS 27 build 24A434, compiled successfully. All three lifecycle methods passed: AppLifecycleTests/testShellSurvivesBackgroundResumeAndProcessRelaunch 85.156s, ShellPrivacyCoverTests/testRootPrivacyCoverInTheAppSwitcher 74.669s, and testSettingsPrivacyCoverInTheAppSwitcher 88.220s. The complete six-case command exited 65 because the separate largest-Russian adaptive search case failed; it is not credited here. Device shutdown exited 0 and its lease was released.

Artifacts remain in .local-output/native-inventory/adaptive-lifecycle-fixtures/.local-output/adaptive-lifecycle/{phone.xcresult,phone-summary.json,phone.log,composition.json,outcome.json}. Root inspected the actual saved-account relaunch image, shown root and Settings cards, and opaque hidden root and Settings covers. The covers contain no account name or amount. Original SwitcherImageInspection algorithms, OCR assertions, capture crops and privacy thresholds are unchanged.

Targeted strict SwiftLint, swift-format and diff checks passed before integration. Final composed source and compiler gates remain open. These three native passes do not establish adaptive iPad, provider, cloud or global native acceptance.

## Final check (2026-11-28)

Source: branch `claude/close-stalled-changes-bc2d49` at `1cb37ccc7`. Destination: dedicated
iPhone 17 `54BE9129-5CD3-4539-9E81-A63BF92CA2E2`, iOS 27.0 (24A434), Xcode 27.2 (27B52).
Logs are in `.local-output/close-stalled/`.

- `./tools/lint.sh`: exit 0.
- `build-gate -- ./tools/test-ios.sh e2e VeyrandiE2ETests/AppLifecycleTests VeyrandiE2ETests/ShellPrivacyCoverTests` (result `.local-output/tests-e2e-20261128T114728Z-95484.xcresult`): exit 0; 6 of 6 tests passed, no failures or skips. The three lifecycle methods of this change passed: `AppLifecycleTests/testShellSurvivesBackgroundResumeAndProcessRelaunch` (1 min 13 s), `ShellPrivacyCoverTests/testRootPrivacyCoverInTheAppSwitcher` (1 min 12 s) and `testSettingsPrivacyCoverInTheAppSwitcher` (1 min 26 s).

This change edits only UI test fixtures; no package test covers it. The SDK summary lists the shared `Modifying state during view update` runtime warning; this change has no runtime-warning requirement.
