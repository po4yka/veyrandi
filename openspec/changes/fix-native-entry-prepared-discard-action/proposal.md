## Why

Make authoritative prepared-draft discard reachable. Current native entry exposes recovery paths that do not honor their session boundary.

## What Changes

Remove the permanent prepared-state UI prohibition. The session remains the authority boundary and busy controls prevent competing actions. Keep editing and Pause retain the exact intent. Confirmed discard awaits abandonment and raw removal; it never assumes that a failed acknowledgement means a failed write.

## Capabilities

### New Capabilities
None.

### Modified Capabilities
- `ledger-models`: native entry recovery and confirmed cancellation.

## Impact

Entry session, Add routing/controls, focused public tests and installed native fixtures. No finance/schema/dependency changes.
