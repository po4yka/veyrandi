# Transaction search and row semantics

## Why
Normal record rows announce a selection state outside selection mode. Hidden search omits the required explanation that amount matching is off.

## What Changes
Limit selection accessibility values to selection mode. Show a localized hidden-search explanation without changing search matching or financial data.

## Capabilities
### Modified Capabilities
- `ledger-models`: native record search and selection presentation.

## Impact
Transactions root, English/Russian copy and installed-app regression.
