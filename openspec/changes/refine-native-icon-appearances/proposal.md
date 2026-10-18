# Proposal

## Why

Clear renders expose bright seams at semantic boundaries. Tinted Dark and small symbol renders lose material separation. The owner requested six improvements with one main commit and remote push for each.

## What Changes

- Remove native seam highlights while keeping source RGBA and masks exact.
- Improve Mono tonal hierarchy for all 27 retained designs.
- Set optical scale by composition after matched small-size comparison.
- Separate coin, ribbon, and textile values in Mono symbols.
- Extend actual system captures across tint, brightness, wallpaper, size, and system surfaces; include a physical iPhone when connected and signed.
- Add a dependency-free, regression-tested collection validator and run it in normal checks.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `application-icon`: extend the capability defined by integrate-primary-norn-icon with refined appearances, optical placement, and artifact integrity.

## Impact

Retained native artwork, primary App icon resource, comparison gallery, icon validation tools and checks. No application business logic, financial data, new production dependency, or deployment-floor change.
