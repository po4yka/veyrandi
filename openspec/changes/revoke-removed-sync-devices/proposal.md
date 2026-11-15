# Proposal

## Why

Remove device is cooperative today: it writes a removal record, and the removed device
deletes its keys when it next downloads (`docs/architecture/security-and-recovery.md`,
"It is not a key rotation"). A device that ignores the record keeps the book key and the
recovery kit, so it can read every record written after its removal. Every device holds
the kit, and the kit unwraps every book key in iCloud, so a key rotation alone does not
help. The backlog row SE-12 (`openspec/changes/implement-open-native-gaps/`) requires that
a removed device "can no longer open the synced data". The owner chose a full revocation on
2026-11-15: a new book key, a new recovery kit, and a key grant for each remaining device.

## What Changes

- Each turn-on or join gets its own sync device ID with an X25519 key pair (grants) and an Ed25519
  key pair (signatures), kept in the device-only Keychain.
- A signed, hash-chained rotation chain in the share directory records each key epoch, the
  authorized devices, and the revoked devices. It replaces the removal record and only grows.
- Remove device writes a new manifest: a new epoch key and a new recovery kit, sealed for each
  remaining device in an authenticated HPKE grant. The person saves the new kit once. The key
  record and every epoch record are sealed under the new kit, so the old kit opens nothing.
- A device uses an epoch key only when it matches the commitment of an accepted manifest, and it
  uploads nothing while the chain names an epoch whose key it does not hold.
- Version 1 of this design failed a security review on 2026-11-15; design.md maps each finding to
  its answer. The stated limits (design.md, Limits) stay.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `local-data-services`: "Device removal" uses the signed chain and a new sync device ID at a
  rejoin; new requirements for the key and kit rotation, the signed chain, and the grants.

## Impact

- `Sources/VeyrandiApplication/Sync/`: the engine device records, the sharing service (the
  directory, rotation, key refresh), the crypto and key store protocols.
- `Sources/VeyrandiIntegrations/Sync/`: `CryptoKitSyncCrypto` (HPKE), `NativeSyncKeychain`
  (device private key, kit replacement).
- `Sources/VeyrandiUI/Sync/`: the removal confirmation and the new kit display.
- `docs/architecture/security-and-recovery.md`: the construction and its limits.
- The device record, key record, directory, and removal formats change directly (pre-release
  policy: no migration). The removal record format is retired.
