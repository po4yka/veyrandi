## Why

Actor reentrancy lets two concurrent completions of one retained authorization call the source adapter twice before either receipt is saved. One original completion must own one dispatch and return one canonical result to matching callers.

## What Changes

- Coordinate identical in-flight completion requests without blocking explicit local cancellation.
- Reject a conflicting request that reuses an in-flight identity.
- Preserve original receipts, current authority checks before joined disclosure, and owner cancellation before acceptance.
- Cover concurrent calls with real isolated ledger and connection stores and a controlled suspended adapter.

## Capabilities

### New Capabilities

- `financial-connectors`: Add concurrent original-completion coordination to the foundation contract introduced by `integrate-native-connector-provenance-foundation`.

### Modified Capabilities

None. The foundation capability is not yet synchronized to the canonical specs.

## Impact

Only NativeConnectorHost, its focused authorization tests and this change. No concrete provider, transport, financial ingestion, schema, dependency or UI change.
