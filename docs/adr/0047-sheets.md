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
