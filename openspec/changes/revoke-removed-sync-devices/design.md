# Design (version 4)

Versions 1 to 3.1 kept one iCloud copy and added rules to it: a removal record, then a signed,
hash-chained rotation chain. Each of the five reviews of 2026-11-15 found holes, and the last one
found the cause: CloudKit gives no trusted order, and a removed device on the same Apple Account
can write a sibling of any record. Version 4 selects a trust anchor that needs no order (section
"The anchor"). With that anchor the chain has no function, so version 4 removes it and builds the
removal on a mechanism that the code already has: the replacement of the iCloud copy. Version 3.1
is in the Git history of this file (commit `ec117b9ed`).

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
  (requirement "Upload only under the key of the iCloud copy").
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
together with a grant (decision 2). Each device keeps its copy and the copies that it left
(candidate 3), so no record in iCloud moves it back. Candidate 1 stays in use only to order two
honest devices (decision 9). Candidate 6 is the only answer to loss of availability, so the
removal screen names it (decision 6).

Why not the others alone: 1, 2, and 3 let B select the branch for a device that has not seen the
removal. 4 fails for two devices. Only 5 uses a secret that B does not hold and an actor, the
person, that B is not.

## Decisions

1. **A removal replaces the copy.** Remove device creates a new book key, a new kit, and a new
   copy: a new key record (new salt) and its new zone, which holds the whole book sealed under the
   new key. Nothing is sealed again under an old epoch key, and the new copy starts at epoch 1.
   The old kit and the old keys open nothing in the new copy. The removal record format
   (`veyrandi-sync-removal-1`) is retired.
2. **Kit proof (the anchor).** A device moves to another copy only in two cases:
   - the person enters the whole kit of that copy (Join, as today); or
   - the zone of that copy holds a grant for this device, the person enters a kit code, and the
     code equals the kit code of the kit in the grant (decisions 3 and 5), and that kit opens the
     key record.
   No other record and no other event changes the copy of a device.
3. **Kit code.** The kit code is 8 characters (40 bits, Crockford base32, shown as `XXXX-XXXX`),
   derived from the kit with HKDF-SHA256 and an info label of its own that also holds the book ID.
   Each device of a copy shows it with the kit in "Show recovery kit", and the removal shows it on
   A. The code is compared on the device, in constant time; a wrong code changes nothing. The code
   proves nothing to a device that does not hold the kit from a grant, and it is not a key.
4. **Device grant key.** Each time a device enters a copy (turn on, join, or a move with the kit
   code) it makes an X25519 key pair (`Curve25519.KeyAgreement`). The private key stays in the
   device-only Keychain (`AfterFirstUnlockThisDeviceOnly`, not synchronizable) and leaves with the
   book key. The device record (new format `veyrandi-sync-device-2`) holds the public key and a
   sync ID, which is the first 16 bytes of SHA-256 of the public key. The record name comes from
   the sync ID. So one sync ID has one key, and a record with another key is another device in the
   list. The ledger device ID stays the author of commands. Each device keeps the date at which it
   first read each device record. Settings shows the last 4 characters of this device's sync ID.
5. **Grants.** For each remaining device, the removal writes one grant record,
   `grant-<sync ID>`, into the new zone: the new kit, sealed with HPKE in base mode
   (`HPKE.Ciphersuite.Curve25519_SHA256_ChachaPoly`) to the public key of that device. The HPKE info holds a label, the
   book, the salt of the new key record, and the recipient's sync ID. A grant gives the kit to the
   holder of the private key; it gives an honest device nothing until the person enters the kit
   code (decision 2). A removal writes grants only to the devices that its list showed and that
   the person did not select.
6. **Removal on device A.** A is a device of the owner; a member gets no Remove device.
   1. A syncs, so that its ledger holds each command of the copy that it can read.
   2. A shows each other device of the list: name, last sync, the date at which A first read it,
      and the last 4 characters of its sync ID. Two devices with the same name are marked. The
      person selects the devices to remove (not A, at least one). The screen asks the person to
      select each device that the person does not recognize, and offers "Each other device needs
      the recovery kit", which writes no grant. It says that a removed device keeps what it has,
      that each other device needs the kit code, that a device that is not removed from the Apple
      Account can still stop sync, and, in a shared book, that sharing stops.
   3. A makes the new key, the new kit, and the new key record (salt and sealed key), and saves a
      pending removal in the device-only Keychain: these values, the removed set, and the remaining
      set with each public key. After this step the two sets do not change.
   4. A shows the new kit and its kit code, labeled "valid when the removal is complete". The
      person confirms the last 6 characters of the kit, as at turn on. Until this point nothing is
      written to iCloud, and Cancel discards the pending removal.
   5. A writes the new zone: its commands sealed under the new key, its own device record, a copy
      of the device record of each remaining device (so that each device of the new copy lists
      them before they confirm), and the grants. Each write can be repeated: the names and the
      values come from the pending removal.
   6. A reads the key record and replaces it with the new key record, with
      `ifServerRecordUnchanged` (decision 9). This write is the removal: before it, no device
      changes; after it, each device that syncs sees another key.
   7. A stores the new key and kit, keeps the new copy as its copy, adds the old copy to the copies
      that it left, ends the pending removal, and deletes the old zone. Sync continues.
   8. A shows the kit code and the remaining devices that have not confirmed. This list stays in
      Settings until each of them has written its device record in the new copy.
7. **Resume and cancel.** A device with a pending removal reads the key record at each start and
   before each sync:
   - It is the new key record: the write succeeded. Do step 7.
   - It is the key record of A's copy: continue at step 5 with the same pending values.
   - It is another key record: decision 8 applies. When the person moves A to that copy, the
     pending removal ends, A deletes its unfinished zone, and A shows that the removal was not
     done and that the shown kit is not valid.
   Cancel after step 5 deletes the unfinished zone and says that the shown kit is not valid. A kit
   belongs to one pending removal; it is never used for another removed set or remaining set.
8. **A device that reads another key record.** The device uploads nothing and downloads nothing
   (as today). Then:
   - The key record is that of a copy that this device left through a removal (it made the removal
     or confirmed it): the device writes the key record of its own copy back, with no question,
     and continues. This repairs a rollback.
   - If not, the device asks the person. With a grant for this device in the zone of that copy:
     "Enter the kit code". Always: "Enter the recovery kit". A correct proof moves the device
     (decision 2): it stores the new key and kit, makes a new grant key, starts a new sync state,
     downloads the copy, and uploads its local commands that the copy does not hold.
   - While the zone of its own copy exists, the device also offers "No device was removed and the
     iCloud copy was not replaced". Then the device writes the key record of its own copy back and
     continues. The question names Remove device and the Apple Account device list as the next
     step, because another device wrote that key record.
   A device never deletes its keys because of a record in iCloud.
9. **Order of honest devices.** The key record is saved with `ifServerRecordUnchanged`. When two
   honest devices remove at the same time, the second save fails; that device reads the key
   record, finds another copy, and follows decisions 7 and 8. This is not access control: B can
   make the save fail by a change of the key record. So after a failed save, when the key record
   is still that of A's copy, A saves again, at most 3 times with the condition and then with
   `allKeys`. When the key record is of another copy, the person decides (decision 8); the answer
   "No device was removed" makes A save with `allKeys`.
10. **The removed device.** B reads the new key record, stops (decision 8), and has no grant, so it
    asks for the recovery kit. It keeps its records and its waiting commands. It syncs again only
    when the person enters the current kit on it. B is not told that it was removed, and B deletes
    nothing: the old keys open nothing that the new copy holds.
11. **Join.** As today: the person enters the kit, and the device opens the key record with it. A
    kit that does not open the key record changes nothing. The wrong-kit message adds: when the
    kit is the current one, open the app on a device that syncs (that device writes the key record
    back, decision 8) and join again.
12. **Shared books.** The share and the share directory are in the zone of the copy, so a removal
    ends sharing: the new zone has no share, and the members keep a read-only local copy, as after
    a member removal today. The owner invites each member again; each invitation has a new link
    secret. A member cannot remove a device. A member who lost a device asks the owner to remove
    the member and to invite the member again, which is the member removal of today.
13. **Key separation and formats.** HKDF-SHA256 derives each value from a kit with its own info
    label: the key record seal (as today) and the kit code. HPKE uses its own label in the info.
    The pending removal, the device record, and the sync state change directly, with no migration.
14. **Not in version 4.** The rotation chain, manifests, Ed25519 device keys, signed device
    records, a revoked set, kit generations, and epochs sealed again under a new kit. The anchor
    replaces the function that each of them had in version 3.1.

## Limits

- **Earlier records.** B keeps each record that it held before the removal. A removal protects
  later records only.
- **Devices that did not confirm.** A remaining device that read the new key record uploads
  nothing until the person enters the kit code on it. A device that did not read it yet works as
  before. When B puts the old key record and the old zone back before that device syncs, the
  device continues in the old copy, and B reads what it writes there and can write records that it
  accepts. A device of the new copy repairs the key record at its next sync (decision 8), and A
  shows which devices did not confirm (decision 6, step 8).
- **Availability.** B can delete or replace the key record, a grant, a zone, or a record in a zone.
  The devices detect each of these and stop: a missing grant asks for the recovery kit, another
  key record asks the person, a missing zone shows the removed-copy state of today. B can repeat
  this without limit while it is signed in to the Apple Account. Only the Apple Account ends it.
- **A device that is hostile before its removal.** It holds the book key, so it can write device
  records with keys of its own and any name. Each is a separate device in the list with the date
  at which this device first read it. A grant goes to each listed device that the person does not
  select, so such a device gets the new kit when the person does not select it. The list, the
  marks for equal names, the sync ID characters, and the option with no grants are the controls.
  A removal that B makes first has no effect: the person holds no kit code for it (decision 2).
- **A wrong answer.** A person who answers "No device was removed" on device C after a real
  removal sends C back to the old copy, when that zone still exists. A deletes the old zone in
  step 7, so this needs an interrupted removal or a B that made the zone again.
- **An old kit and an old copy that B put back.** A new device that joins with an old kit, at a
  time when B has put the old key record and zone back, joins B's copy. It stops when a device of
  the new copy repairs the key record. The removal tells the person to destroy the old kit.
- **Shared books.** A removal ends sharing until the owner invites again. Before the removal B
  could read the link secrets of the old invitations; the new invitations have new secrets.
- **Records of B in a device's ledger.** A command that B wrote to the old copy and that a
  remaining device downloaded before it moved is in that device's ledger and goes to the new copy.
- **The kit code.** 40 bits protect against a guess that needs the person for each attempt. They
  do not protect a kit: the code is useful only together with a grant that the device opened.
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
| A zone with the same name can be made again; what another device then gets (`zoneNotFound`, `userDeletedZone`, `changeTokenExpired`) | Not found. `userDeletedZone` is documented only for a deletion in Settings. | `cloudkit/ckerror/code` | Limits assume that B can make the old zone again. If it cannot, those limits are smaller. Task 2.4 observes it. |
| A zone change fetch can skip the states between two fetches | Not found | | None. The design reads no history. |
| Atomic saves are for each zone, need the atomic capability, and do not exist in the default zone | Verified | `cloudkit/ckmodifyrecordsoperation/isatomic`, `cloudkit/ckrecordzone/default()` | The key record is in the default zone, so decision 6 makes one single-record write the removal and does not need a save across zones. |
| A record holds at most 1 MB without assets; the guideline for one operation is 400 items and 2 MB, and the server can change it | Verified | `cloudkit/ckrecord`, `cloudkit/ckerror/code/limitexceeded` | The upload of the new copy uses the batches of today. |
| A record zone takes part in one share only | Verified | `cloudkit/ckshare/init(recordzoneid:)` | Decision 12 |
| A participant of a zone share gets no access to another zone of the owner | Not found as a statement. The page says that the shared zone appears in the participant's shared database. | `cloudkit/ckshare/init(recordzoneid:)` | Requirement "Device removal": a member cannot write the key record. Task 2.4 observes it with two accounts. |
| A device that is removed from the Apple Account device list has no access to iCloud until someone signs in on it again | Verified | `support.apple.com/en-us/102649` | Decision 6.2, Limits |
| A password change offers to remove the other devices; it does not sign them out by default | Verified | `support.apple.com/en-us/HT201355` | Decision 6.2 names the device list, not the password. |
| Erase or Lost Mode in Find My ends the iCloud access of the device | Not found | | Not used. |
| CryptoKit HPKE has no predefined suite of X25519 with AES-GCM; `Curve25519_SHA256_ChachaPoly` is predefined; the base mode sender is `HPKE.Sender(recipientKey:ciphersuite:info:)` | Verified | `cryptokit/hpke/ciphersuite`, `cryptokit/hpke/sender` | Decision 5 uses the predefined suite. |

## Answers to the fresh review of version 3.1 (2026-11-15, "not ready")

| Finding | Answer |
| --- | --- |
| No trusted order: B writes a sibling manifest at the removal's position; devices that did not read the removal follow B; the directory changes between branches | The anchor and decision 2: no order is used. A device moves only with the person's proof of the kit, and B holds no kit that the person will prove. Decision 8: a device keeps its copy, so a changed key record moves no device; the key record can still change in iCloud, which is loss of availability (Limits). |
| A deleted grant leaves a device that seals under the old epoch; a pending head is necessary | Decision 8: a device that reads another key record uploads nothing. The stop does not depend on a grant. A missing grant only changes the question from the kit code to the recovery kit. |
| Join cannot validate older kit generations from the oldest manifest | Decisions 1 and 11: a copy has one kit and no history. Join validates one thing: the kit opens the key record. |
| One forged manifest with a high `seq` freezes every device | No `seq` exists. A forged key record stops each device until the person answers once on it (decision 8), and a device that left that copy repairs with no question. B can repeat it; this is in Limits, Availability. |
| The pending kit can be used again after the selection changes | Decisions 6.3 and 7: the two sets are fixed before the kit is shown, a kit belongs to one pending removal, and a device that joins later gets no grant. |
| The size budget does not fit one CloudKit record | No chain and no per-epoch list. A grant is one small record for each device; the key record keeps its size. |

## Findings of the reviews of versions 1 to 3

Version 4 has no chain, so the findings about chain rules (join entries, manifest validity, the
head, pruning, the kit check, kit generations) have no object. The findings that still apply:

| Finding | Answer in version 4 |
| --- | --- |
| v1 B1 B undoes its removal | No removal record exists. B can change the key record; decision 8 repairs it, and no device moves. |
| v1 B2 The old kit still joins | Decision 1: the old kit opens no key record of the new copy. An old copy that B put back is in Limits. |
| v1 B3 Grants before removals | Decisions 2 and 5: a grant has no effect without the kit code. |
| v1 B4 Epoch injected under the old kit | Decision 1: the new copy holds no key under the old kit, and its devices accept none. |
| v1 B5 Concurrent rotations | Decisions 7 and 9. |
| v1 M2 Unpublished key in use | Decision 6: the pending key seals only records of the new zone; A uses it for sync after step 6. |
| v2 M3, v3 M4 Devices that B added | Decisions 4 and 6.2; Limits. |
| v3 M3 B can still forge records | Decision 1: not in the new copy. Limits for a device that did not confirm. |
| v3 M5 Join spam voids every removal | Decision 6.3: a join after the list was shown changes no set and stops no removal. |
| v3 M9 Two removals at once | Decisions 7 and 9. |
| v2 M6, Limits of 3.1: shared books give no confidentiality | Decision 12: a removal ends sharing, and new invitations have new secrets. |

Why this is not version 1 again: version 1 changed the key and the kit in the same copy and let
each device follow what it read in iCloud. Version 4 lets a device follow only the person.

## Status

Fresh independent review of version 4 (2026-12-04, static review, no tests): **not ready**. The
reviewer did not read `NativeSyncEngine+Devices.swift`, `NativeSyncEngine+Download.swift`,
`NativeSyncState.swift`, `CryptoKitSyncCrypto.swift`, `NativeSyncCopyDeletion.swift`, or
`security-and-recovery.md`. The design text above is the reviewed text; no finding is fixed in it.

The reviewer accepts candidate 5 as a sound anchor for a move of a device to another copy. It
finds that three rules still follow what iCloud holds: a device that stays in its copy (B2), the
write-back of decision 8 (M3), and the `allKeys` save of decision 9 (M4).

| Finding | Content | Fix that the reviewer proposes |
| --- | --- | --- |
| B1 Old epoch keys stay (confidence high) | In a book that had a member removal, the Keychain keeps the epoch keys of the old copy: `NativeSyncKeychain.save` writes only the key and the kit, `keyRing()` merges the old epochs, and `upload` seals under the highest epoch (`NativeSyncEngine.swift:200-203`, `:255`). So A, a device that moves, and a device that joins seal new records under a key that B holds, and accept B's records. This breaks goals 1 and 3 and decision 1. | Each entry into a copy replaces the whole key set. Add a test with a book that had a member removal. |
| B2 The stop does not hold (high) | After C reads the new key record, B writes the old key record back with the phase `preparing`. `keyRecord()` makes the zone of a `preparing` entry again (`CloudKitSyncTransport.swift:52-53`, `:95-96`), `requireCurrentKey` compares only the key, and C syncs in the old copy with no question. | The stop stays until the person answers. A device makes a zone only for a key record that it wrote. |
| M3 Write-back loop (medium) | With two removals in sequence and a device that is behind, B puts key record 1 back, A writes 2 back, C writes 3 back, without end and without a question. Between the writes, a device of copy 2 syncs under a key that a later removed device holds. | An automatic write-back only when the device read no other copy since it entered its own; if not, stop and ask. |
| M4 `allKeys` overwrites a completed removal (medium) | B makes C's 3 conditional saves fail; C then saves with `allKeys` at the time at which A's removal of B is complete. C's grants go to C's list, which holds B. | No automatic `allKeys`. After 3 failures the person decides. |
| M5 The list controls are weak (high) | 4 characters of the sync ID are 16 to 20 bits, which B finds by trial in seconds. B deletes C's device record and writes one with the same name and the same characters; no equal name is marked. The list does not show a device record that disappeared. | Show 12 or more characters and ask the person to compare them. List and mark a device record that disappeared. |
| M6 The content of the new copy is not specified (medium) | Decision 6.5 says "its commands". It does not name the commands of other devices, held commands, the related records, or records that A cannot open. A command that another device uploads between steps 1 and 6 is lost with the old zone when that device does not move. That a device detects a deleted record in the new zone is not confirmed. | Name each record type; download the old zone again before step 6; state the time window in Limits. |
| M7 A missing or retired key record (medium) | B deletes the key record or sets the phase `retired`. The devices show the removed-copy state of today, with no write-back and no question, and the next visible step is Turn on, which makes a copy with no grants. | Decision 8 also covers "no active key record". |
| m8 Key separation (high) | The raw kit bytes are an AES key for the owner part of an invitation, and the kit seals the epochs of the share directory (`NativeSharingService+Keys.swift:30`, `:91-93`, `:120`). Decision 13 says "as today". | List these uses or move them to HKDF labels. |
| m9 Kit code attempts (low) | The device has no limit for wrong kit codes. | For example 10 attempts, then the whole kit. |

Other notes of the review: the design depends on two CloudKit behaviors that the facts table does
not list (an upload into a deleted zone fails; a zone change fetch reports a deleted record). The
requirement uses "a member cannot write the key record" as a SHALL while Apple does not state it,
so task 2.4 must pass before task 3.2. The delta has no scenario for the stop that stays, the
replacement of the epoch keys, the list of devices that did not confirm, another key record during
a pending removal, the kit code in "Show recovery kit", or an attempt limit; the confirmation
scenario does not name the Apple Account step; the old result "counts one unreadable record" for
another account is gone without a note.

The reviewer's reason for the verdict: the fixes for B1 and B2 are local, but the fixes for B2, M3,
and M4 change how a device reacts to the key record in iCloud (decisions 8 and 9), so the changed
design needs one more review. Task 1 does not start.
