# Apple platform setup research

Research date: 2026-10-03. Owner: `po4yka`. Product name: **Veyrandi**.
Bundle namespace: `dev.po4yka`.

This report separates observed repository settings from proposed decisions.
The owner specified finance, expense, investment, subscription tracking, and
AI analysis during setup. See `product-brief.md`. The first flow and data model
remain open; this setup does not create a ledger, backend, or sync requirement.

## Project baseline

Use Swift 6 language mode, SwiftUI, Observation, local Swift packages, and
XcodeGen. The current manifests set the deployment floor to iOS 27.0.
Do not raise the deployment target just because the local compiler is newer.
This baseline excludes older iPhones that cannot run iOS 27; reconsider it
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
failure handling. Use fresh development and test stores under the pre-release
data policy; define backup and user-authorized deletion behavior when storage
enters scope. Do not add a model or CloudKit container during setup.
SwiftData supports in-memory stores for tests; cloud sync needs a CloudKit
entitlement. [Apple: Persistent model data](https://developer.apple.com/documentation/swiftdata/preserving-your-apps-model-data-across-launches).

## Platform expansion

Use adaptive SwiftUI layouts rather than fixed iPhone dimensions. Keep
navigation state explicit. `NavigationSplitView` supplies columns at wide
widths and collapses for narrow contexts. Test resizing as well as device
rotation. [Apple: NavigationSplitView](https://developer.apple.com/documentation/swiftui/navigationsplitview).

An iOS target can support iPhone and iPad. The native Mac ledger uses a separate target and shares
financial rules and persistence with the iOS app. Treat Mac Catalyst and
the unmodified iPad-on-Mac mode as separate product choices. A watchOS app
requires its own target. Do not claim these platforms are supported before
their app targets and runtime checks exist. [Apple: Multiplatform configuration](https://developer.apple.com/documentation/Xcode/configuring-a-multiplatform-app-target).
The [iPad](../.agents/skills/ipados-adaptive/SKILL.md) and
[Mac readiness](../.agents/skills/macos-readiness/SKILL.md) skills apply these
rules to current work.

For Watch, share domain values and rules rather than an entire phone screen.
Choose independent operation or a paired companion flow when the Watch scope
is known. Watch Connectivity can transfer messages or files between paired
iOS and watchOS apps, including background transfers. Do not use immediate
delivery as a correctness requirement. [Apple: Watch Connectivity](https://developer.apple.com/documentation/WatchConnectivity?changes=__9&language=objc).

Use system text styles, semantic labels, native controls, and layouts that
support Dynamic Type. Check VoiceOver, contrast, reduced motion, dark mode,
keyboard focus, and clipped text as applicable. Support accessibility text sizes. [Apple: Accessibility guidance](https://developer.apple.com/design/human-interface-guidelines/accessibility?changes=l__3&language=objc).

## Document capture on the Mac

The macOS 27.3 SDK declares [RecognizeDocumentsRequest](https://developer.apple.com/documentation/vision/recognizedocumentsrequest) for macOS 26 and [ImageAnalyzer](https://developer.apple.com/documentation/visionkit/imageanalyzer) for macOS 13. The native Mac interface of VisionKit has no document camera or live data scanner controller. Use the file panel and file drop. Use the same Vision request as on iOS for text lines and their positions. PDFKit reads the text of a PDF page. A page without text goes to Vision. The Mac app requests no camera or photo library permission for these paths.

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
The manifest and the App Privacy answers count data as collected only when the
developer or a third-party service keeps it beyond the request: the cloud AI
provider that the person selects gets the financial context and the text
(linked to the provider account), the ChatGPT plan sign-in sends OpenAI a
stable host identifier of the install (a device ID, linked), and Apple Maps
gets the position to name a place (not linked). Members of a shared book are
not third parties. Data
in the person's own iCloud is encrypted on the device, and the developer cannot
read it, so it is not collected. CloudKit user records and the e-mail or phone
lookup of a share invitation are Apple's processing, not a collection by the
app. `tools/tests/test_privacy_manifest.py` pins this list.
[Apple: Privacy manifests](https://developer.apple.com/documentation/bundleresources/adding-a-privacy-manifest-to-your-app-or-third-party-sdk).

## Signing without paid membership

Simulator development can start now. Do not commit signing identities or invent
a team ID. Keep unsigned local build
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
At setup, available runtimes included iOS 26.5 and watchOS 26.5. Simulators for
other work remain separate; use a dedicated Veyrandi Simulator. Current
Xcode 27 profiles and runtime requirements are in `testing.md` and `ci.md`.

These observations prove tool availability only. The setup handoff must
separately report project generation, host tests, Simulator build, Simulator
tests, and any visual inspection. Signing, physical-device testing, store
delivery, and Watch runtime support require separate checks. Current Mac desktop coverage
is documented in [Mac ledger tests](testing.md#mac-ledger).

Web sources were retrieved on the research date. Version and membership
details can change; verify them again when updating the toolchain or preparing
distribution. Apple documentation sometimes required JavaScript; indexed
official article text supplied the cited content where direct rendering failed.
