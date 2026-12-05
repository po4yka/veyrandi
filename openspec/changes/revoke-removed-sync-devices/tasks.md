# Tasks

Resumed on 2026-12-04 by owner decision. Design version 4 selected the anchor that the parked
version 3.1 did not have (design.md, "The anchor") and built the removal on the replacement of
the iCloud copy; versions 5 to 9 each answer the review of the version before. The "Device removal" delta is
rebased on the archived change `state-device-removal-limits`: it replaces the requirement text
that that change put in the main spec.

## 0. Design gate

- [x] 0.1 Pass a second independent security review of design.md version 2, and answer its
  findings (version 2.1; verdict "implement after the listed fixes").
- [x] 0.2 Follow-up checks of versions 2.1 and 2.2 led to version 3 (join manifests).
- [x] 0.3 A fresh review of version 3 gave "ready after the listed fixes"; version 3.1 applies them.
- [x] 0.4 Confirm with an independent review that the design is ready, before task 1 starts.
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
  2026-12-04: a fresh independent review of version 8 says "not ready": 1 blocker, 4 major and
  11 minor findings (design.md, Status). The blocker: with two removals of one copy, the removed
  device decides which one wins, and a device that one of them removed holds a grant of the
  other. The next version must answer these findings and pass a new review. Task 1 does not
  start.
  2026-12-04: a fresh independent review of version 9 says "not ready": 2 blockers, 3 major and
  16 minor findings (design.md, Status). The blockers: the guard for two removals of one copy
  trusts a value that the removed device can write again when it holds the kit of one copy, and
  it looks back one copy only. The next version must answer these findings and pass a new
  review. Task 1 does not start.
  2026-12-05: the owner selected full joining for version 10. A fresh independent
  review of version 10 on the same day says "not ready": no blocker, 2 major and 9 minor findings
  (design.md, Status). The major findings: a device that stopped because its zone is gone cannot
  use the way out that decision 14 names, and a removal by a device that joined after an earlier
  removal gives a device that did not move yet no entry with the kit code. The next version must
  answer these findings and pass a new review. Task 1 does not start.
  2026-12-05: a fresh independent review of version 11 says "ready": no blocker, no major
  finding, 10 minor findings (design.md, Status). The corrections for the minor findings are
  in the documents. A second independent review of that corrected text (commit `43b7ad7e3`) on
  the same day also says "ready": no blocker, no major finding, 9 minor findings (design.md,
  Status, second table). Task 1.1 can start.
- [x] 0.6 Correct `design.md`, the spec delta, and these tasks for the 9 minor findings of the
  second review, and validate. The findings m1 (refused zones), m2 (the other copy after a
  removal that did not complete), and m4 (Remove device in the lost-copy state) are corrected
  before tasks 2.5 and 3.2 start.
  2026-12-05: each of the 9 findings is corrected with the fix that the reviewer names
  (design.md, Status). The strict validation passed. These corrections did not get a review of
  their own.

The earlier task 0.5 (a backlog row for signed envelopes against a removed device) is withdrawn:
in version 4 a removed device holds no key of the new copy, so it cannot write a record that the
new copy accepts (design.md, decision 1).

## 1. Keys and crypto

- [x] 1.1 Add the X25519 grant key to `NativeSyncCrypto`, `CryptoKitSyncCrypto`,
  `NativeSyncKeyStore`, and `NativeSyncKeychain` (device-only, kept when the device moves to
  another copy, removed at sync off), and the HPKE grant (decisions 4 and 5). Tests: a grant
  round trip; another recipient key, another salt, or another sync ID in the info fails; "Grant
  for another device".
- [x] 1.2 Derive the kit code with PBKDF2 (check `CCKeyDerivationPBKDF` against the Apple
  documentation first), and move the owner part and the terms of an invitation to their own HKDF
  labels (decisions 3 and 13). Add the parent key and the parent proof (check `HMAC<SHA256>`
  against the Apple documentation first; decision 2): a proof with another salt of the copy,
  another parent salt, another kit mark, or another parent kit is not valid. Add the carried
  keys and the copy check: a list of 48 entries keeps the other copies and the last copy, and
  leaves out the last entries of the order; the carried keys do not open under another kit;
  "Copy check is no input". Tests: a fixed kit
  gives a fixed code; two kits give two codes;
  the raw kit bytes do not open an owner part; the raw link secret does not open the terms; "Kit
  code with the kit".
- [x] 1.3 Device record format `veyrandi-sync-device-2` with the public key, the sync ID, and the
  date of entry; list only records that this account created and wrote last; keep the date of
  the first read of each device record (decision 4). Tests: "Device record with another key",
  "Deleted device record", "Removal from another account",
  "Device record with a sync ID of another key", "Grant key after a reinstall".
- [x] 1.4 One Keychain item for the book key, the kit, the epoch keys, the identity of the copy,
  and the state that stays through sync off (kit marks, the parent keys, left copies, refused
  zones, the stop and its count, the count of wrong kit codes), written in one call at each entry into a copy and at
  sync off; keep the grant key in its own item (decisions 1 and 15). Tests: "Book that had a
  member removal", "Interrupted move", "Device that moves keeps its sync ID", "Sync off during a
  stop", "Sync state of another copy", "Start again on this device"; a device whose item is gone
  acts as a new device; a write of the item that is interrupted leaves the old or the new item; each list
  of the item keeps at most 200 entries; the items are not synchronizable; of two items the one with the higher counter stays; the
  list of sync IDs drops no listed device.
- [ ] 1.5 A record counts as written only when it is correct (decision 17), in each upload path
  of the engine. Tests: "Record of no value under the name of a command", "Deleted command
  record", "Side store record of another device", "Command save that reports a changed record"; keep the
  tests of today for "Key that never arrives" and "Key that arrives later"; a record that B replaces after the upload is
  uploaded again at the next download of it. Task 2.4 passes first. The code and its named tests are in place; the task waits for the observations of task 2.4.

## 2. Copies, turn on, and removal

- [x] 2.1 The zone key record with its parent list and the transport calls: write and read it, list the zones of the
  book, read a grant, replace the account key record with a conditional save only; the read of a
  key record makes no zone; turn on with its mark and its cases; the deletion of the unfinished
  zones, of the earlier copies, and of each copy (decisions 2, 9, and 14). Tests: "Delete the
  earlier copies", "Turn on after the copy was deleted", "Turn on that was interrupted", "Turn
  on over a key record without an open copy", "Turn on while a copy is open", "Key record in the
  preparing phase".
- [ ] 2.2 Remove device on the owner's device (decision 6); retire the removal record format and
  its code; a member gets no Remove device. Tests: "Removed device keeps its keys", "Old kit
  after a removal", "Join with the new kit", "Join after a removal", "Removed device writes into
  the new copy", "Removal during a sync of the removed device", "Removed device with a waiting
  command", "Removal with no grants", "Device that joined after the list was shown", "Records
  that the removing device cannot open", "Devices that did not confirm", "Signal that cannot be
  written", "Command made during a removal", "Removal that starts during a stop". The code and its named tests are in place; the task waits for the observations of task 2.4.
- [ ] 2.3 Resume and cancel (decision 7). Tests: "Interrupted removal", "Lost reply", "Cancelled
  removal", "No deletion after step 6 started", "New zone deleted after step 6 started", "Removal
  that continues during a stop", "Delete each copy", "Pending removal after a reinstall". The code and its named tests are in place; the task waits for the observations of task 2.4.
- [ ] 2.5 The joining removal and its screen (decision 9). Tests: "Two removals at once",
  "Removal on a device that did not read an earlier removal", "Joining removals on two devices at
  once", "Devices that the other copy does not list", "Joining removal with no device selected",
  "Device that only the other copy lists", "Kit of the other copy without a grant", "Other copy
  that the person does not know", "Devices that are new in the present copy", "Joining removal that
  is cancelled", "Earlier copies and a carried entry", "Removal after a stop for a missing zone". Tasks 2.2 and 3.1 pass first. The engine part and its named tests are in place; the screen is task 4.1. Waits for task 2.4.
- [ ] 2.4 Observe on real iCloud accounts, and record in `evidence.md`: a member account cannot
  write the key record of the owner; what a device gets after another device deleted its zone
  and after that zone was made again; a save into a deleted zone; a conditional save of a new record over a record that exists; a
  read after a write of the same device; the cost of the zone list and of the reads from each
  zone at each sync; that a deleted zone ends its share, and that a participant of a zone share
  reaches no other zone of the owner (design.md, facts that Apple does not document). This task passes
  before tasks 1.5, 2.2, 3.1, and 3.2 start. Owner decision (2026-12-05): task 2.4, and the part of
  task 1.5 that depends on it, wait until the release, with no date.

## 3. The other devices

- [ ] 3.1 The kit proof and its entry in the sync settings and in Join (decisions 2, 3, and 11).
  Tests: "Remaining device confirms with the kit code", "Removed device restores the key record
  before a device syncs", "Join while the key record in the default zone is that of another
  copy", "Wrong kit code", "Ten wrong kit codes", "Old kit in a copy of a removed device", "Old
  kit in a grant", "Grant that a removed device overwrites", "Two zones that pass", "More
  than 20 grants", "Device without a grant", "Copy that is not open", "Own last copy that a
  removed device made again", "Copy that does not continue the copy of the device", "Entry
  without a stop", "Two removals behind", "Parent list that a removed device writes again", "Copy
  made from the copy of another removal", "Move deletes no zone", "Join into a copy that does not
  continue the last copy", "Removal by a device that joined after an earlier removal", "Kit of
  another copy in the sync settings". The code and its named tests are in place. Waits for task 2.4.
- [ ] 3.2 The stored stop, the notice, the later grant, the question, and its answers (decision
  8). Tests: "Zone key record deleted", "Grant of a later removal", "Grant that the person
  refused", "Save that fails after the answer No", "Count of stops", "Key record in the retired
  phase", "Copy replaced by a removed device", "Key record that comes back", "Old key record
  restored", "Zone of the own copy is missing", "No with a missing zone", "Turn on after a stop for a
  missing zone", "Refused zone that changes", "Notice for a safe change", "Damaged key record",
  "Copy deleted and turned on again", "Cloud key returns". The code and its named tests are in place.
  Waits for task 2.4.
- [ ] 3.3 Shared books (decision 12). Tests: "Removal in a shared book"; a member who was a
  member of the old copy joins the new copy with a new invitation. The code and its named test are
  in place. Waits for task 2.4: the end of sharing depends on two iCloud assumptions (`evidence.md`).

## 4. Interface and documents

- [ ] 4.1 The removal list, its confirmation text ("Removal confirmation states the limit"), the
  new kit and kit code, the list of devices that did not confirm, "Enter a new kit or kit code",
  the screen for another copy and the joining removal, "Delete the earlier copies", "Start again
  on this device",
  the question and the notice on the other devices, the 16 characters of the sync ID, and the kit
  code in "Show recovery kit", on iPhone, iPad, and Mac. English and Russian strings. Apply the
  screen text test of `DESIGN.md` section 1.
- [x] 4.2 Update `docs/architecture/security-and-recovery.md`: the construction, the anchor, and
  the limits; remove "It is not a key rotation".

## 5. Checks

- [ ] 5.1 Run the sync package tests, the string checks, and `tools/check.sh` once; get an
  independent review of the code diff; record the results in `evidence.md`.
