# 0047. Decisions in Sheets

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiUI: Add sheet

- AddSheet owns its navigation and close policy. The shared sheet chrome then cannot discard raw input. (`Sources/VeyrandiUI/Sheets/AddSheet.swift`)
- A Record action names its own account, so a trip context does not replace it. The sheet does not open the draft when another form is open, and that form keeps its input. (`Sources/VeyrandiUI/Sheets/AddSheet.swift`)
- A card that needs a decision continues in the ordinary form as an unsaved draft. The card leaves the parked review only after the form has its draft. (`Sources/VeyrandiUI/Sheets/AddSheet.swift`)
- NativeAddSheetController owns only the Add host of this mount. The desired state stays in the binding of the caller. (`Sources/VeyrandiUI/Sheets/NativeAddSheetPresentation.swift`)
- Replacing the root view of the host with the same value keeps its navigation, draft, and confirmation state. (`Sources/VeyrandiUI/Sheets/NativeAddSheetPresentation.swift`)

### VeyrandiUI: SwiftUI bindings

- A hidden binding with a toggled setter would flip the state when SwiftUI sets the current value again. (`Sources/VeyrandiUI/Sheets/SettingsSheet.swift`)

### VeyrandiUI: Settings root

- A change of the space closes Settings, because the app mounts a new shell state for the other space. The animation of the marks starts with the tap and not after the result. The change of the space starts when the marks settle, after `Motion.medium` or, with Reduce Motion, `Motion.reduced`. Without this pause the new root covered the page after about 0.2 s, and the person saw half of the motion. In the pause a tap on a different mark replaces the choice. The change is not a financial action, and it does not depend on a completion of the animation. (`Sources/VeyrandiUI/Sheets/SettingsSpaces.swift`)
- A mark shows one state: the pattern is open for the open space and is a ring for another space. The petals and the threads only identify the space. They come from the identifier, so that they stay the same after a rename and need no stored value. (`Sources/VeyrandiUI/Sheets/SettingsSpaceWeave.swift`)
- A page or a form presents each sheet that has a title, and its rows and sections only set the value. A form that is itself a sheet attaches the sheet after its own `lumenSheetTitle`, not to the list below that title. When a row, a section or the list below the title presented it, the text that scrolled stayed readable behind the title row at the accessibility text sizes. This applies to the sheet that names a space, Choose a category in a budget, Free up money in a goal, and Budget by category in a trip. (`Sources/VeyrandiUI/Sheets/SettingsSheet.swift`, `Sources/VeyrandiUI/Planning/NativeBudgetForm.swift`, `Sources/VeyrandiUI/Goals/NativeGoalDetail.swift`, `Sources/VeyrandiUI/OverviewContent/NativeOverviewTripDetail.swift`)
- `SettingsRow` puts the icon beside each subview of its content. A link that shows nothing in the current state then leaves no icon behind, and the links that also serve other pages stay as they are. (`Sources/VeyrandiUI/Sheets/SettingsRow.swift`)
