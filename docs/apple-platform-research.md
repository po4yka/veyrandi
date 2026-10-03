# Apple platform setup research

Research date: 2026-10-03. Owner: `po4yka`. Product name: **Cost Of Live**.
Bundle namespace: `dev.po4yka`.

This report separates observed repository settings from proposed decisions.
The owner specified finance, expense, investment, subscription tracking, and
AI analysis during setup. See `product-brief.md`. The first flow and data model
remain open; this setup does not create a ledger, backend, or sync requirement.

## Reference project findings

The local `cartory-ios` checkout uses these settings and patterns:

| Area | Observed reference |
| --- | --- |
| Interface | SwiftUI app lifecycle and feature views |
| Compiler baseline | Swift tools 6.2; complete concurrency checking |
| Deployment | iOS 26.0 |
| Isolation | Nonisolated default; explicit actors and UI actor ownership |
| Project graph | XcodeGen 2.46.0; `project.yml` and generated project in Git |
| Modules | Focused Swift packages; portable packages use Foundation |
| Storage | SwiftData repositories with actor isolation |
| Tests | Swift Testing for some unit tests; XCTest for unit, UI, and snapshot tests |
| Static checks | SwiftLint and Apple's `xcrun swift-format` |

Evidence came from `AGENTS.md`, `README.md`, `project.yml`, `Package.swift`,
`docs/IOS_ARCHITECTURE.md`, `docs/IOS_ENGINEERING_RULES.md`, and the persistence
and test sources in that checkout. These are reference findings, not a build
verification of Cartory.

Reuse the native stack, package boundaries, concurrency checks, and generated
project workflow. Cartory's Rust SDK staging, Stratum design system, signing
team, location services, entitlement policy, and screen catalogue belong to
Cartory. They are not requirements for this product.

## Proposed baseline

Use Swift 6 language mode, SwiftUI, Observation, local Swift packages, and
XcodeGen. Start with iOS 26.0 to match the reference deployment baseline.
Do not raise the deployment target just because the local compiler is newer.
This baseline excludes older iPhones that cannot run iOS 26; reconsider it
before defining the product's supported device audience.

Keep the app entry point small. Put portable value types and rules in a core
module. Put SwiftUI state and views in a presentation module. Add platform
adapters when the first platform API needs them. Avoid one package per empty
future feature.

Use `@Observable` for view state, with explicit ownership at the composition
boundary. Apple documents Observation as a way to connect models and views
while keeping them separate. It is available on all planned platforms at this
baseline. [Apple: Managing model data](https://developer.apple.com/documentation/SwiftUI/Managing-model-data-in-your-app).

Mark UI state `@MainActor`. Use actors for shared mutable services and
`Sendable` values at task boundaries. Prefer structured tasks; check
cancellation for long operations. Swift 6 checks data isolation at compile
time. [Apple: Strict concurrency](https://developer.apple.com/documentation/swift/adoptingswift6),
[Swift language guide: Concurrency](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/concurrency/).

SwiftData is the preferred native candidate when persistent product data is
defined. Keep storage behind a repository boundary; test explicit saves and
failure handling. Define migration, backup, and deletion behavior before the
first persistent release. Do not add a model or CloudKit container now.
SwiftData supports in-memory stores for tests; cloud sync needs a CloudKit
entitlement. [Apple: Persistent model data](https://developer.apple.com/documentation/swiftdata/preserving-your-apps-model-data-across-launches).

## Platform expansion

Use adaptive SwiftUI layouts rather than fixed iPhone dimensions. Keep
navigation state explicit. `NavigationSplitView` supplies columns at wide
widths and collapses for narrow contexts. Test resizing as well as device
rotation. [Apple: NavigationSplitView](https://developer.apple.com/documentation/swiftui/navigationsplitview).

An iOS target can support iPhone and iPad. A future native Mac destination can
share SwiftUI code when settings and APIs overlap. Treat Mac Catalyst and
the unmodified iPad-on-Mac mode as separate product choices. A watchOS app
requires its own target. Do not claim these platforms are supported before
their app targets and runtime checks exist. [Apple: Multiplatform configuration](https://developer.apple.com/documentation/Xcode/configuring-a-multiplatform-app-target).

For Watch, share domain values and rules rather than an entire phone screen.
Choose independent operation or a paired companion flow when the Watch scope
is known. Watch Connectivity can transfer messages or files between paired
iOS and watchOS apps, including background transfers. Do not use immediate
delivery as a correctness requirement. [Apple: Watch Connectivity](https://developer.apple.com/documentation/WatchConnectivity?changes=__9&language=objc).

Use system text styles, semantic labels, native controls, and layouts that
support Dynamic Type. Check VoiceOver, contrast, reduced motion, dark mode,
keyboard focus, and clipped text as applicable. Cartory's large-text exclusion
is not adopted here. [Apple: Accessibility guidance](https://developer.apple.com/design/human-interface-guidelines/accessibility?changes=l__3&language=objc).

## Tests, privacy, and dependencies

Use Swift Testing for new Swift unit tests. Use XCTest and XCUIAutomation for
launch and interaction tests. Keep package tests separate from Simulator UI
checks so a fast host test cannot be confused with app validation. Add
performance tests when a real performance contract exists.
[Apple: Testing and performance](https://developer.apple.com/documentation/technologyoverviews/testing-and-performance).

Start with Apple frameworks and no production third-party dependency. Add a
dependency only for a concrete need, with a license review and a pinned
resolution. Track protected-resource descriptions, entitlements, collected
data, and required-reason APIs together. `PrivacyInfo.xcprivacy` must describe
actual use and stay valid; it is not a substitute for a data policy or consent.
[Apple: Privacy manifests](https://developer.apple.com/documentation/bundleresources/adding-a-privacy-manifest-to-your-app-or-third-party-sdk).

## Signing without paid membership

Simulator development can start now. Do not copy Cartory's development team,
commit signing identities, or invent a team ID. Keep unsigned local build
commands separate from future distribution commands.

A free Apple Account can enable personal device testing through Xcode's
Personal Team. Apple's published limits include ten App IDs, three test
devices per platform, and provisioning profiles that expire after seven days.
Rebuild and reinstall when provisioning expires. Paid membership is required
for App Store distribution and App Store Connect tools, including TestFlight;
Developer ID and notarization for Mac distribution also need membership.
[Apple: Membership comparison](https://developer.apple.com/support/compare-memberships/),
[Apple: Developer account overview](https://developer.apple.com/help/account/basics/about-your-developer-account).

`po4yka` is the requested project author name. It does not establish the legal
seller name in an eventual individual Apple Developer enrollment. Confirm
enrollment identity before store preparation. [Apple: Membership comparison](https://developer.apple.com/support/compare-memberships/).

## Local environment observation

The setup host reported Xcode 27.0 (27A266a), Apple Swift 6.4, XcodeGen
2.46.0, and SwiftLint 0.65.1. Apple's `xcrun swift-format` is present; its
version command returned `main`, so no semantic version is inferred.
Available runtimes include iOS 26.5 and watchOS 26.5. Existing Cartory
Simulators belong to other work; use a dedicated Cost Of Live Simulator.

These observations prove tool availability only. The setup handoff must
separately report project generation, host tests, Simulator build, Simulator
tests, and any visual inspection. Signing, physical-device testing, store
delivery, Mac runtime support, and Watch runtime support remain separate gates.

Web sources were retrieved on the research date. Version and membership
details can change; verify them again when updating the toolchain or preparing
distribution. Apple documentation sometimes required JavaScript; indexed
official article text supplied the cited content where direct rendering failed.
