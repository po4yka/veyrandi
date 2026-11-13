## Why

/Applications/Xcode.app was replaced in place by Xcode 27.2 (27B52) with iOS Simulator SDK 27.2. The owner approved this exact re-pin on 2026-10-30. The active 27.1 pins now reject the installed toolchain.

## What Changes

- Require Xcode 27.2 / 27B52 and iOS Simulator SDK 27.2 in active CI checks, graph metadata and documentation.
- Retain iOS 27.0 / 24A434 (main tests and reference snapshots), the iOS 27.1 / 24A94425 Duo runtime and the registered iOS 26.5 / 23F77 runtime, with all device types and deployment targets unchanged.
- Register the new compiler/SDK tuple for the `xcode27.1-ios27.0` snapshot profile, keeping its key and every reference image unchanged. Normal comparison stays required and any image difference stays red pending review.
- Reject the retired Xcode 27.1 / 27A9275 / SDK 27.1 tuple without a compatibility or fallback path.

## Capabilities

### Modified Capabilities

- `test-validation`: exact current toolchain and snapshot comparison requirements.

## Impact

README, CI and testing documentation, project.yml and its generated Xcode version metadata, snapshot environment configuration, Apple setup action, ci-ios.py and focused Python regression tests. No app behavior, dependencies, global Xcode selection, runtime or device state, reference recording or baseline image edits. The `upgrade-xcode-27-1` change and other historical evidence keep their original toolchain attribution.
