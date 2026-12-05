# Design (version 11)

Versions 1 to 3.1 kept one iCloud copy and added rules to it: a removal record, then a signed,
hash-chained rotation chain. Each of the five reviews of 2026-11-15 found holes, and the last one
found the cause: CloudKit gives no trusted order, and a removed device on the same Apple Account
can write a sibling of any record. Version 4 (2026-12-04) selected a trust anchor that needs no
order (section "The anchor") and built the removal on the replacement of the iCloud copy. Version
5 made each record in iCloud able only to stop a device. Version 6 limited the proof to a kit that
the device never held. Its review found that the proof still passed through the key record in the
default zone, which the removed device can write. Version 7 takes that record out of the proof:
each copy keeps its key record in its own zone, a device can take the proof at any time, and the
record in the default zone is only a signal. Its review accepted the anchor and the limits and
found local defects: a record under a known name counted as written, paths that deleted a live
copy, and a deleted zone key record that no device repaired. Version 8 answers them and adds one
value, the copy that a removal replaces. Its review found that the order of two removals of one
copy was decided by the first signal, which the removed device controls. Version 9 has no such
order: a device never enters a copy that replaces a copy that it left, and two removals of one
copy are joined only by a new removal. Its review found that this rule trusted a value that a
removed device can write again when it holds the kit of one of the copies, and that it looked
back one copy only. Version 10 turns the rule round. Each copy carries a proof for each copy
that it continues, and only a holder of the kit of that copy can make the proof. A device that
has a copy enters only a copy that carries the proof for its own copy. Two removals of one copy
are joined by a removal whose copy carries the proofs for both (owner decision of 2026-12-05:
full joining). Its review found no blocker and two states of an honest person: a device that
stopped because its zone was gone could not use the way out that the design named, and a
removal by a device that joined after an earlier removal left a device that did not move yet
with no entry. Version 11 ends the stop for a lost copy with the answer "No", and each copy now
carries the parent keys of the copies that it continues, so that descent has no depth for an
honest device. Versions 3.1 to 10 are in the Git history of this file (commits `ec117b9ed`,
`530fae945`, `9f44b7176`, `54a133f37`, `fa9c2435f`, `fec3ca254`, `2f137419b`, `b1b846961`).

Two names are used below. The **account key record** is the record `book-<book ID>` in the
default zone, which today is the only key record. The **zone key record** is new: a record with
the same salt and the same book key, sealed under a label of its own (decision 13), in the
zone of the copy, together with its parent list
(decision 2). A copy is **open** when its zone holds its zone key record. A copy N **continues**
a copy P when the parent list of N holds a valid parent proof for P. The **last copy** of a
device is the copy that it is in, or that it was in when sync was turned off.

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
  keys; only `remove` deletes them. `NativeSyncEngine.keyRing` merges the stored epoch keys with
  the book key as epoch 1, and a stored key of epoch 1 wins over the book key; `upload` seals
  under the highest epoch. So a device that joins a new copy today can seal under a key of the
  old copy: under its epoch 1, or under a higher epoch after a member removal. This is a defect
  of the join of today; decision 1 corrects it.
- A command is saved with `ifServerRecordUnchanged`, and each other record with `allKeys`
  (`CloudKitSyncTransport.swift`, line 162). A command whose save reports `serverRecordChanged`
  is not acknowledged and gives no error: it stays in the waiting set, and the record on the
  server is not read (`CloudKitSyncDecisions.acknowledged`). Decision 17 changes the second
  fact.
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
  new copy, B cannot open a record that C seals afterwards, while C is not restored from a backup
  of the time before it entered (Limits, "Restored backup"). This holds when B keeps its keys and
  each kit that it held, runs changed software, and writes any record that the Apple Account lets
  it write.
- The person can move each remaining device to the new copy with the kit code, at any time and
  whatever B wrote to the account key record. B can only take the means away (a grant, a zone);
  that is loss of availability.
- A device that holds or held a kit of the book enters no copy that B made, at any time, also
  when B acts before its removal, unless the person enters on it a kit that B made or held, or selects "Start again on this device" on it (decision 18). It can stay in its own last copy when B puts that copy back (Limits).
- A device that read the signal of a removal, that finds the zone of its copy missing, or that
  finds a grant of a later removal, does not sync again without an action of the person on that
  device. No device writes a key record without such an action.
- After a device entered the new copy, each record that it accepts from iCloud was sealed by a
  holder of the key of the new copy. B can still delete a record and put an earlier record of the
  same copy back, and a device that stayed in the old copy can bring commands that B made there
  (Limits).
- A device that has a last copy enters only a copy that continues it (decision 2). The proof
  for a copy needs the kit of that copy, and a device that a removal removed does not hold the
  kit of the copy that this removal made. So no record, no answer, and no kit code that the
  person got on another device moves a device of that copy into a copy that the removed device
  reads, while the removed device holds no kit that this removal or a later one gave out.
- A new device that joins with the new kit gets each command that the new copy holds. A command
  that a device of the copy holds, and that B replaced or deleted in the zone, is uploaded again
  when that device syncs.
  Limits name the commands that the copy can lack.
- The work of the person on each remaining device is one kit code of 10 characters, and an
  answer to one question when that device stopped. On A the person selects the devices and
  compares their sync IDs. Two exceptions: after two removals of one copy the person compares
  one copy check and makes one more removal on one device (decision 9), and a device with sync off
  whose last copy the current copy does not continue needs "Start again on this device" and the
  whole kit (decision 18).

**Non-Goals:**

- No input on the remaining devices. Each sound anchor in the comparison below needs the person
  on each device, so the goal "the other devices keep syncing without input" of version 3.1 is
  withdrawn.
- Availability against B. While B is signed in to the Apple Account, B can delete or replace
  records and zones, and can keep a removal from its end. The app detects this where it can and
  stops; only the Apple Account can end it (Limits).
- A remaining device from which B took both the signal and its grant, before the person entered
  the kit code on it. It syncs in the old copy, which B reads, until the person acts on it
  (Limits).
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
because B holds each kit that the device held before the removal. It counts only for a copy
that continues the copy of the device, because the kit of a removal on another device can be a
kit that a removed device holds. The proof is checked against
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
   (`veyrandi-sync-removal-1`) is retired. A device keeps all state of the book in **one**
   Keychain item (device-only), which replaces the three items of today: the book key, the kit,
   every epoch key, the identity of its copy (salt, sealed key, date of entry), and the values of
   decision 15. Each entry of a device into a copy (turn on, join, a move, step 7 of a removal)
   writes that item in one Keychain call and then starts a new sync state. So no state exists in
   which a key of another copy is in use, or in which the keys and the kit marks do not agree.
   The sync state holds the salt of its copy. A device that finds a sync state with another salt
   than the copy in its Keychain item drops that sync state and starts a new one under the rule
   of decision 17.
2. **Kit proof and descent (the anchor).** A device enters a copy only when the zone with the
   exact name `book-<book ID>-<salt in lowercase hex>` holds, under the fixed record name `key`,
   a zone key record with that salt, and one of these is true:
   - the person enters the whole kit, and it opens that zone key record; or
   - that zone holds a grant for this device, the person enters a kit code, the code equals the
     kit code of the kit in the grant (decisions 3 and 5), and that kit opens that zone key record.
   Three rules apply in both cases, with and without a stop, in the sync settings and in Join:
   - **Never-held kit.** The kit must be one that this device never held for the book (decision
     15). The only exception is the device's own last copy: for it the device accepts the kit of
     that copy, and only when the zone key record equals the stored one byte for byte.
   - **Parent list.** A zone key record holds a parent list: for each parent copy, its salt and
     a parent proof. The proof is HMAC-SHA256 under the parent key of that copy over a label,
     the book ID, the salt of the new copy, the salt of the parent, and the kit mark of the new
     kit. The parent key is HKDF-SHA256 of the kit of the parent with a label of its own and the
     book ID. The parent list is in the authenticated data of the seal of the zone key record.
     So a change of the list needs the kit of the copy, a proof for a parent needs the kit of
     that parent, and a proof fits no other copy and no other kit. The zone key record also holds
     the **carried keys**: the parent key of each entry of its list, sealed under a key that
     HKDF-SHA256 derives from the kit of the copy with a label of its own, with the record type
     and the salt in the authenticated data. A device that enters a copy keeps its carried
     keys. A device that makes a copy (turn on, a removal) writes entries in this order: in a
     joining removal, one for each other copy (decision 9); one for its last copy; one for each
     copy that it left; one for each carried key of its last copy and, in a joining removal, of
     each other copy. Two entries with one salt are one entry: the first in this order stays, and a parent key
     whose key the device derived from a kit that it held wins over a carried entry. A list holds at most 48 entries.
     The entries of the other copies and of the last copy are always in it, and the last
     entries in this order are left out when the list is full. So a copy continues its parents
     and the copies that they continue, and a device that did not move through several removals
     enters the newest copy, also when a device that joined later made it. A holder of the kit
     of a copy gets the parent keys of the copies that it continues. It could already put that
     copy back, with its proofs, under the same kit, so a carried key gives it no entry that
     it did not have (Limits).
   - **Descent.** A device that has a last copy enters only a copy that continues it: the
     parent list holds an entry with the salt of that last copy, and the proof in it is valid
     under the parent key that the device keeps. The device checks this after the kit opened
     the zone key record, in constant time. A device with no last copy (a new device, or a
     device after "Start again on this device", decision 18) has no such rule. A device that
     makes a copy enters it as its maker. The exception for the own last copy stays.
   Without the kit of a copy a device reads nothing in its zone key record and decides nothing
   about that copy. The proof does not depend on a key commitment of AES-GCM: the kit that
   opens the record is a kit that B does not hold. The account key record has no function in
   the proof. The device finds the copy itself: it lists the zones of the book in the private
   database and reads the zone key record and its own grant from each by record ID. While sync
   is on, it leaves out the zone of its own copy; in a Join after sync was off it reads each
   zone. When more than one zone passes, the device enters none and says so. With a kit code it
   then asks for the whole kit. With the whole kit it says that two copies exist under this kit
   and that a new removal on a device of the right copy, or the deletion of each copy, is the
   way out. A copy that the kit opens and that does not continue the last copy of the device is
   not entered: with sync on the device shows the screen of decision 9, and in a Join with sync
   off it says that this copy does not continue the last copy of this device, that a device
   that the person removed can be in it, and names "Start again on this device". When a zone of
   the book holds no zone key record, the device does not give the wrong-kit message; it says
   that a copy in iCloud is not open and that a device of that copy must write its key records.
   A device whose own removal is pending after the value "step 6 started" (decision 7) first
   does step 7 on the device (the Keychain item and the sync state; the deletion of the old
   zone and the signal stay pending), so that its last copy is the copy of its removal, and
   then checks the proof against that copy. The entry "Enter a new kit or kit code" is in the
   sync settings of each device of the book at any time, and Join uses the same check (decision
   11). No other record and no other event changes the copy of a device.
3. **Kit code.** The kit code is 10 characters (50 bits, Crockford base32, shown as
   `XXXXX-XXXXX`), derived from the kit with PBKDF2-HMAC-SHA256 (600,000 rounds, CommonCrypto)
   and a salt that holds a label of its own and the book ID. The search for a second kit with the
   same code costs about 2^69 hash operations. Each device of a copy shows the code with the kit
   in "Show recovery kit", and the removal shows it on A. While a stop is stored, that screen says
   that this kit is the kit of this device's copy and is not the answer to the question on this
   device. The code is compared on the device, in constant time; a wrong code changes nothing. In
   one attempt the device derives the code for at most 20 grants, and only for a grant whose kit
   it never held and whose kit opens the zone key record; with more, it asks for the whole kit.
   The device keeps the count of wrong codes since it entered its copy; after 10 it accepts only
   the whole kit. The code is not a key, and it proves nothing to a device that does not hold the
   kit from a grant. The **copy check** is a second value of 8 characters (Crockford base32,
   HKDF-SHA256 of the kit with a label of its own and the book ID). "Show recovery kit" shows it
   under the kit code. It only names a kit when the person compares two devices (decision 9).
   No device takes it as input, so the screen of decision 9 shows no value that opens a copy.
4. **Device grant key and the device list.** A device makes an X25519 key pair
   (`Curve25519.KeyAgreement`) when it holds none for the book: at turn on and at a join. It keeps
   the pair when it moves to another copy, so its sync ID does not change with the copy. The
   private key stays in a device-only Keychain item of its own (`AfterFirstUnlockThisDeviceOnly`,
   not synchronizable) and leaves when sync is turned off. A pair that the device finds after the
   app was installed again is used again. The device record (new format
   `veyrandi-sync-device-2`) is sealed under the book key like the device record of today. It
   holds the public key, a sync ID (the first 16 bytes of SHA-256 of the public key), and the
   date at which the device entered this copy. The record name comes from the sync ID. A reader
   computes the sync ID from the public key and accepts the record only when the sync ID in it
   and the record name agree with that value; if not, the record counts as unreadable. The list
   shows characters that the reader computed from the public key, and a grant goes to the public
   key under the name that the writer computed from it. So one sync ID has one key, and a record
   with another key is another device in the list. A device record is listed, and can get a
   grant, only when CloudKit reports that this iCloud account created it and wrote it last, and
   the account digest in it is that of this iCloud account, as today. The ledger device ID stays
   the author of commands. Settings and the device list show the first 16 characters of the sync
   ID in Crockford base32 (80 bits, `XXXX-XXXX-XXXX-XXXX`). Each device keeps the date at which it
   first read each device record, and it keeps the date of the first read of each sync ID
   through each move (decision 15). A device that it read stays in its list when the record
   disappears from the zone, with the mark "record deleted", until this device enters another
   copy.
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
   1. A syncs. When a stop or the lost-copy state (decision 8) is stored on A, the removal starts without a sync, from the ledger as
      it is, and says so. A removal is the one exception to the stop: its steps make a zone and
      write key records while the stop is stored, and step 7 ends the stop. In the case of
      decision 9 the removal can start with no device selected. A shows the number of records of the copy that it cannot open, and
      counts with them each record that waits for an epoch key. These records will not be in the
      new copy, and the person can continue. From here A uploads nothing to the old zone and
      downloads nothing from it. A command that the person makes on A after this step stays on A
      and is uploaded after step 7.
   2. A shows each other device of the list: name, last sync, the date at which A first read it,
      the 16 characters of its sync ID, and the mark "record deleted". Two devices with the same
      name are marked. The person selects the devices to remove (not A; at least one, except in a joining removal, decision 9). The screen
      asks the person to select each device that the person does not recognize, and to compare the
      16 characters of each device that stays with Settings on that device. It offers "Each other
      device needs the recovery kit", which writes no grant. It says that a removed device keeps
      what it has, that each other device needs the kit code, that only the Apple Account stops
      the writes of a removed device (sign out on that device, or change the password and remove
      the device from the device list), that the person does this first when a removal does not
      complete, and, in a shared book, that sharing stops.
   3. A makes the new key, the new kit, and the new salt and sealed key, and saves a pending
      removal in a device-only Keychain item: these values, the salt of the old copy, the removed
      set, the remaining set with each public key, and, in a joining removal, the salt and the
      parent key of each other copy (decision 9). After this step these values do not change.
   4. A shows the new kit and its kit code, labeled "valid when the removal is complete". The
      person confirms the last 6 characters of the kit, as at turn on. Until this point nothing is
      written to iCloud, and Cancel discards the pending removal.
   5. A makes the new zone and writes into it, sealed under the new key: every command of its
      ledger and every held command as they are after step 1 (the set that a join uploads today),
      its own device record, a copy of the device record of each remaining device without a date
      of entry, and the grants. The per-person side stores follow the copy as at turn on today.
      Each write can be repeated under the rule of decision 17. A grant is written again at each
      repetition, over what the zone holds. Grants go only to devices of A's own list, also in
      a joining removal: a removed device that holds the kit of another copy can write device
      records into that copy.
   6. A saves the value "step 6 started" in the pending removal, and then writes the zone key
      record of the pending removal into the new zone, with the parent list of decision 2. This
      write is the removal. Before the value is saved, no device can enter the new
      copy (decision 2), so Cancel is safe. After the write, the copy is open. The write does not
      need the account key record.
   7. A writes its Keychain item (decision 1) with the old copy in its list of left copies, keeps
      its grant key, starts a new sync state that holds what step 5 uploaded, ends the pending
      removal, ends a stored stop, and deletes the old zone with its personal records in the default zone; an old zone that
      is already gone counts as deleted, and the lost-copy state ends. It deletes no other zone. It does not use the part of `deleteCloudCopy` that sets the account key record
      to `retired`. Sync continues in the new copy.
   8. The signal. A reads the account key record and replaces it with the key record of the new
      copy in the active phase, in one conditional save (decision 9). Each device that reads it
      stops (decision 8). When the signal cannot be written, the removal is still complete. A
      says that the other devices got no signal: a device of the old copy stops when it finds its
      grant or finds its zone gone, and when the removed device took both away, it uses the old
      copy, which the removed device reads, until the person enters the kit code on it. A names
      the Apple Account.
   9. A shows the kit code and the remaining devices that have not confirmed: those whose device
      record in the new copy has no date of entry, or is missing. A device that moves writes its own record under
      the same sync ID and so replaces the copy that A wrote.
7. **Resume and cancel.** A pending removal continues at each start and before each sync, with
   or without a stored stop, and needs no answer. The value "step 6 started" divides it in two.
   - Before it, the removal is not complete, and no device entered the new copy. The device
     continues at step 5 with the same pending values. Four events end the removal as not done:
     Cancel, sync off, a start at which the device finds the pending removal and no sync state
     (the app was installed again), and a move of this device to another copy with a kit proof.
     The device then deletes the unfinished zone, keeps a kit mark for the pending kit, and says
     that the removal was not done and that the shown kit is not valid.
   - After it, no path deletes the new zone, and Cancel is not offered. The device reads the new
     zone, writes the zone key record of the pending removal when the zone does not hold it (a
     conditional save over what it read), and does steps 7 and 8. When the new zone does not
     exist (B deleted it), the device makes it again and continues at step 5. With no sync state
     (the app was installed again) the device does the same without the sync state of step 7: it
     writes its Keychain item with the new copy as its last copy, deletes the old zone, and
     writes the signal. Sync is then off, and a join with the new kit enters that copy. Sync off
     tries this 3 times. When the removal is still not complete, sync off continues: the device
     keeps the new zone, writes its Keychain item with the new copy as its last copy, ends the
     pending removal, and says that the removal is not complete in iCloud and that a join with
     the new kit completes it. "Delete each copy of this book in iCloud" ends a pending removal
     in each state and keeps a kit mark for its kit.
   A read that gives an older state after a write that succeeded leads to a repeated step, which
   writes the same values. A kit belongs to one pending removal; it is never used for another
   removed set or remaining set.
8. **Stop and notice.** Before each sync a device reads the account key record, the zone of its
   own copy with its zone key record, and the list of the zones of the book with, for each other
   zone, the zone key record and its own grant. One sync reads at most 400 other zones and takes
   the next ones at the next sync; with more than 400 the device says that iCloud holds many
   copies of the book and names the Apple Account. The device knows three kinds of account key record
   byte for byte: that of its own copy (in the active phase), those of the copies that it left,
   and those for which the person answered "No" (decision 15). A **later grant** is a grant in another zone that this
   device opens, with a kit that it never held, that opens the zone key record of that zone,
   where the parent list of that record holds a valid proof for the copy of this device
   (decision 2), and where the zone is not refused. A zone is refused as it was when the person answered:
   the list of refused zones keeps the zone name with the SHA-256 of its zone key record and
   of the grant for this device, and a zone in which one of them changed is not refused. An
   **other copy** is a
   zone whose zone key record this device opens with the kit from its grant there, that does not
   continue the copy of this device, whose salt is not in the parent list of the copy of this
   device and not in its list of left copies, and that is not refused.
   - No stop and no notice: the account key record is that of its own copy, its zone holds its
     zone key record, and it finds no later grant.
   - A notice, and the device syncs in its own copy: the account key record is that of a copy
     that it left or one that the person refused; or its zone does not hold its zone key record;
     or the device finds an other copy, for which it shows the screen of decision 9. The notice says what the device found, that a device without
     the kit code can still use an earlier copy, and that another device changed the records. It
     offers "Write the key records of this copy" (the zone key record when it is missing, then
     the account key record in a conditional save) and names the Apple Account. So B gets no stop
     from a moved device when it puts an old record back or deletes a zone key record.
   - A stop, stored before the device does anything else: each other result of a read of the
     account key record that succeeds (another key record, the phase `preparing` or `retired`, a
     record that the device cannot decode, no record); a zone of its own copy that does not
     exist; or a later grant. A read that fails in transport stores nothing. One case stores no
     stop: the account key record that this device wrote at turn on while it holds the mark of
     decision 14. A zone of its own copy that does not exist stores no stop while the lost-copy
     state below is stored.
   While the stop is stored, the device uploads no command, downloads no command, makes no zone,
   and writes no key record, also when the account key record of its own copy comes back. It can
   list zones, read zone key records and grants, and start or continue Remove device (decisions
   6.1 and 7). Only the
   person ends the stop, on this device, with an answer to one question: "After <the date at
   which this device entered its copy>, did you remove a device or replace the iCloud copy on
   another device?" The screen says what the device read and how many times this device stopped
   since that date. With a later grant the screen puts first: "A device was probably removed on
   another device. Enter the kit code that it shows."
   - "Yes". The device asks for the proof of decision 2, with each of its rules: the kit code
     when a zone holds a grant for this device, and always the whole kit. A correct proof moves
     the device (decision 1); it keeps the old copy as a left copy with its parent key, deletes no
     zone, downloads the new copy, and uploads its
     local commands under the rule of decision 17. A kit that this device held is refused, with
     the text that the newest kit is necessary. A copy that does not continue the copy of this device
     gives the screen of decision 9, and the stop stays. A move with a kit proof from the
     sync settings ends a stored stop in the same way, and so does "Start again on this
     device" (decision 18).
   - "No". The device reads the account key record and its own zone again. When its zone does
     not exist, it writes nothing, ends the stop, keeps the account key record that it read in
     its list of refused records and each zone with a later grant in its list of refused
     zones, and stores the **lost-copy state**. In this state the device
     does not sync, stores no stop for the missing zone, and shows the removed-copy state of
     today with four actions of the person: Remove device (decisions 6.1 and 9); sync off; "Delete iCloud copy" and then turn on,
     which makes a new copy and a new kit that continue the lost copy (decision 14); and "Enter
     a new kit or kit code". The state ends with one of these actions, or when the zone exists
     again and holds the stored zone key record byte for byte. A zone that exists again with
     another zone key record gives the notice. Each other event still stores a stop. This check does not count personal records in the default zone, which
     `holdsCloudCopy` counts today. When its zone exists, the device writes its zone key record
     when the zone does not hold it, writes the account key record of its own copy in one
     conditional save over what it just read, keeps the account key record that it read in its
     list of refused records and each zone with a later grant in its list of refused zones, ends
     the stop, and starts a new sync state under the rule of decision 17. When the save fails,
     the stop ends in the same way, and the device shows the notice. So B cannot hold a stop with
     saves that fail; a new record of B stops the device again (Limits). The screen names Remove
     device and the Apple Account, because another device changed the records.
   The question has a true answer on each device: on A after its removal it is "No", on a device
   that did not confirm that removal it is "Yes". A device never deletes its keys because of a
   record in iCloud, and no device writes to iCloud because of a record in iCloud.
9. **Writes of the account key record, and two removals of one copy.** The account key record
   is written in five cases only, each after an action of the person on that device: the signal
   of a removal (6.8), the answer "No", "Write the key records of this copy", turn on, and
   "Delete iCloud copy" (which sets the phase `retired`, as today). Each one is a conditional
   save (`ifServerRecordUnchanged`) over the record that the device just read; the deletion of
   today uses `CKDatabase.save`, and this change gives it the explicit policy. The design has no
   save with `allKeys` or `changedKeys` for a key record. After a failed save the device reads
   the record again. When decision 8 gives no stop for it, the device saves again, at most 3
   times in all, and then says that another device changes the key record. When decision 8 gives
   a stop, the device stops. This is not access control: B can make each conditional save fail
   (Limits).
   No signal and no time orders two removals. When two copies continue the same copy (two
   devices removed at the same time, or a device that did not read a removal made a removal of
   its own later), neither continues the other, so no device of one enters the other (decision
   2, descent). A removed device of one removal can hold the kit of the other, so neither copy
   is the result. A device finds such a copy as an other copy (decision 8), or when the person
   enters a kit that opens it. It shows the copy check of the kit of that copy (decision 3) and the text:
   "iCloud holds another copy of this book that does not continue the copy of this device. A
   device that you removed can be in it. This device does not move to it. Does one of your
   devices show this copy check in Show recovery kit?"
   - "No". The device keeps the zone in its list of refused zones and shows the notice, which
     names the Apple Account.
   - "Yes". The device offers Remove device with the text: "Do this on one device only. Select
     each device that you removed on any device, also long ago. Then enter the new kit code on
     each other device, and destroy the kit of the other copy." This is a **joining removal**.
   A joining removal is the removal of decision 6 with these differences:
   - For each other copy that the person confirmed (at most 8), A takes the kit of that copy
     from its grant there, or from the person, who enters that kit. A checks that the kit opens
     the zone key record of that zone, and keeps the salt, the
     parent key, and the carried keys of that copy in the pending removal. A does not enter
     that copy. It keeps a kit mark for that kit when it saves the value "step 6 started", and
     not before, so that a removal that is not done leaves the other copy as it was for this
     device.
   - A reads the device list of each such copy with the key that its kit opens. In its own list
     it selects in advance, with the mark "not in the other copy", each device that the other
     list lacks, and, with the mark "new in this copy", each device whose sync ID this device
     first read after it entered its present copy. The person can change the selection, and the removal can start with no device
     selected. This is a hint: a removed device that holds the kit of the other copy can add
     and delete device records there, and A cannot check which devices are out of a copy. A
     writes no grant from the list of another copy (6.5).
   - The parent list of the new copy holds a proof for each such copy, besides the proofs for
     A's own copies. So the new copy continues both, and the devices of both enter it with a
     kit proof: a device that A's list showed and the person did not select finds its grant as
     a later grant and needs the kit code; each other device needs the whole kit.
   - Step 7 deletes the zone of A's old copy and no other zone.
   When the person does this on two devices at the same time, each new copy continues both old
   copies, and neither new copy continues the other. Each of the two devices then shows the
   screen above for the copy of the other, and one more joining removal on one device joins
   them. Each joining removal makes a new kit and ends sharing again.
10. **The removed device.** B reads the signal, stops (decision 8), and has no grant, so after
    "Yes" it asks for the recovery kit. It keeps its records and its waiting commands. It syncs
    again only when the person enters the current kit on it. B is not told that it was removed.
11. **Join.** The person enters the kit, and the device does the check of decision 2 with the
    whole kit: it accepts a kit that opens the zone key record of exactly one zone. A device
    with no last copy accepts each such kit. A device that has a last copy accepts a kit that it
    never held for a copy that continues its last copy, or the kit of its own last copy for the
    zone of that copy. A kit that opens no zone key record changes nothing and gives the
    wrong-kit message. Join does not read the account key record. The first sync after it
    follows decision 8: when the account key record is not that of the joined copy, the device
    stops, and "No" is the true answer, which writes the account key record of the joined copy.
12. **Shared books.** The share and the share directory are in the zone of the copy, so a removal
    ends sharing: the new zone has no share, and the members keep a read-only local copy, as after
    a member removal today. The owner invites each member again; each invitation has a new link
    secret. A member cannot remove a device. A member who lost a device asks the owner to remove
    the member and to invite the member again, which is the member removal of today.
13. **Key separation and formats.** From the kit, HKDF-SHA256 derives with one info label each:
    the seal of an account key record and of an epoch in the share directory (one derivation, as
    today, with the epoch in the authenticated data), the seal of a zone key record (a label of
    its own; the authenticated data holds the record type, the salt, and the parent list), the
    parent key (a label of its own and the book ID), the seal of the carried keys, the copy check
    (decision 3), the kit mark (decision 15), and the owner part of an invitation. PBKDF2 derives the kit code with its own salt label. From the link secret
    of an invitation, HKDF-SHA256 derives with one label each: the seal of the epoch keys for the
    member (as today) and the terms of the invitation. Today the owner part uses the raw kit
    bytes, and the terms use the raw link secret, as an AES key
    (`NativeSharingService+Keys.swift`, `sealedGrant` and `openOwnerPart`); this change moves both
    to their labels. HPKE uses its own label in the info. The Keychain item, the pending removal,
    the device record, the invitation, and the sync state change directly, with no migration.
14. **Zones, turn on, and deletion.** A device makes a zone in two cases only: at turn on, and
    in step 5 of its own removal (also when step 5 is repeated). The read of a key record never
    makes a zone, and a device never makes again a zone that was deleted. Turn on writes the
    account key record in the phase `preparing`, makes the zone, writes the zone key record,
    and sets the active phase. The parent list of that record holds the proofs for the last
    copy of this device and for the copies that it left (decision 2); on a device with no last
    copy it is empty. So a device whose zone is gone can turn sync on after the deletion (decision 8,
    the lost-copy state), and each other device of the lost copy enters the new copy with the
    new kit. From the first
    write to the last, the device keeps a mark in a Keychain item with the salt and the SHA-256
    of the sealed key; with the mark, and only for an account key record that has both values,
    it completes the turn on at its next start. Turn on is refused when a zone of the book is
    open, whatever the account key record holds. The message names Join and the deletion. If no
    zone is open, turn on writes over the account key record in a conditional save, in each of
    its states. "Delete iCloud copy" deletes the zone of the device's copy and sets the account
    key record of that copy to `retired`, as today, and deletes each unfinished zone of a
    removal of this device. It writes `retired` only when the account key record that it just
    read is that of its own copy; if not, it deletes the zones only, so that it does not stop
    the devices of another copy. When a zone of the book is open, the lost-copy screen says
    before the deletion that turn on will be refused. Two more actions exist, each after a confirmation of the person.
    "Delete the earlier copies" deletes each zone whose salt is in this device's list of left
    copies or is that of another copy that a joining removal of this device named, and no other
    zone. It does not follow the parent list of a copy, because a carried entry can come from a
    removed device; the screen shows the number
    and says that a device that is still in such a copy stops and then needs the kit code or
    the kit. "Delete each copy of this book in iCloud" shows the number of zones and deletes
    each zone of the book. No other path deletes a zone, except step 7 of a removal and the
    end of a removal that is not done (decision 7).
15. **State that stays.** The Keychain item of decision 1 holds, also while sync is off: a kit
    mark (HKDF-SHA256 of the kit with its own label) for each kit that the device held, made,
    or took for a joining removal; the zone key record of its last copy as it was written
    (salt, sealed key, parent list) with the date of entry; the parent key of its last copy;
    for each copy that it left, the salt, the SHA-256 of the sealed key, and the parent key
    (the salt and the hash stay when the parent key leaves the limit of 48); the salt of each
    other copy that a joining removal of this device named;
    the carried keys of its last copy; at most 48 parent keys in all, in the order of decision
    2; the date of the first read of each sync ID; the lost-copy state; the list of refused
    zones; the SHA-256 of each refused account key record; the stored stop; the count of stops;
    and the count of wrong kit codes. The list of refused zones, the list of refused account
    key records, and the list of sync IDs hold at most 200 entries each. The kit marks, the left
    copies, and the other copies also hold at most 200 entries each; when one of these lists is
    full, the device adds no entry, leaves the old entries, and says that the list is full (the
    rule of finding m6). In the two refused lists the oldest entry leaves first,
    which can only bring a stop back. In the list of sync IDs no entry of a device that the
    copy lists, or that has the mark "record deleted", leaves; when the list is full, the
    device adds no entry and says that the copy holds too many device records. A parent key opens no record. Sync off writes the item
    again without the keys and the kit, in one call, and deletes the grant key. So sync off
    does not end a stop, and it does not end the descent rule: a join on that device asks the
    question of decision 8 first and enters only a copy that continues its last copy. Only
    "Start again on this device" (decision 18) deletes the item. The design does not depend on
    the Keychain after the app was deleted: when the item is still there, it applies; when it
    is not, the device is a new device (Limits).
16. **Not in this design.** The rotation chain, manifests, Ed25519 device keys, signed device
    records, a revoked set, kit generations, epochs sealed again under a new kit, an automatic
    write of a key record, a save without a condition, a record that tells the other devices that
    a kit is not valid, and a version or a zone in the authenticated data of an envelope.
17. **A record counts as written only when it is there.** A command, a held command, a device
    record, and a side store record count as written (in step 5, in a new sync state, and in each
    later upload) only in two cases: the save of the record succeeded; or the zone holds a record
    under that name that opens under a key of the copy. The authenticated data of an envelope
    holds the object ID, which is the record name of a command, so a command record that opens
    is that command. A device record or a side store record that opens and differs from the
    local value is the valid record of another device or an earlier state: it follows the
    conflict rule of today and is not replaced by this rule. Save policies: a command and a held
    command are saved with `ifServerRecordUnchanged`, as today. The ordinary save of a device
    record and of a side store record keeps `allKeys`, as today. When the save of a command
    reports `serverRecordChanged`, the device does not only keep the command waiting, which it
    does today: it reads the record under that name and applies the two cases above. When the zone
    holds under the name a record that does not open, the device replaces it in a conditional
    save over what it read, for each record type, at most 3 times; then the record stays in the
    waiting set, and the device says that another device changes the records of the copy. A
    record of an epoch for which the device holds no key waits three syncs, as today, and then
    counts as a record that does not open when the device holds the command of that name. A
    device that downloads, under the name of a command that it holds, a record that does not
    open, or the deletion of that record, uploads the command again in the same way; the engine
    deletes no command record, so each such deletion comes from another source. So a record of
    no value under a known name, and a deleted command record, are not a loss in silence while
    a device that holds the command syncs.
18. **Start again on this device.** The sync settings of a device with sync off offer "Start
    again on this device". After a confirmation it deletes the Keychain item of decision 1 and
    the grant key; the ledger stays. The device is then a new device: it has no last copy, no
    kit mark, and no stop, and Join accepts each kit that opens exactly one zone. The screen
    says: "This device forgets each recovery kit of this book that it held. After that it
    accepts each kit, also an old kit that a removed device holds. Use it only when this device
    cannot join the current copy, and then join with the newest kit." It is the way out for a
    device with sync off whose last copy the current copy does not continue: the person made a new copy on a new device, or the device
    is behind more copies than a parent list holds. A
    device with sync on has the joining removal of decision 9 for the same case. It gives a
    removed device nothing that the deletion of the app does not give (Limits).

## Limits

- **Earlier records.** B keeps each record that it held before the removal. A removal protects
  later records only.
- **A remaining device before the kit code.** A device of the old copy stops when it reads the
  signal, finds its zone gone, or finds its grant in the new zone. B can take each of these away:
  it replaces the signal with the old account key record, makes the old zone again (CloudKit lets
  an account make a zone with a name that was deleted), and deletes the grant. A removal with no
  grants gives no grant to find. Such a device then syncs in the old copy with no notice. B reads
  what it writes there and can write records that it accepts. B selects the devices this happens
  to. It ends when the person enters the kit code or the kit on that device, which needs no stop
  (decision 2). A lists the devices that did not confirm (step 9).
- **A new device and an old kit.** B holds each kit from before its removal. B can make a copy of
  its own under such a kit at any time. A device that never held a kit of the book, and on which
  the person enters that old kit, joins B's copy. The same holds for a device whose Keychain item
  is gone: a device that was erased or restored, and a device on which the app was deleted when
  the Keychain did not keep the item (Apple does not state that it does), and a device on which
  the person selected "Start again on this device" (decision 18). The removal tells the
  person to destroy each old kit and names the date of the new one.
- **Two removals of one copy.** The devices of the remaining set of a removal hold its kit from
  their grants, and a device that the other removal removed can be one of them. This also happens
  with one removal after the other: a device from which B took the signal and the grant still
  lists B, and a removal on that device gives B its kit. Until the person makes the joining
  removal of decision 9 and each device entered its copy, the devices of such a copy sync in a
  copy that B reads, and a device of the copy that both continue can enter either. Two removed
  devices that work together, one from each removal, hold the kit of each copy. They can make a
  copy under the kit of one that continues the other, and a device of the other enters it with
  the kit code of the first, which the person holds. That device was already in a copy that
  these two devices read. The joining removal ends each of these states when the person selects
  each removed device. B can make a copy under such a kit later; the device that made the kit
  and each device that held it refuse it. The screen of decision 9 tells the person to destroy
  the kit of the other copy.
- **The selection in a joining removal.** A joining removal gives a grant to each device of the
  list that the person does not select. On a device that was not in use for a long time, the
  list holds devices that were removed since then. The list selects in advance the devices that
  the other copy does not list. A removed device that holds the kit of the other copy can write
  its record there, so the selection stays the judgment of the person, as in each removal.
- **Other copies that B makes.** B can make a zone with a grant for a device under a kit that B
  made, so that the device shows the screen of decision 9. A device of the person shows that
  copy check only when B used a kit that such a device holds, or searched a kit with the same
  check (about 2^40 operations); then the true answer looks like "Yes". "No" keeps the zone out, and B can make a new zone without limit. A person who
  answers "Yes" makes a removal that is not necessary: it makes a new kit and ends sharing. It
  gives B no kit while the copy of that device is a copy that no removed device made, because
  a grant goes only to the list of that device. When two removed devices that work together
  moved the device into a copy that they made (the limit above), the list is theirs: it can
  hold records with their keys and the names of real devices. The joining removal selects in
  advance each device that is new in this copy, and the person compares the sync IDs.
- **A copy that does not continue the copy of a device.** A copy continues its parents and the
  copies that they continue, at most 48 in all. A device with another last copy does not enter
  it: a device behind more copies than the list holds, a device of a copy of another removal
  that no joining removal named, and each device with a last copy when the person made a new
  copy on a new device. With sync on it shows the screen of decision 9, and a joining removal
  on it is the way out. With sync off it needs "Start again on this device", after which it
  accepts each kit (the limit "A new device and an old kit"). B can cause this state for the
  devices of another copy: it deletes their grants and that zone, so that a joining removal
  cannot take the kit of that copy unless the person enters it.
- **Carried keys.** A device that holds the kit of a copy, also from a grant, gets the parent
  key of each copy that this copy continues, also of a copy that it never was in. With it, it
  can make a copy that a device of such an earlier copy enters, when the person enters there a
  kit that this device holds. It could already put the copy of that kit back with its own
  proofs, so the result for that earlier device is the same: a copy under a kit that the
  removed device holds, which the person entered.
- **Availability.** B can delete or replace the account key record, a zone key record, a grant, a
  zone, or a record in a zone. An account key record that a device does not know, and a grant
  with a kit that B made, stop a device until the person answers, and B can repeat both without
  limit with new records. B can make more than 400 zones, so a device finds a grant late. B can make each conditional save fail, so B can keep the signal away. B can delete the
  new zone during step 5 or replace its records each time, so B can keep a removal from its end;
  the person then signs B out first. B can keep an open zone of its own, so turn on is refused
  until the person deletes each copy, and B can make it again. B can delete a grant (the device
  then needs the whole kit), a zone key record (the devices of the copy get a notice and write it
  again), or the new zone (the devices of the copy stop). B can make many zones, a second zone
  that passes the check with a kit that B holds, or more than 20 grants for a device, so the
  entry asks for the whole kit or takes long. B can replace the parent list of a copy whose kit
  it holds, and delete the zone key record or a grant in a copy that a joining removal needs.
  Only the Apple Account ends this: sign out on B, or
  change the password and remove B from the device list. A device that is only removed from the
  list can come back to it while it is signed in (facts).
- **Deletion and rollback in the new copy.** B cannot make a record that a device of the new
  copy accepts. B can delete a record, and it can put an earlier record of the same copy back
  under its name, because an envelope does not hold a version: an earlier state of a side store,
  or the copy of a device record without a date of entry (the device then shows as not confirmed
  until its next sync). A command has one state, so a rollback does not change it. A command
  record that B deletes or replaces is found when a device that holds the command downloads the
  replaced record or the deletion, or starts a new sync state (decision 17). When no device that
  holds the command syncs again, the copy lacks it.
- **Records that A cannot open.** They are not in the new copy. B can write such records at any
  time, also records of an epoch that no device holds. The removal counts them and continues.
- **Commands of B before a device stops.** B can list the zones, so it sees the new zone at step
  5. Until a remaining device stops or moves, it downloads what B writes to the old zone, and it
  uploads those commands when it moves. A does not: it downloads nothing after step 1. So the new
  copy can hold commands that B wrote after the person started the removal, and a device that
  stayed in the old copy for weeks brings each command that B made there in that time. B holds
  the key of the old copy, so such a command can name any author. The same holds for a copy of
  another removal whose kit B holds: B writes commands into it, a device of that copy accepts
  them, and it brings them into the joined copy when it moves (decision 9). This is a limit and
  not required behavior, so it has no scenario.
- **A device that is hostile before its removal.** It holds the book key, so it can write device
  records with keys of its own and any name, and delete the records of other devices. Each record
  is a separate device in the list, and a deleted record stays listed on a device that read it.
  A grant goes to each listed device that the person does not select, so such a device gets the
  new kit when the person does not select it. The 16 characters protect only when the person
  compares them with the device, and a device A that first read the list after B changed it has
  no earlier state. A key whose 16 characters equal those of another device costs about 2^80
  trials. The option with no grants removes this limit for the kit. Such
  a device can also write commands with any author before step 1; each device accepts them, and
  the new copy holds them.
- **Wrong answers, and answers that B prepares.** A person who answers "No" on device C after a
  real removal sends C back to the old copy, when B put that key record and zone back. B can
  cause the question many times with records of no value, for which "No" is the true answer, so
  that "No" becomes a habit. The screen shows the count of stops and puts the kit code first when
  it finds a later grant, and both are only hints. A person who enters, on an honest device, a kit or a
  kit code that B gave them moves that device to B's copy.
- **The kit code.** 50 bits, the slow derivation, and 10 attempts protect against a guess. A
  person or a device that sees the code can search a second kit with the same code for about 2^69
  hash operations. The code is useful only together with a grant that the device opened.
- **Commands in the time window of a removal.** A command that another device uploads to the old
  zone after step 1 is not in the new copy until that device moves and uploads it. When that
  device never moves, only it has the command. The same holds for a member of a shared book:
  the member's commands after step 1 and the member's waiting commands stay on the member's
  device until the member joins the new copy with a new invitation.
- **Shared books.** A removal ends sharing until the owner invites again. Before the removal B
  could read the link secrets of the old invitations; the new invitations have new secrets.
- **Reinstall.** The sync state does not stay when the app is deleted, so sync is then off. When
  the Keychain items stay, the kit marks and a stored stop still apply, and a pending removal is
  completed or ended as decision 7 says.
- **Restored backup.** A restore of an earlier backup onto the same device puts an earlier
  Keychain item back. The device then accepts a kit that it held after that backup, as a
  device whose item is gone does. It is also back in its earlier copy: when B put that copy
  back and deleted the grant for this device in the new copy, the device syncs there with no
  notice, until it finds a later grant or the person enters the kit.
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
| A read gives the result of a write of the same client that succeeded (read after write) | Not found | | None. Decision 7 does not decide from a read whether step 6 was done; it keeps the value "step 6 started". An older read leads to a repeated write of the same values. Task 2.4 observes it. |
| An account can list its record zones | Verified (the API exists) | `cloudkit/ckdatabase/allrecordzones()` | Decision 2: a device finds the copy. Limits: B sees the new zone at step 5. |
| A zone change fetch can skip the states between two fetches | Not found | | None. The design reads no history. |
| Atomic saves are for each zone, need the atomic capability, and do not exist in the default zone | Verified | `cloudkit/ckmodifyrecordsoperation/isatomic`, `cloudkit/ckrecordzone/default()` | Decision 6 makes one single-record write into the new zone the removal and does not need a save across zones. |
| A record holds at most 1 MB without assets; the guideline for one operation is 400 items and 2 MB, and the server can change it | Verified | `cloudkit/ckrecord`, `cloudkit/ckerror/code/limitexceeded` | The upload of the new copy uses the batches of today. |
| A record zone takes part in one share only | Verified | `cloudkit/ckshare/init(recordzoneid:)` | Decision 12 |
| A participant of a zone share gets no access to another zone of the owner | Not found as a statement. The page says that the shared zone appears in the participant's shared database. | `cloudkit/ckshare/init(recordzoneid:)` | Requirement "Device removal": a member cannot write the key record. Task 2.4 observes it with two accounts. |
| A device that is removed from the Apple Account device list has no access to iCloud, Find My, and other Apple services. A device that is still signed in can come back to the list at its next connection. The permanent removal is the sign-out on that device. | Verified again on 2026-12-04 (page of 2026-09-14). The page does not say how long the loss of access lasts for a device that stays signed in. | `support.apple.com/en-us/102649` | Decision 6.2 and Limits name the sign-out on the device, or the password change together with the removal from the list. |
| A password change offers to remove the other devices; it does not sign them out by default | Verified | `support.apple.com/en-us/HT201355` | Decision 6.2 names the password change together with the removal from the list. |
| Keychain items of an app stay after the app is deleted | Not found. Apple does not state it. | | None as a guarantee (decision 15). When the item is gone, the device is a new device (Limits). |
| One fetch operation reads records by ID from more than one zone | Not checked in this version | | Decisions 2 and 8 read a zone key record and a grant from each zone, at each sync. If it is not possible, the device makes one fetch for each zone. Task 2.4 observes the cost. |
| CommonCrypto has PBKDF2 with HMAC-SHA256 (`CCKeyDerivationPBKDF`) | Verified on 2026-12-05 in the SDK header: `CCKeyDerivationPBKDF(algorithm, password, passwordLen, salt, saltLen, prf, rounds, derivedKey, derivedKeyLen)` with `kCCPBKDF2` and `kCCPRFHmacAlgSHA256`, `API_AVAILABLE(macos(10.7), ios(5.0))`, not deprecated, in iPhoneOS27.2 and MacOSX27.2. The Apple documentation search has no page for it. The RFC 7914 test vectors give the published values. | `CommonCrypto/CommonKeyDerivation.h` | Decision 3. The source rule `insecure-crypto` permits this one call in `CryptoKitSyncCrypto.swift` only. |
| A save into a zone that does not exist fails | Verified as the meaning of `zoneNotFound` ("the specified record zone doesn't exist"); `CloudKitSyncTransport.acknowledged` maps it to the removed-copy state | `cloudkit/ckerror/code/zonenotfound` | A device that uploads to the old zone after step 7 fails and keeps its commands. Task 2.4 observes it. |
| A zone change fetch returns the deleted record IDs since the token | Verified | `cloudkit/ckdatabase/recordzonechanges(inzonewith:since:desiredkeys:resultslimit:)` | Decision 17: a device that holds a command uploads it again when it downloads the deletion of its record. A deletion before the first download of a device leaves no state on that device. |
| A conditional save of a new record fails when a record with that ID exists | Not found | | Decisions 6.6, 8, and 17, the write of a record when none exists. If the save overwrites, it replaces a record that another device wrote in the same moment; that device stops at its next read, or writes its record again. No goal depends on it. Task 2.4 observes it. |
| Erase or Lost Mode in Find My ends the iCloud access of the device | Not found | | Not used. |
| An account can save a record under any name in any zone of its private database | Not found as a statement; no page forbids it | | Decision 17 and the Limits assume that B can. |
| `CKDatabase.save(_:)` saves only when the record on the server is unchanged | Not checked in this version | | None: decision 9 gives each write of the account key record the explicit policy `ifServerRecordUnchanged` (task 2.1). |
| CryptoKit HPKE has no predefined suite of X25519 with AES-GCM; `Curve25519_SHA256_ChachaPoly` is predefined; the base mode sender is `HPKE.Sender(recipientKey:ciphersuite:info:)` | Verified | `cryptokit/hpke/ciphersuite`, `cryptokit/hpke/sender` | Decision 5 uses the predefined suite. |
| CryptoKit has `HMAC<SHA256>` with a comparison in constant time (`isValidAuthenticationCode`) | Verified in task 1.2 (evidence.md, section 1) | `cryptokit/hmac` | Decision 2, the parent proof |
| The Keychain items of sync are not synchronizable and are `AfterFirstUnlockThisDeviceOnly`, so they do not reach another device of the Apple Account | Verified in the code on `main` (`NativeSyncKeychain.swift`); the new items keep both attributes | `security/ksecattraccessibleafterfirstunlockthisdeviceonly` (not read again in this version) | Decisions 1, 4, and 15: B gets no kit through iCloud Keychain. Task 1.4 tests the attributes. |
| One update of a Keychain item (`SecItemUpdate`) leaves the old or the new item after a crash | Not found. Apple does not state it. | | Decision 1 assumes it. Task 1.4 tests an interrupted write; if it does not hold, the item is written as a new item and the old one is deleted after it; each item holds a counter that only goes up, and a device that finds two items keeps the one with the higher counter. |

## Answers to the fresh review of version 10 (2026-12-05, "not ready")

Version 11 changed decisions 2, 3, 4, 8, 9, 13, 14, and 15. The limit of 32 parent keys of
version 10 is withdrawn; decision 2 gives the limit.

| Finding | Answer in version 11 |
| --- | --- |
| M1 A device that stopped because its zone is gone cannot turn sync on or delete the copy | Decision 8: "No" with a missing zone ends the stop and stores the lost-copy state, in which the device does not sync, stores no stop for the missing zone, and offers sync off, "Delete iCloud copy" with turn on, and the kit entry. Decision 14: that turn on makes a copy that continues the lost copy. Scenarios "No with a missing zone" and "Turn on after a stop for a missing zone". |
| M2 A removal by a device that joined after an earlier removal | Decision 2, fix (a) of the reviewer: each zone key record carries the parent keys of its parent list, a device that enters keeps them, and the copy that it makes holds a proof for each. Limits, "Carried keys", say what a holder of the kit gets. Scenario "Removal by a device that joined after an earlier removal". |
| m1 The parent list can need 41 entries | Decision 2: at most 48 entries, a fixed order, the other copies and the last copy always in it. Task 1.2 tests the limit. |
| m2 "Grants only to the own list" | Decisions 4, 9, and 15: a device keeps the first read of each sync ID through each move, and a joining removal selects in advance each device that is new in its present copy. The sentence in Limits, "Other copies that B makes", is conditional. |
| m3 The screen of decision 9 shows a kit code | Decision 3: the copy check, a separate value that no device takes as input. Decision 9 shows it. |
| m4 Scenario "Grant that the person refused" | The scenario puts device C in the copy from before B's removal, so that B's zone holds a valid proof and is a later grant. |
| m5 Goal 3 and "Start again" | The goal names the exception. |
| m6 "The same content" | The terms say: the same salt and the same book key, sealed under a label of its own. |
| m7 One Keychain call | Facts table: an assumption, with the fallback. Task 1.4 tests it. |
| m8 Which zone a removal deletes | The requirement names the unfinished zone of the removal. |
| m9 Tasks | Task 1.2 tests the limit of the parent list. Scenario "Kit of another copy in the sync settings" is in task 3.1. Task 1.5 names "Key that never arrives" and "Key that arrives later". Task 0.4 was filled after the review. |

## Answers to the fresh review of version 9 (2026-12-04, "not ready")

Owner decision of 2026-12-05 on the scope: full joining. A device enters only a copy that
continues its own copy, and a joining removal carries the proofs for both copies, so that the
devices of the other copy move with a kit code. The smaller option (the same rule with no
joining) and a stop of the work were not selected.

Version 10 changed decisions 1, 2, 6, 8, 9, 11, 13, 14, 15, and 17, and added decision 18.
Where an answer to an earlier review below names the guard or the copy that a removal replaces,
the descent rule and the parent list of decision 2 apply.

| Finding | Answer in version 10 |
| --- | --- |
| B1 The guard trusts the replaced value, which a removed device that holds the kit of the copy can seal again | Decision 2: the value is withdrawn. A device that has a last copy enters only a copy whose parent list holds a proof under the parent key of that last copy. B holds the kit of C's copy and can write its parent list again, and B does not hold the kit of A's copy, so it can make no proof for it. A does not enter. Scenario "Parent list that a removed device writes again". |
| B2 The guard looks back one copy only | Decision 2: the rule is positive and has no depth. A copy that B makes from C's copy holds no proof for A's copy. Scenario "Copy made from the copy of another removal". |
| M1 Both devices make the new removal at the same time | Decision 9, last paragraph: neither new copy continues the other, no device crosses, a removal deletes only the zone of the copy that its device leaves, and one more joining removal on one device joins them. Scenario "Joining removals on two devices at once". |
| M2 The answer "Yes" deletes a zone that other devices can use | Decision 8: a move deletes no zone. Decision 14 lists each path that deletes a zone and adds "Delete the earlier copies" as an action of the person. Scenario "Move deletes no zone". |
| M3 Commands that B writes into the copy of the other removal | Limits, "Commands of B before a device stops": named as a limit. A review of commands before the upload is not in this design, for the reason in the answer to M4 of version 8. |
| m1 B can cause the screen of decision 9 at will | Decision 9: the screen shows the kit code of the other copy and asks whether a device of the person shows it; "No" keeps the zone out. Limits, "Other copies that B makes". |
| m2 "Each removed device is already out" cannot be checked | Decision 9: A selects in advance the devices that the other copy does not list, and the text says that the selection is the judgment of the person. Limits, "The selection in a joining removal". |
| m3 Decision 6.2 says "at least one" | Decision 6.2 names the exception. |
| m4 The requirement "Upload only under the key of the iCloud copy" does not agree with decision 8 | The requirement now names the stored stop and refers to the requirement for the stop. |
| m5 The goal "one kit code and one answer" | The goal names its two exceptions. |
| m6 Without the kit, the replaced value of a copy cannot be checked | Decision 2: without the kit a device decides nothing about a copy. An account key record that it does not know stops it (decision 8), and the descent rule is checked after the kit opened the zone key record. |
| m7 A device record that B deleted in the new copy | Decision 6.9: a missing record counts as not confirmed. |
| m8 The save policy for each record type | Decision 17 names it; Context names the policy of today. |
| m9 The Context statement on `keyRing` | Corrected in Context. |
| m10 A kit proof on a device whose own removal is after step 6 | Decision 2: the device first does step 7 on the device, and then checks the proof against the copy of its removal. |
| m11 A sync state of another copy | Decision 1: the sync state holds the salt of its copy and is dropped when it does not agree. |
| m12 Scenarios | Added: the scenarios named in B1, B2, M1, and M2, "Two removals behind", "Other copy that the person does not know", "Devices that the other copy does not list", "Turn on after the copy was deleted", "Join into a copy that does not continue the last copy", "Start again on this device", "Delete the earlier copies", "Sync state of another copy", "Command save that reports a changed record". |
| m13 Forged commands before step 1 | Limits, "A device that is hostile before its removal". |
| m14 A device cannot make its deleted zone again | Decision 14: it does not. Turn on on that device makes a copy that continues the lost copy, so the other devices of the lost copy enter it. |
| m15 `serverRecordChanged` | Decision 17: the device reads the record and applies the two cases. |
| m16 Placeholders | Filled in version 9 after its review. |

## Answers to the fresh review of version 8 (2026-12-04, "not ready")

Version 9 changed decisions 2, 6, 7, 8, 9, 13, 14, 15, and 17. Where an answer to an earlier
review below names one of them, the text of the decision in this version applies. In particular
the order "the first signal stays" of version 8 is withdrawn.

| Finding | Answer in version 9 |
| --- | --- |
| B1 Two removals of one copy | Decision 2: the guard applies with and without a stop. Decision 9: no signal orders two removals; no device of one copy enters the other; the person makes a new removal on one device, which the devices of the other copy can enter because they did not leave the copy that it replaces. In the sequence of the finding, A does not enter W; A makes a third copy from Y, and C enters it. Goals name the rule. Limits, "Two removals of one copy", say what B reads until then. Scenarios "Two removals at once", "Removal on a device that did not read an earlier removal", and "Guard after the answer Yes". |
| M1 Valid records of other devices are replaced | Decision 17: only a record that does not open is replaced. A record that opens follows the conflict rule of today. |
| M2 A command record that B only deletes | Decision 17: a device that downloads the deletion of the record of a command that it holds uploads it again. The engine deletes no command record (checked in `CloudKitSyncTransport`). |
| M3 A removal during a stop | Decision 6.1: the removal is the one exception to the stop. Decision 7: a pending removal continues with no answer. Decision 6.7 ends the stop. |
| M4 Goal 5 and the commands of B | Goal 5 is reworded and names the limit. The limit says that such a command can name any author. A hold of commands by the date of the removal is not in this design: the ledger keeps no date of receipt for a command. |
| m1 The replaced salt | Decision 15 keeps the zone key record as it was written. |
| m2 Writes of the account key record | Decision 9 lists five and gives each the explicit policy; step 7 does not set `retired`. The facts table has a row for `CKDatabase.save`. |
| m3 Two scenarios that contradict | "Removed device restores the key record before a device syncs" now says that B also deleted the grant. |
| m4 The name of the action | The scenario uses "Write the key records of this copy". |
| m5 The own last copy | Decision 2: the zone key record must equal the stored one. |
| m6 No type in the seals | Decision 13: the zone key record has a label of its own and its type in the authenticated data. |
| m7 A stop that B holds | Decisions 8 and 15: "No" ends the stop also when the save fails, and the device keeps the refused record. |
| m8 Sync off that waits | Decision 7: 3 tries, then sync off continues and keeps the new zone. "Delete each copy" ends a pending removal. |
| m9 The wrong-kit message | Decision 2: a message of its own for a copy that is not open. |
| m10 The cost of each sync | Decision 8: at most 400 other zones for each sync, and a message above that. |
| m11 Scenarios and tasks | Added: "Guard after the answer Yes", "Delete each copy", "New zone deleted after step 6 started", "Deleted command record". Decision 17 treats a record of an unknown epoch. Task 2.4 gates tasks 1.5, 2.2, 3.1, and 3.2. |

## Answers to the fresh review of version 7 (2026-12-04, "not ready")

Version 8 changed decisions 1, 2, 3, 4, 6, 7, 8, 9, 11, 14, and 15 and added decision 17. Where an
answer to an earlier review below names one of them, the text of the decision in this version
applies.

| Finding | Answer in version 8 |
| --- | --- |
| F1 A record of no value under a known name | Decision 17: a record counts as written only when its save succeeded, or when it opens under the key of the copy and equals the local value; if not, the device replaces it or keeps the record in the waiting set and says so. The rule applies to step 5, to a new sync state, and to each later upload. A grant is written again at each repetition. Scenario "Record of no value under the name of a command". |
| F2 An earlier ciphertext put back | Goal 5 says "no content that B made". Limits, "Deletion and rollback in the new copy". A version in the authenticated data is not in this design (decision 16). |
| F3 Paths that delete a live copy | Decisions 6.6 and 7: the value "step 6 started" is saved before the first write of the zone key record. After it no path deletes the new zone, Cancel is not offered, and sync off waits. Scenario "No deletion after step 6 started". |
| F4 A deleted zone key record | Decision 8: each sync reads the device's own zone key record. A missing one gives a notice with "Write the key records of this copy", and not a stop, because the device can sync safely and B could repeat a stop without limit. Scenario "Zone key record deleted". |
| F5 A leak with no notice | Decision 8: each sync lists the zones; a later grant stores a stop with the kit code first. B hides it only when it also deletes the grant (Non-Goals, Limits). A zone for which the person answered "No" does not stop the device again. |
| F6 B keeps a removal from its start or end | Decision 6.1: a removal starts during a stop, from the ledger as it is. Decision 7: a new zone that B deleted is made again. Limits, Availability, and the confirmation text say that the person signs B out first when a removal does not complete. |
| F7 Two Keychain items | Decisions 1 and 15: one item for the keys and the state; sync off writes it again without the keys in one call. |
| F8 The sync ID check | Decision 4 states the check, the characters that the list shows, and the name of the grant. |
| F9 The zone name | Decision 2: the exact zone name and the record name `key`. |
| F10 The cost of a second kit | Decision 3: 10 characters (50 bits), about 2^69. |
| F11 The reinstall branch | Decision 7 says which parts of step 7 the device does with no sync state. |
| F12 "Use the old copy" | Decision 6.8 says when a device stops and when it uses the old copy. The facts row names step 7. |
| F13 The join scenario | Decision 11 and the scenario say that the device stops at its first sync and that "No" writes the account key record. |
| F14 The own zone in the search | Decision 2: left out while sync is on, read in a Join after sync was off. |
| F15 Two zones with the whole kit | Decision 2 names the way out. |
| F16 Goal 3 | Reworded: the device can stay in its own last copy when B puts it back. |
| F17 Zones that stay | Decision 14: the deletion takes the unfinished zones of this device, and offers the deletion of each zone of the book. |
| F18 Turn on while a copy is open | Decision 14: turn on is refused when a zone of the book is open. |
| F19 Scenarios | Added for the limit of 20 grants, turn on over an open copy, the phase `retired`, the grant key after a reinstall, A's commands after step 1, and the count of stops. |
| F20 The account digest | Decision 4, corrected. |
| F21 Task 2.4 | It now observes a conditional save over a record that exists and a read after a write. Task 2.2 tests decision 17. |
| F22 Key commitment | Decision 2. |
| New in version 8, not from a finding | The value "the copy that this copy replaces" in a zone key record, the guard of decision 2, and the order of two removals in decision 9. Reason: in version 7 the person could enter the kit code of a second removal on the device of the first, and that device then had no way back when the second copy was deleted. |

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

Version 11 is **ready**. A fresh independent review on 2026-12-05 (a security reviewer that got
the design, the spec delta, and the tasks, and not the conclusion of the author) found no
blocker, no major finding, and 10 minor findings. The reviewer found no sequence in which a
removed device, alone or with others, makes a copy that an honest device enters, unless the
person enters a kit that this device holds. Each attack that it built ends in a loss of
availability, in a limit that this document names, or in a text that needed a correction.

The corrections of the reviewer for the minor findings were made after the review, in the same
commit (`43b7ad7e3`). A second independent review of that corrected text, on the same day, also
says **ready**: no blocker, no major finding, 9 minor findings (the second table below). They were corrected on 2026-12-05 with the fix that the reviewer names for each (task
0.6); the last column of that table is now the text of the decisions. These last corrections
did not get a review of their own. Task 1.1 can start.

| Finding | Correction |
| --- | --- |
| m1 "No" with a missing zone did not refuse the zones with a later grant, so the same zone stopped the device again | Decision 8: the lost-copy branch keeps those zones in the list of refused zones. |
| m2 Scenario "Grant that the person refused" needs the zone of C's copy | The scenario says that B made that zone again with its stored key record. |
| m3 "Delete iCloud copy" in the lost-copy state can write `retired` over the account key record of a live copy | Decision 14: `retired` only over the record of the own copy; if not, zones only; the screen names the refusal of turn on first. |
| m4 The joining requirement, a goal, and the proposal said "kit code" where the design shows the copy check | All three say "copy check". |
| m5 An other copy did not need a never-held kit; "no device shows that copy check" was false | Decision 8: an other copy needs a kit that the device never held. Limits, "Other copies that B makes", give the true statement and the cost of a search (about 2^40). |
| m6 Which entry stays when two have one salt | Decision 2: the first in the order; an own parent key wins over a carried key. |
| m7 Goal 3 was narrower than the limits | The goal says "a kit that B made or held". |
| m8 The requirement for the stop did not name the exceptions of decisions 6 and 8 | The requirement names the answer "No" for a missing zone and a removal that completes. |
| m9 Lists in the Keychain item with no limit | Decision 15: 200 entries each, the oldest leaves first. Task 1.4 tests it. |
| m10 No facts row for the Keychain attributes and a restored backup | Facts table: a row for the attributes. Limits: "Restored backup". |

Not checked by the reviewer: the older answer sections, `proposal.md` as a whole, each claim
against the Apple documentation, whether `holdsCloudCopy` counts personal records as decision 8
says, each case of a full parent list, and the screen text test of `DESIGN.md`. The reviewer
recommends no further design work before task 1; a formal model of the descent relation stays
an option.

Second review (of commit `43b7ad7e3`), findings, each corrected in task 0.6:

| Finding | Defect | Fix that the reviewer names |
| --- | --- | --- |
| m1 A refused zone is known by its name only | B replaces the zone key record and the grant in the zone of a real removal with its own, so that "Yes" cannot succeed. After the answer "No" the zone is refused; B then puts the real records back, and the device never counts that zone as a later grant. The kit entry in the settings still works. | Keep a refused zone as the zone name with the SHA-256 of its zone key record and of the grant. |
| m2 A joining removal that does not complete hides the other copy on that device | The device keeps a kit mark for the kit of the other copy when it takes it. After Cancel, that copy is no "other copy" for this device, and its kit is refused as a held kit. | Leave out of "other copy" the zones in the parent list of the own copy, not the kits that the device held; or write the kit mark at step 6. |
| m3 "Delete the earlier copies" can delete a live copy | B, which holds the kit of the other copy, adds the salt of a live copy to its carried keys. The joining removal copies it into its parent list, and the deletion follows that list. | Delete only the copies that the device left and the parents whose key it derived itself. |
| m4 Remove device in the lost-copy state | Step 6.1 needs a sync, which this state forbids, and step 7 deletes a zone that is gone. So a joining removal is not possible there. | Start the removal with no sync in this state, count a missing old zone as deleted, and add Remove device to the screen. |
| m5 A restored backup sends a device back to its earlier copy | The Keychain item and the sync state of the backup name the old copy. When B put that copy back and deleted the grant, the device syncs there with no notice. | Name it in Limits and in goal 1. |
| m6 The limit of 200 entries | B writes more than 200 device records, so the first read of the real devices leaves the list; the marks "new in this copy" and "record deleted" then fail. | Do not drop the entries of listed devices; when the list is full, add none and say so. |
| m7 The requirement for the stop | "Start again on this device" and a kit entry in the settings also end a stop; the requirement does not name them. | Name them, and say in decision 8 that a move ends a stored stop. |
| m8 The fallback for a Keychain write in two steps | After a crash both items exist, and no rule selects one. | A counter in the item; the higher one stays. |
| m9 Decision 2, "kept itself" | The clause never decides, and it can be read to include carried keys. | Say "derived from a kit that it held". Keep the hashes of the left copies apart from the limit of 48. |

Checked and found correct in the second review: the answer "No" with a missing zone after a real
removal; that a copy of another removal is found in each completed case; the carried keys and
the order of the 48 entries; `retired` only over the own record; the limits of 200 entries
(a dropped entry never makes a device accept a kit or a copy); the scenarios; `holdsCloudCopy`.
