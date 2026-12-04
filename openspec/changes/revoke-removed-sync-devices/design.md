# Design (version 5)

Versions 1 to 3.1 kept one iCloud copy and added rules to it: a removal record, then a signed,
hash-chained rotation chain. Each of the five reviews of 2026-11-15 found holes, and the last one
found the cause: CloudKit gives no trusted order, and a removed device on the same Apple Account
can write a sibling of any record. Version 4 (2026-12-04) selected a trust anchor that needs no
order (section "The anchor") and built the removal on a mechanism that the code already has: the
replacement of the iCloud copy. Its review accepted the anchor for a move of a device and found
that three rules still followed what iCloud holds. Version 5 removes those rules: a record in
iCloud can only stop a device, and each write of a key record is a conditional save that the
person started. Versions 3.1 and 4 are in the Git history of this file (commits `ec117b9ed` and
`530fae945`).

## Context

Facts of the code on `main` (2026-12-04):

- The key record of a book is one record, `book-<book ID>`, in the default zone of the owner's
  private database. It holds a random salt and the book key sealed under HKDF-SHA256(kit, salt)
  with the book and the epoch in the authenticated data (`CloudKitSyncTransport.swift`,
  `CryptoKitSyncCrypto.swift`).
- The salt names the copy: all other records of the book (commands, device records, the share,
  the share directory) are in the zone `book-<book ID>-<salt in hex>`. A new key record is a new
  zone. In this document a "copy" is one key record and its zone.
- Each device keeps the copy that it enrolled in (`NativeSyncState.copyTarget`).
- Before each sync a device opens the key record with its kit and compares the key
  (`NativeSyncEngine.requireCurrentKey`). On a difference it stops before the download: it uploads
  nothing, downloads nothing, keeps its waiting commands, and shows "Join this book again"
  (requirement "Upload only under the key of the iCloud copy"). The check compares only the key,
  and the read of a key record in the phase `preparing` makes its zone
  (`CloudKitSyncTransport.keyRecord`, `provision`). Decisions 8 and 14 change both.
- `NativeSyncKeychain.save(_:kit:)` writes the book key and the kit and keeps the stored epoch
  keys; only `remove` deletes them. So a device that joins a new copy today keeps the epoch keys
  of the old copy and seals under the highest one (`NativeSyncEngine.keyRing`, `upload`). This is
  a defect of the join of today for a book that had a member removal; decision 1 corrects it.
- Join opens the key record with the kit that the person enters and starts a new sync state. The
  device then downloads the copy and uploads its local commands again (`NativeSyncEngine.joined`).
- "Delete iCloud copy" and then "Turn on" make a new key, a new kit, and a new zone. So a manual
  full revocation exists today: delete the copy, turn sync on, and join each device with the new
  kit. It is slow, it has no protection against a removed device that writes a key record of its
  own, and Remove device does not use it.
- All devices of a person use one Apple Account. CloudKit cannot tell them apart, and a removed
  device keeps read and write access to the private database.
- A member of a shared book reaches only the shared zone. The key record is in the owner's default
  zone, which a share does not cover.

## Goals / Non-Goals

**Goals:**

- After the person removes device B (and each device selected with it) on device A, B cannot open
  a record that A seals afterwards. After another device C confirmed the removal, B cannot open a
  record that C seals afterwards. This holds when B keeps its keys and the old kit, runs changed
  software, and writes any record that the Apple Account lets it write.
- No device moves to a copy that B made, at any time, also when B acts before its removal.
- B cannot write a record that the devices of the new copy accept.
- No device writes a key record, and no device goes back to sync after a stop, without an action
  of the person on that device.
- A new device that joins with the new kit gets the whole book.
- The person does one short step on each remaining device: an 8-character kit code.

**Non-Goals:**

- No input on the remaining devices. Each sound anchor in the comparison below needs the person
  on each device, so the goal "the other devices keep syncing without input" of version 3.1 is
  withdrawn.
- Availability against B. While B is signed in to the Apple Account, B can delete or replace
  records and zones. The app detects this and stops; only the Apple Account can end it (Limits).
- Everything else in Limits.

## The anchor

The open problem of version 3.1: before the removal, A and B are equal devices with the same keys
and the same account. A's removal of B and B's removal of A are both valid records at the same
position. A device C that did not see the removal needs a rule to select one.

| Candidate | What it stops | What it does not stop |
| --- | --- | --- |
| 1. Server order: one record saved with `ifServerRecordUnchanged` as a compare-and-swap | Two honest devices that write at the same time: the second gets `serverRecordChanged`. | B. The save policy is a choice of the client. B saves with `allKeys`, or deletes the record and creates it again. The server keeps no history, so C cannot see that B replaced A's record. |
| 2. Server time: the `creationDate` that CloudKit sets, or a record name that can be created only once | B cannot give a record an earlier server date while C holds both records. | B deletes A's record and writes its own. C sees one record and cannot know of the other. B can also act first. |
| 3. Pinned head: each device keeps the last state that it accepted | A rollback, and each sibling, on a device that already accepted the removal. | The first acceptance. A device that did not see the removal accepts what it sees first, and B decides what that is. Two devices can pin different branches, and the stored record changes between them. |
| 4. Quorum: a removal counts with the signatures of more than half of the devices | B alone, when three or more devices exist. | Two devices (the common case): no majority without B. With three, the device that signs first decides, with no input, so B can win the race, and then the wrong branch is final. |
| 5. The person carries a proof of the new kit to each device | Each branch of B, before and after the removal: B does not hold the kit that A made, and the person does not enter a proof of a kit that B made. Order has no function. | Loss of availability. A person who enters B's proof (B cannot produce the proof of A's kit, so this needs a deceived person and a kit that B shows them). |
| 6. The Apple Account removes B (sign-out, removal from the account, password change) | Each write of B, which no in-app rule can stop. | Nothing in the app can do it or check it. It protects no record that B already holds. |

**Selected: candidate 5, with candidate 3 as its memory on each device.** A device changes its copy
only when the person gives it a proof of the kit of that copy: the whole kit, or the kit code
together with a grant (decision 2). Each device keeps its copy (candidate 3). A record in iCloud
that is not the key record of that copy stops the device and moves it nowhere, and the stop ends
only with an answer of the person on that device (decision 8). No device writes a key record
without an action of the person on it. Candidate 1 stays in use only to order two honest devices
(decision 9). Candidate 6 is the only answer to loss of availability, so the
removal screen names it (decision 6).

Why not the others alone: 1, 2, and 3 let B select the branch for a device that has not seen the
removal. 4 fails for two devices. Only 5 uses a secret that B does not hold and an actor, the
person, that B is not.

## Decisions

1. **A removal replaces the copy.** Remove device creates a new book key, a new kit, and a new
   copy: a new key record (new salt) and its new zone, which holds the whole book sealed under the
   new key. Nothing is sealed again under an old epoch key, and the new copy starts at epoch 1.
   Each entry of a device into a copy (turn on, join, a move with the kit code, step 7 of a
   removal) replaces the whole key set of the book on that device in one step: the book key, the
   kit, every epoch key, and the grant key. No key of another copy stays in the Keychain. The old
   kit and the old keys open nothing in the new copy. The removal record format
   (`veyrandi-sync-removal-1`) is retired.
2. **Kit proof (the anchor).** A device moves to another copy only in two cases:
   - the person enters the whole kit of that copy (Join, as today); or
   - the zone of that copy holds a grant for this device, the person enters a kit code, and the
     code equals the kit code of the kit in the grant (decisions 3 and 5), and that kit opens the
     key record.
   No other record and no other event changes the copy of a device. The stored state of the
   device decides where it syncs; a record in iCloud can only stop it (decision 8).
3. **Kit code.** The kit code is 8 characters (40 bits, Crockford base32, shown as `XXXX-XXXX`),
   derived from the kit with HKDF-SHA256 and an info label of its own that also holds the book ID.
   Each device of a copy shows it with the kit in "Show recovery kit", and the removal shows it on
   A. The code is compared on the device, in constant time; a wrong code changes nothing. The
   device counts the wrong codes for one key record and keeps the count; after 10 it accepts only
   the whole kit for that key record. The code proves nothing to a device that does not hold the
   kit from a grant, and it is not a key.
4. **Device grant key and the device list.** Each time a device enters a copy it makes an X25519
   key pair (`Curve25519.KeyAgreement`). The private key stays in the device-only Keychain
   (`AfterFirstUnlockThisDeviceOnly`, not synchronizable) and leaves with the book key. The device
   record (new format `veyrandi-sync-device-2`) holds the public key and a sync ID, which is the
   first 16 bytes of SHA-256 of the public key. The record name comes from the sync ID. So one
   sync ID has one key, and a record with another key is another device in the list. The ledger
   device ID stays the author of commands. Settings and the device list show the first 12
   characters of the sync ID in Crockford base32 (60 bits, `XXXX-XXXX-XXXX`). Each device keeps
   the date at which it first read each device record. A device that it read stays in its list
   when the record disappears from the zone, with the mark "record deleted", until this device
   enters another copy.
5. **Grants.** For each remaining device, the removal writes one grant record,
   `grant-<sync ID>`, into the new zone: the new kit, sealed with HPKE in base mode
   (`HPKE.Ciphersuite.Curve25519_SHA256_ChachaPoly`) to the public key of that device. The HPKE
   info holds a label, the book, the salt of the new key record, and the recipient's sync ID. A
   grant gives the kit to the holder of the private key; it gives an honest device nothing until
   the person enters the kit code (decision 2). A removal writes grants only to the devices that
   its list showed and that the person did not select.
6. **Removal on device A.** A is a device of the owner; a member gets no Remove device.
   1. A syncs. The removal does not start while a record of the copy waits for an epoch key on A.
      A shows the number of records that it cannot open; they will not be in the new copy.
   2. A shows each other device of the list: name, last sync, the date at which A first read it,
      the 12 characters of its sync ID, and the mark "record deleted". Two devices with the same
      name are marked. The person selects the devices to remove (not A, at least one). The screen
      asks the person to select each device that the person does not recognize, and to compare the
      12 characters of each device that stays with Settings on that device. It offers "Each other
      device needs the recovery kit", which writes no grant. It says that a removed device keeps
      what it has, that each other device needs the kit code, that only the removal of a device
      from the Apple Account device list stops its writes to iCloud, and, in a shared book, that
      sharing stops.
   3. A makes the new key, the new kit, and the new key record (salt and sealed key), and saves a
      pending removal in the device-only Keychain: these values, the removed set, and the remaining
      set with each public key. After this step the two sets do not change.
   4. A shows the new kit and its kit code, labeled "valid when the removal is complete". The
      person confirms the last 6 characters of the kit, as at turn on. Until this point nothing is
      written to iCloud, and Cancel discards the pending removal.
   5. A makes the new zone and writes into it, sealed under the new key: every command of its
      ledger and every held command (the set that a join uploads today), its own device record, a
      copy of the device record of each remaining device, and the grants. The per-person side
      stores follow the copy as at turn on today. Each write can be repeated: the names and the
      values come from the ledger and the pending removal. Then A downloads the old zone again and
      writes each new command into the new zone, at most 3 times or until a download brings no
      command.
   6. A reads the key record. When it is the key record of A's copy, A replaces it with the new
      key record in one conditional save (decision 9). This write is the removal: before it, no
      device changes; after it, each device that syncs reads another key record and stops.
   7. A replaces its key set (decision 1), keeps the new copy as its copy, ends the pending
      removal, and deletes the old zone. Sync continues in the new copy.
   8. A shows the kit code and the remaining devices that have not confirmed. This list stays in
      Settings until each of them has written its device record in the new copy.
7. **Resume and cancel.** A device with a pending removal reads the key record at each start and
   before each sync:
   - It is the new key record of the pending removal: the write succeeded. Do step 7.
   - It is the key record of A's copy: continue at step 5 with the same pending values.
   - It is anything else: A stops (decision 8). When the person moves A to that copy, the pending
     removal ends, A deletes its unfinished zone, and A shows that the removal was not done and
     that the shown kit is not valid. When the person answers that no other device removed a
     device or replaced the copy, A continues at step 6 and saves over the record that it read.
   Cancel after step 5 deletes the unfinished zone and says that the shown kit is not valid. A kit
   belongs to one pending removal; it is never used for another removed set or remaining set.
8. **Stop.** Before each sync a device reads the key record. The key record of its own copy is
   the one that has the salt and the sealed key of that copy, byte for byte, and the active phase.
   When the read succeeds and gives anything else (another key record, a key record of a copy
   that this device left, the phase `preparing` or `retired`, or no record), the device stores a
   stop for the book before it does anything else. A failed read stores nothing. While the stop
   is stored, the device uploads nothing, downloads nothing, makes no zone, and writes no key
   record, also when the key record of its own copy comes back. Only the person ends the stop, on
   this device, in one of three ways:
   - A kit proof (decision 2). The device moves: it replaces its key set (decision 1), starts a
     new sync state, downloads the copy, and uploads its local commands that the copy does not
     hold. With a grant for this device in the zone of that copy the question asks for the kit
     code; it always accepts the whole kit.
   - The answer "No device was removed, and the iCloud copy was not deleted or replaced". The
     device offers it only when it finds the zone of its own copy; it reads that zone and never
     makes it. The device then writes the key record of its own copy in one conditional save over
     what it read, and ends the stop. When the save fails, the stop stays. The question names
     Remove device and the Apple Account device list as the next step, because another device
     changed the key record.
   - When the zone of its own copy is gone: the removed-copy state of today. The person turns
     sync off, or turns it on again, which makes a new copy and a new kit; each other device then
     needs that kit (decision 2).
   The question says what the device read: another copy, a copy that this device left, or no key
   record. A device never deletes its keys because of a record in iCloud, and no device writes to
   iCloud because of a record in iCloud.
9. **Order of honest devices.** Each write of a key record is a conditional save
   (`ifServerRecordUnchanged`) over the record that the device just read, and each one follows an
   action of the person on that device (a removal, or the answer of decision 8). The design has
   no save with `allKeys` or `changedKeys` for a key record. When two honest devices remove at the
   same time, the second save fails; that device reads the key record, finds another copy, and
   stops (decisions 7 and 8). This is not access control: B can make each conditional save fail by
   a change of the key record. After 3 failed saves A keeps the pending removal, shows that
   another device changes the key record and that the removal is not complete, and names the
   Apple Account device list. This is loss of availability (Limits).
10. **The removed device.** B reads the new key record, stops (decision 8), and has no grant, so it
    asks for the recovery kit. It keeps its records and its waiting commands. It syncs again only
    when the person enters the current kit on it. B is not told that it was removed.
11. **Join.** As today: the person enters the kit, and the device opens the key record with it.
    The device replaces its key set (decision 1). A kit that does not open the key record changes
    nothing. The wrong-kit message adds: when the kit is the current one, another device changed
    the key record; answer the question on a device that syncs (decision 8) and join again.
12. **Shared books.** The share and the share directory are in the zone of the copy, so a removal
    ends sharing: the new zone has no share, and the members keep a read-only local copy, as after
    a member removal today. The owner invites each member again; each invitation has a new link
    secret. A member cannot remove a device. A member who lost a device asks the owner to remove
    the member and to invite the member again, which is the member removal of today.
13. **Key separation and formats.** HKDF-SHA256 derives each value from a kit with its own info
    label: the seal of a key record and of an epoch in the share directory (one derivation, as
    today, with the epoch in the authenticated data), the kit code, and the owner part of an
    invitation. Today the owner part uses the raw kit bytes as an AES key
    (`NativeSharingService+Keys.swift`, `sealedGrant` and `openOwnerPart`); this change moves it
    to its own label. HPKE uses its own label in the info. The pending removal, the device record,
    the invitation owner part, and the sync state change directly, with no migration.
14. **Zones.** A device makes a zone in two cases only: at turn on, for the key record that this
    device wrote in that action (it keeps a mark for it until the phase is active), and in step 5
    of its own removal. The read of a key record never makes a zone, also in the phase
    `preparing`.
15. **Not in this design.** The rotation chain, manifests, Ed25519 device keys, signed device
    records, a revoked set, kit generations, epochs sealed again under a new kit, an automatic
    write of a key record, and a save without a condition.

## Limits

- **Earlier records.** B keeps each record that it held before the removal. A removal protects
  later records only.
- **Devices that did not confirm.** A remaining device that read the new key record stays stopped
  until the person answers on it (decision 8). A device that did not read it yet works as before.
  When B puts the old key record back before that device syncs, and the old zone exists (the
  removal was interrupted before step 7, or B made the zone again, which Apple does not document
  as possible), the device continues in the old copy; B reads what it writes there and can write
  records that it accepts. A shows which devices did not confirm (step 8).
- **Availability.** B can delete or replace the key record, a grant, a zone, or a record in a zone.
  Each change of the key record stops each device that reads it until the person answers on that
  device, and B can repeat it without limit. B can make each conditional save fail, so B can keep
  a removal from its last step. A missing grant asks for the recovery kit. A missing zone gives
  the removed-copy state of today. A command record that B deletes from the new zone before a
  device downloaded it is not detected: that device does not get the command, and the device that
  wrote it does not upload it again. Only the removal of B from the Apple Account ends this.
- **A device that is hostile before its removal.** It holds the book key, so it can write device
  records with keys of its own and any name, and delete the records of other devices. Each record
  is a separate device in the list, and a deleted record stays listed on a device that read it.
  A grant goes to each listed device that the person does not select, so such a device gets the
  new kit when the person does not select it. The 12 characters protect only when the person
  compares them with the device, and a device A that first read the list after B changed it has
  no earlier state. The option with no grants removes this limit. A removal that B makes first
  has no effect: the person holds no kit code for it (decision 2).
- **Wrong answers.** A person who answers "No device was removed" on device C after a real removal
  sends C back to the old copy, when that zone still exists (as above). A person who gives that
  answer on a device with a pending removal, after another device completed its own removal,
  overwrites that removal; the other device then stops and asks. A person who enters, on an
  honest device, the kit code of a kit that B showed them moves that device to B's copy.
- **Commands in the time window of a removal.** A command that another device uploads to the old
  zone after A's last download of step 5 is not in the new copy. It stays on the device that
  wrote it, which uploads it when it moves. When that device never moves, only it has the command.
- **An old kit and an old copy that B put back.** A new device that joins with an old kit, at a
  time when B has put the old key record back and the old zone exists, joins B's copy. The
  removal tells the person to destroy the old kit.
- **Shared books.** A removal ends sharing until the owner invites again. Before the removal B
  could read the link secrets of the old invitations; the new invitations have new secrets.
- **Records of B in a device's ledger.** A command that B wrote to the old copy and that a
  remaining device downloaded before it moved is in that device's ledger and goes to the new copy.
- **The kit code.** 40 bits and 10 attempts protect against a guess. They do not protect a kit:
  the code is useful only together with a grant that the device opened.
- **Metadata.** iCloud sees the key record, the zones, record counts, sizes, timing, the grant
  record names (sync IDs), and the cleartext headers.

## CloudKit and CryptoKit facts

Checked on 2026-12-04 against the Apple developer documentation (`developer.apple.com/documentation/`
plus the path) and Apple Support. "Not found" means that no Apple text states it; the design says
where it depends on such a claim.

| Claim | Result | Source | Use in this design |
| --- | --- | --- | --- |
| `ifServerRecordUnchanged` saves only when the change tags match, and if not reports `serverRecordChanged`; `changedKeys` and `allKeys` do not compare change tags, and `allKeys` overwrites the server values | Verified | `cloudkit/ckmodifyrecordsoperation/recordsavepolicy` and its three cases | The anchor table, row 1; decision 9 |
| `creationDate`, `modificationDate`, `creatorUserRecordID`, `lastModifiedUserRecordID`, and `recordChangeTag` are read-only on `CKRecord`; CloudKit sets the creation date at the first save | Verified (read-only; "the client cannot set them" is not stated in words) | `cloudkit/ckrecord/creationdate` and the sibling pages | The anchor table, row 2 |
| An overwrite keeps `creationDate`; delete and create again gives a new one | Not found | | None. Row 2 fails in both cases, because B can delete A's record. |
| Only the user reaches the private database, and owns and can change all of its content | Verified | `cloudkit/ckcontainer/privateclouddatabase` | Context |
| CloudKit has no identity and no permission for one device of a user | Not found as a statement. The API has no device type, and `creatorUserRecordID` is "the user who creates the record". | `cloudkit/ckrecord/creatoruserrecordid` | The whole threat model. If Apple adds a device permission, candidate 6 becomes possible in the app. |
| A zone deletion is permanent and deletes each record in the zone | Verified | `cloudkit/ckdatabase/modifyrecordzones(saving:deleting:)` | Decision 6.7; Limits |
| A zone with the same name can be made again; what another device then gets (`zoneNotFound`, `userDeletedZone`, `changeTokenExpired`) | Not found. `userDeletedZone` is documented only for a deletion in Settings. | `cloudkit/ckerror/code` | Limits assume that B can make the old zone again. If it cannot, those limits are smaller. No honest device makes a zone for a key record that it reads (decision 14). Task 2.4 observes it. |
| A zone change fetch can skip the states between two fetches | Not found | | None. The design reads no history. |
| Atomic saves are for each zone, need the atomic capability, and do not exist in the default zone | Verified | `cloudkit/ckmodifyrecordsoperation/isatomic`, `cloudkit/ckrecordzone/default()` | The key record is in the default zone, so decision 6 makes one single-record write the removal and does not need a save across zones. |
| A record holds at most 1 MB without assets; the guideline for one operation is 400 items and 2 MB, and the server can change it | Verified | `cloudkit/ckrecord`, `cloudkit/ckerror/code/limitexceeded` | The upload of the new copy uses the batches of today. |
| A record zone takes part in one share only | Verified | `cloudkit/ckshare/init(recordzoneid:)` | Decision 12 |
| A participant of a zone share gets no access to another zone of the owner | Not found as a statement. The page says that the shared zone appears in the participant's shared database. | `cloudkit/ckshare/init(recordzoneid:)` | Requirement "Device removal": a member cannot write the key record. Task 2.4 observes it with two accounts. |
| A device that is removed from the Apple Account device list has no access to iCloud until someone signs in on it again | Verified | `support.apple.com/en-us/102649` | Decision 6.2, Limits |
| A password change offers to remove the other devices; it does not sign them out by default | Verified | `support.apple.com/en-us/HT201355` | Decision 6.2 names the device list, not the password. |
| A save into a zone that does not exist fails | Verified as the meaning of `zoneNotFound` ("the specified record zone doesn't exist"); `CloudKitSyncTransport.acknowledged` maps it to the removed-copy state | `cloudkit/ckerror/code/zonenotfound` | A device that uploads between steps 6 and 7 fails and keeps its commands. Task 2.4 observes it. |
| A zone change fetch returns the deleted record IDs since the token | Verified | `cloudkit/ckdatabase/recordzonechanges(inzonewith:since:desiredkeys:resultslimit:)` | Not used: a deletion before the first download of a device leaves no state on it (Limits, Availability). |
| A conditional save of a new record fails when a record with that ID exists | Not found | | Decision 8, the write of a key record when none exists. If the save overwrites, it replaces a record that another device wrote in the same moment; that device stops at its next read. No goal depends on it. |
| Erase or Lost Mode in Find My ends the iCloud access of the device | Not found | | Not used. |
| CryptoKit HPKE has no predefined suite of X25519 with AES-GCM; `Curve25519_SHA256_ChachaPoly` is predefined; the base mode sender is `HPKE.Sender(recipientKey:ciphersuite:info:)` | Verified | `cryptokit/hpke/ciphersuite`, `cryptokit/hpke/sender` | Decision 5 uses the predefined suite. |

## Answers to the fresh review of version 4 (2026-12-04, "not ready")

| Finding | Answer in version 5 |
| --- | --- |
| B1 Old epoch keys stay after a change of copy | Decision 1: each entry into a copy replaces the whole key set, the epoch keys included. Context names the code. Scenario "Book that had a member removal". |
| B2 The stop does not hold; the app makes the old zone again | Decision 8: the stop is stored and ends only with an answer of the person; the key record of the own copy that comes back does not end it. Decision 14: the read of a key record makes no zone. Scenarios "Key record that comes back" and "Key record in the preparing phase". |
| M3 Write-back loop | Decisions 8 and 9: no device writes a key record because of a record in iCloud. A device that reads the key record of a copy that it left stops and asks. Two devices in different copies can still write in turn, but each write needs the person. |
| M4 `allKeys` overwrites a completed removal | Decision 9: the design has no save without a condition. After 3 failed saves the removal waits, and the person is told. |
| M5 The list controls are weak | Decision 4: 12 characters (60 bits) in Settings and in the list; a device that was read stays listed with "record deleted". Decision 6.2 asks the person to compare. The rest is in Limits. |
| M6 The content of the new copy is not specified | Decision 6.1 and 6.5: every command of the ledger and every held command, the device records, the grants, the side stores as at turn on; records that A cannot open are counted and not carried; a removal does not start while a record waits for an epoch key; the old zone is downloaded again before step 6. Limits name the time window and a deleted command record. |
| M7 A missing or retired key record | Decision 8: each read that is not the key record of the own copy in the active phase stores the stop, also no record and the phase `retired`. With the own zone, the person can write the key record back; without it, the removed-copy state of today leads to a new copy, which each other device joins only with its kit. |
| m8 Key separation | Decision 13: the owner part of an invitation moves to its own HKDF label; the list names each use of the kit. |
| m9 Kit code attempts | Decision 3: 10 wrong codes for one key record, then the whole kit only. |
| Facts that the table did not list | Three rows added: a save into a missing zone, deleted record IDs in a zone change fetch, a conditional save of a new record. |
| A member cannot write the key record (not documented) | Task 2.4 is a gate before tasks 3.1 and 3.2. |
| Scenarios that the delta did not have | Added: the stop that stays, the epoch keys, the devices that did not confirm, another key record during a pending removal, the kit code in "Show recovery kit", the attempt limit, the Apple Account step in the confirmation. The requirement states that a record of another account has no effect, in place of "counts one unreadable record". |

## Answers to the fresh review of version 3.1 (2026-11-15, "not ready")

| Finding | Answer |
| --- | --- |
| No trusted order: B writes a sibling manifest at the removal's position; devices that did not read the removal follow B; the directory changes between branches | The anchor and decision 2: no order is used. A device moves only with the person's proof of the kit, and B holds no kit that the person will prove. Decision 8: a changed key record stops a device and moves it nowhere, and no device writes a key record without the person; the key record can still change in iCloud, which is loss of availability (Limits). |
| A deleted grant leaves a device that seals under the old epoch; a pending head is necessary | Decision 8: a device that reads another key record uploads nothing. The stop does not depend on a grant. A missing grant only changes the question from the kit code to the recovery kit. |
| Join cannot validate older kit generations from the oldest manifest | Decisions 1 and 11: a copy has one kit and no history. Join validates one thing: the kit opens the key record. |
| One forged manifest with a high `seq` freezes every device | No `seq` exists. A forged key record stops each device until the person answers once on it (decision 8). B can repeat it; this is in Limits, Availability. |
| The pending kit can be used again after the selection changes | Decisions 6.3 and 7: the two sets are fixed before the kit is shown, a kit belongs to one pending removal, and a device that joins later gets no grant. |
| The size budget does not fit one CloudKit record | No chain and no per-epoch list. A grant is one small record for each device; the key record keeps its size. |

## Findings of the reviews of versions 1 to 3

Version 4 has no chain, so the findings about chain rules (join entries, manifest validity, the
head, pruning, the kit check, kit generations) have no object. The findings that still apply:

| Finding | Answer in version 4 |
| --- | --- |
| v1 B1 B undoes its removal | No removal record exists. B can change the key record; decision 8 stops the devices that read it, and no device moves. |
| v1 B2 The old kit still joins | Decision 1: the old kit opens no key record of the new copy. An old copy that B put back is in Limits. |
| v1 B3 Grants before removals | Decisions 2 and 5: a grant has no effect without the kit code. |
| v1 B4 Epoch injected under the old kit | Decision 1: the new copy holds no key under the old kit, and its devices accept none. |
| v1 B5 Concurrent rotations | Decisions 7 and 9. |
| v1 M2 Unpublished key in use | Decision 6: the pending key seals only records of the new zone; A uses it for sync after step 6. |
| v2 M3, v3 M4 Devices that B added | Decisions 4 and 6.2; Limits. |
| v3 M3 B can still forge records | Decision 1: not in the new copy. Limits for a device that did not confirm. |
| v3 M5 Join spam voids every removal | Decision 6.3: a join after the list was shown changes no set and stops no removal. |
| v3 M9 Two removals at once | Decisions 7 and 9. |
| v3 m-level: key separation (the owner part of a member grant uses the raw kit) | Decision 13. |
| v2 M6, Limits of 3.1: shared books give no confidentiality | Decision 12: a removal ends sharing, and new invitations have new secrets. |

Why this is not version 1 again: version 1 changed the key and the kit in the same copy and let
each device follow what it read in iCloud. Version 4 lets a device follow only the person.

## Status

Fresh independent review of version 5 (2026-12-04, static review, no tests): **not ready**, 1
blocker, 6 major and 6 minor findings. The reviewer read the design, the delta, tasks.md, the four
main requirements, `CloudKitSyncTransport.swift`, `NativeSyncEngine.swift`, and
`NativeSyncKeychain.swift`, and confirmed the three Context claims about them. It did not read
proposal.md, `security-and-recovery.md`, or the other listed source files. The design text above
is the reviewed text; no finding is fixed in it.

The reviewer confirms the comparison of the six candidates and states that candidate 5 holds only
for a kit that B does not know. Of the version 4 findings it rates B1, M3, M4, M7, m8, and m9
closed, and B2, M5, and M6 partly closed.

| Finding | Content | Fix that the reviewer proposes |
| --- | --- | --- |
| B1 A proof with the old kit (confidence high) | After the removal, B makes a key record with a key of its own, sealed under the old kit, and a grant for C that holds the old kit. C stops and asks for a kit code. "Show recovery kit" on C, or on a device that did not move, shows the old kit and its code. The person enters it; decision 2 holds, and C moves to B's copy. The whole old kit and a join of a new device with the old kit do the same. This breaks goals 1 and 2 with an ordinary action of the person. | Decision 2 refuses each kit that this device holds or held, as a whole kit and in a grant. During a stop "Show recovery kit" shows nothing. Limits states the join of a new device with the old kit into a copy that B made. |
| M1 The question has no true answer (high) | To repair after B wrote over A's new key record, the person must answer "No device was removed" on A, although a device was removed. Limits calls the same answer on C a mistake. The person cannot know which device gets which answer. | Ask if the latest change of the copy was made on this device, and offer the write-back only on a device whose copy is the newest that the person confirmed. |
| M2 A key record that stays in `preparing` (medium) | Decision 8 stops on `preparing` with no exception for the device that wrote it. After a crash in turn on the device stops, has no zone, and turn on again fails with `alreadyEnabled` (`CloudKitSyncTransport.swift:70-71`). B can write such a record. A device that joins during a slow turn on stops at its next sync. | Decision 8 excepts the device with the mark; join refuses a `preparing` record; turn on replaces a `preparing` record with no zone in a conditional save. |
| M3 Step 5 carries B's new commands (high) | B sees the new zone at step 5 and uploads commands to the old zone; the repeated download of step 5 seals them under the new key. This breaks goal 3. | Carry only the ledger of step 1. Each remaining device uploads its own commands when it moves. |
| M4 The list of devices that did not confirm never ends (high) | A device makes a new key pair when it moves, so its sync ID changes. The copied record with the old sync ID stays, the device stays "not confirmed", and the next removal writes a grant to the old record. The grant key in A's own record after step 7 is not stated. | The device that moves replaces its copied record, or the new record names the earlier sync ID. |
| M5 B controls the evidence "the zone exists" (medium) | To make a custom zone again is ordinary CloudKit use. B restores the old key record and the old zone; a device that did not read the removal continues there. Goal 2 is false for such a device. | Treat it as possible; word goal 2 for "a device that read the removal". |
| M6 Sync off, reinstall, and where the stop is stored (medium) | The design does not say where the stop is stored. `disable()` deletes the keys and the state (`NativeSyncEngine.swift:104-110`), so sync off ends the stop, and a join with the old kit then completes B1. After an app deletion the Keychain items stay and the state file does not. | Store the stop and the copies that the device left in the Keychain, also through sync off. A Limits row for reinstall. |
| m1 | A damaged key record (no phase) counts as a failed read and stores no stop. | Treat it as another record. |
| m2 | Decision 6.7 does not say that A starts a new sync state. | State it. |
| m3 | The device list of decision 4 does not filter by account as `status()` does today (`NativeSyncEngine.swift:127`); an editor can write a device record into the shared zone. | Keep the filter. |
| m4 | The design does not say that device records and grants are sealed under the book key. | State it. |
| m5 | A member's waiting commands, and member commands after A's last download, are not in the new copy; Limits does not name this. | Add it. |
| m6 | Decisions 7 and 9 do not agree on a failed save: stop, or 3 attempts. | Repeat only while the read gives A's own old copy. |

Other notes: the design also depends on read-after-write consistency of the private database
(decision 7, lost reply) and on the fact that B can list zones (M3); the facts table lists
neither. The scenarios "Copy replaced by a removed device" and "Old key record restored" need the
answer that M1 questions. No scenario covers the resume branch "anything else", the turn-on mark,
a damaged key record, sync off during a stop, or a grant that B overwrites.

The reviewer's reason for the verdict: the fix for B1 changes the anchor rule of decision 2, and
the fixes for M1, M2, and M4 change decisions 4, 8, and 14. Task 1 does not start.
