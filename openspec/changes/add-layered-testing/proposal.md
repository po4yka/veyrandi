# Proposal

## Why

The app has one unit test and one launch test. It needs separate unit, UI,
end-to-end, and screenshot checks before product features grow.

## What Changes

- Keep Swift Testing for shared rules and native XCTest UI automation for app tests.
- Add a separate lifecycle e2e target and a test-only image comparison dependency.
- Add reviewed home screen baselines for fixed phone, tablet, theme, and text sizes.
- Add test lanes, strict environment checks, result artifacts, and testing guidance.

## Capabilities

### New Capabilities

- `test-validation`: observable validation lanes, visual regression failures,
  controlled baseline recording, and evidence for the existing application shell.

### Modified Capabilities

None. The development workflow and pre-release policy remain active.

## Impact

XcodeGen targets, Simulator scripts, CI, test-only Swift packages, and agent guides.
No finance feature, service, persistence, signing, or production dependency is added.
