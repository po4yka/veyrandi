# Evidence: add-spindle-app-icon

Date: 2026-12-06. Branch `claude/feat-spindle-app-icon-29db2d`, based on `origin/main` at `e91dbbb6e`. Working files are in `.local-output/icon-research/spindle/` of the main checkout (`SP` below); they are not committed. Each command ran in the worktree.

## Artwork

- Source of the drawing: the function `swell` of `.local-output/icon-research/new-abstract/sketch.py` (read only, aurora colours). `SP/build.py` reads its geometry (curve, 11 threads, spans, pitch, lit threads) and writes `App/VeyrandiSpindle.icon`. Values: `W=19 HEAD=.85 TAIL=190 FIN=140 FOUT=170 MFLOOR=.06 MFADE=.85`, scale 1.08 (the other values are the defaults of the script; see `design.md` for the table of changes against the sketch).
- Each thread is one smooth cubic path with a multi-stop linear gradient along the stroke; no polyline of short segments. The document has one group with the layers `01-threads-L`, `01-threads-D`, and `01-threads-mono`, glass off, no shadow.
- Exports with `ictool` (`SP/render.sh`): `"/Applications/Xcode.app/Contents/Applications/Icon Composer.app/Contents/Executables/ictool" App/VeyrandiSpindle.icon --export-image --output-file <out>.png --platform iOS --rendition <Default|Dark|ClearLight|ClearDark|TintedLight|TintedDark> --width <N> --height <N> --scale 1` for N = 1024, 180, 120, 87, 60, 40, 29. Result: 42 images in `SP/render-final/`, no `ictool` error.
- Sheet `SP/sheet-spindle.png` (script `SP/sheet.sh`): the picture that the owner chose from (`SP/owner-pick.jpg`), the six appearances at 180 px and at 60 px, and the spindle in a row of real iOS 27 icons (`.local-output/icon-research/shared/ios27-system-icons.png`) at 150 px and 60 px. Side-by-side crops of `owner-pick.jpg` and the renders: `SP/cmp-r3a.png`.
- Reading of the comparison (the author's own, one reader): the silhouette, the thread count, the curve, the colours, and the teal end are those of the picked drawing. The picked picture is a soft, enlarged image, so the 180 px and 60 px renders are sharper; the Default and Dark renders keep its fades and its merged teal cap. The Dark render is brighter than the dark tile of the picked picture, as the 1024 px card of the sketch is. No appearance needed a visible redraw; the single-colour layer keeps the drawing and changes only the fades (85 % length, floor opacity 0.06, lightness order 0.9, 0.62, 1.0). The sheet went to the owner with the status report; no question was asked.
- Not repeated for the production render: the blind evaluation by independent readers of 2026-12-06 (risks "leaf or feather" and "thin beside system icons"). On the sheet the mark is lighter than the filled system icons; this is the drawing that the owner chose.

## Checks

Logs are in `SP/checks/`. Each command ran in the worktree through `mise exec --` where a pinned tool is needed.

| Check | Command | Result |
| --- | --- | --- |
| OpenSpec | `./tools/openspec.sh validate add-spindle-app-icon --strict --no-interactive` | exit 0, "is valid" |
| Specs | `./tools/check-specs.sh` (`specs.log`) | exit 0; `--all` 60 items, `--archived` 340 items, 0 blocking issues |
| Lint | `./tools/lint.sh` (`lint.log`): SwiftLint strict, comment check, rule check, swift-format strict | exit 0 |
| Repository rules | `python3 -m unittest tools.tests.test_repository_rules` (`rules.log`), includes `app-icon-set` | 8 tests, OK |
| Project | `python3 tools/verify-project.py --write`, then `python3 tools/verify-project.py` (`project.log`) | exit 0, "Xcode project matches project.yml." |
| Whitespace | `git diff --check` | exit 0 |
| Package tests | `swift test --jobs 4 --experimental-maximum-parallelization-width 4 --enable-code-coverage -Xswiftc -Xllvm -Xswiftc -instrprof-atomic-counter-update-all -Xswiftc -warnings-as-errors --filter NativeAppIconSession` (`swift-test.log`) | exit 0; `NativeAppIconSessionTests`: 5 tests passed, with warnings as errors |
| iOS build | `./tools/build.sh` (`ios-build.log`) | The first run failed with `No space left on device` in `lipo` (disk full; I deleted my own `.build`). The second run: exit 0. The built `Info.plist` lists `VeyrandiCoinPlain` and `VeyrandiSpindle` under `CFBundleAlternateIcons` for iPhone and iPad, and `VeyrandiCoin` as the primary icon |
| UI test | `./tools/test-ios.sh ui VeyrandiUITests/NativePreferenceRestartTests/testAppIconChoiceChangesTheIconAndSurvivesRestart` (`ui-test.log`) | exit 0; "Verified ui xcresult: 1/1 tests passed." The test selects no sign, then the spindle, restarts the app, expects the spindle mark, then selects the dollar sign. It ran on the dedicated Simulator A0632AC0 that the script chose, and not on the Simulator below |

The coverage margin: the production change in Swift is one `case`, one `switch` arm in each of two places (`NativeAppIcon.swift`, `NativeAppearanceSettings.swift`); the unit tests execute the arm of `alternateName`. The arms of the Settings view are not in a package test target. The package coverage floor was not measured here (a complete `./tools/check.sh` was not run).

## Home Screen observation

Simulator `iPhone 17 iOS 27.0 spindle-icon` (`33324A53-1659-40C6-A9B2-248CF47F768E`, iOS 27.0), created for this task because the existing Simulators belong to other sessions and the task changes system appearance settings. The build of the checks above was installed with `simctl install` and started; the screens were operated with AXe (`axe tap`, `axe swipe`, `axe describe-ui --agent`).

- Settings, Appearance, App icon: three rows (Dollar sign with the mark, No sign, Spindle) with previews: `SP/home/settings-before.png`. After a tap on Spindle the system alert "You have changed the icon for Veyrandi" shows the spindle: `SP/home/settings-system-alert.png`.
- Home Screen after the change, with the icon style set in "Customize" and the wallpaper of the Simulator: Default (system appearance light), Dark, Clear light, Clear dark, Tinted light, Tinted dark: `SP/home/home-appearances.png`; the full screens are `SP/home/home-*.png`. In each appearance the Home Screen shows the spindle, with a complete bundle and a visible lit end. Tinted: the tint colour was teal in the captured pair (a neutral grey tint pair is `home-tinted-*-neutral.png`).
- Not observed: a physical iPhone, a signed build, other wallpapers or tint colours than those named, the icon on iPad or on a Home Screen with a widget stack, the state after a Simulator restart, and the Mac application (it keeps the primary icon and was not built). The VoiceOver text of the new row was not read with VoiceOver; it uses the same code as the two other rows.
- After the captures the Simulator was set back to the Default icon style and the light system appearance. The app icon that it shows is the dollar-sign icon (the UI test ended on it).
