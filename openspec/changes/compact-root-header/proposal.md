# Compact root header

## Why

On Overview the main figure starts at about 40 % of the screen height. The display unit switch has a row of its own, and in example mode the example notice sits between the period row and the first block. The owner compared SwiftUI variants on 2026-11-29 and selected the header that removes both rows.

## What Changes

- The display unit switch moves to the trailing edge of the period row, on each root that shows a period row. It takes no row of its own. A root with no visible period row, and each root at an accessibility text size, keeps the switch in a row of its own.
- **BREAKING** (owner decision of 2026-11-27, "above the period row"): the place of the switch changes.
- The example notice and its start-own-data command move from the root content to the bottom accessory of the tab container. One notice serves the five roots. It is one line; when the name and the command do not fit, the notice is one control that opens the command.
- **BREAKING** (owner decision of 2026-11-23, section 3): no root renders the example notice in its content. While the software keyboard covers the tab container, the notice can be covered.
- The period row of Overview, Transactions, and Analytics gives its trailing end to the switch when the switch shows.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `app-shell`: the example notice is in the tab container accessory, not in the root content.
- `life-time-display`: the place of the display unit switch.

## Impact

- `Sources/VeyrandiUI/Chrome/RootChrome.swift`: the switch in the period row.
- `Sources/VeyrandiUI/Shell/AppShell.swift`: the tab container accessory.
- `App/NativeAppView.swift`, `App/NativeFirstLaunchView.swift`: the form of the example notice.
- `UITests/`: the checks of the example notice and of the root header.
- `DESIGN.md` section 3 file, the decision log, and the Lumen foundation where they name the place of the switch.
- No data, storage, or dependency change.
