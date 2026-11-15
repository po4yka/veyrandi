# Design (version 2.1)

Version 1 failed a security review on 2026-11-15: a removed device B could undo its removal,
rejoin with the old kit, forge a grant before the removal arrived, inject an epoch under the
old kit, or be granted again by a concurrent rotation. Version 2 replaces the removal record
and the trust-on-first-use pins with one signed, hash-chained rotation chain. The table at the
end maps each review finding to the decision that answers it. Version 2.1 applies the second
review of 2026-11-15 (verdict: implement after the listed fixes); the second table maps those.

## Context

- A book has key epochs. Epoch 1 is in the key record, sealed under the recovery kit; later
  epochs are in the share directory (`NativeShareDirectory.epochs`), also sealed under the kit.
  Envelopes name their epoch; the engine seals new records under the newest epoch it holds.
- Every device of the person holds the book keys and the kit in the device-only Keychain.
- All devices of a person use one Apple account. iCloud cannot tell them apart, and a removed
  device keeps read and write access to the zone.
- The directory is one CloudKit record in the owner's private zone, saved with
  `ifServerRecordUnchanged`; a personal book can use it (`CloudKitSharingAuthority`, zone owner
  nil). `NativeSharingService` reads it before each download (`prepareSync`).
- The sync state uses the ledger device ID as its device ID, so the ID does not change when a
  device turns sync on again or joins again.

## Goals / Non-Goals

**Goals:**

- After device A removes device B and another device C has read the rotation, B cannot open any
  record that C or A seals afterwards, even if B keeps its keys and the old kit and writes any
  record that it wants.
- A, C, and the person's other devices keep syncing without input.
- A device that joins later with the new kit opens the whole book; the old kit opens nothing.
- B cannot cancel its removal, and cannot join again with the old kit.

**Non-Goals:** see Limits.

## Decisions

1. **Sync device ID.** Each turn-on and each join creates a random sync device ID. The ledger
   device ID stays the author of commands; the sync device ID names the device in the zone, in
   grants, and in the chain. A device that comes back after a removal gets a new sync ID.
2. **Device keys.** Each sync device ID has an X25519 key pair (`Curve25519.KeyAgreement`) for
   grants and an Ed25519 key pair (`Curve25519.Signing`) for the chain and its device record. Both
   private keys stay in the device-only Keychain (`AfterFirstUnlockThisDeviceOnly`, not
   synchronizable) and leave with the book key.
3. **Rotation chain.** The directory holds `chain`: an ordered list of manifests. A manifest has
   the book, its epoch, the kind (`genesis`, `device removal`, or `member removal`), the SHA-256
   hash of the previous manifest, a key commitment (SHA-256 of a fixed label and the epoch key),
   the roster (each authorized sync device ID with its two public keys), the revoked set
   (cumulative), the signer's sync ID, the signer's join entry when the signer is not in the
   previous roster (decision 4), an Ed25519 signature of the signer over all of these, and a kit
   check: HMAC-SHA256 over the signed bytes under the kit-check key of the epoch's kit
   (decision 12). The manifests are not encrypted; they hold device IDs and public keys only.
   Every byte that a signature, HMAC, or HPKE info covers uses one canonical encoding: fixed
   field order, a length prefix for each field, and a version label.
4. **Joins.** A device that joins with the kit adds a join entry to the directory: its sync ID,
   its two public keys, the book, the head epoch and hash, and an HMAC under the join key of the
   head epoch's kit over all of these. A join entry is valid only for the epoch and hash that it
   names, and only under the kit of that epoch. Until the next rotation, other devices treat a
   valid join entry as a member of the head roster.
   - A **device removal** never adds join entries: it drops every pending join entry, and those
     devices join again with the new kit. A **member removal** keeps the kit and moves the valid
     join entries into its roster.
   - The device list shows every roster member and every valid join entry, so the person sees
     and can remove each one.
5. **Verifying the chain.** Each device stores the hash and epoch of the newest manifest that it
   accepted (its head). It accepts a directory chain only when the chain holds its head; a chain
   that leaves out the head, changes it, forks after it, or is missing while this device holds a
   head is not applied and counts as one damaged record. A new manifest is valid when: its epoch is
   the previous epoch plus one; its previous hash matches; its signer is in the previous roster, or
   the manifest embeds the signer's join entry and that entry names the previous epoch and hash;
   its signer is not in its own revoked set; its revoked set contains the previous one; its
   signature verifies with the signer's public key from the roster or the embedded entry. A
   verifier that holds the previous kit also checks the embedded entry's HMAC; a joining verifier
   relies on the hash chain from its anchor (decision 11). The epoch number is never taken from
   anywhere else; a chain longer than 256 manifests is refused (decision 13).
6. **Accepting an epoch key.** A device uses a key for epoch e only when a valid manifest of
   epoch e exists in its accepted chain and the key matches that manifest's commitment. A key can
   come from this device's grant (decision 8) or from a directory epoch record sealed under the
   current kit. Key and epoch records seal the epoch number into their authenticated data, so a
   record cannot move to another epoch.
7. **Revocation.** The revoked set of the newest accepted manifest decides. A device that finds
   its own sync ID revoked stops sync, deletes its book keys, kit, and device keys, and keeps its
   records. The removal record format is retired. Only roster devices sign manifests, so a removal
   by another account of a shared book cannot be valid and counts as one damaged record.
8. **Grants.** A device removal of epoch n+1 writes, for each roster device except the signer, a
   grant with the epoch number and the new kit. It is sealed with HPKE in authentication mode
   (`HPKE.Ciphersuite.Curve25519_SHA256_AES_GCM_256`) to the recipient's X25519 key from the
   roster, authenticated by the signer's X25519 key from the roster or the embedded join entry,
   never from the grant record. The HPKE info binds the book, the epoch, the recipient, and the
   manifest hash. The grant stores the encapsulated key. The recipient opens it, checks the kit
   check of manifest n+1 with the kit, then opens every directory epoch with the kit and checks
   each commitment. A grant for an epoch lower than the head, or for another manifest hash, is not
   applied. (The HPKE sender check and the kit check overlap on purpose.) The directory keeps only
   the grants of the head epoch.
9. **Device removal.** A removes B:
   1. Create the new epoch key and the new kit. Save them as a pending rotation, outside the
      epoch key ring, in the Keychain, with B's sync ID. Sync never seals under a pending key.
   2. Show the new kit and ask the person to confirm its last 6 characters, as at turn-on. Until
      the person confirms, nothing is written to iCloud, and Remove device can be cancelled.
   3. Read the directory and bring this device to the newest valid head first (decisions 5 and 8),
      so a rotation that another device won is accepted before this one is built.
   4. Build manifest n+1: roster = roster(n) minus B; revoked = revoked(n) plus B; drop every
      join entry. Seal every epoch 1 to n+1 under the new kit. Seal the owner part of every member
      grant again under the owner key of the new kit (decision 12), and add epoch n+1 to every
      member grant. Write the grants. Save the directory with `ifServerRecordUnchanged`.
   5. On `directoryChanged`, go back to step 3 with the same pending key and kit.
   6. On success, move the pending key into the ring as epoch n+1, replace the stored kit, store
      the new head, clear the pending rotation, and replace the key record so that epoch 1 is
      sealed under the new kit (a new transport call). A failure of the key record write is
      retried at the next sync; the directory already holds epoch 1 under the new kit.
   - **Resume.** At each sync and at Remove device, a device with a pending rotation first reads
     the directory. If the head is signed by this device and its commitment matches the pending
     key, the commit succeeded before an interruption: go to step 6. Otherwise go to step 3.
   - While a rotation is pending, "Show recovery kit" shows the pending kit with the note that it
     is the new one; after the commit it shows the new kit. The replaced kit is never shown.
10. **Member removal.** The existing sharing rotation (`NativeSharingService.rotate`) becomes a
    chain manifest of kind `member removal`: it keeps the kit, adds epoch n+1 sealed under the kit
    and to each remaining member grant, keeps the roster plus valid join entries, and is signed
    like any manifest. The owner's other devices open the new epoch with the kit and check the
    commitment; they need no grant.
11. **Enable and join.**
    - Enable writes the key record and then the first manifest (epoch 1, kind `genesis`,
      roster: this device). No device uploads to a book with a key record and no chain; the
      enabling device writes a missing genesis at its next sync, and only it may write one.
    - Join opens epoch 1 from the key record, or from the directory when the key record does not
      open with the kit. It takes the newest manifest whose kit check verifies with its kit as the
      anchor, and checks every earlier manifest by hash and signature. Join fails unless the
      anchor is the last manifest of the chain: a kit that is older than the head cannot join.
    - The kit shows the epoch that it belongs to ("Kit for key 3"), so the person can tell an
      old kit from the current one.
12. **Key separation.** HKDF-SHA256 derives every key from a kit with its own info label: the
    epoch record seal, the kit check, the join HMAC, and the owner part of member grants (which
    today uses the raw kit bytes as an AES key). No key is used for two purposes.
13. **Size.** The directory is one CloudKit record (about 1 MB). Grants and join entries exist
    for the head only. The chain is refused above 256 manifests; a removal beyond that tells the
    person to start a new book.
14. **Device records and the device list.** A device record is signed with its device's Ed25519
    key from the roster or a valid join entry; an unsigned record or one with a bad signature is
    ignored. The device list and the Remove device target come from the roster and the join
    entries; a device record adds only the name and the last sync time.
15. **Waiting for a key.** When the accepted chain names an epoch whose key this device does not
    hold, the device uploads nothing and shows that it waits for the new key; its commands stay
    local. A fetched envelope with a higher epoch than the head does not stop uploads: the device
    reads the directory again and counts the envelope as damaged until the chain explains it.
16. **CloudKit concurrency.** `ifServerRecordUnchanged` serializes honest devices only; it is not
    access control, because B can save with another policy or delete and create again.

## Limits

- **An active attacker at the moment of removal.** B has the same powers as any device until a
  rotation that revokes it is accepted. B can race: rotate first and revoke A, or overwrite the
  directory before C reads A's rotation, so C follows B's chain. The book then splits; A sees its
  manifest missing and reports it. This design protects against a removed device that is lost,
  sold, or retired, and against a hostile one after the other devices have read the rotation; it
  does not win a race against a hostile device that acts first.
- **Hiding, freezing, and denial of service.** B can delete or roll back zone records, delete a
  device's grant, or wipe the chain. A device that already holds a newer head rejects a rollback;
  a device that never saw the rotation keeps sealing under epoch n until it sees it, and B can read
  those records. A deleted grant leaves that device waiting for the new key until the person
  enters the new kit on it. A wiped chain stops new joins and counts as damage. An editor of a
  shared book on another account can do the same to the directory. The removal confirmation asks
  the person to open the app on the other devices.
- **A join with an old kit against a rollback.** B holds epochs 1 to n and kit n, so B can serve a
  rolled-back key record and chain. A new device that joins with the old kit n then accepts that
  chain and seals under keys that B holds. Decision 11 rejects an old kit only when the served
  chain is the real one. The kit's epoch label lets the person notice.
- **Earlier records.** B keeps every record sealed under epochs 1 to n.
- **Shared books.** B could open the owner parts of the member grants with the old kit before the
  removal and learn each link secret. With a secret, B opens every new epoch in that member's
  grant, and B can write member grants with keys that B chooses, so members may seal under keys
  that B knows until member grants move to public keys. A removal in a shared book therefore gives
  no confidentiality against B. The confirmation says so in a shared book.
- **Members' own devices.** A member of a shared book has no owner kit; removing a member's device
  stays cooperative, as before.
- **Metadata.** iCloud sees the chain (device IDs, public keys, epochs, timing), record counts,
  sizes, and the cleartext headers.

## First review (version 1) and answers

| Finding | Answer |
| --- | --- |
| B1 B undoes its removal | Decision 7: revocation is in the signed chain; the revoked set only grows; removal records are retired. |
| B2 The old kit still joins | Decisions 9.6 and 11; a rolled-back chain is in Limits. |
| B3 Grants before removals | Decisions 5 and 8: a grant applies only with its valid manifest, which carries the revoked set. |
| B4 Epoch injected under the old kit | Decision 6: a key needs a valid manifest and a matching commitment. |
| B5 Concurrent rotations | Decisions 9.3 and 9.5: a rotation first accepts the winner, then builds on its head and revoked set. |
| M1 Deleted grants, rollback, replay | Decisions 5, 8, and 15; the remaining exposure is in Limits. |
| M2 Unpublished key in the ring | Decision 9.1: the pending key stays outside the ring until the commit. |
| M3 Device IDs do not change | Decision 1. |
| M4 Grants and offline devices | Decision 8: the grant carries the kit; the device opens every epoch with it. |
| M5 Incomplete limits | Limits. |
| m1 Epoch not authenticated | Decision 6. |
| m2 Epoch overflow | Decisions 5 and 13. |
| m3 Pins after grants | Decisions 5 and 14: keys come from the chain, not from device records. |
| m4 HPKE scope | Decisions 3 and 8. |
| m5 Code fit | Context, decisions 9.6 and 11. |

## Second review (version 2) and answers

| Finding | Answer |
| --- | --- |
| B1 Planted join entries | Decision 4: a device removal drops every join entry; the device list shows join entries. |
| B2 Member rotation and owner parts | Decisions 9.4 and 10: every rotation is a manifest; owner parts are sealed again; member grants get the new epoch. |
| M1 Upload freeze by one envelope | Decision 15; Limits. |
| M2 Crash before the key moves into the ring | Decision 9, Resume; the kit is confirmed before the commit (9.2). |
| M3 Device record picks the removal target | Decision 14. |
| M4 Manifest signed by a join entry | Decisions 3 and 5: the manifest embeds the entry. |
| M5 Old kit and a rolled-back chain | Decision 11 (anchor must be the last manifest, kit epoch label); Limits. |
| M6 Member devices and chosen keys | Limits, Shared books. |
| m1 HMAC input and key separation | Decisions 3, 4, and 12. |
| m2 HPKE sender key and info encoding | Decisions 3 and 8. |
| m3 Genesis and a missing chain | Decisions 5 and 11. |
| m4 Concurrency is not access control; key record API | Decision 16; decision 9.6 names the new transport call. |
| m5 Directory size | Decision 13. |
| m6 Cleartext manifests | No change: no secret is in a manifest. |
| m7 Editor wipes the chain | Limits, Hiding. |
