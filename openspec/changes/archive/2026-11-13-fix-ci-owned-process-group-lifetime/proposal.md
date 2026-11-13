# Proposal

## Why

A completed signature command failed during unconditional process-group cleanup before Goal regression tests could start. On Darwin, a zombie-only group can return EPERM. Reaping its leader before cleanup also releases the ownership anchor.

## What Changes

- Observe child exit without reaping the owned group leader, including registration after a direct child has already exited.
- Reap a zombie-only group without sending signals. Retain bounded cleanup of live descendants and every real cleanup denial.
- Preserve command status, phase deadlines, cancellation, exact native inventories and all acceptance gates.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `test-validation`: owned native-command cleanup retains process-group ownership until live descendants finish.

## Impact

Only `tools/ci-ios.py`, its public-boundary Python tests and this change. Uses existing macOS Python kqueue and bounded process metadata; no dependency, app behavior or device mutation is added.
