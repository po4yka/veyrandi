# Proposal

## Why

The owner selected Geist as the product typeface. The current shell and design
baseline use system type, so the choice needs local font resources and visible use.

## What Changes

- Use Geist for product content, with semantic text sizes and Dynamic Type.
- Bundle unchanged Regular, Medium, SemiBold, and Bold files and their OFL license.
- Keep native navigation, symbols, and system-owned controls.
- Update the design baseline and review both supported snapshot profiles.
- Avoid verbose Simulator diagnosis during intentional recording failures;
  retain strict result verification and normal comparison diagnostics.

## Capabilities

### New Capabilities

- `typography`: Local product typeface, semantic scaling, and native text behavior.

### Modified Capabilities

None. Existing test-validation requirements still apply.

## Impact

The SwiftUI module gains local resources and a small typography API. SwiftPM and
XcodeGen gain typography unit tests. There is no package, network service, data
change, permission, or platform expansion. The owner explicitly authorized the
font asset dependency; the unchanged font is distributed under OFL 1.1.
