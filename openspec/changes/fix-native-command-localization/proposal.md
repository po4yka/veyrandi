# Native command localization

## Why

Nine literal keys used by native command and field labels have no package catalog entries on current Main. Russian interfaces therefore lack their specified translations. A parallel change already translated From date; retain that valid entry and cover it in the same regression.

## What Changes

- Add manual English and Russian entries for the nine missing literal keys in the delta; preserve From date.
- Verify every pair through the public `Localizer` boundary in one parameterized test family.
- Preserve existing catalog entries, including Data, Select and Done, and existing UI behavior.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: Require the ten native command and field labels to resolve in both supported languages.

## Impact

Only the shared UI catalog, its public catalog regression test, and this change are affected. No dependency, command authority, data model, or navigation change is required. Catalog resolution does not prove native layout acceptance.
