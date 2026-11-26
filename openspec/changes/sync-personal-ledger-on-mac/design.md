## Context

Both app targets can use the shared SwiftData command journal, authenticated encryption, and CloudKit transport. The Mac currently opens one local store.

## Goals / Non-Goals

Support opt-in sync of the selected personal book. Sharing invitations and distribution are outside this change.

## Decisions

Resolve each book through the existing registry. Verify a recovery kit against the cloud key record before selecting a new store. Keep keys in the device Keychain. Use the same command IDs, checkpoints, and encryption format on both platforms. A local save can succeed while the network is offline.

## Risks / Trade-offs

A local two-store test can verify encryption, replay, and balances. A live round trip also requires provisioned apps and a test Apple Account on both devices.
