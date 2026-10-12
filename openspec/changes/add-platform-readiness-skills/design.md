# Design

## Decisions

Write original project text from the project documents, the source tree, the
Xcode 27.0 SDK, and Apple documentation. Do not copy the reviewed repository.

`ipados-adaptive` applies decisions that other documents own: DESIGN.md section
11 for iPad behavior and `application-structure.md` for the shell and the single
scene. It states iPadOS 26 facts that change implementation: people can choose
resizable windows, `UIRequiresFullScreen` is deprecated in iOS 26, and the iPad
menu bar shows app commands. Layout follows the available width, not the device.
More than one window stays a product change.

`macos-readiness` adds no target. It records the existing portability check:
`swift test` on the Mac host builds the shared modules and the platform-neutral
UI files. It gives rules that keep new code portable. It lists native SwiftUI,
Mac Catalyst, and the iPad app on Mac as separate product choices, as
`docs/apple-platform-research.md` states, and names questions for that stage,
such as the privacy cover for a visible but inactive Mac window.

## Validation

Typecheck the cited SwiftUI and UIKit APIs for an iOS 26.0 target and the Mac
APIs for a macOS 26.0 target. Check the cited Apple pages. Check the source facts
about `#if os(iOS)` files and build settings. Run the skill verifier, the
integrity tests, and the repository gate.

This is a skill and documentation change. Production TDD does not apply; no app
or tool behavior changes.
