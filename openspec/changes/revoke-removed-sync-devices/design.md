# Design (version 3.1)

Version 1 failed a security review on 2026-11-15. Version 2 replaced the removal record with a
signed, hash-chained rotation chain; checks of versions 2.1 and 2.2 found holes in its join
entries. Version 3 made each join a manifest and let the person choose every device that loses
access. A fresh review of version 3 (verdict: ready after the listed fixes) led to version 3.1.
The tables at the end map each finding to its answer.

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
- Today the engine seals under the highest epoch key it holds (`NativeSyncEngine.swift:205`), and
  key records authenticate only the space ID (`CryptoKitSyncCrypto.swift:24`). `NativeShareDirectory`
  holds epochs from 2 on (`NativeSharingModels.swift:100`). Decisions 6 and 11 change all three
  directly, with no migration.

## Goals / Non-Goals

**Goals:**

- After the person removes device B, and every device that the person selects with it, and
  another device C has read that removal, B cannot open any record that A or C seals afterwards,
  even if B keeps its keys and the old kit and writes any record that it wants.
- A, C, and the person's other devices that read the removal keep syncing without input.
- A device that joins later with the new kit opens the whole book.
- B cannot cancel its removal, and cannot join with the old kit against the real chain.

**Non-Goals:**

- Integrity against B: B can still write records under epochs that it holds (Limits). Authored,
  signed envelopes are a follow-up change.
- Everything else in Limits.

## Decisions

1. **Sync device ID.** Each turn-on and each join creates a random sync device ID. The ledger
   device ID stays the author of commands; the sync device ID names the device in the zone, in
   grants, and in the chain. A device that comes back after a removal gets a new sync ID. Settings
   shows this device's sync ID end (last 4 characters), so the person can match it in a list.
2. **Device keys.** Each sync device ID has an X25519 key pair (`Curve25519.KeyAgreement`) for
   grants and an Ed25519 key pair (`Curve25519.Signing`) for manifests and device records. Both
   private keys stay in the device-only Keychain (`AfterFirstUnlockThisDeviceOnly`, not
   synchronizable) and leave with the book key.
3. **Manifests.** The directory holds `chain`, an ordered list of manifests. Every manifest is
   complete in itself: the book; its position (`seq`, one more than the previous, at most
   1,000,000); its kind (`genesis`, `join`, `device removal`, `member removal`); the hash of the
   previous manifest; the key epoch; the kit generation (it changes only at a device removal); the
   key commitment of every epoch from 1 to the current one (SHA-256 over a fixed label, the book,
   the epoch number, and the epoch key); the roster after this manifest (each sync device ID with
   its two public keys and the `seq` at which it joined); the revoked set (cumulative); the
   signer's sync ID; an Ed25519 signature of the signer over all of these; and a kit check
   (HMAC-SHA256 over the signed bytes under the kit-check key of the current kit generation,
   decision 12). The manifest hash is SHA-256 over the canonical bytes of the whole manifest, the
   signature and the kit check included. Every byte that a signature, HMAC, hash, or HPKE info
   covers uses one canonical encoding: fixed field order, a length prefix for each field, and a
   version label. Manifests are not encrypted; they hold device IDs, public keys, and commitments.
4. **Rules for each kind.** A manifest is valid on top of the accepted previous manifest when its
   `seq`, previous hash, and book match; its signature verifies with the signer's key from the
   roster that the rule names; its signer is not revoked; its revoked set contains the previous
   one; its commitments extend the previous ones unchanged; every roster entry that it keeps is
   byte-equal to the previous entry (same ID, keys, and join `seq`); no two roster entries share a
   public key; it fits the size limits (decision 13); its kit check verifies (decision 5); and its
   kind's rule holds:
   - `genesis`: `seq` 1, epoch 1, kit generation 1, roster = the signer, empty revoked set.
   - `join`: the epoch, the kit generation, and the revoked set stay; roster = previous roster plus
     the signer, whose join `seq` is this manifest's `seq`, who is not in the previous roster or the
     revoked set, and whose keys are taken from this manifest. A join changes no key.
   - `device removal`: the signer is in the previous roster; the epoch and the kit generation are
     one more; the person's chosen set R is not empty, is part of the previous roster, and does not
     hold the signer; revoked = previous revoked plus R; roster = previous roster minus R.
   - `member removal`: the signer is in the previous roster; the epoch is one more; the kit
     generation, the roster, and the revoked set stay; it names the member grants that it removes.
   "Not in the revoked set" is checked against the cumulative revoked set that every manifest
   carries, so it holds on a pruned chain too.
5. **Accepting the chain.** Each device keeps its accepted tail: the full manifests from the
   oldest one that it still needs (decision 13) to its head, in its local sync store.
   - It applies the longest valid run of manifests that starts right after its head, either inside
     a chain that holds the head or in a chain whose first manifest names the head as its previous
     manifest. Anything after the first invalid manifest is not applied and counts as one damaged
     record.
   - It does not move its head past a manifest whose kit check it cannot verify because it does
     not hold that kit generation yet; that part waits until a grant or the person brings the kit.
   - When the directory chain is missing, shorter than its tail, or forks at or below its head, the
     device writes its accepted tail back, followed by any valid run that it can add, and counts
     one damaged record. Honest devices therefore repair a rollback, a prune, or a wipe.
   - When the directory chain does not hold the head and does not start right after it, and its
     newest manifest has a higher `seq` than the head, the device stops uploads, shows that it
     needs the current kit, and joins again when the person enters it.
6. **Accepting an epoch key.** A device uses a key for epoch e only when its accepted head names
   epoch e or later and the key matches the commitment for e. A key comes from this device's grant
   (decision 8) or from a directory epoch record sealed under the current kit generation. Key and
   epoch records seal the book and the epoch number into their authenticated data. The engine
   seals new records under the epoch of the accepted head, never under a higher key that it holds.
7. **Revocation.** A device that finds its own sync ID in the revoked set of its accepted head stops
   sync, deletes its book keys, kit, and device keys, and keeps its records. The removal record
   format is retired. Only roster devices sign, so a removal by another account of a shared book
   counts as one damaged record.
8. **Grants.** A device removal writes, for each device of the new roster except the signer, a
   grant with the new epoch, the kit generation, and the new kit, sealed with HPKE in
   authentication mode (`HPKE.Ciphersuite.Curve25519_SHA256_AES_GCM_256`) to the recipient's X25519
   key from the new roster and authenticated by the signer's X25519 key from the previous roster,
   never from the grant record. The HPKE info binds the book, the epoch, the recipient, and the
   manifest hash; the grant stores the encapsulated key. The recipient opens it, checks the
   manifest's kit check with the kit, then opens every directory epoch with the kit and checks each
   commitment. A grant for another manifest hash is not applied, and a grant never moves a head to
   a chain that the device has not validated from its own tail. The directory keeps the grants of
   the newest device removal until the next device removal. A device that joined after that
   removal holds the kit already.
9. **Device removal.** The person removes a device on A:
   1. A shows every other roster device: name, join date and `seq`, and the last 4 characters of
      its sync ID; two devices with the same name are marked. The tapped device is selected. The
      person can select more, select every device that joined after a chosen device, or select all
      but this one. The screen asks to select every device that the person does not recognize.
   2. A creates the new epoch key and the new kit and saves them as a pending removal, outside the
      epoch key ring, in the Keychain, with the selected set. Sync never seals under a pending key.
   3. A shows the new kit, labeled "valid once the removal finishes", and asks the person to
      confirm its last 6 characters. Until then nothing is written to iCloud and the removal can be
      cancelled.
   4. A reads the directory and accepts the newest valid head (decisions 5 and 8). Selected devices
      that are already revoked leave the set; if none is left, the pending removal ends. If a
      concurrent removal revoked A itself, A stops sync (decision 7) and tells the person that the
      removal of the selected devices is not done. Devices that joined since step 1 are added to
      the selection screen, preselected, and the person confirms the set again.
   5. A builds the manifest on the accepted head (decision 4). It seals every epoch, epoch 1
      included, under the new kit, seals the owner part of every member grant again under the owner
      key of the new kit (decision 12), adds the new epoch to every member grant, writes the grants,
      and prunes (decision 13). Before the first save it stores the exact manifest bytes and grant
      records in the pending removal. It saves the directory with `ifServerRecordUnchanged`; on
      `directoryChanged` it goes to step 4.
   6. On success, A moves the pending key into the ring, replaces the stored kit, stores the new
      head, ends the pending removal, and, if no later device removal exists, replaces the key
      record so that epoch 1 is sealed under the new kit (a new transport call). A failed key record
      write is retried at the next sync, and only under the kit of the newest accepted removal.
   - **Resume.** At each sync, a device with a pending removal reads the directory first. If its
     stored manifest is in the accepted chain, the save succeeded before an interruption: finish
     step 6 for it, then accept the later manifests. If a save was attempted and the manifest is not
     in the chain, save the same stored bytes again when the chain still ends at the manifest that
     it built on; otherwise the pending kit is void (a device may have read it before a rollback),
     A keeps an unfinished removal task, and the person confirms a new kit. If no save was attempted,
     go to step 4 with the same pending key and kit: a kit that was never written is still secret.
   - "Show recovery kit" shows the pending kit with its label while a removal is pending, the new
     kit after it, and never a replaced or void kit. A void kit is shown as "not the current kit";
     the screen does not claim that it opens nothing.
10. **Member removal.** `NativeSharingService.rotate` writes a `member removal` manifest: it adds the
    new epoch sealed under the kit and to each remaining member grant. The owner's devices open the
    new epoch with the kit and check the commitment; they need no grant.
11. **Enable and join.**
    - Enable saves an "enable pending" mark in the Keychain with the book key, writes the key
      record, then the `genesis` manifest, and clears the mark. A device writes a missing genesis
      only while its own mark is set and it holds no head. A device that holds no head does not
      upload to a book that has a key record and no chain. A device with a head follows decision 5.
    - Join opens epoch 1 from the key record or from the directory, validates every manifest that
      the directory holds against decision 4 from the oldest one, and anchors on the newest valid
      manifest whose kit check verifies with its kit. Join fails when that anchor is not the last
      manifest of the chain. It then opens every epoch with the kit, checks the anchor's
      commitments, and appends its own `join` manifest.
    - The kit shows its kit generation ("Kit 3"), so the person can tell an old kit from the
      current one.
12. **Key separation.** HKDF-SHA256 derives every key from a kit with its own info label: the epoch
    record seal, the kit check, and the owner part of member grants (which today uses the raw kit
    bytes as an AES key). No key has two uses.
13. **Size.** The directory is one CloudKit record (about 1 MB).
    - Validity limits: at most 64 roster entries, at most 32 KB for one manifest, and at most
      900 KB for the chain in the directory. A manifest or chain over a limit is invalid.
    - Every manifest is complete in itself, so the chain can be pruned to its tail. A device removal
      keeps the last two device removals and every manifest after them; when that does not fit, it
      keeps only itself. A join or member removal that would exceed a limit is refused; a device
      removal is never refused for size.
    - A device keeps its accepted tail from the last two device removals on.
14. **Device records and the device list.** A device record is signed with its device's Ed25519 key
    from the roster, over the book, the sync ID, the account digest, the share participant, the head
    `seq`, a counter that only grows (kept in the Keychain), the name, and the last sync time. An
    unsigned record, a bad signature, or a lower counter is ignored. The device list and the removal
    choice come from the roster; a device record adds only the name and the last sync time. When a
    `join` manifest is accepted, every roster device shows a notice: the name, the last 4 characters
    of the sync ID, and the date.
15. **Waiting for a key.** When the accepted head names an epoch whose key this device does not
    hold, the device uploads nothing and shows that it waits for the new key; its commands stay
    local. A fetched envelope with a higher epoch than the head does not stop uploads: the device
    reads the directory again and counts the envelope as damaged until the chain explains it.
16. **CloudKit concurrency.** `ifServerRecordUnchanged` serializes honest devices only; it is not
    access control, because B can save with another policy or delete and create again.

## Limits

- **Integrity.** Envelopes are sealed with the epoch key and carry no author signature. B can still
  write new or changed records under any epoch that it holds, and the other devices accept them,
  both for history and because a device that has not caught up seals under the old epoch. A removal
  protects what B can read, not what B can write. The removal confirmation says so. Signed envelopes
  with authors are a follow-up change.
- **A device that was hostile while authorized.** Until a removal revokes it, B has the powers of any
  device. It can add devices of its own with `join` manifests; they appear in the list with their
  join date and in a notice on every device, but the list cannot tell which device added them. It can
  race a removal: rotate first, or overwrite the directory before the other devices read the removal.
  This design protects against a lost, sold, or retired device, and against a hostile one after the
  other devices read a removal that revokes all of its devices.
- **Hiding, freezing, and denial of service.** B can delete or roll back zone records, delete a
  device's grant, or prune or wipe the chain; an honest device that holds a newer tail writes it back
  (decision 5). A device that has not read the removal yet keeps sealing under the old epoch until it
  does, and B can read those records. A deleted grant leaves that device waiting until the person
  enters the new kit. An editor of a shared book on another account can do the same to the directory.
  The removal confirmation asks the person to open the app on the other devices.
- **A device offline across two removals.** After normal pruning its head is gone, so it needs the
  person to enter the current kit. This is ordinary behavior, not an attack.
- **A join with an old kit against a rolled-back or fabricated chain.** B holds the old kit and keys,
  so B can serve a rolled-back or invented key record and chain that the old kit opens, with any epoch
  numbers. A new device that joins with the old kit then seals under keys that B holds. The kit
  generation label helps, but B can fake it under the old kit. With the current kit, B can also drop
  recent joins and member removals before a new device joins; that device then anchors on an older
  manifest, and after a dropped member removal it seals under an epoch that the removed member holds,
  until an honest device repairs the chain (decision 5).
- **Earlier records.** B keeps every record sealed under epochs before the removal. A device that was
  revoked by a later removal reads every epoch up to that removal.
- **Shared books.** B could open the owner parts of the member grants with the old kit before the
  removal and learn each link secret. With a secret, B opens every new epoch in that member's grant
  and can write member grants with keys that B chooses, so members may seal under keys that B knows
  until member grants move to public keys. A removal in a shared book gives no confidentiality
  against B; the confirmation says so in a shared book.
- **Members' own devices.** A member of a shared book has no owner kit; removing a member's device
  stays cooperative, as before.
- **Metadata.** iCloud sees the chain (device IDs, public keys, commitments, epochs, timing), record
  counts, sizes, and the cleartext headers.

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

## Follow-up check (version 2.1) and answers

| Finding | Answer |
| --- | --- |
| N1 Resume reuses a pending kit | Decision 9.3 and Resume: search the whole chain; discard a pending rotation when the head moved; end it when B is already revoked. |
| N2 Grants deleted at a member removal | Decision 8: keep the grants of the newest device removal; a member removal does not touch them. |
| N3a Member removal adds join entries | Decision 4: no rotation adds join entries except the signer; entries lapse and are written again. |
| N3b No-op manifests block revocation | Decisions 10 and 13: member removals name real grants and are capped per checkpoint; a device removal is a checkpoint and is never refused. |
| N4 A remover that joined drops itself | Decision 9.4: roster(n+1) = roster(n) minus B plus the signer. |
| N5 A missing chain freezes uploads | Decision 11: the no-chain rule applies only to a device without a head. |
| N6 Device names, record replay, pending joiners, pending kit label | Decisions 4, 9.2, and 14; Limits. |

## Final check (version 2.2) and answers

| Finding | Answer |
| --- | --- |
| P1 A join entry signs a removal | Decision 4: join entries are gone; a removal's signer must be in the previous roster; a hostile device's own devices are visible (Limits). |
| P2 A device that joined is never promoted | Decisions 4 and 11: a join is a manifest that adds the device to the roster. |
| P3 A pruned head keeps sealing | Decision 5: a pruned or wiped head with a newer chain stops uploads; Limits. |
| P4 A discarded removal is invisible | Decision 9.4: an unfinished removal task, a void kit shown as void, and access kept until it is finished. |
| P5 Device record fields and counter | Decision 14. |
| P6 No-op manifests and the cap | Decisions 3 and 13: every manifest is complete, so pruning needs no checkpoint and no member cap; filling the directory is in Limits. |

## Fresh review (version 3) and answers

| Finding | Answer |
| --- | --- |
| B1 A wiped chain brings back a genesis | Decision 11: only a device with its own "enable pending" mark and no head writes a genesis; decision 5 repairs a wipe. |
| B2 One invalid manifest freezes the devices behind it | Decision 5: the longest valid run is applied; the rest is one damaged record. |
| M1 Rollbacks cannot be repaired | Decision 5: devices keep their accepted tail and write it back; a chain may start right after the head. |
| M2 Resume re-signs and forks | Decisions 3 and 9 Resume: the hash covers the whole manifest; the stored bytes are saved again. |
| M3 B can still forge records | Non-Goals and Limits, Integrity; signed envelopes are a follow-up. |
| M4 "Devices that B added" cannot be checked | Goals reworded; decisions 1, 9.1, and 14 (sync ID end, duplicate names, select after a device, join notices); Limits. |
| M5 Join spam voids every removal | Decision 9.4 and Resume: the pending kit stays when no save was attempted; new joiners are preselected. |
| M6 A removal can exceed 1 MB | Decision 13: validity limits; a removal keeps only itself when needed; bulk selection in 9.1. |
| M7 Kit check without the kit | Decision 5: the head does not move past an unverifiable kit check. |
| M8 Join checks only the newest manifest | Decision 11: validate every held manifest; Limits names fabricated chains and dropped recent manifests. |
| M9 Two removals at once | Decision 9.4 and the spec: the second removal builds on the first; D keeps access until it finishes. |
| m1 Roster entries and keys | Decision 4. |
| m2 Kit generation | Decisions 3, 4, and 11. |
| m3 Key record under an old kit | Decision 9.6. |
| m4 Partly revoked set; remover revoked | Decision 9.4. |
| m5 Offline across two removals; no grant re-anchoring; `seq` bound | Limits; decisions 3 and 8. |
| m6 Epoch 1 in the directory | Decision 9.5. |
| m7 Commitments bind book and epoch | Decision 3. |
| m8 A void kit may still be real | Decision 9, "Show recovery kit". |
| m9 Code fit | Context; decision 6. |

## Status after the fresh review of version 3.1 (2026-11-15)

Verdict: not ready. The main finding is structural: CloudKit gives no trusted order, and a removed
device on the same account can always write a sibling manifest at the removal's position (a join,
or a removal of the honest devices). Without a fork-choice rule, devices that have not read the
removal can follow B's branch, and the directory can flip between branches. The review's other
findings: a deleted grant leaves a device sealing under the old epoch (a pending head is needed);
join cannot validate older kit generations from the oldest manifest; one forged high-`seq` manifest
freezes every device; the pending kit can be reused after the selection changes; the size budget
does not fit one CloudKit record (base64 JSON, per-epoch commitments, member grants). Each fix
changes a core acceptance rule, as in every earlier round.
