## MODIFIED Requirements

### Requirement: Controlled snapshot environment

Visual validation MUST select an explicit profile for Xcode build, SDK, runtime
build, device type, and host architecture. It MUST fix language, theme, text size,
and view dimensions. Unsupported environments MUST fail before comparison.
The current approved compiler tuple SHALL be Xcode 27.1 / 27A9275 and iOS Simulator
SDK 27.1. Historical profiles SHALL retain their complete original toolchain,
runtime, device identities and reference images. The later `adapt-iphone-duo`
change registers `xcode27.1-ios27.0` separately. Registering a compiler tuple SHALL
NOT itself record or accept references; explicit recording requires visual review
and comparison-mode validation. Normal comparison differences MUST remain failures.

#### Scenario: Different rendering environment

- **WHEN** a screenshot run uses an unsupported runtime, toolchain, or device
- **THEN** the command fails with the environment mismatch instead of choosing a fallback

#### Scenario: Approved compiler upgrade with an exact reference environment

- **WHEN** the current profile uses Xcode 27.1 / 27A9275 and SDK 27.1
- **THEN** the reference runtime stays iOS 27.0 / 24A434 on iPhone 17
- **AND** normal validation compares the separately reviewed profile without recording
- **AND** missing references or changed render pixels fail for review
- **AND** historical profiles remain bound to their original compiler tuples

## ADDED Requirements

### Requirement: Exact approved Apple toolchain

The CI metadata and Apple setup boundaries MUST require Xcode 27.1 / 27A9275,
Simulator SDK 27.1 and ARM64. The previous Xcode 27.0 / 27A266a and SDK 27.0 tuple
MUST be rejected. This selection MUST NOT modify global Xcode selection or use a
fallback runtime, compiler or SDK.

#### Scenario: Current metadata

- **WHEN** CI metadata reports the approved Xcode build, SDK, source commit and architecture
- **THEN** its identity names 27A9275 / 27.1 and retains runtime build 24A434

#### Scenario: Retired compiler or SDK

- **WHEN** either Xcode 27A266a or SDK 27.0 is reported
- **THEN** the existing CI metadata boundary fails instead of accepting a compatible tuple
