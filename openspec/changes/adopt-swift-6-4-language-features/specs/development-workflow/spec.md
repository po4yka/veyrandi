## ADDED Requirements

### Requirement: Package and Xcode targets use the same Swift 6.4 language settings

The package manifest MUST declare Swift tools 6.4 and Swift 6 language mode. Every package target and
every Xcode target MUST enable the upcoming features `ExistentialAny`, `MemberImportVisibility`,
`InternalImportsByDefault`, `InferIsolatedConformances`, `NonisolatedNonsendingByDefault`, and
`ImmutableWeakCaptures`. Default actor isolation SHALL stay `nonisolated`. The repository check MUST
fail when the two manifests differ in these settings.

#### Scenario: A package target misses a feature

- **WHEN** a target in `Package.swift` does not enable one of the six features
- **THEN** the repository check fails and names the target

#### Scenario: The Xcode project misses a feature

- **WHEN** the `project.yml` base settings do not enable one of the six features
- **THEN** the repository check fails and names the setting
