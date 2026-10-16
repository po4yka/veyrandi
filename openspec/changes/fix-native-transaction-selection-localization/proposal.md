# Proposal

## Why

The actual largest-text Russian iPad Transactions screen shows the English Select action. The view requests the package key, but the catalog has no Select entry.

## What Changes

- Resolve Select as Выбрать in Russian and retain Select in English.
- Verify both selection and Done labels through the package localizer and native selection round trip.
- Preserve selected records, actions, scope and financial behavior.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: include native transaction selection in the package-catalog contract.

## Impact

The UI catalog, existing catalog tests and adaptive native Transactions checks. No dependency, schema, authorization or financial calculation changes.
