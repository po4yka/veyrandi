## Why

The installed Xcode changed to 27.1 (27A9275) and its SDK 27.1. The previous SDK 27.0 path is absent, so the in-progress semantic analysis cannot qualify the old pinned environment. The owner approved the exact new toolchain.

## What Changes

- Require Xcode 27.1 / 27A9275 and iOS Simulator SDK 27.1 in active CI checks, graph metadata and documentation.
- Retain iOS 27.0 / 24A434 and the registered iOS 26.5 / 23F77 runtimes, device types, deployment targets and strict ownership guards.
- Register the new compiler/SDK tuple for the existing snapshot profiles, keeping every reference image unchanged and requiring normal comparison. Any image difference remains red pending review.
- Reject the retired compiler/SDK tuple without compatibility or fallback paths. Historical evidence retains its original toolchain attribution.

## Capabilities

### Modified Capabilities

- `test-validation`: exact current toolchain and snapshot comparison requirements.

## Impact

README, CI/testing documentation, project.yml and its generated Xcode version metadata, snapshot environment configuration, Apple setup action, ci-ios.py and focused Python regression tests. No app behavior, dependencies, global Xcode selection, runtime/device state, reference recording or baseline image edits.
