# Design

## Settings

Swift 6.4 has no new language mode. The Swift 7 candidates are upcoming features. All six are enabled
in both manifests. `ImmutableWeakCaptures` has no Xcode build setting, so `OTHER_SWIFT_FLAGS` passes it.
`SWIFT_APPROACHABLE_CONCURRENCY` applies only to Swift 4 and 5 modes in Xcode 27, so the two
concurrency features also have explicit `SWIFT_UPCOMING_FEATURE_*` settings.

Default actor isolation stays `nonisolated`. The module contracts keep Application, Core, and
Integrations off the main actor, and the UI code already marks its types `@MainActor`.

## Execution change

With `NonisolatedNonsendingByDefault`, a nonisolated `async` function runs on the caller's actor. The
review found 16 such functions, all in the exchange-rate path. `FXRateService` is an actor and starts
`provider.fetch` in a task on that actor. Without a change, the reply would be parsed on the actor and
other reads would wait. `FXProviderClient.fetch` is therefore `@concurrent`, which keeps the previous
executor for the whole provider read. The other functions are small or are called from that function.
The app and UI code have no nonisolated async functions.

## Migration method

`swift package migrate` cannot apply fix-its when a missing import stops the build. A scratch script
read the compiler errors, added each missing import, and made an import `public` where a public
declaration needed it. `swift-format` and a sort of each import block keep the lint rules.

## Test

`tools/tests/test_swift_settings.py` reads `swift package dump-package` and the `settings.base` block
of `project.yml`. It fails when a target or the Xcode settings miss a feature.

## Analyzer false positives

SwiftLint's `unused_import` analyzer does not count member-only uses. Under `MemberImportVisibility`
two files need an import only for members: `DifferenceSentence+String.swift` (Foundation, for the
`String.LocalizationValue` interpolation) and `OrbStatusLayoutTests.swift` (CoreFoundation, for
`CGFloat` literals). Without the import the macOS package build fails; with it the analyzer reports
an unused import. Each file has one named `swiftlint:disable:next unused_import` with the reason, as
`docs/code-quality.md` allows for a framework constraint.
