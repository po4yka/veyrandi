# Tasks

Parked on 2026-11-15 by owner decision: the design needs a trusted order or anchor first
(design.md, Status). `state-device-removal-limits` states the limit of cooperative removal in
the meantime; rebase the "Device removal" delta on it before this change resumes.

## 0. Design gate

- [x] 0.1 Pass a second independent security review of design.md version 2, and answer its
  findings (version 2.1; verdict "implement after the listed fixes").
- [x] 0.2 Follow-up checks of versions 2.1 and 2.2 led to version 3 (join manifests).
- [x] 0.3 A fresh review of version 3 gave "ready after the listed fixes"; version 3.1 applies them.
- [ ] 0.4 Confirm with an independent review that version 3.1 is ready, before task 1 starts.
  2026-11-15: the fresh review of version 3.1 says "not ready" (design.md, Status).
- [ ] 0.5 Add a backlog row for authored, signed envelopes (integrity against a removed device;
  design.md Non-Goals) to `openspec/changes/implement-open-native-gaps/`.

## 1. Identity, keys and crypto

- [ ] 1.1 Give each turn-on and join its own sync device ID, apart from the ledger device ID.
  Test: a rejoin after a removal gets a new sync ID; commands keep the ledger device ID.
- [ ] 1.2 Add the X25519 and Ed25519 device keys to `NativeSyncCrypto`, `CryptoKitSyncCrypto`,
  `NativeSyncKeyStore` and `NativeSyncKeychain` (device-only), with a pending rotation slot
  outside the epoch ring and a kit replacement. Tests: HPKE grant round trip; a wrong sender
  key, recipient, epoch or manifest hash in the info fails; signature round trip.
- [ ] 1.3 Seal the epoch number into the authenticated data of the key record and the epoch
  records, and derive every kit key with its own HKDF label, the member-grant owner part
  included (decision 12). Tests: an epoch record moved to another epoch fails; a kit-check key
  does not open an epoch record.

## 2. Rotation chain

- [ ] 2.1 Add the manifest (with its canonical encoding), the chain, the join manifests and the
  grants to `NativeShareDirectory`; write the first manifest at enable; refuse a chain above
  256 manifests (decisions 3, 11, 13).
- [ ] 2.2 Verify the chain (design.md decision 5) and accept epoch keys only by commitment
  (decision 6). Tests: "Removed device writes its own rotation", "Removed device injects an
  epoch", "Rollback of the directory".
- [ ] 2.3 Retire the removal record; revoke through the chain (decision 7); sign device records and
  build the device list from the roster and join manifests (decision 14). Tests: "Removal during a
  sync of the removed device", "Removal from another account", an unsigned device record is
  ignored.

## 3. Rotation, grants and joins

- [ ] 3.1 Rotate at Remove device (decision 9): pending rotation, kit confirmation before the
  commit, the resume rule, dropped join manifests, owner parts sealed again, the retry on a changed
  directory, and the key record replacement. Tests: "Removed device keeps its keys",
  "Interrupted rotation", "Two removals at once", a device that B added and the person selected gets no grant.
- [ ] 3.1b Make the member-removal rotation a chain manifest (decision 10). Test: after a member
  removal and then a device removal, every remaining member still opens the newest epoch.
- [ ] 3.2 Open grants in `prepareSync` before the download, and stop uploads while a key is
  missing (decisions 8 and 10). Tests: "Other devices keep syncing", "Grant from a removed
  device", "Device without its grant".
- [ ] 3.3 Join with the kit: anchor on the kit check, verify the chain, add a join entry
  (decisions 4 and 11). Tests: "Join with the new kit", "Old kit after a removal", "Join after a
  removal".

## 4. Interface and documents

- [ ] 4.1 Show the new kit once after Remove device; the confirmation names what the removal does
  and, in a shared book, its limit; the sync status shows "waiting for the new key". English and
  Russian strings. The kit shows its epoch (decision 11).
- [ ] 4.2 Update `docs/architecture/security-and-recovery.md` with the construction and the limits.

## 5. Checks

- [ ] 5.1 Run the sync package tests, the string checks, and `tools/check.sh` once; get an
  independent review of the code diff; record the results in `evidence.md`.
