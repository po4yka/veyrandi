# Skill evidence

Observed on 2026-10-12 with Xcode 27.0 (27A266a), the iPhoneSimulator27.0 SDK,
and the macOS SDK from the same Xcode.

## Review and source facts

`ehmo/platform-design-skills` (`dc2be82`) has `ipados` and `macos` skills dated
February 2026. The `ipados` skill describes Stage Manager and Split View, and the
iOS skill names no version after iOS 17. Its license names no holder, and the
repository includes a compiled copy of Apple's HIG. No text from it is used.

Project facts: `project.yml` sets `SUPPORTS_MACCATALYST` and
`SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD` to `NO`. `Package.swift` declares
macOS 26. In `Sources/VeyrandiUI`, 25 of 63 Swift files are inside
`#if os(iOS)`, including all files in `Chrome/` (10), `Destinations/` (7), and
`Sheets/` (3), `AppShell.swift`, and `PrivacyCover.swift`. Shell state, routes,
the summary card, thinking orbs, and typography are platform-neutral.
`RootChrome.swift` reads `UIDevice.current.userInterfaceIdiom`.

## API and documentation facts

- iOS 26.0 typecheck passed for `NavigationSplitView`,
  `navigationSplitViewColumnWidth`, `inspector`, `hoverEffect`, `focusable`,
  `onKeyPress`, `keyboardShortcut`, `contextMenu`, `draggable`,
  `dropDestination`, `.commands` with `CommandMenu` and `CommandGroup`,
  `UIWindowScene.sizeRestrictions`, `supportsMultipleScenes`, and
  `UIMainMenuSystem` (iOS 26 in `UIMainMenuSystem.h`). `pointerStyle` failed on
  iOS, so the iPad skill states that it is not available there.
- macOS 26.0 typecheck passed for `Window`, `Settings`, `MenuBarExtra`,
  `defaultSize`, `windowResizability`, `SidebarCommands`, `TabView` with
  `.sidebarAdaptable`, `pointerStyle`, `controlActiveState`, and
  `navigationSubtitle`. `Window`, `Settings`, and `MenuBarExtra` are unavailable
  on iOS.
- Apple documentation: `UIRequiresFullScreen` is deprecated at iOS 26.0
  ("Opting out of iPad multitasking and dynamic resizing is deprecated"). The
  Windows guidelines state that iPadOS windows present in one of two ways from
  the Multitasking & Gestures setting. The menu bar guidelines state that iPad
  menus follow the Mac order, that keyboard shortcuts use Mac patterns, and that
  the menu bar is often hidden, so all functions need a route in the UI.

## Observed checks

- `./tools/verify-skills.py` passed with 38 skills.
- `python3 -m unittest tools.tests.test_skill_integrity` passed.
- `git diff --check` passed for the changed paths.
- `./tools/openspec.sh validate add-platform-readiness-skills --strict --no-interactive`
  passed, with `skip_specs: true`.
- An isolated export of `HEAD` plus only this change ran `./tools/check.sh`,
  which passed. Production line coverage was 93.13%, and the floor is 93.08%.

## Scope and limitations

This is skill and documentation work. Production TDD is not applicable; no app
or tool behavior changed, and no iPad or Mac run happened. Concurrent mockup work
in the shared checkout was preserved.
