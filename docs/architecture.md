# Architecture

## Decisions

Cost Of Life (CoL) starts with iOS 26, Swift 6 language mode, and SwiftUI.
SwiftPM owns reusable modules; XcodeGen owns
the application and test graph. Swift Testing covers module behavior. XCTest
covers application launch and UI interaction.

Use Swift's strict concurrency checks. UI state and UI composition belong on
`MainActor`. Pure values and domain behavior stay independent of UI frameworks.
Use actors when a service owns mutable state; define cancellation and errors at
the service boundary. Do not start unstructured tasks to hide isolation errors.

## Ownership

| Path | Responsibility |
| --- | --- |
| `App/` | iOS entry point, scenes, capabilities, app composition |
| `Sources/CostOfLifeCore/` | Platform-neutral values and behavior |
| `Sources/CostOfLifeUI/` | Shared SwiftUI views and presentation |
| `Tests/` | Swift Testing tests for portable modules |
| `UITests/` | XCTest checks on iOS Simulator |
| `project.yml` | Xcode targets, build settings, resources, schemes |
| `config/` | Optional local signing configuration |

The first core value contains product identity only. It does not define spending,
currency, health, or other product behavior before the first feature contract
exists. See `product-brief.md` for the
owner's initial finance, investment, subscription, and AI scope.
The initial screen displays the app identity and its setup status.

## Platform sequence

1. iPhone and iPad: develop and validate the first product flow in the current
   universal target. Validate adaptive navigation, resizing, keyboard input,
   large text, and multitasking as features arrive. See the design baseline in
   `../DESIGN.md`.
2. macOS: add a native app target and platform shell. Reuse core behavior and
   suitable SwiftUI views. Design commands, windows, and pointer input explicitly.
3. watchOS: add a small companion target for selected quick tasks. Reuse portable
   values; decide synchronization after the product and data contracts exist.

SwiftPM declares iOS 26, macOS 26, and watchOS 26 compatibility for shared
modules. Only the iOS app target exists. A declaration is not runtime validation
on another platform.

## Data and design decisions still open

Use system controls, semantic colors, localized strings, Dynamic Type, and
VoiceOver in the shell. A design system dependency is not needed for setup.
Persistence, networking, cloud sync, analytics, App Intents, widgets, and payment
features must follow a concrete product need. If local persistence is selected,
consider SwiftData at an adapter boundary, use fresh development/test stores,
and define backup tests. The pre-release data policy in AGENTS.md applies.
Do not introduce a cloud entitlement or a server contract during this setup.

## Privacy and distribution

The shell collects no data, requests no protected resources, has no network
client, and includes a privacy manifest that declares no tracking or collected
data. Update the manifest and usage descriptions when behavior or SDKs change.
Use Keychain for future credentials. Evaluate required-reason APIs for every SDK.

Keep team IDs, provisioning profiles, certificates, and credentials out of Git.
`config/Local.xcconfig` can supply a personal team for local device work. A signed
archive, TestFlight, App Store distribution, and macOS notarization need a
separate account and release setup.
