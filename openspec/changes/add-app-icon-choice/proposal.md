## Why

The owner decided on 2026-12-05 that the app offers a second icon that the person selects: the glass coin with no sign. The coin with a dollar sign stays the primary icon. This reverses the owner decision of 2026-10-05 that the first release has one app icon, so the `application-icon` contract, the rule `one-app-icon`, and the static "App icon" row of Settings no longer state the decision.

## What Changes

- Add the icon document `App/VeyrandiCoinPlain.icon` to the iOS application target as its one alternate app icon. The document has the layers of `App/VeyrandiCoin.icon` with an empty sign layer.
- Replace the static row "App icon / Default" of Appearance settings with a choice between the two icons. Each row shows a preview and a name, and the current icon has a mark. A selection changes the icon through the system.
- Remove the footer text that says the first release has one icon.
- Change the rule `one-app-icon` into `app-icon-set`: the iOS target names exactly this alternate icon and the Mac target names none.
- Record the owner decision in section 3 of the design specification and in the decision log, and correct the documents that still state one icon.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `application-icon` — The app has one primary icon and one alternate icon with no sign; the person selects the icon in Settings.

## Impact

`App/VeyrandiCoinPlain.icon` (new), `project.yml` and the generated `Veyrandi.xcodeproj`, `App/NativeAppIconComposition.swift` (new), `App/NativeAppView.swift`, `Sources/VeyrandiUI/Preferences/NativeAppIcon.swift` (new), `Sources/VeyrandiUI/Preferences/NativeAppearanceSettings.swift`, `Sources/VeyrandiUI/Resources/AppIcons.xcassets` (new), the String Catalog of `VeyrandiUI`, `Tests/VeyrandiShellTests`, `UITests`, `tools/tests/test_repository_rules.py`, `docs/rules.md`, `docs/design/spec/03-information-architecture.md`, `docs/design/spec/12-setup-spaces-and-privacy.md`, `docs/design/decision-log.md`, `docs/features/experience/f-080-appearance-options.md`, and item SE-32 of `openspec/changes/implement-open-native-gaps/open-gap-requirements.md`. The Mac application keeps the primary icon only. No stored data changes: the system holds the selection.
