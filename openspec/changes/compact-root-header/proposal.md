# Compact root header

## Why

On Overview the main figure starts at about 40 % of the screen height. The display unit switch has a row of its own, and in example mode the example notice sits between the period row and the first block. The owner compared SwiftUI variants on 2026-11-29 and selected the header that removes both rows.

## What Changes

- The display unit switch moves to the trailing edge of the large title row, on each root that shows the switch. It takes no row of its own. At an accessibility text size the root keeps the system large title and the switch keeps its own row, because content in the navigation bar does not grow with the text size.
- **BREAKING** (owner decision of 2026-11-27, "above the period row"): the place of the switch changes.
- The example notice and its start-own-data command move from the root content to the bottom accessory of the tab container. One notice serves the five roots. At an accessibility text size the notice is one control that opens the command.
- **BREAKING** (owner decision of 2026-11-23, section 3): no root renders the example notice in its content. While the software keyboard covers the tab container, the notice can be covered.
- The period row of Overview, Transactions, and Analytics stays as it is and keeps the full width.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `app-shell`: the large title area of a root can hold the display unit switch; the example notice is in the tab container accessory, not in the root content.
- `life-time-display`: the place and the size of the display unit switch.

## Impact

- `Sources/VeyrandiUI/Chrome/RootChrome.swift`, `NativeUnitSwitch.swift`: the switch in the large title area and its compact form.
- `Sources/VeyrandiUI/Shell/AppShell.swift`: the tab container accessory.
- `App/NativeAppView.swift`, `App/NativeFirstLaunchView.swift`: the form of the example notice.
- `UITests/`: the checks of the example notice and of the root header.
- `DESIGN.md` section 3 file, the decision log, and the Lumen foundation where they name the place of the switch.
- No data, storage, or dependency change.
