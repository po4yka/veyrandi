# Icons in the app and the production pipeline

This section describes what the repository holds for app icons, how the app chooses an icon at run time, which steps add or change an icon, and which checks prove the change. For the owner rules, read [Owner rules in force](owner-rules.md). For the Apple rules and the format of `icon.json`, read [Apple rules, Icon Composer and the renderer](icon-composer.md). For the way to draw a layer, read [Drawing technique](technique.md). For the way to compare and judge a round, read [Working method](method.md).

Kinds of statement in this section: a rule or fact of the repository (checked against the files on 2026-12-06), a tool fact, an owner decision (quoted), and an inference of the coordinator (marked as such). Research artefacts under `.local-output/icon-research` are local files outside Git. They can be absent. This section names them but does not depend on them.

## The icons

| Icon | Document | Enum case | Preview image set | Role |
| --- | --- | --- | --- | --- |
| Coin behind glass | `App/VeyrandiCoinBars.icon` | `coinBars` | `AppIconCoinBars` | Primary icon since 2026-12-23. A new installation shows it. The Mac app has this icon only. A round coin with no sign behind three clear glass bars. |
| Spindle | `App/VeyrandiSpindle.icon` | `spindle` | `AppIconSpindle` | Alternate icon. Eleven fine threads that spread and gather again. No glass body. |

- Glass coin (dollar sign) and Plain coin (no sign): not in the app since 2026-12-23. The owner said: "Удали иконки Dollar Sign и No Sign". The commit `164ef65ad` of `main` holds the two documents. For their rounds, see [History of the primary icon](history-primary.md).
- Spindle: the owner picked the sketch no. 6 on 2026-12-06 and said: "Мне нравится этот концепт и реализация. Заведи sub-session для её доведения до продовой реализации." (I like this concept and its realization; start a sub-session to bring it to production.) The owner sent the image of the sketch in its colour treatment (violet and azure threads, teal lit end). The image is kept locally as `spindle/owner-pick.jpg` in the research folder. The coordinator matched it to `new-abstract/sk/swell-LA.svg` and `swell-DA.svg` (the function `swell` of `new-abstract/sketch.py`), which is candidate C08 of the blind evaluation of 2026-12-06. This is an inference of the coordinator. The message is about the Spindle and not about the lens. Just before it, the coordinator had advised a hybrid named "Гребень сквозь стекло" (crest through glass), and the owner picked the Spindle drawing instead. The reasons of the owner are not recorded. The flat lens of the time session (build 8, `new-time/lens.icon`) is a candidate in reserve only: it was handed over, the owner never requested it, and it is not installed. The rules about colour variants and the lit end are in [Owner rules in force](owner-rules.md).
- The decision to offer the Spindle as a third selectable icon, with nothing replaced, is the default of the coordinating session. The decision log of 2026-12-06 says so. Only the pick of the drawing is an owner decision. The name Spindle, the row order in Settings and the structure "third selectable icon, nothing replaced" are defaults of the coordinating session. Do not cite them as an owner ruling.
- Coin behind glass: the owner selected it on 2026-12-23 ("Доводи 3Г и 4Г", then "Сделай 3Г основной"). The mark is a rendered picture and not a set of SVG layers; see "Rendered glass" in [Drawing technique](technique.md). The renderer and its source are in the local folder `.local-output/icon-research/rendered-glass/final/source` only, so a clean checkout cannot draw the pictures again.
- Row order in Settings: coin behind glass, spindle. The primary icon is first. This order and the row name "Coin behind glass" are defaults of the session.

## File map

| Path | What it holds |
| --- | --- |
| `App/VeyrandiCoinBars.icon`, `App/VeyrandiSpindle.icon` | The two documents. Each has `icon.json` and `Assets/`. The primary icon has three PNG pictures of 1024 px; the Spindle has SVG layers. |
| `project.yml` | The Mac target (`VeyrandiMac`) sets `ASSETCATALOG_COMPILER_APPICON_NAME: VeyrandiCoinBars$(VEYRANDI_ICON_VARIANT)` and lists `App/VeyrandiCoinBars.icon` and its three build variants as sources. The iOS target (`Veyrandi`) sets the same icon name and `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES: VeyrandiSpindle`. |
| `Veyrandi.xcodeproj` | Generated. Run `mise exec -- python3 tools/verify-project.py --write` after a change to `project.yml`. |
| `tools/ci-source.py` | The Mac source list names `App/VeyrandiCoinBars.icon` and its build variants. A new primary icon name needs a change here. The alternate icons are not in this list because the Mac app has none. |
| `Sources/VeyrandiUI/Preferences/NativeAppIcon.swift` | Enum `NativeAppIcon` (`alternateName`, `previewName`), protocol `NativeAppIconSystem`, and `NativeAppIconSession`. |
| `Sources/VeyrandiUI/Preferences/NativeAppearanceSettings.swift` | The icon section and the icon rows of Appearance settings. A private extension of `NativeAppIcon` gives each row its name key (`Coin behind glass`, `Spindle`). This file is iOS only. |
| `App/NativeAppIconComposition.swift` | Wraps `UIApplication` behind `NativeAppIconSystem`. Gives no session when `supportsAlternateIcons` is false. |
| `App/NativeAppView.swift` | Puts the session in the environment (`nativeAppIconSession`). |
| `Sources/VeyrandiUI/Resources/AppIcons.xcassets` | The preview image sets `AppIconCoinBars` and `AppIconSpindle`. Each set holds `<Name>@2x.png`, `<Name>@3x.png` and `Contents.json`. |
| `Sources/VeyrandiUI/Resources/Localizable.xcstrings` | The English and Russian strings of the row names and of the failure text `The app icon did not change. Try again.` The Russian name of the Spindle is "Веретено". |
| `Tests/VeyrandiShellTests/NativeAppIconSessionTests.swift` | Six Swift Testing tests of the session (see [Checks](#checks)). |
| `UITests/NativePreferenceRestartTests.swift` | The UI test `testAppIconChoiceChangesTheIconAndSurvivesRestart`. |
| `tools/tests/test_repository_rules.py` | The rule `app-icon-set` (function `app_icon_set`) and its tests. |
| `docs/rules.md` | The row of the rule `app-icon-set`. |
| `docs/specs/application-icon.md` | The contract (see [The contract](#the-contract)). |
| Git history | The earlier changes of the icon work (see [Flow for an icon change](#flow-for-an-icon-change)). |
| `docs/design/spec/03-information-architecture.md`, `docs/design/spec/12-setup-spaces-and-privacy.md`, `docs/design/decision-log.md`, `docs/features/experience/f-080-appearance-options.md` | Documents that state the owner decisions about icons. |

Facts about the coin and Spindle documents, read from the files on 2026-12-06. `VeyrandiCoinBars.icon` has the field, the platform list and the opacity pattern of the Spindle document, one group (`01-mark`), and PNG pictures in place of SVG layers:

- `VeyrandiSpindle.icon/icon.json` is 1984 bytes. It has one group, `01-threads`, with the layers `01-threads-mono`, `01-threads-D` and `01-threads-L`. All three have `glass` false. Shadow is none. Specular is off. Each SVG is 26233 bytes and holds 11 paths.
- Both documents have `supported-platforms` `{"squares": ["iOS"]}`, and a `fill-specializations` list with the default entry first and a `dark` entry second. This list is the tested rule and the production form. The pairing of `fill` with a dark-only specialization (2026-12-04) is ignored by the engine; see [Apple rules, Icon Composer and the renderer](icon-composer.md). Each document has a field with a light and a dark linear gradient; the values of the Coin behind glass differ a little from those of the Spindle. The field is a document fill, not a layer.
- Appearance switching uses `opacity-specializations` on each layer, not separate documents. The `-L` layer has opacity 1 by default and 0 for `dark` and `tinted`. The `-D` layer has 0, 1, 0. The `-mono` layer has 0, 0, 1. The Spindle document uses the same pattern.
- The Mac target uses `VeyrandiCoinBars` although `supported-platforms` lists iOS only. The Mac build produced `Veyrandi.app/Contents/Resources/VeyrandiCoinBars.icns` and `ictool` renders the document with `--platform macOS` with no error. Nobody inspected a Mac appearance other than the default one.

## The contract

The contract is [docs/specs/application-icon.md](../../specs/application-icon.md). The Purpose line reads "the primary Veyrandi app icon, its alternate icons, and the choice between them". These requirements bind each icon change:

| Requirement | What it demands |
| --- | --- |
| Selected primary icon | One primary icon that the owner selected. The subject is free. One recognizable identity in each appearance. No alternate icon other than the icons that the spec names. A new installation shows the primary icon with no placeholder. |
| Native icon appearances | Native Default, Dark, Clear Light, Clear Dark, Tinted Light and Tinted Dark for the primary icon and each alternate icon. No cut and no extra highlight from a layer boundary across a continuous shape. |
| Readable tonal and optical hierarchy | Recognizable silhouettes at small sizes. Optical placement is checked at small sizes and stays consistent across appearances. |
| Traceable system appearance acceptance | A system capture states runtime, device, wallpaper, tint, brightness and size where they apply. A real system surface and a static export stay apart. Physical acceptance is claimed only for a connected signed iPhone that someone inspected. |
| Coin behind glass artwork | One round coin with a narrow raised rim and no sign, behind three clear glass bars at its right side. Each bar refracts the coin and shows the same slice. Blue on the light field, near white on the dark field. One group with a light, a dark and a monochrome picture. |
| Installed icons | A new installation shows the primary icon. The iPhone and iPad app holds one alternate icon, the spindle. The Mac app has the primary icon only. The built iOS bundle holds each icon in the light, the dark and the tintable appearance. |
| Icon choice in Settings | Appearance settings list each icon with a preview and a name. They mark the icon that the system shows. The mark follows the system, not a stored preference. The mark is also exposed to assistive technology. A refusal keeps the mark on the system icon and states that the app icon did not change. When the system does not allow a change, Settings show no choice. |
| Spindle icon | A bundle of "about ten" fine threads that spreads in the middle and gathers again, on the system field. No glass body and no other element. One thread group with light, dark and monochrome drawing. Three lit threads at the upper right end in a small teal head. Outer threads are violet and inner threads are azure. The bundle has the same extent in the Tinted appearances. A comparison at 180 px and 60 px with the owner-picked picture shows the same silhouette, thread count, curve, colours and teal end. The permitted differences are thread weight, fade length and softness, lit-end size and form, and optical centring and scale. |

- Conflict in counts. The spec says "about ten" threads. The design, the evidence and the files show 11 threads (11 paths in each Spindle SVG, 11 paths in each coin threads SVG). Treat 11 as the real count and "about ten" as the contract wording. The owner accepted the drawing as shown, so its look is the contract. The owner decision of 2026-12-05 "Средний: 10–12 нитей" (middle: 10 to 12 threads, 11 to 13 px wide on the 1024 px canvas, pitch 24 to 28 px) is for the coin icons. On 2026-12-06 the owner answered "Да, 6–7 нитей" (yes, 6 to 7 threads) for the through-glass direction only. The advice of the judges, 3 to 5 thick threads, was never adopted by the owner. A count of 3 to 4 threads for the lens is a report of the time session and not an owner decision. See [Owner rules in force](owner-rules.md).
- The requirement "Native icon appearances" asks for the Clear appearances. The observed `ictool` renders of the production documents show the monochrome layer in Clear. The mechanism is not documented, so render and look; see [Apple rules, Icon Composer and the renderer](icon-composer.md).
- The requirements "Selected primary icon" and "Traceable system appearance acceptance" still hold the Norn-era scenarios about physical-device review of 2026-10-20 and about tinted "coins, ribbon, and textile". The Norn-only requirements on skin, textile, neckline, hair and braid were removed on 2026-12-05 because no document held those parts and no check could observe them. This is a repository fact. The remaining Norn wording in the scenarios is an observation of this review and is not a rule for the coin icons.

## Runtime design of the icon choice

The system holds the selection. The app stores no preference.

1. `NativeAppIconSession` is `@MainActor` and `@Observable`. It reads `UIApplication.alternateIconName` through `NativeAppIconSystem` at start and after each attempt.
2. `NativeAppIcon.alternateName` maps `coinBars` to `nil` and `spindle` to `VeyrandiSpindle`. The session finds the icon whose `alternateName` equals the system name. An unknown system name gives `icon` nil. No row has the mark, and each row still sends its request.
3. `select(_:)` ignores a call while a change runs (`isChanging`). It clears `failed`. It sends no request when the icon is already the system icon. Else it calls `setAlternateIconName` and sets `failed` on an error. Then it reads the system name again.
4. The system shows its own confirmation alert. The app adds no confirmation.
5. `NativeAppIconComposition.shared` is nil when `UIApplication.shared.supportsAlternateIcons` is false. Then the environment holds no session and Appearance settings show no icon section.
6. A row shows the preview image (`previewName`, hidden from VoiceOver), the name, and a checkmark image (hidden from VoiceOver) for the selected icon. The row has the selected trait. A failure shows the text "The app icon did not change. Try again." with the identifier `native.settings.appIconFailure` and posts an accessibility announcement. The row identifiers are `native.settings.appIcon.coinBars`, `.dollarSign`, `.noSign` and `.spindle`.
7. The Mac app has no icon choice. The design of the icon choice states that AppKit has no API that changes the icon of an installed app, and that `NSApplication.applicationIconImage` changes the Dock icon only while the app runs. The design rejected it because it behaves in another way. The platform list of `UIApplication.setAlternateIconName` was not verified against Apple documentation for this guide. Whether the owner wants the Spindle in the Mac app is not decided. At present the answer is no.

Tool facts and traps that shaped this design:

- The app cannot read a compiled alternate icon at run time. `UIImage(named:)` with the icon name aborts the process with a UIKit assertion (reported in the design of the change `add-app-icon-choice`, which is archived). The bundle holds a loose fallback image only for the primary icon (`VeyrandiCoinBars60x60@2x.png`), and has no `CFBundleIconFiles` entry for an alternate icon. For this reason the preview images are separate image sets, a second copy of the artwork.
- The project uses `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES` with an explicit name list. It does not use `ASSETCATALOG_COMPILER_INCLUDE_ALL_APPICON_ASSETS`. An explicit list lets a rule check the exact set. Xcode writes `CFBundleAlternateIcons` from the setting. The document name is the name that the system uses for the alternate icon.
- The row preview is always the Default (light) rendition. It does not follow Dark, Clear, Tinted or the dark mode of the app. This is an accepted trade-off. The row identifies the icon, and the Home Screen shows the final rendering.
- Design review of the choice found four faults that were fixed: an unknown system icon name had marked "Dollar sign" and the tap sent no request (now `icon` is nil; test `unknownIconOfTheSystemGivesWayToASelection`); the failure text stayed after the person left the page (each selection clears it); VoiceOver read the checkmark image and missed the failure (the checkmark is hidden, the row has the selected trait, and a failure posts an announcement); the UI test found the alert button by the English text "OK" (it now uses the first alert button).

## Procedure: add an alternate icon

Use this procedure for a new alternate icon. The Spindle change followed it. The app is not published, so write no migration and no compatibility code. Name the new icon `<Name>` below (for example `VeyrandiSpindle`).

1. Update `docs/specs/application-icon.md` for the icon (see [Flow for an icon change](#flow-for-an-icon-change)). Record the owner decision in the pull request description with the owner words verbatim.
2. Create the document `App/<Name>.icon` with `icon.json` and the SVG layers in `Assets/`. Follow [Apple rules, Icon Composer and the renderer](icon-composer.md) and [Drawing technique](technique.md). Give each group light, dark and mono layers.
3. Export the six appearances at 1024, 180, 120, 87, 60, 40 and 29 px with `ictool` (see [Render command and preview image sets](#render-command-and-preview-image-sets)). Review the 42 images before you continue.
4. Add the name to `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES` of the iOS target in `project.yml`. Separate names with one space. Do not add it to the Mac target.
5. Run `mise exec -- python3 tools/verify-project.py --write`. Then run `mise exec -- python3 tools/verify-project.py`. Bare `PATH` can pick a Homebrew XcodeGen of the wrong version.
6. Add a case to `NativeAppIcon` in `NativeAppIcon.swift` with `alternateName` (the document name as a string literal) and `previewName`.
7. Add the case to the private extension of `NativeAppIcon` in `NativeAppearanceSettings.swift`. Use a new `LocalizedStringKey` for the row name.
8. Add the English and Russian strings of the row name to `Sources/VeyrandiUI/Resources/Localizable.xcstrings`. Run `python3 tools/screen_text_lint.py --check`.
9. Create the preview image set `Sources/VeyrandiUI/Resources/AppIcons.xcassets/<Preview>.imageset` with `Contents.json` that lists the `@2x` and `@3x` files. Copy `Contents.json` from an existing set. Export the Default rendition into it (see [Render command and preview image sets](#render-command-and-preview-image-sets)).
10. Extend `NativeAppIconSessionTests` with the new system name in `startShowsTheIconOfTheSystem`. The test `eachIconHasItsPreviewImageSet` checks the `Contents.json` of each case automatically.
11. Extend `testAppIconChoiceChangesTheIconAndSurvivesRestart` in `UITests/NativePreferenceRestartTests.swift` with the new icon identifier. The test selects one alternate icon; use a loop when there are more.
12. Update the documents of the owner decision: `docs/design/spec/03-information-architecture.md` (section "System surfaces"), `docs/design/spec/12-setup-spaces-and-privacy.md`, `docs/design/decision-log.md`, `docs/features/experience/f-080-appearance-options.md` (it gives the number of alternate icons), and item SE-32 of the change `implement-open-native-gaps` (Git history). Update the row of `app-icon-set` in `docs/rules.md` only when the rule changes.
13. Run the checks in [Checks](#checks). Capture the Home Screen (see [Home Screen capture on the Simulator](#home-screen-capture-on-the-simulator)).
14. Write the evidence in the pull request description.

The rule `app-icon-set` fails when a step is missing. It reads the names in the `alternateName` switch of `NativeAppIcon.swift`. These names must equal the names in the iOS target, and each needs `App/<name>.icon/icon.json`.

## Procedure: replace the art of an existing icon

Case A: the document name stays the same. Case B: the primary icon gets a new name.

Case A, art change with the same name:

1. Change the SVG layers and, if needed, `icon.json` of `App/<Name>.icon`. Keep the layer names and the opacity pattern of the appearances.
2. Export the six appearances at the size ladder again. Re-export the Default preview into the image set of the icon at 2x and 3x.
3. For the primary icon, draw the build variants again (see [Build variants of the primary icon](#build-variants-of-the-primary-icon)).
4. Run the checks. State in the evidence which icons changed. Nothing compares a preview image set with its document, so a forgotten preview stays wrong with no failure.

Case B, new primary icon with a new name:

1. Add `App/<New>.icon`. Remove the old document in the same commit, or keep it as an alternate icon: then add its name to the alternate list and to `alternateName`, and give the `nil` name to the new case.
2. Change `ASSETCATALOG_COMPILER_APPICON_NAME` in the iOS target and in the Mac target of `project.yml`. Change the Mac source entry `- path: App/<Old>.icon` too.
3. Change `tools/ci-source.py` and every message that names the old document.
4. Run `mise exec -- python3 tools/verify-project.py --write`, then `mise exec -- python3 tools/verify-project.py`.
5. Run `rg "<Old>"`. If the old document is removed, the result must be empty, except in dated history records.
6. Update `docs/design/spec/03-information-architecture.md` and `docs/design/decision-log.md`.
7. The rule `app-icon-set` does not check the primary icon name and does not read `xcconfig` files. Nothing else guards the primary name, so check the built `Info.plist` (see [Checks](#checks)).

## Build variants of the primary icon

A build that is not a release has its own version of the primary icon. The build setting `VEYRANDI_ICON_VARIANT` is the end of the icon document name. `project.yml` sets it to `Debug` for the Debug configuration. Release does not set it, so a release has the primary icon.

| Build | Document | How to build it |
| --- | --- | --- |
| Debug | `App/VeyrandiCoinBarsDebug.icon` | The Debug configuration |
| Beta | `App/VeyrandiCoinBarsBeta.icon` | `xcodebuild -configuration Release VEYRANDI_ICON_VARIANT=Beta` |
| Release candidate | `App/VeyrandiCoinBarsRC.icon` | `xcodebuild -configuration Release VEYRANDI_ICON_VARIANT=RC` |
| Release | `App/VeyrandiCoinBars.icon` | The Release configuration |

To archive a beta in Xcode, put `VEYRANDI_ICON_VARIANT = Beta` in the ignored file `config/Local.xcconfig`, and remove it after the archive. A build keeps its icon when App Store Connect promotes it. Do not submit a beta or a release candidate with a variant icon to the App Store: archive it again with no variant.

The documents are output of [blueprint](https://github.com/Mustafa-s-projects/blueprint) 1.5.0 (MIT, commit `8470230cd`, tested 2026-12-26). It is a tool of the developer machine and not a dependency of the project. Draw the three documents again after each change of the primary icon:

```text
cp -R App/VeyrandiCoinBars.icon <tmp>/outline.icon
jq '.groups[0].layers |= [.[] | select(.name == "01-mark-mono") | del(.["opacity-specializations"])]' App/VeyrandiCoinBars.icon/icon.json > <tmp>/outline.icon/icon.json
blueprint <tmp>/outline.icon --no-open --line-width 14 -o App/VeyrandiCoinBarsDebug.icon
blueprint <tmp>/outline.icon --no-open --line-width 14 --badge BETA --color "#FFB74D,#FB8C00,#E65100" -o App/VeyrandiCoinBarsBeta.icon
blueprint <tmp>/outline.icon --no-open --line-width 14 --badge RC --color "#A78BFA,#8B5CF6,#6D28D9" -o App/VeyrandiCoinBarsRC.icon
```

- Do not give the primary icon to blueprint directly. The tool draws the edge of the alpha channel and ignores the opacity of a layer. The pictures `01-mark-L.png` and `01-mark-D.png` are opaque, so their outline is a white frame at the edge of the icon and a haze on the paper. Only `01-mark-mono.png` has a transparent ground.
- The line width is 14 and not the default 9, because the outline of 9 is weak at 60 px.
- To add a variant, draw `App/VeyrandiCoinBars<Name>.icon`, add it to the sources of the Mac target in `project.yml` and to `tools/ci-source.py`, write the Xcode project again, and update the contract.
- Known limits: the outline is weak in the Tinted Dark appearance, but the badge stays readable. The row of the primary icon in Appearance settings shows the release artwork in each build.

## Render command and preview image sets

`ictool` is a tool fact. The binary lives inside Icon Composer. The command `xcrun ictool` is only a shim of `actool`, so use the full path:

```text
"/Applications/Xcode.app/Contents/Applications/Icon Composer.app/Contents/Executables/ictool" <doc>.icon --export-image --output-file <out>.png --platform iOS --rendition <R> --width <N> --height <N> --scale 1
```

- `<R>` is one of `Default`, `Dark`, `ClearLight`, `ClearDark`, `TintedLight`, `TintedDark`.
- Use `--platform macOS` to render the Mac default export.
- The review set of the Spindle was 6 appearances at 7 sizes (1024, 180, 120, 87, 60, 40, 29 px), 42 files, with no `ictool` error. The coin review compared 180, 120, 87 and 60 px. A concept round can render fewer sizes.
- Loop over the renditions and sizes. Send standard output to `/dev/null` and standard error to a file per image. Print FAIL for a non-zero exit. Delete the error files after a clean run. Count the files (expect 42).
- A re-export from the committed document must be byte-equal to the first export. The Spindle check compared the md5 sum of Default 1024 and found it equal.
- At 40 px and 29 px the Spindle threads merge into a soft shape. This is a known limit, not a defect.

Preview image sets. Export the Default rendition at 60 pt in 2x and 3x (120 px and 180 px):

```text
ictool App/<Name>.icon --export-image --output-file Sources/VeyrandiUI/Resources/AppIcons.xcassets/<Set>.imageset/<Set>@<2|3>x.png --platform iOS --rendition Default --width 60 --height 60 --scale <2|3>
```

Run this again whenever an icon document changes. `ictool` is not in the CI image, so no check compares a preview with its document.

## Checks

Run these checks for an icon change. Report each with the command, the exit code and the log path.

| Check | Command | What it proves |
| --- | --- | --- |
| Specs | `python3 tools/check-specs.py` | The specs have a valid structure and each path that they cover exists. |
| Project graph | `mise exec -- python3 tools/verify-project.py` (run with `--write` first when `project.yml` changed) | `Veyrandi.xcodeproj` matches `project.yml`. |
| Repository rules | `python3 -m unittest tools.tests.test_repository_rules` | The rule `app-icon-set`: the iOS target names exactly the alternate names of `NativeAppIcon.swift`, each with `App/<name>.icon/icon.json`. A finding also comes from `INCLUDE_ALL_APPICON_ASSETS` set to YES, `CFBundleAlternateIcons` in `App/*.plist`, or another target that names an alternate icon. |
| Lint | `./tools/lint.sh` | Style and the other repository rules. |
| Screen text | `python3 tools/screen_text_lint.py --check` | The new row text and the Russian strings pass the screen text rules. |
| Session tests | `swift test ... -Xswiftc -warnings-as-errors --filter NativeAppIconSession` | The session logic and that each icon has its preview image set. CI builds with warnings as errors, so build with that flag before a push. |
| iOS build | `./tools/build.sh` (waits for a build gate slot; run it in the background and read the log tail) | The app and the icon documents compile in the iOS target. A build proves compilation, not UI behaviour. |
| UI test | `./tools/test-ios.sh ui VeyrandiUITests/NativePreferenceRestartTests/testAppIconChoiceChangesTheIconAndSurvivesRestart` | With the real system API, a selection changes the icon and survives a restart. The test selects the Spindle, restarts, expects the mark, then returns to the primary icon. It accepts the system alert through the first alert button of the app or of SpringBoard. |
| Whitespace | `git diff --check` | No whitespace faults. |
| Built plist | read `Info.plist` of the built app | `CFBundlePrimaryIcon` name is `VeyrandiCoinBars` in Release (`tools/verify-release.sh` checks it) and `VeyrandiCoinBarsDebug` in Debug, and `CFBundleAlternateIcons` lists `VeyrandiSpindle` only. |
| Built catalog | `xcrun assetutil --info Assets.car` | The icon entries exist. The change that added the Glass coin listed 43 entries (four layer groups in light, dark and tintable appearances, and twelve vector layers). |

The six tests of `NativeAppIconSessionTests` are `startShowsTheIconOfTheSystem`, `eachIconHasItsPreviewImageSet`, `selectionChangesTheIconOfTheSystem`, `currentIconNeedsNoRequest`, `unknownIconOfTheSystemGivesWayToASelection` and `refusedChangeKeepsTheIconOfTheSystem`. A reader of the research notes can see "5 tests" in one item. The file holds six. The file wins.

Lessons from these checks:

- Scope a source-reading rule to the exact declaration. The rule `app-icon-set` first read every string switch of `NativeAppIcon.swift`. After the preview names moved into that file as `previewName` arms, hosted CI run 47651989467 failed, because the regular expression read the new arms as alternate icon names. The commit `73b16334a` fixed it at the cause: the rule now reads only the arms of the `alternateName` block (pattern `var alternateName[^{]*{...}`). The test `test_another_string_switch_in_the_icon_file_names_no_alternate_icon` guards this.
- A new production file in `VeyrandiUI` can lower the coverage floor. After the icon choice merged, the hosted floor failed at 95.53 percent (91504 of 95784 lines) against the floor 95.75 percent. The cause was `CloudKitSyncTransport+Records.swift` of another PR (285 lines, 18 covered), not `NativeAppIcon.swift` (30 lines, all covered). PR 94 (commit `a24e4a760`) named the file in `config/coverage-floor.json`. The report of its first run gave 95.80 percent and the hosted source job of PR 94 (run 47619497112) printed 95.77 percent. Later, PR 101 (work comparison coverage tests) brought the coverage to 95.77 percent (92524 of 96608 lines) against the floor 95.75 percent, a margin of about 21 lines; the owner confirmed "PR#100 и PR#101 слиты" (PR 100 and PR 101 are merged). Treat the figures of PR 101 as reported by the coordinator; this guide did not find them in a repository file. The margin is small, so a new production file can break the floor again. The alternate icon feature (PR 86) changed 30 lines of `NativeAppIcon.swift`, all covered; the failure came after its merge but not from it. `NativeAppearanceSettings.swift` is iOS only, so the package report does not measure it. The UI test covers it.
- The full local `./tools/check.sh` could not pass on the host of the icon work (the evidence of the icon choice records it on 2026-12-05). `VeyrandiCardTests` failed with a Vision `e5rtError` (14 issues in `DifferenceCardRenderTests` and `DifferenceLifeTimeTests`, repeated at load 12), unrelated to icons. The hosted Apple CI source job was the accepted evidence for the full gate: run 47619497112 for the coin choice, and run 47660645229 on commit `ba01ddaa8` for the Spindle (coverage 95.82 percent against the floor 95.75 percent). The Spindle run of `VeyrandiShellTests` had 954 tests in 132 suites. The line in the log is "Production line coverage 95.82% (92662/96701 lines) meets the floor 95.75%."
- Check that `main` compiles and that the disk has free space before you blame an icon change. The iOS build of the coin change ran with two files taken from PR 81, because `origin/main` at `e8a6a0105` did not compile (a non-exhaustive switch in `NativeSyncSettings.swift`, and a type that did not conform to `NativeSyncTransport` in `NativeSyncComposition.swift`). The first Spindle iOS build failed with "No space left on device" in `lipo`. A second run passed after the session deleted its own `.build` folder. The two compile errors of `main` were a blocker for the icon build check and were fixed in PR 81.
- Use real exit codes as gates, not partial phases.
- Production of the Spindle. PR 105 merged on 2026-12-06 as merge commit `ba01ddaa8`. The archive of the change `add-spindle-app-icon` merged with PR 106 as merge commit `09f24e38d`. The run on `main` passed. An independent review of PR 105 found these faults: a false Simulator sentence in the evidence, task 1.8 worded wider than what ran, a wrong sentence about the Clear appearance in `design.md`, missing logs, the colour permission not quoted, no unit test for the preview image set of each icon, a UI test that had dropped the restart check of the no-sign icon, and stale "two icons" text. The commits `88e88b9cd` and `e2b6d978b` fixed them. Then CI failed in the rule `app-icon-set` (see above), and `73b16334a` fixed it. Give the review the exact patch and the evidence, and expect faults of this kind in the evidence text.

## Home Screen capture on the Simulator

Use the Simulator to see the real system rendering of all six appearances. The owner allows each Simulator action, including create, erase and delete. The contract still wants the device, the runtime, the wallpaper, the tint and the size in the evidence.

1. List the Simulators first (`xcrun simctl list devices`). Reuse one that no other session uses.
2. Create a dedicated Simulator when other sessions own the existing ones and the task changes the system appearance. The Spindle change used the name `iPhone 17 iOS 27.0 spindle-icon`. The icon choice used `iPhone 17 iOS 27.0 app-icon`. Name a new one for its purpose and configuration.
3. Build the app. Install it with `xcrun simctl install <udid> <app>`.
4. Drive the screens with AXe: `axe tap`, `axe swipe`, `axe describe-ui --agent`. Read `.agents/skills/axe/SKILL.md` first. Never run the `axe agent` subcommand.
5. Select the icon in Appearance settings (or with the UI test).
6. Open the Home Screen editor ("Customize") and set the icon style: Default, Dark, Clear light, Clear dark, Tinted light and Tinted dark. Set a tint colour for the Tinted styles and write it down.
7. Capture each style with `xcrun simctl io <udid> screenshot <file>.png`. The Spindle captures were 1206 by 2622 px.
8. Crop the icon row of each capture. The Spindle sheet `home-appearances.png` was 1206 by 597 px with six crops of 603 by 199 px and labels. It showed a teal tint for the Tinted pair. A neutral grey pair was captured too.
9. Restore the Default icon style and the light appearance. Do not erase a Simulator that you did not create.

Traps:

- Take the Clear and Tinted captures in system light with the style set in "Customize". In the Spindle work the captures `home-clear-sysdark.png`, `home-dark-sysdark.png` and `home-tinted-sysdark.png` were byte-identical (the same md5 sum). In system dark, the change of style did not change the captured screen. The cause is an inference, not a documented fact.
- Do not trust a Simulator runtime blindly. In 2026-10, an iOS 26.5 Simulator lost its accessibility tree and rendered empty Clear and Tinted icons until a fresh dedicated device replaced it. All six appearances then passed. Photographic wallpaper rendered black in the editor and on the Home Screen preview. A direct capture of a secondary display was black. Device Hub input did not move the lower tint slider, so the owner moved it by hand, and the evidence recorded only the positions left, middle and right.

Physical device. AGENTS.md lets the owner's connected iPhone 17 Pro Max be used with no question for work on the light, the veil and their motion. A physical-device check of an icon needs an explicit request, because the work on an icon is not that work. The practice of the Norn work: publish only isolated unresampled icon crops (220 by 220 px RGBA16 from a 1320 by 2868 px capture at the rectangle [98,1900,318,2120]) with the SHA-256 sum of the source and the colour chunks kept. Keep full personal screens, signing data and device identifiers private. The icon API of the device gives a 180 px image without placeholder. That image is not proof of the Home Screen appearance. Keep the signing team in an ignored local configuration file. No check of an icon of the present app ran on a physical device.

## Evidence a change must record

Write these items in the pull request description:

- The result of `python3 tools/check-specs.py`.
- The six-appearance `ictool` exports of each changed document, with the size ladder.
- The built `Info.plist` content and the `assetutil` listing, copied into the evidence. One Spindle check read `Info.plist` once and kept no log.
- The Home Screen captures in Default, Dark, Clear and Tinted, with the device, the runtime, the wallpaper, the tint and the size.
- The original red or missing state (what failed or was absent before the change).
- The checks, each with the command and the exit code.
- A section "Gaps" that lists what nobody observed.
- The owner words verbatim, with the date.

Evidence files point to working output under `.local-output/` of a worktree. The worktree goes away after the merge. After the merge of the coin changes, the `ictool` exports, the build logs and the UI test logs were gone. Only the Home Screen captures of 2026-12-06 survived in `.local-output/app-icon/` of the main checkout. Copy the exports to a durable place, or write the key numbers into the pull request description, before you remove the worktree.

## Flow for an icon change

1. Update `docs/specs/application-icon.md` in the same commit as the icon documents and the code. Change the Purpose line by hand when the purpose changes.
2. Implement the steps of the procedure that fits the task. Check each step with a real result.
3. Open a pull request. Write the evidence in its description (see [Evidence a change must record](#evidence-a-change-must-record)).
4. Run the checks in [Checks](#checks), including `python3 tools/check-specs.py`.
5. Keep the in-development warnings of `AGENTS.md`, `README.md` and `CLAUDE.md` equal. A rule checks this.

The earlier icon changes are in Git history under these names:

| Change | Subject |
| --- | --- |
| `document-iconography-motion` | In-app icons and motion, not the app icon. |
| `adopt-waterlemon-icon-workflow` | The 24-style icon workflow of 2026-10. Its skill was removed on 2026-11-30 (commit `45e8d91ea`). |
| `integrate-primary-norn-icon` | The Norn 04 primary icon. |
| `refine-native-icon-appearances` | Refinement of the six appearances of Norn. |
| `open-app-icon-artwork` | The owner made the subject free. |
| `install-glass-coin-app-icon` | The Glass coin as primary icon. |
| `add-app-icon-choice` | The Plain coin and the choice in Settings. |
| `add-spindle-app-icon` | The Spindle. |

## Git and pull request practice of the icon work

- The icon changes landed as separate feature commits: `6378a32d7` (2026-12-05, install the Glass coin), `37a009a0e` (2026-12-05, choice in Settings with the Plain coin), `1b104c4eb` (2026-12-06, Spindle). PR 105 merged the Spindle (merge commit `ba01ddaa8`). PR 106 merged its archive (merge commit `09f24e38d`). Use Conventional Commits, no attribution lines, and a subject that states the purpose.
- A merge commit of a session branch states its purpose in the message. Branch names that the tool generates carry no purpose.
- Stage explicit paths. Inspect the staged diff. Commit each finished logical change. Push a reviewable batch once.
- No migration, no compatibility adapter and no legacy decoder for icons. The app is not published. Rename or replace documents directly and change every call site.
- Compare the whole eligible icon inventory with `main` before you publish. In the Norn work a diff against an old detached base omitted 11 PNG files that had returned to the old bytes. This left LFS pointers of the previous `main`. The commit hash of that case is not in the present history and was not verified.
- A new worktree needs `git lfs pull` and `npm ci`. LFS pointers break the asset catalog build.
- The hosted CI run is the accepted evidence for the full gate (see [Checks](#checks)). Build changed test targets with `-warnings-as-errors` before a push, because CI does.

## Known gaps of the present icons

All statements below describe what nobody observed. None is a defect found by a panel.

| Icon | Gap |
| --- | --- |
| Both | No icon was inspected on a physical device. No Security workflow run on the merge commits was verified. The content of the built `Info.plist` (`CFBundleAlternateIcons`) has no saved log. No check on a signed build, a signed build, an iPad, a widget stack or other wallpapers. |
| Spindle | "Same extent in the Tinted appearances" rests on a render sheet, with no measurement. Tinted Dark is fainter than Tinted Light. The Home Screen shows a teal tint pair and a grey pair; other tints were not observed. The state after a Simulator restart and the VoiceOver text were not observed. The blind evaluation of 2026-12-06 was not repeated on the production render. The comparison with the owner picture was judged by one reader (the author) against a soft enlarged JPEG, so the sharper renders at 180 px and 60 px differ from the picture. |
| Choice in Settings | The failure text, the VoiceOver announcement, the Russian text and larger text sizes were never rendered or operated. The state "the system does not allow a change" has no test. The scenarios "refuses" and "does not allow" have unit tests of the session state only, with no screen test. |
| Process | Preview image sets are manual copies, and no check compares them with the documents. The generator of the SVG layers (`build.py`, `sketch.py`, `render.sh`, `sheet.sh`) lives only under the local folder `.local-output/icon-research` and is not committed. No committed source can regenerate the layers. `docs/testing.md` and `docs/ci.md` hold no icon guidance. The skill that made concepts was removed, so no standing procedure for new concepts exists. |

Stated limits of the Spindle that are not defects (the owner chose the drawing): hairlines weaken at 60 px (answered by a weight of 19 px), fading ends vanish in single-colour appearances (answered by the floor opacity 0.06), the mark looks thin beside bold system icons (checked on a sheet with real iOS 27 system icons at 150 px and 60 px), it can read as a leaf or a feather, and violet is outside the palette of the app (the owner allowed colour variants). The sketch had threads of 15 px weight. The production values are weight 19 px, scale 1.08 about the tile centre, fade-in 140 px, fade-out 170 px, teal end 190 px and head radius 0.85 of the weight (not checked against the build script for this guide). The Spindle has no object, and its thread ends fade inside the canvas. This differs from the coin icons, where threads run from edge to edge and pass behind the object (18 of 18 readers read a flying coin when a thread end was inside the canvas; see [Catalogue of readings and rejected ideas](readings.md)). Whether this is a general rule for icons with no object is an open point; see [Open points](open-points.md). The reason is to keep the soft look of the picked picture at 180 px and 60 px. Read [Drawing technique](technique.md) for the method, and [Catalogue of readings and rejected ideas](readings.md) for the rounds.

Open points that this section does not settle: whether `supported-platforms` needs macOS for the Mac target (the Mac build worked with iOS only); whether a check should compare each preview image set with its document; whether a future icon should appear in the Mac app; and whether the Spindle extent in the Tinted appearances equals the Default extent.
