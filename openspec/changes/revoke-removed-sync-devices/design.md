# Design (version 7)

Versions 1 to 3.1 kept one iCloud copy and added rules to it: a removal record, then a signed,
hash-chained rotation chain. Each of the five reviews of 2026-11-15 found holes, and the last one
found the cause: CloudKit gives no trusted order, and a removed device on the same Apple Account
can write a sibling of any record. Version 4 (2026-12-04) selected a trust anchor that needs no
order (section "The anchor") and built the removal on the replacement of the iCloud copy. Version
5 made each record in iCloud able only to stop a device. Version 6 limited the proof to a kit that
the device never held. Its review found that the proof still passed through the key record in the
default zone, which the removed device can write. Version 7 takes that record out of the proof:
each copy keeps its key record in its own zone, a device can take the proof at any time, and the
record in the default zone is only a signal. Versions 3.1 to 6 are in the Git history of this
file (commits `ec117b9ed`, `530fae945`, `9f44b7176`, `54a133f37`).

Two names are used below. The **account key record** is the record `book-<book ID>` in the
default zone, which today is the only key record. The **zone key record** is new: a record with
the same content (salt, sealed key) in the zone of the copy. A copy is **open** when its zone
holds its zone key record.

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

- After a removal of device B (and each device selected with it) is complete on device A
  (decision 6, step 6), B cannot open a record that A seals. After another device C entered the
  new copy, B cannot open a record that C seals afterwards. This holds when B keeps its keys and
  each kit that it held, runs changed software, and writes any record that the Apple Account lets
  it write.
- The person can move each remaining device to the new copy with the kit code, at any time and
  whatever B wrote to the account key record. B can only take the means away (a grant, a zone);
  that is loss of availability.
- A device that holds or held a kit of the book moves to no copy that B made, at any time, also
  when B acts before its removal, unless the person enters on it a kit that B made or that a
  removal gave to B (Limits).
- A device that read the signal of a removal, or that finds the zone of its copy missing, does
  not sync again without an action of the person on that device. No device writes a key record
  without such an action.
- After a device entered the new copy, it accepts no record that B writes.
- A new device that joins with the new kit gets each command that the new copy holds. Limits name
  the commands that the copy can lack.
- The work of the person on each remaining device is one kit code of 8 characters, and an answer
  to one question when that device stopped. On A the person selects the devices and compares
  their sync IDs.

**Non-Goals:**

- No input on the remaining devices. Each sound anchor in the comparison below needs the person
  on each device, so the goal "the other devices keep syncing without input" of version 3.1 is
  withdrawn.
- Availability against B. While B is signed in to the Apple Account, B can delete or replace
  records and zones. The app detects this where it can and stops; only the Apple Account can end
  it (Limits).
- A remaining device before the person entered the kit code on it. B can keep the signal from it,
  and then it syncs in the old copy, which B reads, until the person acts on it (Limits).
- A new device on which the person enters an old kit (Limits).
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

**Selected: candidate 5, with candidate 3 as its memory on each device.** A device changes its
copy only when the person gives it a proof of the kit of that copy: the whole kit, or the kit code
together with a grant (decision 2). The proof counts only for a kit that the device never held,
because B holds each kit that the device held before the removal. The proof is checked against
the zone key record of the copy, which only a holder of the kit can make, and not against the
account key record, which B can replace at any time. So the person can give the proof on each
device at any time. Each device keeps its copy (candidate 3). An account key record that the
device does not know stops the device and moves it nowhere, and the stop ends only with an answer
of the person on that device (decision 8). No device writes a key record without an action of the
person on it. Candidate 1 stays in use only to order the signals of two honest devices (decision
9). Candidate 6 is the only answer to loss of availability, so the removal screen names it
(decision 6).

Why not the others alone: 1, 2, and 3 let B select the branch for a device that has not seen the
removal. 4 fails for two devices. Only 5 uses a secret that B does not hold and an actor, the
person, that B is not.

## Decisions

1. **A removal replaces the copy.** Remove device creates a new book key, a new kit, and a new
   copy: a new zone that holds the book sealed under the new key, and its zone key record (new
   salt). Nothing is sealed again under an old epoch key, and the new copy starts at epoch 1. The
   old kit and the old keys open nothing in the new copy. The removal record format
   (`veyrandi-sync-removal-1`) is retired. A device keeps the book key, the kit, every epoch key,
   and the identity of its copy (salt, sealed key, date of entry) in one Keychain item, which
   replaces the three items of today. Each entry of a device into a copy (turn on, join, a move,
   step 7 of a removal) writes that item in one Keychain call and then starts a new sync state.
   So no state exists in which a key of another copy is in use.
2. **Kit proof (the anchor).** A device enters a copy only when the zone that is named for the
   salt holds a zone key record with that salt, and one of these is true:
   - the person enters the whole kit, and it opens that zone key record; or
   - that zone holds a grant for this device, the person enters a kit code, the code equals the
     kit code of the kit in the grant (decisions 3 and 5), and that kit opens that zone key record.
   In both cases the kit must be one that this device never held for the book (decision 15). The
   only exception is the device's own last copy: for it the device accepts the kit of that copy.
   The account key record has no function in the proof. The device finds the copy itself: it
   lists the zones of the book in the private database (the zone name starts with the book ID),
   leaves out its own, and reads the zone key record and its own grant from each by record ID.
   When more than one zone passes, the device enters none and says so; with a kit code it then
   asks for the whole kit. The entry "Enter a new kit or kit code" is in the sync settings of each
   device of the book at any time, also when no stop is stored, and Join uses the same check
   (decision 11). No other record and no other event changes the copy of a device.
3. **Kit code.** The kit code is 8 characters (40 bits, Crockford base32, shown as `XXXX-XXXX`),
   derived from the kit with PBKDF2-HMAC-SHA256 (600,000 rounds, CommonCrypto) and a salt that
   holds a label of its own and the book ID. The slow derivation makes the search for a second kit
   with the same code cost about 2^59 hash operations. Each device of a copy shows the code with
   the kit in "Show recovery kit", and the removal shows it on A. While a stop is stored, that
   screen says that this kit is the kit of this device's copy and is not the answer to the
   question on this device. The code is compared on the device, in constant time; a wrong code
   changes nothing. In one attempt the device derives the code for at most 20 grants, and only
   for a grant whose kit it never held and whose kit opens the zone key record. The device keeps
   the count of wrong codes since it entered its copy; after 10 it accepts only the whole kit. The
   code is not a key, and it proves nothing to a device that does not hold the kit from a grant.
4. **Device grant key and the device list.** A device makes an X25519 key pair
   (`Curve25519.KeyAgreement`) when it holds none for the book: at turn on and at a join. It keeps
   the pair when it moves to another copy, so its sync ID does not change with the copy. The
   private key stays in the device-only Keychain (`AfterFirstUnlockThisDeviceOnly`, not
   synchronizable) and leaves when sync is turned off. A pair that the device finds after the app
   was installed again is used again. The device record (new format `veyrandi-sync-device-2`) is
   sealed under the book key like the device record of today. It holds the public key, a sync ID
   (the first 16 bytes of SHA-256 of the public key), and the date at which the device entered
   this copy. The record name comes from the sync ID. So one sync ID has one key, and a record
   with another key is another device in the list. A device record is listed, and can get a
   grant, only when CloudKit reports that this iCloud account created it and wrote it last, and
   its account digest is that of this device, as today. The ledger device ID stays the author of
   commands. Settings and the device list show the first 16 characters of the sync ID in
   Crockford base32 (80 bits, `XXXX-XXXX-XXXX-XXXX`). Each device keeps the date at which it first
   read each device record. A device that it read stays in its list when the record disappears
   from the zone, with the mark "record deleted", until this device enters another copy.
5. **Grants.** For each remaining device, the removal writes one grant record,
   `grant-<sync ID>`, into the new zone: the new kit, sealed with HPKE in base mode
   (`HPKE.Ciphersuite.Curve25519_SHA256_ChachaPoly`) to the public key of that device. The HPKE
   info holds a label, the book, the salt of the copy, and the recipient's sync ID. A grant is not
   sealed under a book key, so each device of the account can write one; a grant that holds a kit
   that the recipient held, or another kit than the person proves, has no effect (decision 2). A
   grant gives the kit to the holder of the private key; it gives an honest device nothing until
   the person enters the kit code. A removal writes grants only to the devices that its list
   showed and that the person did not select.
6. **Removal on device A.** A is a device of the owner; a member gets no Remove device.
   1. A syncs. A shows the number of records of the copy that it cannot open, and counts with
      them each record that waits for an epoch key. These records will not be in the new copy,
      and the person can continue. From here A uploads nothing to the old zone and downloads
      nothing from it. A command that the person makes on A after this step stays on A and is
      uploaded after step 7.
   2. A shows each other device of the list: name, last sync, the date at which A first read it,
      the 16 characters of its sync ID, and the mark "record deleted". Two devices with the same
      name are marked. The person selects the devices to remove (not A, at least one). The screen
      asks the person to select each device that the person does not recognize, and to compare the
      16 characters of each device that stays with Settings on that device. It offers "Each other
      device needs the recovery kit", which writes no grant. It says that a removed device keeps
      what it has, that each other device needs the kit code and uses the old copy until then,
      that only the Apple Account stops the writes of a removed device (sign out on that device,
      or change the password and remove the device from the device list), and, in a shared book,
      that sharing stops.
   3. A makes the new key, the new kit, and the new salt and sealed key, and saves a pending
      removal in the device-only Keychain: these values, the removed set, and the remaining set
      with each public key. After this step the two sets do not change.
   4. A shows the new kit and its kit code, labeled "valid when the removal is complete". The
      person confirms the last 6 characters of the kit, as at turn on. Until this point nothing is
      written to iCloud, and Cancel discards the pending removal.
   5. A makes the new zone and writes into it, sealed under the new key: every command of its
      ledger and every held command as they are after step 1 (the set that a join uploads today),
      its own device record, a copy of the device record of each remaining device without a date
      of entry, and the grants. The per-person side stores follow the copy as at turn on today.
      Each write can be repeated: the names come from the ledger and the pending removal, and a
      record that the zone already holds under a name counts as written.
   6. A writes the zone key record of the pending removal into the new zone. This write is the
      removal. Before it, no device can enter the new copy (decision 2), so Cancel is safe. After
      it, the copy is open. The write does not need the account key record.
   7. A writes its Keychain item (decision 1) and keeps its grant key, keeps the old copy in its
      list of left copies (decision 15), starts a new sync state that holds what step 5 uploaded,
      ends the pending removal, and deletes the old zone with its personal records in the default
      zone (the deletion part of `deleteCloudCopy`). Sync continues in the new copy.
   8. The signal. A reads the account key record and replaces it with the key record of the new
      copy in the active phase, in one conditional save (decision 9). Each device that reads it
      stops (decision 8). When the signal cannot be written, the removal is still complete: A
      says that the other devices got no signal and use the old copy, which the removed device
      reads, until the person enters the kit code on each of them, and it names the Apple Account.
   9. A shows the kit code and the remaining devices that have not confirmed: those whose device
      record in the new copy has no date of entry. A device that moves writes its own record under
      the same sync ID and so replaces the copy that A wrote.
7. **Resume and cancel.** A device with a pending removal reads the new zone at each start and
   before each sync. This is also the first step of Cancel, of sync off, and of a start at which
   the device finds a pending removal and no sync state (the app was installed again):
   - The zone holds the zone key record of the pending removal: the removal is complete. The
     device does step 7 and step 8. Cancel is not possible. With no sync state, the device keeps
     the zone, keeps the new copy as its last copy (decision 15), and ends the pending removal;
     sync is then off, and a join with the new kit enters that copy.
   - If not, the removal is not complete. Cancel, sync off, and a start with no sync state end it:
     the device deletes the unfinished zone, keeps a kit mark for the pending kit, and says that
     the removal was not done and that the shown kit is not valid. In each other case the device
     reads the account key record. When decision 8 gives no stop, it continues at step 5 with the
     same pending values; a zone key record that is not that of the pending removal is written
     again. When decision 8 gives a stop and the person moves the device to another copy, the
     pending removal ends as not done in the same way. When the person answers "No", the removal
     continues at step 5.
   A read that gives an older state after a write that succeeded leads to a repeated step, which
   writes the same values. A kit belongs to one pending removal; it is never used for another
   removed set or remaining set.
8. **Stop.** Before each sync a device reads the account key record and the zone of its own copy.
   The device knows two kinds of account key record byte for byte (salt and sealed key, in the
   active phase): that of its own copy, and those of the copies that it left (decision 15).
   - Its own copy, and its zone exists: the device syncs.
   - A copy that it left, and its own zone exists: the device syncs in its own copy and shows a
     notice. The notice says that the key record in iCloud is that of an earlier copy, that a
     device without the kit code still uses that copy, and that another device changed the
     record. It offers "Write the key record of this copy" (a conditional save) and names the
     Apple Account. So B gets no stop from a moved device when it puts an old record back.
   - Each other result of a read that succeeds stores a stop for the book before the device does
     anything else: another key record, the phase `preparing` or `retired`, a record that the
     device cannot decode, no record, or a zone of its own copy that does not exist. A read that
     fails in transport stores nothing. One case stores no stop: the account key record that this
     device wrote at turn on while it holds the mark of decision 14.
   While the stop is stored, the device uploads no command, downloads no command, makes no zone,
   and writes no key record, also when the account key record of its own copy comes back. It can
   list zones and read zone key records and grants. Only the person ends the stop, on this
   device, with an answer to one question: "After <the date at which this device entered its
   copy>, did you remove a device or replace the iCloud copy on another device?" The screen says
   what the device read and how many times this device stopped since that date. When the check
   of decision 2 finds a zone with a grant that this device can open, a kit that it never held,
   and a zone key record that this kit opens, the screen puts first: "A device was probably
   removed on another device. Enter the kit code that it shows."
   - "Yes". The device asks for the proof of decision 2: the kit code when a zone holds a grant
     for this device, and always the whole kit. A correct proof moves the device (decision 1); it
     keeps the old copy as a left copy, downloads the new copy, and uploads its local commands
     that the copy does not hold. A kit that this device held is refused, with the text that the
     newest kit is necessary.
   - "No". The device reads the account key record and its own zone again. When its zone does
     not exist, it writes nothing and shows the removed-copy state of today: the person turns
     sync off, or deletes the iCloud copy and turns sync on again, which makes a new copy and a
     new kit. This check does not count personal records in the default zone, which
     `holdsCloudCopy` counts today. When its zone exists, the device writes its zone key record
     when the zone does not hold it, writes the account key record of its own copy in one
     conditional save over what it just read, ends the stop, and starts a new sync state, so it
     uploads each local command that the zone does not hold. When the save fails, the stop stays,
     and the screen says that the record changed again. The screen names Remove device and the
     Apple Account, because another device changed the key record.
   The question has a true answer on each device: on A after its removal it is "No", on a device
   that did not confirm that removal it is "Yes". A device never deletes its keys because of a
   record in iCloud, and no device writes to iCloud because of a record in iCloud.
9. **Order of honest devices.** The account key record is written in four cases only, each after
   an action of the person on that device: the signal of a removal (6.8), the answer "No", "Write
   the key record of this copy", and turn on. Each one is a conditional save
   (`ifServerRecordUnchanged`) over the record that the device just read. The design has no save
   with `allKeys` or `changedKeys` for a key record. After a failed save the device reads the
   record again. When decision 8 gives no stop for it, the device saves again, at most 3 times in
   all, and then says that another device changes the key record. When decision 8 gives a stop,
   the device stops. So when two honest devices remove at the same time, both removals complete
   in their own zones, the first signal stays, and the second device stops. The person answers
   "Yes" there and enters the kit code of the first removal. The second device then deletes its
   own new zone, keeps a kit mark for its own new kit, and says that its removal is not in effect
   and that its kit must be destroyed. A device that had entered the second copy stops at its
   next read and moves in the same way. This order is not access control: B can make each
   conditional save fail (Limits).
10. **The removed device.** B reads the signal, stops (decision 8), and has no grant, so after
    "Yes" it asks for the recovery kit. It keeps its records and its waiting commands. It syncs
    again only when the person enters the current kit on it. B is not told that it was removed.
11. **Join.** The person enters the kit, and the device does the check of decision 2 with the
    whole kit: it accepts a kit that opens the zone key record of exactly one zone. A device that
    never held a kit of the book accepts each such kit; a device that held kits accepts a kit that
    it never held, or the kit of its own last copy for that copy. A kit that opens no zone key
    record changes nothing and gives the wrong-kit message. Join does not read the account key
    record; the first sync after it follows decision 8.
12. **Shared books.** The share and the share directory are in the zone of the copy, so a removal
    ends sharing: the new zone has no share, and the members keep a read-only local copy, as after
    a member removal today. The owner invites each member again; each invitation has a new link
    secret. A member cannot remove a device. A member who lost a device asks the owner to remove
    the member and to invite the member again, which is the member removal of today.
13. **Key separation and formats.** From the kit, HKDF-SHA256 derives with one info label each:
    the seal of a key record and of an epoch in the share directory (one derivation, as today,
    with the epoch in the authenticated data), the kit mark (decision 15), and the owner part of
    an invitation. PBKDF2 derives the kit code with its own salt label. From the link secret of an
    invitation, HKDF-SHA256 derives with one label each: the seal of the epoch keys for the member
    (as today) and the terms of the invitation. Today the owner part uses the raw kit bytes, and
    the terms use the raw link secret, as an AES key (`NativeSharingService+Keys.swift`,
    `sealedGrant` and `openOwnerPart`); this change moves both to their labels. HPKE uses its own
    label in the info. The Keychain item, the pending removal, the device record, the invitation,
    and the sync state change directly, with no migration.
14. **Zones and turn on.** A device makes a zone in two cases only: at turn on, and in step 5 of
    its own removal. The read of a key record never makes a zone. Turn on writes the account key
    record in the phase `preparing`, makes the zone, writes the zone key record, and sets the
    active phase. From the first write to the last, the device keeps a mark in the Keychain with
    the salt and the SHA-256 of the sealed key; with the mark, and only for an account key record
    that has both values, it completes the turn on at its next start. Turn on is refused in one
    case: the account key record is active, and the zone for its salt holds a zone key record with
    that salt. The message names Join and "Delete iCloud copy". In each other case (no record, a
    phase `preparing` or `retired` with or without a zone, a record that the device cannot decode,
    an active record whose copy is not open) turn on writes over the record in a conditional save.
15. **State that stays.** One Keychain item (device-only) holds for each book, also while sync is
    off: a kit mark (HKDF-SHA256 of the kit with its own label) for each kit that the device held
    or made, the salt, sealed key, and date of entry of its last copy, the salt and the SHA-256
    of the sealed key of each copy that it left, the stored stop, the count of stops, and the
    count of wrong kit codes. Sync off deletes the keys, the kit, and the grant key, and keeps
    this item. So sync off does not end a stop: a join on that device asks the question of
    decision 8 first. The design does not depend on the Keychain after the app was deleted: when
    the item is still there, it applies; when it is not, the device is a new device (Limits).
16. **Not in this design.** The rotation chain, manifests, Ed25519 device keys, signed device
    records, a revoked set, kit generations, epochs sealed again under a new kit, an automatic
    write of a key record, a save without a condition, and a record that tells the other devices
    that a kit is not valid.

## Limits

- **Earlier records.** B keeps each record that it held before the removal. A removal protects
  later records only.
- **A remaining device before the kit code.** B can replace the signal with the old account key
  record seconds after A wrote it, and make the old zone again; CloudKit lets an account make a
  zone with a name that was deleted. A device that did not read the signal then gets no stop and
  syncs in the old copy. B reads what it writes there and can write records that it accepts. B
  selects the devices this happens to. It ends when the person enters the kit code on that
  device, which needs no stop (decision 2). A lists the devices that did not confirm (step 9),
  and the removal says that each of them uses the old copy until then.
- **A new device and an old kit.** B holds each kit from before its removal. B can make a copy of
  its own under such a kit at any time. A device that never held a kit of the book, and on which
  the person enters that old kit, joins B's copy. The same holds for a device whose Keychain item
  is gone: a device that was erased or restored, and a device on which the app was deleted when
  the Keychain did not keep the item (Apple does not state that it does). The removal tells the
  person to destroy each old kit and names the date of the new one.
- **The kit of a removal that is not in effect.** The devices of its remaining set hold that kit
  from their grants, and B can be one of them: when two devices remove at the same time, B is in
  the remaining set of the second. B can make a copy under that kit, and the person saw its code.
  The device that made the kit and each device that held it refuse it. Each other device accepts
  it. The screen that says that the removal is not in effect tells the person to destroy the kit.
- **Availability.** B can delete or replace the account key record, a zone key record, a grant, a
  zone, or a record in a zone. An account key record that a device does not know stops it until
  the person answers, and B can repeat it without limit. B can make each conditional save fail,
  so B can keep the signal away. B can keep an account key record with an open copy of its own,
  so turn on is refused until the person deletes that copy, and B can make it again. B can delete
  a grant (the device then needs the whole kit), a zone key record (no device can enter until a
  device of the copy writes it again with the answer "No"), or the new zone (the devices of the
  copy stop). B can make many zones, a second zone that passes the check with a kit that B holds,
  or more than 20 grants for a device, so the entry asks for the whole kit or takes long. A
  command record that B deletes from the new zone before a device downloaded it is not detected,
  until a device that holds the command starts a new sync state. Only the Apple Account ends
  this: sign out on B, or change the password and remove B from the device list. A device that
  is only removed from the list can come back to it while it is signed in (facts).
- **Records that A cannot open.** They are not in the new copy. B can write such records at any
  time, also records of an epoch that no device holds. The removal counts them and continues.
- **Commands of B before a device stops.** B can list the zones, so it sees the new zone at step
  5. Until a remaining device stops or moves, it downloads what B writes to the old zone, and it
  uploads those commands when it moves. A does not: it downloads nothing after step 1. So the new
  copy can hold commands that B wrote after the person started the removal. This is a limit and
  not required behavior, so it has no scenario.
- **A device that is hostile before its removal.** It holds the book key, so it can write device
  records with keys of its own and any name, and delete the records of other devices. Each record
  is a separate device in the list, and a deleted record stays listed on a device that read it.
  A grant goes to each listed device that the person does not select, so such a device gets the
  new kit when the person does not select it. The 16 characters protect only when the person
  compares them with the device, and a device A that first read the list after B changed it has
  no earlier state. A key whose 16 characters equal those of another device costs about 2^80
  trials. The option with no grants removes this limit.
- **Wrong answers, and answers that B prepares.** A person who answers "No" on device C after a
  real removal sends C back to the old copy, when B put that key record and zone back. B can
  cause the question many times with records of no value, for which "No" is the true answer, so
  that "No" becomes a habit. The screen shows the count of stops and puts the kit code first when
  it finds a grant, and both are only hints. A person who answers "No" on a device with a pending
  removal continues that removal. A person who enters, on an honest device, a kit or a kit code
  that B gave them moves that device to B's copy.
- **The kit code.** 40 bits, the slow derivation, and 10 attempts protect against a guess. A
  person or a device that sees the code can search a second kit with the same code for about 2^59
  hash operations. The code is useful only together with a grant that the device opened.
- **Commands in the time window of a removal.** A command that another device uploads to the old
  zone after step 1 is not in the new copy until that device moves and uploads it. When that
  device never moves, only it has the command. The same holds for a member of a shared book:
  the member's commands after step 1 and the member's waiting commands stay on the member's
  device until the member joins the new copy with a new invitation.
- **Shared books.** A removal ends sharing until the owner invites again. Before the removal B
  could read the link secrets of the old invitations; the new invitations have new secrets.
- **Reinstall.** The sync state does not stay when the app is deleted, so sync is then off. When
  the Keychain item stays, the kit marks and a stored stop still apply, and a pending removal is
  completed or ended as decision 7 says.
- **Metadata.** iCloud sees the key records, the zones, record counts, sizes, timing, the grant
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
| An account can list its record zones | Verified (the API exists) | `cloudkit/ckdatabase/allrecordzones()` | Decision 2: a device finds the copy. Limits: B sees the new zone at step 5. |
| A zone change fetch can skip the states between two fetches | Not found | | None. The design reads no history. |
| Atomic saves are for each zone, need the atomic capability, and do not exist in the default zone | Verified | `cloudkit/ckmodifyrecordsoperation/isatomic`, `cloudkit/ckrecordzone/default()` | Decision 6 makes one single-record write into the new zone the removal and does not need a save across zones. |
| A record holds at most 1 MB without assets; the guideline for one operation is 400 items and 2 MB, and the server can change it | Verified | `cloudkit/ckrecord`, `cloudkit/ckerror/code/limitexceeded` | The upload of the new copy uses the batches of today. |
| A record zone takes part in one share only | Verified | `cloudkit/ckshare/init(recordzoneid:)` | Decision 12 |
| A participant of a zone share gets no access to another zone of the owner | Not found as a statement. The page says that the shared zone appears in the participant's shared database. | `cloudkit/ckshare/init(recordzoneid:)` | Requirement "Device removal": a member cannot write the key record. Task 2.4 observes it with two accounts. |
| A device that is removed from the Apple Account device list has no access to iCloud, Find My, and other Apple services. A device that is still signed in can come back to the list at its next connection. The permanent removal is the sign-out on that device. | Verified again on 2026-12-04 (page of 2026-09-14). The page does not say how long the loss of access lasts for a device that stays signed in. | `support.apple.com/en-us/102649` | Decision 6.2 and Limits name the sign-out on the device, or the password change together with the removal from the list. |
| A password change offers to remove the other devices; it does not sign them out by default | Verified | `support.apple.com/en-us/HT201355` | Decision 6.2 names the password change together with the removal from the list. |
| Keychain items of an app stay after the app is deleted | Not found. Apple does not state it. | | None as a guarantee (decision 15). When the item is gone, the device is a new device (Limits). |
| One fetch operation reads records by ID from more than one zone | Not checked in this version | | Decision 2 reads a zone key record and a grant from each zone. If it is not possible, the device makes one fetch for each zone. Task 2.4 observes the cost. |
| CommonCrypto has PBKDF2 with HMAC-SHA256 (`CCKeyDerivationPBKDF`) | Not checked against the documentation in this version; task 1.2 checks it before use | | Decision 3 |
| A save into a zone that does not exist fails | Verified as the meaning of `zoneNotFound` ("the specified record zone doesn't exist"); `CloudKitSyncTransport.acknowledged` maps it to the removed-copy state | `cloudkit/ckerror/code/zonenotfound` | A device that uploads between steps 6 and 7 fails and keeps its commands. Task 2.4 observes it. |
| A zone change fetch returns the deleted record IDs since the token | Verified | `cloudkit/ckdatabase/recordzonechanges(inzonewith:since:desiredkeys:resultslimit:)` | Not used: a deletion before the first download of a device leaves no state on it (Limits, Availability). |
| A conditional save of a new record fails when a record with that ID exists | Not found | | Decisions 6.6 and 8, the write of a key record when none exists. If the save overwrites, it replaces a record that another device wrote in the same moment; that device stops at its next read, or writes its zone key record again. No goal depends on it. |
| Erase or Lost Mode in Find My ends the iCloud access of the device | Not found | | Not used. |
| CryptoKit HPKE has no predefined suite of X25519 with AES-GCM; `Curve25519_SHA256_ChachaPoly` is predefined; the base mode sender is `HPKE.Sender(recipientKey:ciphersuite:info:)` | Verified | `cryptokit/hpke/ciphersuite`, `cryptokit/hpke/sender` | Decision 5 uses the predefined suite. |

## Answers to the fresh review of version 6 (2026-12-04, "not ready")

Version 7 changed decisions 2, 6, 7, 8, 9, 11, 14, and 15. Where an answer to an earlier review
below names one of them, the text of the decision in this version applies.

| Finding | Answer in version 7 |
| --- | --- |
| B1 The proof passes through the account key record | Decision 2: the proof is checked against the zone key record, the device finds the zone itself, and the entry is there at any time, also with no stop. Decision 11: Join does the same. Decision 8: a moved device gets no stop from the record of a copy that it left. Decision 6.6: the removal is complete with a write into the new zone. What stays is a remaining device before the person acted on it (Non-Goals, Limits). Scenarios "Removed device restores the key record before a device syncs" and "Join while the account key record is that of another copy". |
| M1 A pending removal deletes the live copy | Decision 7: each path reads the new zone first. With its zone key record the removal is complete, and the zone stays. The pending kit gets a mark only when the removal ends as not done; a completed copy is the last copy, which the device can join again. |
| M2 The key set is not replaced in one write | Decision 1: one Keychain item, one call. Task 1.4 tests a move that stops. |
| M3 B keeps a removal from its start | Decision 6.1: records that wait for a key are counted with the records that A cannot open, and the person continues. Limits, "Records that A cannot open". |
| M4 The other devices stay readable while the last write fails | Decision 6: the removal is complete at step 6 and does not need the account key record; A uploads nothing to the old zone after step 1. Goal 1 names step 6. Step 8 and the Limits say that each other device uses the old copy until the kit code, and the person can enter it at any time. |
| M5 The kit of a removal that did not complete | Before step 6 no device can enter the new copy, and the removed set gets no grant. Decision 9: a removal that is not in effect ends with a kit mark and the text to destroy the kit. Goal 3 and the Limit "The kit of a removal that is not in effect" name what stays. A record that makes a kit not valid for other devices is not in this design (decision 16). |
| M6 B makes "No" a habit | Decision 8: the record of a left copy gives a notice and no question, so a moved device gets fewer questions; the screen shows the count of stops and puts the kit code first when it finds a grant. Limits state that these are hints. |
| m1 The order of the steps of "No" | Decision 8: read again, check the zone first, write only when it exists, say what was read. |
| m2 60 bits of the sync ID | Decision 4: 16 characters (80 bits). |
| m3 A second kit with the same code | Decision 3: PBKDF2 with 600,000 rounds; Limits give the cost. Decision 2: two zones that pass give no entry. |
| m4 Keychain after the app was deleted | Decision 15 and the facts table: no dependence; without the item the device is a new device. |
| m5 The Apple Account device list | Checked again; the facts row, decision 6.2, and Limits name the sign-out, or the password change with the removal. |
| m6 Two key record states in decision 14 | Decision 14 lists each state. |
| m7 The turn on mark | Decision 14: the salt and the SHA-256 of the sealed key. |
| m8 The removed-copy check and old personal records | Decision 8 ("No"): personal records do not count. Decision 6.7 deletes them. |
| m9 The terms of an invitation | Decision 13: own label; the list names the kit and the link secret apart. |
| m10 "Copy replaced by a removed device" | The scenario now names a device that entered the new copy. |
| m11 Scenarios and tasks | Added: "No during a pending removal", "No with a missing zone", "Pending removal after a reinstall". tasks.md lists each scenario. The commands of B before a device stops are a limit and get no scenario (Limits). |
| m12 Goals 5 and 6 | Reworded. |
| m13 A repeated write in step 5 | Decision 6.5: a record that exists counts as written. |
| m14 Open points | Decision 6.8: active phase. Decision 8: a stopped device reads zone lists, zone key records, and grants. Decision 4: a grant key that stays is used again. Decision 6.1: A's own commands wait. |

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

Version 7 is **not ready**. A fresh independent review on 2026-12-04 (a security reviewer that
got the documents and the code, not the author's conclusion) gave the verdict "not ready": 2
blockers, 6 major and 14 minor findings (its summary says 16 minor; its list has F9 to F22). It
accepts the anchor: it found no sequence that moves an honest device that held a kit into a copy
that the removed device made, except through a stated limit. It judges the limits honest and
says that they do not cancel the purpose. It says that each fix is local and that the next
version needs a new review. Task 1 does not start.

Of the answers to the version 6 review, it finds that B1 mostly holds (F4 and F5 remain), that M1
does not hold (F3), that M2 holds in part (F7), that M3, M4, and M5 hold, that M6 holds as hints
only, and that the answer to m13 made F1.

| Finding | Content |
| --- | --- |
| F1 (blocker) | Decision 6.5 counts a record that the zone holds under a name as written. The record name of a command is its object ID, which B knows. B sees the new zone at step 5 and writes records of no value under those names, and under the names of grants and device records. A then takes each such command as uploaded, a device that moves does not upload it, and a new device gets a record that it cannot open. No device detects the loss. Fix: a record counts as written only when it opens under the key of the copy and equals the local value; if not, the device replaces it with a conditional save. The same rule for "does not hold" in decision 8. |
| F2 (blocker by the definition, fix in text) | The goal "it accepts no record that B writes" is too strong. The authenticated data of an envelope holds no zone, no record name, and no version, so B can put an earlier ciphertext of the same copy back under its name: an earlier state of a side store, or A's copy of C's device record without a date of entry. Fix: the goal says "no content that B chose", and Limits name the rollback; or bind the record name and a version. |
| F3 | The answer to version 6 M1 does not hold. After step 6 succeeded, an older read or a zone key record that B deleted makes the removal look not complete. Cancel, sync off, or a reinstall then delete the new zone, which device C can have entered. C cannot go back: it held the old kit, and the old copy is not its last copy. Fix: a "step 6 sent" value in the pending removal; after it, no path deletes the zone. |
| F4 | Decision 8 checks only that the zone exists. When B deletes the zone key record of the new copy, no device stops, so no device writes it again with "No", and no device can enter. Fix: decision 8 also reads the device's own zone key record; a missing or different record stores a stop. |
| F5 | The limit "a remaining device before the kit code" is a leak with no notice and no time limit. Fix: at each sync a device lists the zones of the book; a grant that it can open with a kit that it never held and that opens that zone's key record gives the notice "a device was probably removed", or holds the uploads until the person answers. |
| F6 | Step 1 needs a sync, so a B that replaces the account key record after each "No" keeps a removal from its start, and a B that deletes the new zone during step 5 keeps it from its end. Limits do not say so. Fix: let a removal start during a stop from the local ledger; add the limit and the confirmation text. |
| F7 | Decisions 1 and 15 keep the state of a copy in two Keychain items. A stop between the two writes leaves the new key set with the old last copy, no kit mark, and no left copy. Fix: one item, or a fixed order with the state item first. |
| F8 | Decision 4 does not say that a reader checks that the sync ID is the hash of the public key and that the record name comes from it. Without the check B writes a record under C's sync ID with a key of its own and gets C's grant. The check is in task 1.3 only. |
| F9 | Decision 2 does not give the exact zone name and the fixed record ID of the zone key record. |
| F10 | About 2^59 PBKDF2 operations are possible for an attacker with many GPUs. Use 10 characters, or show the date of the removal with the grant. |
| F11 | The reinstall branch of decision 7 does "step 7 and step 8" and then "sync is off"; the two do not agree. |
| F12 | The text of step 8 says that the other devices "use the old copy", but step 7 deleted that zone. The facts row "between steps 6 and 7" is wrong. |
| F13 | The scenario "Join while the key record in the default zone is that of another copy" does not say that the device stops at its first sync and that "No" is the true answer. |
| F14 | Decision 2 leaves out the device's own zone, and decision 11 accepts the kit of the own last copy. |
| F15 | No exit when two zones pass with the whole kit. |
| F16 | Goal 3 leaves out the answer "No" and a join into the own last copy after B made that zone again. |
| F17 | "Delete iCloud copy" deletes one zone. Unfinished zones, zones of B, and zones of a second removal stay. |
| F18 | Turn on checks only the salt of the account key record. When B puts an old record back, turn on makes a second copy while the new copy is open. |
| F19 | No scenario for: the limit of 20 grants, turn on refused over an open copy, the phase `retired`, a grant key after a reinstall, A's commands after step 1, no Cancel after completion, the count of stops. |
| F20 | Decision 4: the account digest belongs to the account, not to the device. |
| F21 | Task 2.4 does not observe a conditional save of a new record over a record that exists, and a read after a write. |
| F22 | AES-GCM does not commit to its key; state that the proof does not depend on that. |

The review found the statements about the code of today correct. It did not read proposal.md in
full, ran no build or test, and observed nothing on live services (task 2.4).
