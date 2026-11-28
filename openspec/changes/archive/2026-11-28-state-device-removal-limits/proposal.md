# Proposal

## Why

Remove device is cooperative: it writes a removal record, and the removed device stops sync and
deletes its keys when it next downloads (`docs/architecture/security-and-recovery.md`). A device
that ignores the record keeps the book key and can still read and change the book. The current
confirmation says only that the device "stops sync when it next connects", so a person who
removes a lost or stolen phone can believe that it is locked out. Full revocation was designed in
`revoke-removed-sync-devices`; five security reviews on 2026-11-15 showed that it needs a trusted
order or anchor that the current construction does not have, so it is parked. The owner chose to
state the limit now.

## What Changes

- The Remove device confirmation states that the device stops sync and deletes its keys when it
  next connects, and that a device that someone else holds can ignore this and keep reading and
  changing the space.
- The "Device removal" requirement states that a removal does not change the book key.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `local-data-services`: "Device removal" states its limit and the confirmation text.

## Impact

- `Sources/VeyrandiUI/Sync/NativeSyncReviewSections.swift` and `Localizable.xcstrings` (English and
  Russian).
- `openspec/changes/implement-open-native-gaps/status-2026-11-15.md` (SE-12).
