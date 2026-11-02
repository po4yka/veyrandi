## Why

Hidden account selectors and retained captions expose saved user names that can contain exact amounts or direction. Generic same-currency labels also do not identify the chosen financial account.

## What Changes

- Use one scoped account-unit label projection before visible and spoken output.
- Derive hidden neutral ordinals from the complete accepted unit order, not filtered choices.
- Patch only assigned Entry, funding and transaction movement label consumers.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ledger-models`: Native account labels preserve scoped identity while masking saved names.

## Impact

Only UI and focused tests change. No persisted names, financial schema, command identities, source authority or arithmetic change. App, Data, catalog, graph, Debt repayment and account list ownership stay with Root or B.
