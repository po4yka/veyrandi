## Checks

All checks ran on 2026-12-05. The checks of this list ran on the tree of commit `37a009a0e`, which is this change on `origin/main` at `879f85a70`. The checks after the merge of `origin/main` at `a44990ad7` are in their own list below. The files are in `.local-output/app-icon-choice/`.

- `./tools/openspec.sh validate add-app-icon-choice --strict --no-interactive`: "Change 'add-app-icon-choice' is valid", exit 0.
- `mise exec -- python3 tools/verify-project.py`: "Xcode project matches project.yml.", exit 0.
- `ictool App/<document>.icon --export-image --platform iOS --rendition <Default|Dark|ClearLight|ClearDark|TintedLight|TintedDark> --width 1024 --height 1024 --scale 1` for `VeyrandiCoin` and `VeyrandiCoinPlain`: exit 0 for each of the twelve exports. The plain coin has the coin and the threads and no sign in each of the six. Sheet: `exports-sheet.png`.
- iOS Simulator build (`build-gate -- ./tools/build.sh`): passed. This build ran before the last fixes of the Swift code; the UI test run below built the final tree. The `Info.plist` of the built bundle has `CFBundlePrimaryIcon` with the name `VeyrandiCoin` and `CFBundleAlternateIcons` with the one name `VeyrandiCoinPlain`. `xcrun assetutil --info Assets.car` lists the icon stack of each of the two names in the light, the dark, and the tintable appearance (`assets.json`).
- `./tools/test-ios.sh ui VeyrandiUITests/NativePreferenceRestartTests/testAppIconChoiceChangesTheIconAndSurvivesRestart`: 1 of 1 test passed on the dedicated Simulator (iPhone 17, iOS 27.0). Log: `ui-test.log`; result bundle `tests-ui-20261205T170547Z-30605.xcresult`.
- `python3 -m unittest tools.tests.test_repository_rules`: 8 tests, OK. The rule `app-icon-set` gives a finding when the setting is absent, when the Mac target also names the icon, and when the icon document is absent; it gives no finding on this tree.
- `python3 tools/screen_text_lint.py --check`: exit 0. `./tools/lint.sh`: exit 0 (`lint.log`).
- `git diff --check`: no output.
- `./tools/check.sh`: exit 1 (`check.log`). Each step before the package tests passed. In the package tests, each target passed but `VeyrandiCardTests`: `NativeAppIconSessionTests` passed, and the test runs of 935, 607, 139, 768, 1961, 12, and 1853 tests passed. `VeyrandiCardTests` failed with 14 issues in `DifferenceCardRenderTests` and `DifferenceLifeTimeTests`; each issue is the Vision error `e5rtError("e5rt_execution_stream_operation_create_precompiled_compute_operation_with_options call failed", 13)`. A second run of only these two suites with the same flags at a load average of 12 gave the same 14 issues (`card-rerun.log`, exit 1). This change does not touch `Sources/VeyrandiCard` or its tests, and `openspec/changes/adapt-iphone-duo/evidence.md` and `openspec/changes/fix-host-card-text-recognition/` record the same error on this host. Because the tests failed, the script did not reach its coverage step.

## Checks after the merge of `origin/main`

The merge commit `f2e8dad47` joins commit `37a009a0e` with `origin/main` at `a44990ad7`. Git merged `project.yml`, the generated project, and the String Catalog with no conflict.

- `mise exec -- python3 tools/verify-project.py`: "Xcode project matches project.yml.", exit 0.
- `./tools/openspec.sh validate add-app-icon-choice --strict --no-interactive`: valid, exit 0. `./tools/check-specs.sh`: exit 0, 61 items and 338 archived items, 0 blocking issues (`specs-merged.log`).
- `python3 -m unittest tools.tests.test_repository_rules`: 8 tests, OK. `python3 tools/screen_text_lint.py --check`: exit 0. `./tools/lint.sh`: exit 0 (`lint-merged.log`).
- `swift test` with the flags of `tools/check.sh` (`-warnings-as-errors`, code coverage) and `--filter NativeAppIconSessionTests`: the package and each test target built ("Build complete!"), and 5 of 5 tests passed, exit 0 (`icon-tests-merged.log`). The four strings of this change have their English and Russian text in the merged String Catalog.

## Checks on `main` after the merge of this change

Pull request 86 merged this change as commit `5aff9622e`. Apple CI run 47549715451 ran the source job on that commit.

- Each step before the coverage floor passed, the package tests included. The floor step failed: "production line coverage 95.53% (91504/95784 lines) is below the floor 95.75%".
- The package coverage reports of run 47545531056 (`a44990ad7`, before the merge) and of run 47549715451 differ by file as follows. `VeyrandiUI/Preferences/NativeAppIcon.swift`: 30 lines, 30 covered. `NativeAppearanceSettings.swift` compiles for iOS only and is not in the package report. `VeyrandiIntegrations/Sync/CloudKitSyncTransport+Records.swift`: 285 lines, 18 covered; pull request 85 made this file from a part of `CloudKitSyncTransport.swift`, which the floor file excludes as a CloudKit adapter. The other changed files are sync files of pull request 85.
- Commit `a24e4a760` (pull request 94) names the new file in `config/coverage-floor.json`. With that list the report of run 47549715451 gives 95.80% (91486/95499) and the report of run 47545531056 gives 95.84% (91046/94997).
- The source job of pull request 94, Apple CI run 47619497112 on commit `792358c7a` (this change on `main` at `b714f9260`, with the floor list and three more tests of the sync care session): passed. It runs the checks of `./tools/check.sh` on a hosted runner; each source check and each package test passed, and the floor step printed "Production line coverage 95.77% (92087/96152 lines) meets the floor 95.75%." This run is the evidence of task 1.8.

## Simulator observation

Simulator "iPhone 17 iOS 27.0 app-icon" (iOS 27.0), the build of the UI test run above, operated by hand through the Simulator controls.

- New installation, light Home Screen: the icon is the coin with the dollar sign (`home-light-dollar.png`).
- Appearance settings list "Dollar sign" with the mark and "No sign", each with its preview (`sim-settings-dollar-selected.png`).
- A tap on "No sign": the system alert shows the coin with no sign (`sim-system-alert-no-sign.png`); after "OK" the mark is on "No sign" (`sim-settings-no-sign-selected.png`); the light Home Screen shows the coin with no sign (`home-light-no-sign.png`).
- Dark icons selected in the Home Screen customization: the Home Screen shows the dark coin with no sign (`home-dark-no-sign.png`).
- The application closed in the application switcher and started again from the Home Screen: "No sign" has the mark (`sim-settings-after-restart-dark-no-sign.png`).
- A tap on "Dollar sign": the system alert shows the dark coin with the sign; the mark moves (`sim-settings-dark-dollar-selected.png`); the dark Home Screen shows the dark coin with the dollar sign (`home-dark-dollar.png`).
- One sheet of the four Home Screen states: `home-screen-sheet.png`.

## Scenarios

- "Install the application", "Inspect the installed artwork", "Inspect the alternate artwork", "Inspect the installed icons": the `ictool` exports, the `Info.plist` and the asset list of the built bundle, and the first Home Screen capture.
- "Customize the Home Screen": the twelve `ictool` exports, and the light and the dark Home Screen captures. The Home Screen observation of the archived change `install-glass-coin-app-icon` shows the primary icon in one clear and one tinted appearance. See Gaps for the alternate icon.
- "Select the alternate icon", "Return to the primary icon": the UI test with the real system API, and the Simulator observation.
- "Start the application again": the UI test (terminate, launch, the mark is on "No sign"), the Simulator observation, and the unit test `startShowsTheIconOfTheSystem`.
- "The system refuses the change": the unit test `refusedChangeKeepsTheIconOfTheSystem` (the mark stays, the failure state is set, a new selection clears it). No run showed the failure text on a screen; see Gaps.
- "The system does not allow a change": `App/NativeAppIconComposition.swift` gives no session when `supportsAlternateIcons` is false, and the view shows the group only with a session. No run had this state; see Gaps.

## Reviews

A design review (`design-reviewer`) and a static patch review (`reviewer`) read the patch before the last fixes. Neither found a blocking defect. These findings changed the code:

- An icon name that the list does not have marked "Dollar sign", and a tap on that row sent no request. The session now has no icon for such a name, and each row sends its request (`unknownIconOfTheSystemGivesWayToASelection`).
- The failure text stayed after the person left the page or tapped the current icon. Each selection now clears it at its start.
- VoiceOver read the checkmark image and did not announce the failure. The checkmark is hidden from assistive technology (the row keeps the selected trait), and the failure posts an announcement.
- The UI test found the alert button by the English text "OK". It now takes the first button of the alert.

These findings did not change the code:

- The previews stay light when the application is dark. This is the trade-off in `design.md`; `sim-settings-after-restart-dark-no-sign.png` shows it.
- The UI test does not put the primary icon back when it fails after the change. The next run of the test puts it back.
- The rule `app-icon-set` reads `project.yml` by line. It does not read `xcconfig` files, and its one bad sample covers one of its conditions.

## Gaps

- No complete `./tools/check.sh` passed on this host, because of the Vision error in `VeyrandiCardTests`. The hosted source job of pull request 94 is the evidence of task 1.8. The package report does not measure the icon rows of `NativeAppearanceSettings.swift`, which compiles for iOS only; the UI test and the Simulator observation cover them.
- After the merge of `origin/main`, no iOS application build, no UI test, and no complete `./tools/check.sh` ran. The checks of the merged tree are in their list above.
- The alternate icon has `ictool` exports only for the clear and the tinted appearance; no Home Screen capture.
- No run on a physical device.
- The failure text, the VoiceOver announcement, Russian text, and larger text sizes were not rendered or operated.
- The state where the system allows no alternate icon has no test.
- The files of `.local-output/app-icon-choice/` were in the worktree of the merged branch, which is removed.
- The archive of this change corrects the `Purpose` line of `openspec/specs/application-icon/spec.md` by hand, because a delta cannot change it. The change `install-glass-coin-app-icon` on the same capability is archived first.
