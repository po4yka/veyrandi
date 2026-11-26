## Why

A device clock change can prevent a valid edit or hide conflict details. Large books and repeated restores also increase the cost of reading, writing and transferring financial data.

## What Changes

- Preserve causal order through clock changes. Show the two financial records in a conflict.
- Validate current archive structure independently of JSON formatting. Keep data access and maintenance within their authorized scopes.
- Support independent restored books, linked financial operations and transfer of related book data. Keep readable evidence through repeated restores.
- Measure large ledger writes, journal processing and attachment lists.

## Capabilities

### Modified Capabilities

- `ledger-models` for record time, period activity and linked operations.
- `local-data-services` for archive input, authorization, cleanup, sync and restore.

## Impact

The change affects Core, Application, Persistence, Integrations and native app composition. All tests use disposable books. Service acceptance on real iCloud accounts needs separate access.
