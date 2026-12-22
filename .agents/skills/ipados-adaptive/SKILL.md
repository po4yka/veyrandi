---
name: ipados-adaptive
description: Design, implement, and verify Veyrandi behavior on iPad, including resizable windows, sidebar and split layouts, the iPad menu bar, keyboard, pointer, drag and drop, and scene count. Use when a SwiftUI change affects iPad layout, input, or windows.
---

# Veyrandi on iPad

iPad is a first-release target. The app is one universal iOS target. DESIGN.md
section 11 owns iPad behavior: the iPad is an adaptive workspace, not an enlarged
phone canvas. `docs/architecture/application-structure.md` owns the shell and
scene structure. This skill turns those decisions into implementation and checks.

## Current shell

- `AppShell` uses one `TabView` with `.tabViewStyle(.sidebarAdaptable)`: a tab bar
  on iPhone and a sidebar on iPad. Each destination has its own navigation stack.
- With the iOS 27 SDK, a `TabView` selection must be a visible tab; a hidden or
  unavailable tab can crash `TabView` (iOS 27 release notes). Check that a
  restored or programmatic selection is a visible tab, and test restoration after
  a tab is hidden.
- The app declares one scene (`UIApplicationSupportsMultipleScenes` is `false`),
  so all shell state belongs to one window.
- `docs/testing.md` defines the `ipad` lane on a dedicated iPad Simulator.

## Windows and sizes

In iPadOS 26, people choose full-screen apps or resizable windows in Multitasking
& Gestures settings. `UIRequiresFullScreen` is deprecated in iOS 26; do not use it
to avoid resizing. Every screen must work at every window size the system allows.

- Decide layout from the available width and the size classes, not from the
  device. A window on iPad can have a compact width. Use a device idiom check only
  for behavior that belongs to the device, and record the reason in the area ADR.
- Leave space for the window controls at the leading top corner; standard
  navigation bars and toolbars do this.
- Preserve selection, scroll position where the design requires it, and drafts
  through resizing, rotation, keyboard appearance, and sidebar collapse. Keep this
  state in the shell or screen model, not in view identity that changes with size.
- Large text can reduce the number of dashboard columns (DESIGN.md section 11).
- On iPhone, a fold or unfold can also change the width (iOS 27.1 APIs). The same
  rule applies: decide from the available width and the size classes, not from the
  device name or the hinge angle (DESIGN.md section 11, iPhone Duo). The API detail
  is in `../swiftui-pro/references/resizability.md` and
  `../swiftui-expert-skill/references/iphone-duo.md`.

## Layout

- Use `NavigationSplitView` for list and detail panes, such as records, and set
  column limits with `navigationSplitViewColumnWidth(min:ideal:max:)`. It
  collapses to a stack at compact widths.
- Use `inspector(isPresented:content:)` for secondary context next to the content.
- Build dashboard columns from content and width; do not fix a column count to the
  device. Check the narrowest and widest windows, and one larger text size.
- The sidebar and the bars are system glass, and a sidebar row has no veil. A window
  has one light that does not break between the columns. The list column and the
  detail pane put content on the veil, and a popover stays a system popover (owner
  decision 2026-11-22). The system glass of the list column of a split view stays
  (owner decision 2026-11-27). [DESIGN.md section 9](../../../docs/design/spec/09-visual-system.md#surfaces-glass-and-light)
  owns the surfaces; do not give a column or a pane a background of its own.

## Menu bar, keyboard, and pointer

- The iPad menu bar shows the app's top-level menus, in the same order as on Mac.
  Add commands with `.commands { CommandMenu(...) }` and `CommandGroup`. The native Mac target registers its own commands in
  `Mac/VeyrandiMacApp.swift`.
- On iPadOS 27 and macOS 27, the menu bar hides most menu item symbol images.
  Write each command name so that it is clear without an icon. Use
  `.labelStyle(.titleAndIcon)` only for an item that is an object, not an action.
- Give frequent commands `keyboardShortcut(_:modifiers:)` with Mac patterns. The
  menu bar is often hidden, so every command also needs a visible route in the UI.
- Use `focusable()` and `onKeyPress(_:action:)` for custom keyboard handling, and
  check Full Keyboard Access with `ios-accessibility`.
- Use `hoverEffect(_:)` for custom pointer feedback. `pointerStyle(_:)` is not
  available on iOS; standard controls already have pointer effects.
- Every drag, swipe, or custom gesture needs a menu, button, or keyboard
  equivalent (DESIGN.md section 11).

## Drag, drop, and windows

- `draggable(_:)` and `dropDestination(for:isEnabled:action:)` (iOS 26, with a
  `DropSession` action) move data between apps. The SDK marks the older
  `(items, location)` variant for a future deprecation.
  Dragging records or amounts out of the app is an export: review it with
  `ios-privacy`, including hidden amounts and the active space.
- More than one window is a product change. Each scene then needs its own shell
  state, privacy cover, and Hide amounts behavior. Update the spec in `docs/specs/` before
  setting `UIApplicationSupportsMultipleScenes` to `true`.

## Verify

Use the `ipad` lane and focused UI tests on a dedicated iPad Simulator through
`ios-build-test`. Check full screen, a narrow window, and rotation for the
affected screen, with a hardware keyboard and pointer when input changes. A
tablet-sized render or screenshot does not prove iPad interaction.

## Related skills

- `swiftui-expert-skill` and `swiftui-pro` (`references/resizability.md`) for
  adaptive SwiftUI code.
- `ios-accessibility` for focus, keyboard, and larger text checks.
- `macos-readiness` for code shared with the native Mac target.

## Sources

Facts come from the Xcode 27.0 SDK (`UIMainMenuSystem.h`, `UIWindowScene.h`,
SwiftUI interfaces typechecked for iOS 26.0 and iOS 27.0 targets with the project
Swift settings), the iOS 27 release notes, and Apple documentation:
[Designing for iPadOS](https://developer.apple.com/design/human-interface-guidelines/designing-for-ipados),
[Windows](https://developer.apple.com/design/human-interface-guidelines/windows),
[The menu bar](https://developer.apple.com/design/human-interface-guidelines/the-menu-bar),
[UIRequiresFullScreen](https://developer.apple.com/documentation/bundleresources/information-property-list/uirequiresfullscreen).
