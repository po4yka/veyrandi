## Why

The installed System-mode app remains Light after a real foreground Dark request. The explicit Dark/Sage/relaunch/lock method passes. A minimal native SwiftUI control without a preferred scheme follows four transitions; an explicit nil preference stops following a transition. OS getters alone do not establish visible appearance.

## What Changes

- Give each application window one stable native interface-style authority.
- Map System to unspecified and explicit Light/Dark to their native window styles.
- Remove competing SwiftUI preferred-scheme preferences from the application and separate privacy gate.
- Preserve the current page, open Settings, palette, privacy cover and accepted preferences while switching modes.
- Retain unchanged native pixel barriers and add explicit-mode-to-System state-preservation coverage.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `color-system`: native window appearance follows accepted mode and real System changes.

## Impact

NativeAppearance.swift, the privacy-window style application and NativeAppearanceTests. The stable UIViewRepresentable uses only its own anchor.window inside the existing iOS boundary. No global window traversal, data model, palette, permission, entitlement, threshold or deadline change.
