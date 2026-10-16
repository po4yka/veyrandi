## Why

The root accessibility fixtures still launch without accepted first-account setup and wait for earlier empty shell components. They cannot inspect the current installed native roots through that contract.

## What Changes

- Update only the two every-root methods to use the existing real accepted setup helper.
- Wait for each current native destination before its original semantic accessibility audit.
- Keep all four enforced audit types and all five original method identities.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `test-validation`: accepted-root semantic accessibility fixture reachability.

## Impact

Only UITests/ShellAccessibilityTests.swift plus this bounded change. Menu three methods and their helper remain byte-identical; no44pt frame assertion or Menu fix is included. Main4690dcd7 already provides acceptedContentIdentifier through the Toolbar test file. No production view, palette, audit filter, baseline or graph changes.
