# Proposal

## Why

Remove device is cooperative today: it writes a removal record, and the removed device
deletes its keys when it next downloads (`docs/architecture/security-and-recovery.md`,
"It is not a key rotation"). A device that ignores the record keeps the book key and the
recovery kit, so it can read every record written after its removal. The backlog row SE-12
(`openspec/changes/implement-open-native-gaps/`) requires that a removed device "can no longer
open the synced data". The Mac security audit of 2026-12-04 found the same limit again. The owner
chose a full revocation on 2026-11-15 and resumed it on 2026-12-04: a new book key, a new
recovery kit, and a key grant for each remaining device.

Versions 1 to 3.1 of the design failed their reviews, because a removed device on the same Apple
Account can still write to iCloud and CloudKit gives no trusted order. Version 4 selects an
anchor that needs no order: a device changes its iCloud copy only when the person gives it a
proof of the new kit. Version 5 answers the review of version 4. Version 6 limits the proof to a
kit that the device never held, because the removed device holds each earlier kit. Version 7 checks
the proof against a key record in the zone of the copy, because the removed device can replace
the key record in the default zone at any time. Version 8 answers the local defects that the
review of version 7 found. Version 9 removes the order of two removals of one copy: a device never
enters a copy that replaces a copy that it left. Version 10 turns that rule round, because a
removed device could write the replaced value again: each copy holds a parent proof, made with
the kit of each copy that it continues, a device enters only a copy that continues its own, and
the copies of two removals are joined by a removal whose copy continues both (owner decision of
2026-12-05). Version 11 gives a device whose copy was lost a way to make a new copy that
continues it, and lets each copy carry the parent keys of the copies that it continues, so that
a device that did not move through several removals still enters the newest copy.

## What Changes

- Remove device creates a new book key, a new recovery kit, and a new iCloud copy (a new zone
  with its own key record) that holds the book under the new key. The old key and the old kit open
  nothing in it. The removal record format is retired.
- Each device publishes an X25519 public key in its device record. The removal writes a grant
  with the new kit for each remaining device.
- A remaining device moves to the new copy when the person enters the 10-character kit code that
  the removing device shows, or the whole new kit, at any time. Without that proof no device
  changes its copy,
  and a device accepts no kit that it held before, so a key record that a removed device writes
  moves no device that held a kit of the book.
- A key record in the default zone that the device does not know stops the device; the record
  is only a signal. The stop ends
  only with an answer of the person on that device, also after sync was off, and no device writes
  a key record without an action of the person.
- Each entry into a copy replaces the whole key set of the device. This also corrects the join of
  today, which keeps the epoch keys of the old copy.
- Each copy holds a parent proof for each copy that it continues, and a device that has a copy
  enters only a copy that continues it. When two devices each made a removal of the same copy,
  the person confirms the copy check of the other copy on one device and makes a joining removal
  there; its copy continues both. A device with sync off that cannot join the current copy has
  "Start again on this device".
- In a shared book a removal ends sharing; the owner invites the members again. A member gets no
  Remove device.
- **BREAKING** for the goal of version 3.1: the other devices need one input (the kit code)
  after a removal.
- The limits stay stated (design.md, Limits): earlier records, a remaining device before the
  person entered the kit code on it, loss of availability while the
  removed device is on the Apple Account, a new device on which the person enters an old kit, and
  a device that was hostile before its removal.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `local-data-services`: "Device removal", "Upload only under the key of the iCloud copy", and
  "Missing cloud recovery key" change; new requirements for the replaced copy, the stop, the kit
  proof, the grants, and the joining removal.

## Impact

- `Sources/VeyrandiApplication/Sync/`: the engine (removal, the device records, the state of a
  device that reads another key record), the crypto, key store, and transport protocols.
- `Sources/VeyrandiIntegrations/Sync/`: `CryptoKitSyncCrypto` (HPKE, kit code with PBKDF2),
  `NativeSyncKeychain` (one item for the key set, grant key, pending removal, kit marks, the stored stop),
  `CloudKitSyncTransport` (zone key record, zone list, grants).
- `Sources/VeyrandiUI/Sync/`: the removal list and confirmation, the kit code, the question on
  the other devices, on iOS and macOS.
- `docs/architecture/security-and-recovery.md`: the construction and its limits.
- The device record and the sync state formats change directly (pre-release policy: no
  migration).
