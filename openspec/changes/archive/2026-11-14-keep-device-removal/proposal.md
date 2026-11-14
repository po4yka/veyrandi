## Why

Remove device writes `removed` into the same iCloud record that each device rewrites on every sync. When the removed
device is in the middle of a sync, its next device write puts `removed: false` back, and the removal is lost. In a
shared book, any editor can also write a removal for another person's device, and that device then turns off sync.

## What Changes

- A removal is its own encrypted record for each device. Only Remove device and the first sync after a turn-on or
  join write it; the device write of a sync never changes it.
- A device follows a removal only when iCloud reports that the account that wrote the removal created the device's
  record. A removal from another account is counted as damaged and changes nothing.
- The first sync after a join, with the kit or a share link, clears the removal of this device, so a removed device
  can still come back.
- The device record no longer holds a removed flag. Unreleased data changes directly, with no migration.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `local-data-services`: add the device removal requirement to personal end-to-end encrypted iCloud sync.

## Impact

- `Sources/VeyrandiApplication/Sync`: sync models, the engine, and the per-book queue key.
- `Sources/VeyrandiIntegrations/Sync/CloudKitSyncTransport.swift`: report the writer of each fetched record.
- `Tests/VeyrandiIntegrationsTests/Sync`: the test cloud records a writer; device removal tests.
- `docs/architecture/security-and-recovery.md`: the device records paragraph.
