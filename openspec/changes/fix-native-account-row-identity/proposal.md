## Why
Actual hidden Overview account rows for accepted EUR500 and EUR100 have identical spoken labels. The shared account detail row and generic title do not identify which account is open.

## What Changes
- Use the existing validated full-book account-unit ordinal for hidden rows and detail context.
- Keep visible original names, the existing ISO caption and amount styling.
- Add a two-account hidden navigation regression and public accepted-identity regression.

## Capabilities
### New Capabilities
### Modified Capabilities
- `ledger-models`: distinct hidden account-unit presentation.

## Impact
NativeAccountList.swift, focused tests and existing NativeAccountUnitLabel dependency. No financial calculation, schema, App, graph, catalog, tint or amount typography change.
