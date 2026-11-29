# Design

## Context

`NativeRootHeader` draws the unit switch in a row of its own above the period row, and it draws the app-provided example notice (`nativeRootHeader` in the environment) below the period row, in the scroll content of each root. `RootChrome` owns the navigation title and the toolbar of a root. `AppShell` owns the one `TabView`.

The owner compared SwiftUI variants on the Simulator on 2026-11-29 (prototype commit `da8442fd7`, evidence in `.local-output/root-header-prototype-20261129T103615Z/` of the main checkout). On an iPhone 18 Pro the caption of the Overview hero moves from 398 pt to 257 pt from the top, and the period row shows three months and a part of the fourth.

## Decisions

- **Switch in the large title area.** `RootChrome` adds `ToolbarItem(placement: .largeTitle)` (iOS 26) with the localized title as a heading and `NativeUnitSwitch` at the trailing edge, when the root shows the switch and the text size is below the accessibility sizes. The system collapses this view to the inline title with no code of ours. `NativeRootHeader` then draws no switch row. One predicate decides the place for the two views.
- **Accessibility text sizes keep the current layout.** The navigation bar limits the text size of its content: in the prototype the custom title stayed near the default size at `accessibility-large`. At these sizes the root keeps the system large title and the switch row.
- **Compact form of the switch.** In the title row the switch has no outer padding and its glass capsule is 40 pt high; each unit keeps a 44 by 44 pt frame for touch and for assistive technology. The row form stays 52 pt high.
- **Notice in the tab container accessory.** `AppShell` reads the app-provided notice from the environment and gives it to `tabViewBottomAccessory(isEnabled:)`. `NativeRootHeader` stops drawing it, so no root holds a notice. The notice keeps its two identifiers (`native.overview.demo.label`, `native.overview.demo.startOwn`).
- **Accessory form of the notice.** One line: the name, the date when it fits, and the command. At an accessibility text size the accessory cannot grow, so the notice is one `Menu` whose label is the name and whose one entry is the command. The boxed form stays for the two places outside the tab container (the loading state and a book with no account).
- **Rejected: the period row as the large subtitle of the bar.** It works and collapses natively, but its text does not grow at accessibility sizes.

## Risks

- The keyboard of Transactions Search covers the tab container. The notice returns when the keyboard closes; a submitted Search has no keyboard. The delta spec states this.
- The custom large title replaces the system text. The UI tests that read the large title of a root must find the heading; the collapsed title stays the system inline title.
- The accessory on an iPad with the sidebar open is not yet observed; the prototype showed it with the top tab bar only.
- The band of light of the unit change starts at the centre of the switch in window coordinates; the switch in the bar must report that centre.

## Test boundaries

- UI tests: the example notice journeys of `ShellRootHeaderTestSupport`, the unit switch tests (`NativeLifeTimeUnitTests`), the Overview and shell accessibility tests that read the header. Targeted classes only; the complete `ui` lane is an owner run.
- Simulator captures of Overview in light and dark appearance, at an accessibility text size, and on an iPad.
