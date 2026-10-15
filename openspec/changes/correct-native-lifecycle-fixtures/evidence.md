# Native lifecycle fixture evidence

The original combined change, correct-adaptive-lifecycle-fixtures, was strictly validated before its fixture edits. This change separates its completed lifecycle work from the unresolved adaptive search case. The lifecycle sources are byte-identical to the tested composition.

At base df73a976, the six-case native run on dedicated iPhone 17 B02ABC36-F51E-4F69-B40C-E16CBC78DC94, iOS 27 build 24A434, compiled successfully. All three lifecycle methods passed: AppLifecycleTests/testShellSurvivesBackgroundResumeAndProcessRelaunch 85.156s, ShellPrivacyCoverTests/testRootPrivacyCoverInTheAppSwitcher 74.669s, and testSettingsPrivacyCoverInTheAppSwitcher 88.220s. The complete six-case command exited 65 because the separate largest-Russian adaptive search case failed; it is not credited here. Device shutdown exited 0 and its lease was released.

Artifacts remain in .local-output/native-inventory/adaptive-lifecycle-fixtures/.local-output/adaptive-lifecycle/{phone.xcresult,phone-summary.json,phone.log,composition.json,outcome.json}. Root inspected the actual saved-account relaunch image, shown root and Settings cards, and opaque hidden root and Settings covers. The covers contain no account name or amount. Original SwitcherImageInspection algorithms, OCR assertions, capture crops and privacy thresholds are unchanged.

Targeted strict SwiftLint, swift-format and diff checks passed before integration. Final composed source and compiler gates remain open. These three native passes do not establish adaptive iPad, provider, cloud or global native acceptance.
