# Proposal

## Why

Xcode 27.0 with Swift 6.4 is the only toolchain that the project and CI use. The package manifest still
declares tools 6.2, and both manifests leave the Swift 6.4 upcoming features off. These features are
the candidates for the next language mode. Without them, code can use a protocol type without `any`,
use members of a module that the file does not import, and export imported types by accident. Async
functions also run with the old executor rules. The skills now teach the Swift 6.4 rules, so the code
must follow the same rules.

## What Changes

- `Package.swift` declares Swift tools 6.4 and enables, for every target: `ExistentialAny`,
  `MemberImportVisibility`, `InternalImportsByDefault`, `InferIsolatedConformances`,
  `NonisolatedNonsendingByDefault`, and `ImmutableWeakCaptures`.
- `project.yml` enables the same features for the Xcode targets. `SWIFT_APPROACHABLE_CONCURRENCY` is
  `YES`. Default actor isolation stays `nonisolated`. The generated project is regenerated.
- Sources and tests import each module whose members they use. A file that exposes a module's types in
  public declarations uses `public import`.
- `FXProviderClient.fetch` is `@concurrent`, so network reads and parsing stay off the caller's actor.
- A tool test keeps the two manifests equal.
- `docs/code-quality.md` and `docs/architecture/module-contracts.md` describe the settings and the
  `@concurrent` rule.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: the package and the Xcode project build with the same Swift 6.4 language
  settings.

## Impact

Changes `Package.swift`, `project.yml`, `Veyrandi.xcodeproj`, imports in about 130 Swift files, one
`@concurrent` annotation, a new `tools/tests/test_swift_settings.py`, and two documents. Financial
behavior, stored formats, and the user interface do not change.
