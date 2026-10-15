## Why

Keep entry creation behind successful draft recovery. Current native entry exposes recovery paths that do not honor their session boundary.

## What Changes

The session owns draft-read readiness independently of defaults availability and write failures. Add automatic routing and recent routing must open only after a successful session start. Retry reads the complete scoped family. No persistence schema, authority, or financial rules change.

## Capabilities

### New Capabilities
None.

### Modified Capabilities
- `ledger-models`: native entry recovery and confirmed cancellation.

## Impact

Entry session, Add routing/controls, focused public tests and installed native fixtures. No finance/schema/dependency changes.
