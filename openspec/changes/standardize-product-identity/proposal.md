# Standardize product identity

## Why

The owner selected Cost Of Life (CoL) and requires consistent naming throughout
the project. The current shell, graph, tools, and documents use a different name.

## What Changes

- Use `Cost Of Life (CoL)` as the displayed product name.
- Use `CostOfLife` for technical product, module, target, scheme, and path names.
- Use `dev.po4yka.costoflife` for the application bundle identifier.
- Update current documentation, local project skills, tooling variables, test
  contracts, and generated project output together.
- Use Xcode 27.0 and SDK 27.0 for local and hosted validation; use the hosted
  `xcode-27` runner and an exact iOS 27 rendering profile.
- Record and inspect intentional title changes in supported snapshot profiles.
- Retire earlier toolchain baselines into ignored local output.
- Preserve original historical evidence in ignored local copies before normalizing
  its product labels. Mark normalized historical commands as current equivalents.
- Remove other-application references from current technical documentation, as
  previously requested; preserve those source documents in ignored output.

## Capabilities

### New Capabilities

- `product-identity`: one public name and consistent shared, app, and tooling identity.

### Modified Capabilities

None. Reuse the existing test-validation scenarios for lifecycle and appearance.

## Impact

Identity constants, SwiftPM modules, XcodeGen graph and generated output, testing
scripts, CI references, docs, and image references. Existing unrelated work is
preserved. No financial behavior, data migration, service, or new platform is added.
A new bundle identifier uses a separate development container; existing containers
and local data are retained.
