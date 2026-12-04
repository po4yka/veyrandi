# Tasks

Resumed on 2026-12-04 by owner decision. Design version 4 selects the anchor that the parked
version 3.1 did not have (design.md, "The anchor") and builds the removal on the replacement of
the iCloud copy. The "Device removal" delta is rebased on the archived change
`state-device-removal-limits`: it replaces the requirement text that that change put in the main
spec.

## 0. Design gate

- [x] 0.1 Pass a second independent security review of design.md version 2, and answer its
  findings (version 2.1; verdict "implement after the listed fixes").
- [x] 0.2 Follow-up checks of versions 2.1 and 2.2 led to version 3 (join manifests).
- [x] 0.3 A fresh review of version 3 gave "ready after the listed fixes"; version 3.1 applies them.
- [ ] 0.4 Confirm with an independent review that the design is ready, before task 1 starts.
  2026-11-15: the fresh review of version 3.1 says "not ready".
  2026-12-04: a fresh independent review of version 4 says "not ready": 2 blockers, 5 major and
  2 minor findings (design.md, Status). It accepts the anchor for a move of a device, and finds
  that decisions 8 and 9 still follow the key record in iCloud. The next version must answer
  these findings and pass a new review. Task 1 does not start.

The earlier task 0.5 (a backlog row for signed envelopes against a removed device) is withdrawn:
in version 4 a removed device holds no key of the new copy, so it cannot write a record that the
new copy accepts (design.md, decision 1).

## 1. Keys and crypto

- [ ] 1.1 Add the X25519 grant key to `NativeSyncCrypto`, `CryptoKitSyncCrypto`,
  `NativeSyncKeyStore`, and `NativeSyncKeychain` (device-only, removed with the book key), and
  the HPKE grant (decisions 4 and 5). Tests: a grant round trip; another recipient key, another
  salt, or another sync ID in the info fails.
- [ ] 1.2 Derive the kit code (decision 3). Tests: a fixed kit gives a fixed code; two kits give
  two codes; the code derivation key does not open a key record.
- [ ] 1.3 Device record format `veyrandi-sync-device-2` with the public key and the sync ID; keep
  the date of the first read of each device record (decision 4). Tests: a record with another
  key is another device in the list; a record whose sync ID does not match its key is counted as
  unreadable.

## 2. Removal

- [ ] 2.1 Add the pending removal to the key store, outside the keys that sync uses, and the
  transport calls: write the new zone, replace the key record with a condition and without one,
  read a grant (decisions 6 and 9).
- [ ] 2.2 Remove device on the owner's device (decision 6); retire the removal record format and
  its code; a member gets no Remove device. Tests: "Removed device keeps its keys", "Old kit
  after a removal", "Join with the new kit", "Removed device writes into the new copy", "Removal
  during a sync of the removed device", "Removed device with a waiting command", "Removal with no
  grants", "Device that joined after the list was shown".
- [ ] 2.3 Resume and cancel (decision 7). Tests: "Interrupted removal", "Lost reply", "Cancelled
  removal", "Two removals at once".
- [ ] 2.4 Observe on real iCloud accounts, and record in `evidence.md`: a member account cannot
  write the key record of the owner; what a device gets after another device deleted its zone
  and after that zone was made again (design.md, facts that Apple does not document).

## 3. The other devices

- [ ] 3.1 A device that reads another key record: no upload and no download, the kit code with a
  grant, the recovery kit, the answer "No device was removed", and the repair of a copy that it
  left (decisions 2 and 8). Tests: "Remaining device confirms with the kit code", "Wrong kit
  code", "Copy replaced by a removed device", "Old key record restored", "Device without a
  grant", "Grant for another device", "Copy deleted and turned on again".
- [ ] 3.2 Shared books (decision 12). Tests: "Removal in a shared book", "Removal from another
  account"; a member who was a member of the old copy joins the new copy with a new invitation.

## 4. Interface and documents

- [ ] 4.1 The removal list, its confirmation text, the new kit and kit code, the list of devices
  that did not confirm, the question on the other devices, and the kit code in "Show recovery
  kit", on iPhone, iPad, and Mac. English and Russian strings. Apply the screen text test of
  `DESIGN.md` section 1.
- [ ] 4.2 Update `docs/architecture/security-and-recovery.md`: the construction, the anchor, and
  the limits; remove "It is not a key rotation".

## 5. Checks

- [ ] 5.1 Run the sync package tests, the string checks, and `tools/check.sh` once; get an
  independent review of the code diff; record the results in `evidence.md`.
