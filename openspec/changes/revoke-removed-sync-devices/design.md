# Design (version 6)

Versions 1 to 3.1 kept one iCloud copy and added rules to it: a removal record, then a signed,
hash-chained rotation chain. Each of the five reviews of 2026-11-15 found holes, and the last one
found the cause: CloudKit gives no trusted order, and a removed device on the same Apple Account
can write a sibling of any record. Version 4 (2026-12-04) selected a trust anchor that needs no
order (section "The anchor") and built the removal on a mechanism that the code already has: the
replacement of the iCloud copy. Version 5 made each record in iCloud able only to stop a device.
Its review found that the anchor was too wide: the removed device holds the old kit, so a proof
of the old kit must not count. Version 6 limits the proof to a kit that the device never held,
gives the question on a stopped device an answer that is true in each case, and answers the other
findings. Versions 3.1, 4, and 5 are in the Git history of this file (commits `ec117b9ed`,
`530fae945`, `9f44b7176`).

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
  record that C seals afterwards. This holds when B keeps its keys and each kit that it held,
  runs changed software, and writes any record that the Apple Account lets it write.
- A device that holds or held a kit of the book moves to no copy that B made, at any time, also
  when B acts before its removal, unless the person enters on it a kit that B made (Limits).
- A device that read the key record of a removal does not sync again without an action of the
  person on that device, and no device writes a key record without such an action.
- After a device entered the new copy, it accepts no record that B writes.
- A new device that joins with the new kit gets the whole book.
- The person does one short step on each remaining device: an 8-character kit code.

**Non-Goals:**

- No input on the remaining devices. Each sound anchor in the comparison below needs the person
  on each device, so the goal "the other devices keep syncing without input" of version 3.1 is
  withdrawn.
- Availability against B. While B is signed in to the Apple Account, B can delete or replace
  records and zones. The app detects this and stops; only the Apple Account can end it (Limits).
- A device that did not read the key record of the removal yet, and a new device on which the
  person enters an old kit. Both have no state that tells them of the removal (Limits).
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
| 5. The person carries a proof of the new kit to each device | Each branch of B, before and after the removal: B does not hold the kit that A made, a device does not accept a kit that it held, and the person does not enter a proof of a kit that B made. Order has no function. | Loss of availability. A person who enters B's proof (B cannot produce the proof of A's kit, so this needs a deceived person and a kit that B shows them). |
| 6. The Apple Account removes B (sign-out, removal from the account, password change) | Each write of B, which no in-app rule can stop. | Nothing in the app can do it or check it. It protects no record that B already holds. |

**Selected: candidate 5, with candidate 3 as its memory on each device.** A device changes its copy
only when the person gives it a proof of the kit of that copy: the whole kit, or the kit code
together with a grant (decision 2). The proof counts only for a kit that the device never held,
because B holds each kit that the device held before the removal. Each device keeps its copy (candidate 3). A record in iCloud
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
   copy: a new key record (new salt) and its new zone, which holds the book sealed under the new
   key. Nothing is sealed again under an old epoch key, and the new copy starts at epoch 1. Each
   entry of a device into a copy (turn on, join, a move, step 7 of a removal) replaces the book
   key, the kit, and every epoch key of the book on that device in one step, and starts a new
   sync state. No key of another copy stays in use. The old kit and the old keys open nothing in
   the new copy. The removal record format (`veyrandi-sync-removal-1`) is retired.
2. **Kit proof (the anchor).** A device enters the copy of a key record only in two cases:
   - the person enters the whole kit, and it opens the key record (Join); or
   - the zone of that copy holds a grant for this device, the person enters a kit code, the code
     equals the kit code of the kit in the grant (decisions 3 and 5), and that kit opens the key
     record.
   In both cases the kit must be one that this device never held for the book (decision 15). The
   only exception is the key record of the device's own last copy (the same salt and sealed key):
   for it the device accepts the kit of that copy, and, when a stop is stored, only after the
   answer "No" of decision 8. No other record and no other event changes the copy of a device.
   The stored state of the device decides where it syncs; a record in iCloud can only stop it.
3. **Kit code.** The kit code is 8 characters (40 bits, Crockford base32, shown as `XXXX-XXXX`),
   derived from the kit with HKDF-SHA256 and an info label of its own that also holds the book ID.
   Each device of a copy shows it with the kit in "Show recovery kit", and the removal shows it on
   A. While a stop is stored, that screen says that this kit is the kit of this device's copy and
   is not the answer to the question on this device. The code is compared on the device, in
   constant time; a wrong code changes nothing. The device counts the wrong codes for one key
   record and keeps the count; after 10 it accepts only the whole kit for that key record. The
   code proves nothing to a device that does not hold the kit from a grant, and it is not a key.
4. **Device grant key and the device list.** A device makes an X25519 key pair
   (`Curve25519.KeyAgreement`) when it holds none for the book: at turn on and at a join after
   sync was off. It keeps the pair when it moves to another copy, so its sync ID does not change
   with the copy. The private key stays in the device-only Keychain
   (`AfterFirstUnlockThisDeviceOnly`, not synchronizable) and leaves when sync is turned off. The
   device record (new format `veyrandi-sync-device-2`) is sealed under the book key like the
   device record of today. It holds the public key, a sync ID (the first 16 bytes of SHA-256 of
   the public key), and the date at which the device entered this copy. The record name comes
   from the sync ID. So one sync ID has one key, and a record with another key is another device
   in the list. A device record is listed, and can get a grant, only when CloudKit reports that
   this iCloud account created it and wrote it last, and its account digest is that of this
   device, as today. The ledger device ID stays the author of commands. Settings and the device
   list show the first 12 characters of the sync ID in Crockford base32 (60 bits,
   `XXXX-XXXX-XXXX`). Each device keeps the date at which it first read each device record. A
   device that it read stays in its list when the record disappears from the zone, with the mark
   "record deleted", until this device enters another copy.
5. **Grants.** For each remaining device, the removal writes one grant record,
   `grant-<sync ID>`, into the new zone: the new kit, sealed with HPKE in base mode
   (`HPKE.Ciphersuite.Curve25519_SHA256_ChachaPoly`) to the public key of that device. The HPKE
   info holds a label, the book, the salt of the new key record, and the recipient's sync ID. A
   grant is not sealed under a book key, so each device of the account can write one; a grant
   that holds a kit that the recipient held, or another kit than the person proves, has no effect
   (decision 2). A grant gives the kit to the holder of the private key; it gives an honest
   device nothing until the person enters the kit code. A removal writes grants only to the
   devices that its list showed and that the person did not select.
6. **Removal on device A.** A is a device of the owner; a member gets no Remove device.
   1. A syncs. The removal does not start while a record of the copy waits for an epoch key on A.
      A shows the number of records that it cannot open; they will not be in the new copy. From
      here to step 7 A does not download the old zone.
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
      ledger and every held command as they are after step 1 (the set that a join uploads today),
      its own device record, a copy of the device record of each remaining device without a date
      of entry, and the grants. The per-person side stores follow the copy as at turn on today.
      Each write can be repeated: the names and the values come from the ledger and the pending
      removal.
   6. A reads the key record. When it is the key record of A's copy, A replaces it with the new
      key record in one conditional save (decision 9). This write is the removal: before it, no
      device changes; after it, each device that syncs reads another key record and stops.
   7. A replaces its keys (decision 1) and keeps its grant key, keeps the new copy as its copy
      with the date of entry, starts a new sync state that holds what step 5 uploaded, ends the
      pending removal, and deletes the old zone. Sync continues in the new copy.
   8. A shows the kit code and the remaining devices that have not confirmed: those whose device
      record in the new copy has no date of entry. A device that moves writes its own record under
      the same sync ID and so replaces the copy that A wrote.
7. **Resume and cancel.** A device with a pending removal reads the key record at each start and
   before each sync:
   - It is the new key record of the pending removal: the write succeeded. Do step 7.
   - It is the key record of A's copy: continue at step 5 with the same pending values.
   - It is anything else: A stops (decision 8). When the person moves A to that copy, the pending
     removal ends, A deletes its unfinished zone, and A shows that the removal was not done and
     that the shown kit is not valid. When the person answers "No", A continues at step 6 and
     saves over the record that it read.
   A read that gives an older state after a write that succeeded leads to the second case: A
   writes the same values again, and the conditional save fails or stores the same key record.
   Cancel after step 5 deletes the unfinished zone and says that the shown kit is not valid. A kit
   belongs to one pending removal; it is never used for another removed set or remaining set.
8. **Stop.** Before each sync a device reads the key record. The key record of its own copy is
   the one that has the salt and the sealed key of that copy, byte for byte, and the active phase.
   When the read succeeds and gives anything else (another key record, the phase `preparing` or
   `retired`, a record that the device cannot decode, or no record), the device stores a stop for
   the book before it does anything else. A read that fails in transport stores nothing. Two
   cases store no stop: the new key record of the device's own pending removal (decision 7), and
   the key record that this device wrote at turn on while it holds the mark of decision 14. While
   the stop is stored, the device uploads nothing, downloads nothing, makes no zone, and writes
   no key record, also when the key record of its own copy comes back. Only the person ends the
   stop, on this device, with an answer to one question: "After <the date at which this device
   entered its copy>, did you remove a device or replace the iCloud copy on another device?"
   - "Yes". The device asks for the proof of decision 2: the kit code when the zone of the copy
     in iCloud holds a grant for this device, and always the whole kit. A correct proof moves the
     device (decision 1); it then downloads the copy and uploads its local commands that the copy
     does not hold. A kit that this device held is refused, with the text that the newest kit is
     necessary.
   - "No". The device writes the key record of its own copy in one conditional save over what it
     read, ends the stop, and starts a new sync state, so it uploads each local command that the
     zone does not hold. When the save fails, the stop stays. When the zone of its own copy does
     not exist, the device does not make it: it shows the removed-copy state of today, and the
     person turns sync off or turns it on again, which makes a new copy and a new kit. The screen
     names Remove device and the Apple Account device list, because another device changed the
     key record.
   The question has a true answer on each device: on A after its removal it is "No", on a device
   that did not confirm that removal it is "Yes". A device never deletes its keys because of a
   record in iCloud, and no device writes to iCloud because of a record in iCloud.
9. **Order of honest devices.** Each write of a key record is a conditional save
   (`ifServerRecordUnchanged`) over the record that the device just read, and each one follows an
   action of the person on that device (a removal, the answer "No", or turn on). The design has
   no save with `allKeys` or `changedKeys` for a key record. After a failed save the device reads
   the key record again. When it is still the key record of its own copy, the device saves again,
   at most 3 times in all; then A keeps the pending removal, shows that another device changes
   the key record and that the removal is not complete, and names the Apple Account device list.
   When the read gives anything else, the device stops (decision 8). So when two honest devices
   remove at the same time, the second stops and asks. This is not access control: B can make
   each conditional save fail. That is loss of availability (Limits).
10. **The removed device.** B reads the new key record, stops (decision 8), and has no grant, so
    after "Yes" it asks for the recovery kit. It keeps its records and its waiting commands. It
    syncs again only when the person enters the current kit on it. B is not told that it was
    removed.
11. **Join.** The person enters the kit, and the device opens the key record with it, under
    decision 2: a device that never held a kit of the book accepts each kit that opens the key
    record; a device that held kits accepts a kit that it never held, or the kit of its own last
    copy for the key record of that copy. Join refuses a key record in the phase `preparing`. A
    kit that does not open the key record changes nothing. The wrong-kit message adds: when the
    kit is the current one, another device changed the key record; answer the question on a
    device that syncs (decision 8) and join again.
12. **Shared books.** The share and the share directory are in the zone of the copy, so a removal
    ends sharing: the new zone has no share, and the members keep a read-only local copy, as after
    a member removal today. The owner invites each member again; each invitation has a new link
    secret. A member cannot remove a device. A member who lost a device asks the owner to remove
    the member and to invite the member again, which is the member removal of today.
13. **Key separation and formats.** HKDF-SHA256 derives each value from a kit with its own info
    label: the seal of a key record and of an epoch in the share directory (one derivation, as
    today, with the epoch in the authenticated data), the kit code, the kit mark (decision 15),
    and the owner part of an invitation. Today the owner part uses the raw kit bytes as an AES key
    (`NativeSharingService+Keys.swift`, `sealedGrant` and `openOwnerPart`); this change moves it
    to its own label. HPKE uses its own label in the info. The pending removal, the device record,
    the invitation owner part, and the sync state change directly, with no migration.
14. **Zones and turn on.** A device makes a zone in two cases only: at turn on, for the key record
    that this device wrote in that action, and in step 5 of its own removal. At turn on the device
    keeps a mark with the salt in the Keychain from the write of the `preparing` key record until
    the phase is active; with the mark it completes the turn on at its next start. The read of a
    key record never makes a zone. Turn on writes over a key record in the phase `preparing` that
    has no zone, in a conditional save; it refuses an active key record that has a zone, as today.
15. **State that stays.** The Keychain (device-only) holds for each book, also while sync is off
    and after the app was deleted and installed again: a kit mark (HKDF-SHA256 of the kit with its
    own label) for each kit that the device held, the salt and the sealed key of its last copy
    with the date of entry, the stored stop, and the count of wrong kit codes. Sync off deletes the
    keys, the kit, and the grant key, and keeps these values. So sync off does not end a stop: a
    join on that device asks the question of decision 8 first. A pending removal that the device
    finds without a sync state is ended: the device deletes the unfinished zone and says that the
    removal was not done.
16. **Not in this design.** The rotation chain, manifests, Ed25519 device keys, signed device
    records, a revoked set, kit generations, epochs sealed again under a new kit, an automatic
    write of a key record, and a save without a condition.

## Limits

- **Earlier records.** B keeps each record that it held before the removal. A removal protects
  later records only.
- **A device that did not read the removal.** It has no state that tells it of the removal. B can
  put the old key record back and make the old zone again; CloudKit lets an account make a zone
  with a name that was deleted. A device that syncs at that time continues in the old copy; B
  reads what it writes there and can write records that it accepts. A shows which devices did not
  confirm (step 8), and the removal asks the person to open the app on each of them.
- **A new device and an old kit.** B holds each kit from before its removal. B can write a key
  record of its own under such a kit at any time. A device that never held a kit of the book, and
  on which the person enters that old kit, joins B's copy. The same holds for a device that lost
  its Keychain (a device that was erased or restored). The removal tells the person to destroy
  each old kit and names the date of the new one.
- **Availability.** B can delete or replace the key record, a grant, a zone, or a record in a zone.
  Each change of the key record stops each device that reads it until the person answers on that
  device, and B can repeat it without limit. B can make each conditional save fail, so B can keep
  a removal from its last step. B can hold an active key record and a zone of its own, so turn on
  is refused. A missing grant asks for the recovery kit. A missing zone gives the removed-copy
  state of today. A command record that B deletes from the new zone before a device downloaded it
  is not detected, until a device that holds the command starts a new sync state. Only the
  removal of B from the Apple Account ends this.
- **Commands of B before a device stops.** B can list the zones, so it sees the new zone at step
  5. Until a remaining device reads the new key record, it downloads what B writes to the old
  zone, and it uploads those commands when it moves. A does not: it downloads nothing after step
  1. So the new copy can hold commands that B wrote after the person started the removal.
- **A device that is hostile before its removal.** It holds the book key, so it can write device
  records with keys of its own and any name, and delete the records of other devices. Each record
  is a separate device in the list, and a deleted record stays listed on a device that read it.
  A grant goes to each listed device that the person does not select, so such a device gets the
  new kit when the person does not select it. The 12 characters protect only when the person
  compares them with the device, and a device A that first read the list after B changed it has
  no earlier state. The option with no grants removes this limit. A removal that B makes first
  has no effect: the person holds no kit for it that the devices never held.
- **Wrong answers.** A person who answers "No" on device C after a real removal sends C back to
  the old copy, when B put that key record and zone back. A person who answers "No" on a device
  with a pending removal, after another device completed its own removal, overwrites that
  removal; the other device then stops and asks. A person who enters, on an honest device, a kit
  or a kit code that B gave them moves that device to B's copy.
- **Commands in the time window of a removal.** A command that another device uploads to the old
  zone after step 1 is not in the new copy until that device moves and uploads it. When that
  device never moves, only it has the command. The same holds for a member of a shared book:
  the member's commands after step 1 and the member's waiting commands stay on the member's
  device until the member joins the new copy with a new invitation.
- **Shared books.** A removal ends sharing until the owner invites again. Before the removal B
  could read the link secrets of the old invitations; the new invitations have new secrets.
- **Reinstall.** The Keychain values of decision 15 stay when the app is deleted, and the sync
  state does not. Sync is then off, the kit marks and a stored stop still apply, and a pending
  removal is ended as not done.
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
| A zone with the same name can be made again; what another device then gets (`zoneNotFound`, `userDeletedZone`, `changeTokenExpired`) | Not found as a statement. The save of a `CKRecordZone` is the ordinary way to make a zone, and no page forbids a name that was deleted. `userDeletedZone` is documented only for a deletion in Settings. | `cloudkit/ckerror/code` | The design treats it as possible (Limits). No goal needs that it is impossible. No honest device makes a zone for a key record that it reads (decision 14). Task 2.4 observes it. |
| A read gives the result of a write of the same client that succeeded (read after write) | Not found | | None. Decision 7 states the result of an older read: the same values are written again. |
| An account can list its record zones | Verified (the API exists) | `cloudkit/ckdatabase/allrecordzones()` | Limits: B sees the new zone at step 5. |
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

## Answers to the fresh review of version 5 (2026-12-04, "not ready")

| Finding | Answer in version 6 |
| --- | --- |
| B1 A proof with the old kit | Decisions 2 and 15: a device accepts no kit that it held, as a whole kit or from a grant, except the kit of its own last copy for the key record of that copy after the answer "No". The kit marks stay through sync off and reinstall. Decision 3: "Show recovery kit" on a stopped device says that its kit is not the answer. A new device with an old kit is in Limits and in Non-Goals. Scenarios "Old kit in a key record of a removed device" and "Old kit in a grant". |
| M1 The question has no true answer | Decision 8: one question about the time after this device entered its copy. On A after its removal the true answer is "No"; on a device that did not confirm it is "Yes". Both scenarios use it. |
| M2 A key record that stays in `preparing` | Decisions 8 and 14: the device that wrote the record keeps a mark, stores no stop for it, and completes the turn on. Join refuses a `preparing` record. Turn on writes over a `preparing` record with no zone. A record of B that turn on cannot replace is in Limits, Availability. |
| M3 Step 5 carries B's new commands | Decision 6.1 and 6.5: A downloads nothing after step 1, and the repeated download is removed. The goal is now "after a device entered the new copy"; Limits name the commands that a remaining device downloads before it stops. |
| M4 The list of devices that did not confirm never ends | Decision 4: a device keeps its grant key and sync ID when it moves. Decision 6.5 and 6.8: the copy that A wrote has no date of entry, and the device that moves replaces it under the same record name. Decision 6.7: A keeps its grant key. |
| M5 B controls the evidence "the zone exists" | The condition is removed from decision 8: the answer "No" needs no evidence from iCloud. Goals and Limits treat a zone that B made again as possible. |
| M6 Sync off, reinstall, where the stop is stored | Decision 15. |
| m1 A damaged key record | Decision 8: a record that the device cannot decode stores the stop. |
| m2 A new sync state for A | Decisions 1 and 6.7. |
| m3 Device records of another account | Decision 4: only records that this account created and wrote last, with the account digest of today. Scenario "Removal from another account". |
| m4 What seals device records and grants | Decisions 4 and 5. |
| m5 Commands of members | Limits, "Commands in the time window of a removal". |
| m6 A failed save | Decision 9: repeat only while the read gives the own copy, 3 saves in all; if not, stop. |
| Facts that the table did not list | Rows added: read after write, the zone list, a zone that is made again. |
| Scenarios that the delta did not have | Added: the two old-kit scenarios, sync off during a stop, a damaged key record, the turn on mark, a grant that a removed device overwrites. |

## Answers to the fresh review of version 4 (2026-12-04, "not ready")

| Finding | Answer in version 5 |
| --- | --- |
| B1 Old epoch keys stay after a change of copy | Decision 1: each entry into a copy replaces the whole key set, the epoch keys included. Context names the code. Scenario "Book that had a member removal". |
| B2 The stop does not hold; the app makes the old zone again | Decisions 8 and 15: the stop is stored in the Keychain and ends only with an answer of the person; the key record of the own copy that comes back does not end it, and sync off does not end it. Decision 14: the read of a key record makes no zone. Scenarios "Key record that comes back" and "Key record in the preparing phase". |
| M3 Write-back loop | Decisions 8 and 9: no device writes a key record because of a record in iCloud. A device that reads the key record of a copy that it left stops and asks. Two devices in different copies can still write in turn, but each write needs the person. |
| M4 `allKeys` overwrites a completed removal | Decision 9: the design has no save without a condition. After 3 failed saves the removal waits, and the person is told. |
| M5 The list controls are weak | Decision 4: 12 characters (60 bits) in Settings and in the list; a device that was read stays listed with "record deleted"; the sync ID stays when a device moves. Decision 6.2 asks the person to compare. The rest is in Limits. |
| M6 The content of the new copy is not specified | Decision 6.1 and 6.5: every command of the ledger and every held command as they are after step 1, the device records, the grants, the side stores as at turn on; records that A cannot open are counted and not carried; a removal does not start while a record waits for an epoch key. Limits name the time window and a deleted command record. |
| M7 A missing or retired key record | Decision 8: each read that is not the key record of the own copy in the active phase stores the stop, also no record and the phase `retired`. With the answer "No" the device writes its key record back; when its zone is gone, the removed-copy state of today leads to a new copy, which each other device joins only with its kit. |
| m8 Key separation | Decision 13: the owner part of an invitation moves to its own HKDF label; the list names each use of the kit. |
| m9 Kit code attempts | Decision 3: 10 wrong codes for one key record, then the whole kit only. |
| Facts that the table did not list | Three rows added: a save into a missing zone, deleted record IDs in a zone change fetch, a conditional save of a new record. |
| A member cannot write the key record (not documented) | Task 2.4 is a gate before tasks 3.1 and 3.2. |
| Scenarios that the delta did not have | Added: the stop that stays, the epoch keys, the devices that did not confirm, another key record during a pending removal, the kit code in "Show recovery kit", the attempt limit, the Apple Account step in the confirmation. The requirement states that a record of another account has no effect, in place of "counts one unreadable record". |

## Answers to the fresh review of version 3.1 (2026-11-15, "not ready")

| Finding | Answer |
| --- | --- |
| No trusted order: B writes a sibling manifest at the removal's position; devices that did not read the removal follow B; the directory changes between branches | The anchor and decision 2: no order is used. A device moves only with the person's proof of a kit that it never held, and B holds no such kit that the person will prove. Decision 8: a changed key record stops a device and moves it nowhere, and no device writes a key record without the person; the key record can still change in iCloud, which is loss of availability (Limits). |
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
| v1 B2 The old kit still joins | Decision 1: the old kit opens no key record of the new copy. Decision 2: a device that held the old kit refuses it for each other key record. A new device with an old kit is in Limits. |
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

Version 6 is **not ready**. A fresh independent review on 2026-12-04 (a security reviewer that
got the documents and the code, not the author's conclusion) gave the verdict "not ready": 1
blocker, 6 major and 14 minor findings. It accepts the anchor, and it confirms that the answers
to the version 5 findings B1, M1, M3, M4, and M5 hold in the Decisions text, with the gaps below.
Task 1 does not start. The next version must answer these findings and pass a new review.

| Finding | Content |
| --- | --- |
| B1 (blocker) | Decisions 2 and 11 need the key record in the default zone before a device can take the kit proof, and B can write that record. B puts the old key record back seconds after step 6 and makes the old zone again. A device C that did not sync in that time reads its own copy, stores no stop, and continues in a copy that B reads. Join with the new kit on C fails, because the key record in iCloud is not that of the new copy. So against an active B the removal protects only A, and the Limit "A device that did not read the removal" understates this. Proposed direction (a design choice): keep a copy of the new key record in the new zone, let each device of the book take the kit proof at any time, also with no stop, and use the default-zone record only as a stop signal. |
| M1 | Decision 15 deletes the "unfinished" zone of a pending removal that a device finds without a sync state. After step 6 succeeded, that zone is the live copy. The kit mark of a pending kit is not specified. |
| M2 | Decision 1 needs one Keychain write for the key, the kit, and the epoch keys. Today they are separate items; a stop between the writes leaves old epoch keys, and an upload seals under the highest one, which B holds. |
| M3 | Decision 6.1 does not start a removal while a record waits for an epoch key. B can write such a record before each sync of A, so the removal never starts. Limits do not name this. |
| M4 | While B makes each conditional save fail, the other devices sync in a copy that B reads, with no time limit, and the design does not say whether A uploads while a removal is pending. Goal 1 says "after the person removes"; it holds only after the write of step 6. |
| M5 | The kit of a removal that did not complete is known to each device of its remaining set, which can include B. B can make a copy under that kit, and the person saw its code. Goal 2 names only a kit that B made. |
| M6 | B can cause the question many times, so the answer "No" becomes a habit; a wrong "No" on a device that did not confirm sends it to the old copy. Limits name the wrong answer and not that B can prepare it. |
| m1 | The order of the steps of "No" (the zone check and the write) and a read that is old are not specified. |
| m2 | 12 characters (60 bits) of a sync ID can be matched with about 2^60 key trials. |
| m3 | A 40-bit kit code that B saw can be matched with about 2^40 kit trials. |
| m4 | The design depends on Keychain items that stay after the app is deleted; the facts table has no row for this, and Apple does not promise it. |
| m5 | The fact about the Apple Account device list can be too strong: a device that stays signed in can come back to the list. |
| m6 | Decision 14 does not cover a `preparing` record that has a zone and an active record that has no zone. |
| m7 | The turn on mark holds only the salt; B can write a `preparing` record with that salt and a sealed key of its own. |
| m8 | The removed-copy state of today depends on personal records in the default zone, and step 7 does not delete those of the old copy. |
| m9 | Decision 13 leaves the terms of an invitation sealed with the raw link secret, and its list mixes the kit and the link secret. |
| m10 | The scenario "Copy replaced by a removed device" is true only for a device that entered the new copy. |
| m11 | No task lists "Join after a removal" and "Removal confirmation states the limit". No scenario covers "No" during a pending removal, "No" with a missing zone, a reinstall with a pending removal, and the commands of B before a device stops. |
| m12 | Goal 5 ("the whole book") and goal 6 ("one short step") say more than the decisions give. |
| m13 | A repeated write in step 5 fails on a record that exists; the design must count such a record as written. |
| m14 | Not stated: the phase of the key record of step 6, the read of a grant during a stop, a grant key that stays after a reinstall, and A's own commands between steps 1 and 7. |

The review found the Context statements about the code of today correct. It did not check
CloudKit and Keychain behavior on live services (task 2.4) and made its trial-cost estimates
without a measurement.
