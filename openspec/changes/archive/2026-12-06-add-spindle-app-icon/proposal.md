## Why

The owner chose the sketch "Веретено" (spindle) on 2026-12-06 as the first accepted drawing of the alternate-icon series: "Мне нравится этот концепт и реализация. Заведи sub-session для её доведения до продовой реализации." It is a short bundle of about ten fine threads that spreads in the middle and gathers again, with violet outer threads, azure inner threads, and three lit threads that end in a small teal head. The `application-icon` contract names one alternate icon (the coin with no sign), so the contract, the icon choice, and the rule `app-icon-set` do not yet cover a third choice.

## What Changes

- Add the icon document `App/VeyrandiSpindle.icon` to the iOS application target as a second alternate app icon. It holds the drawing of the owner pick on the system field, with no glass body and no other element.
- Add the case `spindle` to `NativeAppIcon`, its row "Spindle" / "Веретено" in the App icon group of Appearance settings, and its preview image set.
- Name the new icon in `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES` of the iOS target. The primary icon and the alternate icon with no sign do not change. The Mac application keeps the primary icon only.
- Change the `application-icon` requirements so that they name two alternate icons.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `application-icon` — The app has one primary icon and two alternate icons: the coin with no sign and the spindle. The person selects the icon in Settings.

## Impact

`App/VeyrandiSpindle.icon` (new), `project.yml` and the generated `Veyrandi.xcodeproj`, `Sources/VeyrandiUI/Preferences/NativeAppIcon.swift`, `Sources/VeyrandiUI/Preferences/NativeAppearanceSettings.swift`, `Sources/VeyrandiUI/Resources/AppIcons.xcassets`, the String Catalog of `VeyrandiUI`, `Tests/VeyrandiShellTests/NativeAppIconSessionTests.swift`, `UITests/NativePreferenceRestartTests.swift`, `docs/design/spec/03-information-architecture.md`, `docs/design/spec/12-setup-spaces-and-privacy.md`, and `docs/design/decision-log.md`. No stored data changes: the system holds the selection. No migration and no backward-compatibility code, because the app has no release.
