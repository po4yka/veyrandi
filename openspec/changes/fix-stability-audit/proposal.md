## Why

The stability audit found paths that can lose parts of a cloud copy, prevent recovery, or leave the app in an incorrect state. Fix the confirmed paths and verify the reported platform behavior at the affected boundaries.

## What Changes

- Preserve a complete copy through device removal and let a person reconnect a kept copy.
- Enforce the agent grant and book boundaries during review, and protect locked and hidden screens.
- Correct numeric bounds, import parsing, usage accounting, and task cleanup.

## Capabilities

### Modified Capabilities

- `local-data-services` updates the contract for reconnecting a kept cloud copy.
- `agent-access` keeps Mac agent tokens out of client arguments and configuration.
- `agent-history-import` updates the contract for a pending import when a grant ends.

## Impact

The changes affect the Apple apps, the local CLI, the Swift packages, and their tests. The device removal design in `revoke-removed-sync-devices` supplies the copy publication and retry rules.
