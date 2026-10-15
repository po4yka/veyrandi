# Proposal

## Why

The hidden-restore test fails waiting for the restore command after verified backup delivery. Other callers scroll to this command; this caller does not. Actual native evidence must distinguish an offscreen command from a product failure.

## What Changes

- Capture the original restore command geometry and screenshot before and after the unchanged readiness wait.
- Correct bounded test navigation only if the observed native run proves an offscreen command.
- Keep all backup delivery, restore, privacy assertions and deadlines unchanged.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `test-validation`: Verify restore navigation reaches the real native command before testing hidden financial labels.

## Impact

Only the hidden-restore case in `UITests/NativeBackupTests.swift` and this change are in scope. Production restore behavior is unchanged. No dependency or stored-data change applies.
