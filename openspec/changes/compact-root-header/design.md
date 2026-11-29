# Design

## Context

`NativeRootHeader` draws the unit switch in a row of its own above the period row, and it draws the app-provided example notice (`nativeRootHeader` in the environment) below the period row, in the scroll content of each root. `RootChrome` owns the navigation title and the toolbar of a root. `AppShell` owns the one `TabView`.

The owner compared SwiftUI variants on the Simulator on 2026-11-29 (prototype commit `da8442fd7`, evidence in `.local-output/root-header-prototype-20261129T103615Z/` of the main checkout) and selected the variant with the switch in the period row and the notice at the tab bar. On an iPhone 18 Pro the caption of the Overview hero moves from 398 pt to 257 pt from the top.

## Decisions

- **Switch in the period row.** `NativeRootHeader` puts the period row and `NativeUnitSwitch` in one `HStack` when the root shows the switch and a period row and the text size is below the accessibility sizes. The period row takes the remaining width and fades at its own trailing edge, before the switch. Each other case keeps the row of the switch above the period row.
- **Notice in the tab container accessory.** `AppShell` reads the app-provided notice from the environment (`nativeRootNotice`) and gives it to `tabViewBottomAccessory(isEnabled:)`. `NativeRootHeader` stops drawing it, so no root holds a notice. The notice keeps its two identifiers (`native.overview.demo.label`, `native.overview.demo.startOwn`).
- **Accessory form of the notice.** The accessory has one fixed height, so the notice is one line that `ViewThatFits` selects: the name, the date, and the command; then the name and the command; then one `Menu` whose label is the name and whose one entry is the command. The text stops at the `xxxLarge` size and has the Large Content Viewer, as the tab bar does: at the largest accessibility size the name alone did not fit and was taller than the capsule. The boxed form stays for the two places outside the tab container (the loading state and a book with no account).
- **Rejected: the switch in the large title area.** The owner then asked for the switch beside the title, with `ToolbarItem(placement: .largeTitle)`. It was built and observed on the Simulator (iOS 27.0): the look is correct and a touch works, but the content of that placement is absent from the accessibility tree. `app.buttons["shell.unitSwitch.time"]` did not exist in `NativeLifeTimeUnitTests`, and an accessibility hit test at the switch returned the Add button. VoiceOver cannot reach the switch there, so this place is not used.
- **Rejected: the period row as the large subtitle of the bar.** It works and collapses natively, but its text does not grow at accessibility sizes.

## Risks

- The period row shows fewer periods beside the switch: two months on an iPhone of 402 pt width. The menu of the selected period and a drag along the row still reach each month.
- The keyboard of Transactions Search covers the tab container. The notice returns when the keyboard closes; a submitted Search has no keyboard. The delta spec states this.
- The accessory on an iPad was observed with the top tab bar only.
- In landscape on an iPhone the accessory and the tab bar cover about 110 pt of the 402 pt height, above the content. The UI test viewport excludes the accessory (`shell.rootNotice`), so a scroll gesture does not start on it.

## Test boundaries

- UI tests: the example notice journeys of `ShellRootHeaderTestSupport`, the unit switch tests (`NativeLifeTimeUnitTests`), the Overview and shell tests that read the header. Targeted classes only; the complete `ui` lane is an owner run.
- Simulator captures of Overview in light and dark appearance, at an accessibility text size, and on an iPad.
