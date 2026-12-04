# Tasks

Resumed on 2026-12-04 by owner decision. Design version 4 selected the anchor that the parked
version 3.1 did not have (design.md, "The anchor") and built the removal on the replacement of
the iCloud copy; versions 5, 6, and 7 each answer the review of the version before. The "Device removal" delta is
rebased on the archived change `state-device-removal-limits`: it replaces the requirement text
that that change put in the main spec.

## 0. Design gate

- [x] 0.1 Pass a second independent security review of design.md version 2, and answer its
  findings (version 2.1; verdict "implement after the listed fixes").
- [x] 0.2 Follow-up checks of versions 2.1 and 2.2 led to version 3 (join manifests).
- [x] 0.3 A fresh review of version 3 gave "ready after the listed fixes"; version 3.1 applies them.
- [ ] 0.4 Confirm with an independent review that the design is ready, before task 1 starts.
  2026-11-15: the fresh review of version 3.1 says "not ready".
  2026-12-04: a fresh independent review of version 4 says "not ready": 2 blockers, 5 major and
  2 minor findings. It accepts the anchor for a move of a device, and finds that decisions 8 and
  9 still follow the key record in iCloud. Version 5 answers each finding (design.md).
  2026-12-04: a fresh independent review of version 5 says "not ready": 1 blocker, 6 major and
  6 minor findings (design.md, Status). The blocker: a kit proof with the old kit, which the
  removed device holds, moves a device to a copy that the removed device made. The next version
  must answer these findings and pass a new review. Task 1 does not start.
  2026-12-04: a fresh independent review of version 6 says "not ready": 1 blocker, 6 major and
  14 minor findings (design.md, Status). The blocker: a device takes the kit proof only for the
  key record in the default zone, which the removed device can write, so the removed device can
  keep each device that did not read the removal in the old copy and out of the new one. The
  next version must answer these findings and pass a new review. Task 1 does not start.
  2026-12-04: a fresh independent review of version 7 says "not ready": 2 blockers, 6 major and
  14 minor findings (design.md, Status). It accepts the anchor and the limits. The blockers: a
  record of no value under the name of a command counts as written, so commands are lost with no
  notice; and the removed device can put an earlier ciphertext of the new copy back. The next
  version must answer these findings and pass a new review. Task 1 does not start.

The earlier task 0.5 (a backlog row for signed envelopes against a removed device) is withdrawn:
in version 4 a removed device holds no key of the new copy, so it cannot write a record that the
new copy accepts (design.md, decision 1).

## 1. Keys and crypto

- [ ] 1.1 Add the X25519 grant key to `NativeSyncCrypto`, `CryptoKitSyncCrypto`,
  `NativeSyncKeyStore`, and `NativeSyncKeychain` (device-only, kept when the device moves to
  another copy, removed at sync off), and the HPKE grant (decisions 4 and 5). Tests: a grant
  round trip; another recipient key, another salt, or another sync ID in the info fails; "Grant
  for another device".
- [ ] 1.2 Derive the kit code with PBKDF2 (check `CCKeyDerivationPBKDF` against the Apple
  documentation first), and move the owner part and the terms of an invitation to their own HKDF
  labels (decisions 3 and 13). Tests: a fixed kit gives a fixed code; two kits give two codes;
  the raw kit bytes do not open an owner part; the raw link secret does not open the terms; "Kit
  code with the kit".
- [ ] 1.3 Device record format `veyrandi-sync-device-2` with the public key, the sync ID, and the
  date of entry; list only records that this account created and wrote last; keep the date of
  the first read of each device record (decision 4). Tests: "Device record with another key",
  "Deleted device record", "Removal from another account"; a record whose sync ID does not match
  its key is counted as unreadable.
- [ ] 1.4 One Keychain item for the book key, the kit, the epoch keys, and the identity of the
  copy, written in one call at each entry into a copy; keep the grant key (decision 1). Tests:
  "Book that had a member removal", "Interrupted move", "Device that moves keeps its sync ID".
- [ ] 1.5 The state item that stays through sync off: kit marks, the last copy, the left copies,
  the stop and its count, and the count of wrong kit codes (decision 15). Tests: "Sync off during
  a stop"; a device whose item is gone acts as a new device.

## 2. Copies, turn on, and removal

- [ ] 2.1 The zone key record and the transport calls: write and read it, list the zones of the
  book, read a grant, replace the account key record with a conditional save only; the read of a
  key record makes no zone; turn on with its mark and its cases (decisions 2, 9, and 14). Tests:
  "Turn on that was interrupted", "Turn on over a key record without an open copy", "Key record
  in the preparing phase".
- [ ] 2.2 Remove device on the owner's device (decision 6); retire the removal record format and
  its code; a member gets no Remove device. Tests: "Removed device keeps its keys", "Old kit
  after a removal", "Join with the new kit", "Join after a removal", "Removed device writes into
  the new copy", "Removal during a sync of the removed device", "Removed device with a waiting
  command", "Removal with no grants", "Device that joined after the list was shown", "Records
  that the removing device cannot open", "Devices that did not confirm", "Signal that cannot be
  written".
- [ ] 2.3 Resume and cancel (decision 7). Tests: "Interrupted removal", "Lost reply", "Cancelled
  removal", "No during a pending removal", "Pending removal after a reinstall", "Two removals at
  once".
- [ ] 2.4 Observe on real iCloud accounts, and record in `evidence.md`: a member account cannot
  write the key record of the owner; what a device gets after another device deleted its zone
  and after that zone was made again; a save into a deleted zone; the cost of the zone list and
  of the reads from each zone (design.md, facts that Apple does not document). This task passes
  before tasks 3.1 and 3.2 start.

## 3. The other devices

- [ ] 3.1 The kit proof and its entry in the sync settings and in Join (decisions 2, 3, and 11).
  Tests: "Remaining device confirms with the kit code", "Removed device restores the key record
  before a device syncs", "Join while the key record in the default zone is that of another
  copy", "Wrong kit code", "Ten wrong kit codes", "Old kit in a copy of a removed device", "Old
  kit in a grant", "Grant that a removed device overwrites", "Two zones that pass", "Device
  without a grant".
- [ ] 3.2 The stored stop, the notice for a left copy, the question, and its answers (decision
  8). Tests: "Copy replaced by a removed device", "Key record that comes back", "Old key record
  restored", "Zone of the own copy is missing", "No with a missing zone", "Damaged key record",
  "Copy deleted and turned on again", "Cloud key returns".
- [ ] 3.3 Shared books (decision 12). Tests: "Removal in a shared book"; a member who was a
  member of the old copy joins the new copy with a new invitation.

## 4. Interface and documents

- [ ] 4.1 The removal list, its confirmation text ("Removal confirmation states the limit"), the
  new kit and kit code, the list of devices that did not confirm, "Enter a new kit or kit code",
  the question and the notice on the other devices, the 16 characters of the sync ID, and the kit
  code in "Show recovery kit", on iPhone, iPad, and Mac. English and Russian strings. Apply the
  screen text test of `DESIGN.md` section 1.
- [ ] 4.2 Update `docs/architecture/security-and-recovery.md`: the construction, the anchor, and
  the limits; remove "It is not a key rotation".

## 5. Checks

- [ ] 5.1 Run the sync package tests, the string checks, and `tools/check.sh` once; get an
  independent review of the code diff; record the results in `evidence.md`.
