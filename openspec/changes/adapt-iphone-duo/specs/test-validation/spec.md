# Duo toolchain validation delta

## ADDED Requirements

### Requirement: Exact native Duo build validation

The native Duo build SHALL use Xcode 27.1 and SDK 27.1. Reference CI and screenshot tests SHALL use the registered iPhone 17 with iOS 27.0 build 24A434. Duo-specific acceptance SHALL use iOS 27.1 build 24A94425, which supports only Duo. CI SHALL reject mismatched toolchains before building. Screenshot comparisons SHALL use a separate reviewed profile for that toolchain and runtime. Existing image references SHALL NOT be silently reused or overwritten for a different environment.

#### Scenario: Current toolchain identity

- **WHEN** CI starts a native build
- **THEN** it verifies the exact Xcode, SDK, and reference Simulator build registered for native validation
- **AND** a different toolchain fails before native execution

#### Scenario: New SDK image candidates

- **WHEN** screenshot candidates are recorded under Xcode 27.1
- **THEN** they are stored in a distinct rendering profile
- **AND** recording is followed by visual review and comparison-mode validation
