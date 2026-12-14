---
paths:
  - project.yml
  - Package.swift
  - Sources/VeyrandiCore/AppIdentity.swift
  - tools/verify-project.py
  - tools/verify-release.sh
  - App/Info.plist
  - App/InfoPlist.xcstrings
---
# product-identity Specification

## Purpose
Define the public name, developer, bundle identifier, and technical names of Veyrandi, and the toolchain that validates them. Keep the product idea, existing data, and recorded evidence when the identity changes.

## Requirements

### Requirement: Consistent public identity

The shared identity and displayed home title SHALL use `Veyrandi`.
The developer SHALL remain `po4yka`. The application bundle identifier SHALL be
`dev.po4yka.veyrandi`.

#### Scenario: Read the shared identity

- **WHEN** a caller reads the public AppIdentity values
- **THEN** name is `Veyrandi`, developer is `po4yka`, and bundleIdentifier is `dev.po4yka.veyrandi`

#### Scenario: Open and restore the app

- **WHEN** the application launches, returns from background, or relaunches
- **THEN** the home title identifies `Veyrandi`
- **AND** existing shell behavior remains available

### Requirement: Consistent technical graph

The package, module, target, scheme, project, and tooling names SHALL use the
`Veyrandi`, `veyrandi`, or `VEYRANDI` form appropriate to their syntax.
The generated project SHALL match project.yml. The four existing test lanes SHALL
remain available without aliases for the previous unreleased technical names.

#### Scenario: Generate and validate the renamed graph

- **WHEN** XcodeGen generates the project and the current validation tools run
- **THEN** the renamed modules resolve and the generated project matches project.yml
- **AND** unit, UI, e2e, and image comparisons use the current identity

### Requirement: Preserve data and truthful evidence

The rename MUST NOT delete existing local application data or alter recorded
validation outcomes. Normalized historical command examples MUST identify that
they use current naming and are not transcripts of newly executed commands.

#### Scenario: Rename an unpublished application

- **WHEN** the development bundle identifier changes
- **THEN** existing data containers are retained
- **AND** current validation is recorded separately from historical evidence

### Requirement: Product idea

README SHALL state that Veyrandi is a phonetic reworking of Verðandi. It SHALL
explain that financial decisions determine how a person uses life time: work
turns time into money, and purchases, subscriptions, and savings show where that
resource goes.

#### Scenario: Read the product introduction

- **WHEN** a reader opens README
- **THEN** the name origin and the owner's life-time idea appear in the introduction

### Requirement: Xcode 27 validation

Local and CI validation SHALL use Xcode 27.0 build 27A266a and iOS Simulator
SDK 27.0. CI SHALL run on an ARM64 Mac runner that provides this toolchain and
SHALL verify it before validation. Rendering profiles SHALL retain exact runtime
builds and device types. Earlier toolchain profiles SHALL be rejected, with no
fallback or copied cross-profile baselines.

#### Scenario: Select the current rendering toolchain

- **WHEN** the observed rendering environment matches a supported Xcode 27 profile
- **THEN** validation selects only that profile and its reviewed baselines

#### Scenario: Use a retired rendering toolchain

- **WHEN** the observed rendering environment uses an earlier Xcode toolchain
- **THEN** validation fails before comparison with an unsupported-environment error
