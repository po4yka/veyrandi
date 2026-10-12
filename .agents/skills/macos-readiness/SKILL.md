---
name: macos-readiness
description: Keep Veyrandi code portable to a future Mac app and prepare the Mac platform decision. Use when a change adds UIKit or platform-specific code, moves code between modules, or discusses a Mac app, Mac Catalyst, or running the iPad app on Mac.
---

# Veyrandi Mac readiness

macOS is a future platform stage (`AGENTS.md`, `docs/product-decisions.md`).
No Mac target, scene, entitlement, or support claim exists. Future platform
support is a reason to keep boundaries, not to add unused targets. This skill
keeps the code portable now and lists the decision a Mac stage needs.

## Current state

- `Package.swift` declares macOS 26 for the shared modules. `./tools/check.sh`
  runs `swift test` on the Mac host, so Core, Application, Integrations, and
  the platform-neutral parts of `VeyrandiUI` already build and pass tests on
  macOS. Keep that gate green: it is the portability check.
- The iOS shell in `VeyrandiUI` (`Chrome/`, `Destinations/`, `Sheets/`, the
  privacy cover view, and `AppShell`) is inside `#if os(iOS)`. Shell state,
  routes, the summary card, thinking orbs, and typography are platform-neutral.
- `project.yml` sets `SUPPORTS_MACCATALYST` and
  `SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD` to `NO`.

## Keep code portable

- Domain, application, and integration code imports no UIKit or AppKit. Put
  platform services behind the existing module interfaces.
- Put presentation state, routing, formatting, and value-to-text logic in
  platform-neutral files. Keep the `#if os(iOS)` part to views and UIKit calls.
- Wrap new UIKit use (`UIDevice`, `UIApplication`, `UIAccessibility`
  notifications, haptics) in `#if os(iOS)` or a small adapter. Prefer the
  SwiftUI environment and APIs that exist on both platforms.
- Do not store device or window-size facts in shared state. Read them in the view.
- Keep credentials in the data protection Keychain, as `FXKeychainCredentials`
  does, so the Mac behaves like iOS. Tests on the Mac host use a file Keychain.
- Font registration through Core Text works on both platforms.
- `TabView` with `.sidebarAdaptable`, `NavigationSplitView`, `.commands`, and
  `navigationSubtitle` exist on macOS 26 too. Prefer them to device-specific code.

Check a portability claim with `swift build` or `swift test` on the Mac host. A
compile pass proves the code builds; it does not prove Mac behavior.

## The Mac decision

`docs/apple-platform-research.md` treats these as separate product choices.
Record the choice in an OpenSpec change before any target or flag changes.

| Route | What it gives | Cost |
| --- | --- | --- |
| Native SwiftUI Mac destination | Mac menu bar, `Settings` scene, `Window` and `WindowGroup`, `MenuBarExtra`, pointer styles; shares SwiftUI code | Mac-specific views for the parts now inside `#if os(iOS)`; its own tests |
| Mac Catalyst (`SUPPORTS_MACCATALYST`) | Runs the iPad app as a Mac app, with optional Mac idioms | UIKit-based Mac behavior; Catalyst-specific checks |
| iPad app on Apple silicon Mac (`SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD`) | No code change | Least Mac-like; iPad layout and input on Mac |

Distribution on the Mac App Store needs the same account and authorization as
any release.

## Questions for the Mac stage

- Windows: one or several; state for each window; default and minimum size.
- Privacy cover: DESIGN.md section 12 covers the app when the scene is not
  active. A visible Mac window can belong to an app that is not frontmost, so the
  Mac stage must define when the cover shows.
- Menu bar and Settings: reuse the iPad `.commands` (see `ipados-adaptive`);
  decide whether app settings move to a `Settings` scene. On macOS 27, menus and
  context menus hide most menu item images, so each command name must be
  clear without an icon.
- Input: keyboard-first operation, pointer styles, and drag and drop as exports.
- System surfaces: widgets on the Mac desktop, App Intents, and Spotlight follow
  their feature documents.

## Sources

Facts come from `Package.swift`, `project.yml`, the `VeyrandiUI` sources, and
SwiftUI interfaces typechecked for macOS 26.0 and macOS 27.0 targets in the Xcode
27.0 SDK with the project Swift settings, and the macOS 27 release notes.
Apple: [Configuring a multiplatform app](https://developer.apple.com/documentation/xcode/configuring-a-multiplatform-app-target),
[Mac Catalyst](https://developer.apple.com/documentation/uikit/mac-catalyst),
[Windows](https://developer.apple.com/design/human-interface-guidelines/windows),
[The menu bar](https://developer.apple.com/design/human-interface-guidelines/the-menu-bar).
