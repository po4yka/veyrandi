# Define the Veyrandi product design

## Why

The owner has completed a design interview. Future screens need one design
baseline that preserves those decisions and the existing financial contracts.

## What Changes

- Add root `DESIGN.md` with owner decisions, selected visual defaults, screen
  hierarchy, platform layouts, interaction states, and acceptance flows.
- Link the baseline from repository guidance and align the first-release device
  statements with the owner's iPhone and iPad decision.
- Record the documentation scope and observed validation in this change.
- Keep research reports, reference-product details, and source media in ignored
  local output. The design document contains this product's decisions only.

## Capabilities

### New Capabilities

None. This change records future product design; it implements no application
behavior. `.openspec.yaml` uses `skip_specs: true` for this documentation scope.

### Modified Capabilities

None. Existing financial, statistical, AI, and sharing contracts retain ownership.
Future implementation changes must specify and test their own bounded scenarios.

## Impact

Documentation only: DESIGN.md, its repository entry points, device-scope guidance,
and this change's artifacts. The separately
requested uniform product identity is implemented in standardize-product-identity.
This design change selects no production data schema, SDK, target, or provider.

Acceptance: capture every confirmed choice, distinguish designer defaults,
keep source links valid, include accessibility and failure states, and run the
applicable repository gate. Production TDD is not applicable to this change
because it does not change production behavior.
