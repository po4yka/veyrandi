# Security, encryption, and recovery

Status: accepted product requirements. Personal iCloud sync of one book is
implemented with the construction below and tested with synthetic devices; it is
not observed on real devices or iCloud accounts yet. Shared books use the design
in "Selected shared-book design" below; fakes test it, and real CloudKit sharing
is not observed yet. Device removal uses the accepted design in "Device removal"
below; its implementation is in progress. Device authorization and shared-key
recovery remain proposed and unverified. Native
local delivery uses authenticated encrypted storage and device-only Keychain
keys. Portable encrypted backups use a separate user-held recovery code. While a
backup delivery job is pending, the device keeps that backup's recovery key in the
delivery store, encrypted with a device-only Keychain key, and removes it when the
job is retired (owner decision, 2026-11-02). These
local services do not grant cloud access or authorize a financial operation. The [product decisions](../product-decisions.md)
own the infrastructure decision; [storage and sync](storage-and-sync.md) owns
financial commitment and transport consistency.

## Required trust boundary

The app uses the device, iCloud, and approved direct user connections. It has no
operator backend, proxy, webhook receiver, remote plaintext index, or key escrow.
Personal and shared financial synchronization must use end-to-end encryption.
Only authorized devices and participants may decrypt financial contents. This
requirement does not claim to hide all metadata or protect an unlocked compromised
device. An authorized participant can retain or export data already received.

Encrypt sensitive record contents and attachments on the device before upload.
This includes amounts, currencies, dates, labels, notes, source account identities,
plans, classifications, analysis history, and private settings. Cloud records
contain ciphertext and the minimum opaque metadata required to deliver, assemble,
and reconcile it. Remote reports and search must not require plaintext indexes;
decrypt and build scoped indexes on authorized devices.

Do not equate ordinary CloudKit protection with this requirement. Apple ties
exclusive owner/participant access to encrypted CKRecord fields to Advanced Data
Protection. It also documents unencrypted reference fields and no queries on
encrypted fields. The proposed application encryption layer therefore cannot
depend on the user's Advanced Data Protection setting. [Encrypted field access](https://developer.apple.com/documentation/cloudkit/ckrecord/encryptedvalues),
[CloudKit field limits](https://developer.apple.com/documentation/cloudkit/encrypting-user-data).

Use maintained Apple security APIs such as CryptoKit and Keychain. CryptoKit
provides authenticated encryption and other primitives; choosing primitives does
not establish a correct multi-device or shared-key protocol. The implementation
must select a reviewed construction, document its threat model, and prove key
lifecycle and failure behavior before sync is enabled. Do not invent cryptographic
algorithms or claim protocol verification from a framework import.
[CryptoKit](https://developer.apple.com/documentation/cryptokit).

## Personal sync construction (implemented)

Scope: one person, one book, several devices on one Apple account. The book key
is 256 random bits (CryptoKit). Each accepted ledger command is one envelope:
AES-256-GCM with a random 96-bit nonce, and the header (format, book, command
identity, key epoch 1) as authenticated data. A changed header, ciphertext, or
key fails authentication; such a record is counted and never applied.

The recovery kit holds the book identity and 256 random bits. The book key is
sealed with AES-256-GCM under HKDF-SHA256(kit, random salt, book identity); the
sealed key and salt are the only key material in iCloud. The kit is shown once
with a confirmation of its last 6 characters and stays in the device-only
Keychain so the person can show it again. The book key and kit use
`kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` and never sync through iCloud
Keychain. A new device reads the book only with the kit; an Apple account alone
does not open it. Losing the kit and every enrolled device loses the cloud copy.

CloudKit sees: one zone per copy generation, record counts, sizes and timing, record names
(command identities), the key record, and the header fields. It does not see
amounts, dates, names, notes, or any other record content. Not in this
construction: shared books, attachments, and the per-person side stores
(Overview, purchase decisions, preferences). Device removal replaces the copy
with a new key and kit; "Device removal" below gives that design.

Device records, conflict choice, and background sync (2026-11-11): each device
that syncs writes one device record in the zone, sealed under the book key like
a command (format `veyrandi-sync-device-1`). It holds the model name, the last
sync time, the SHA-256 digest of the iCloud account identity, and, in a shared
book, the share participant. The list shows only the devices whose account
digest matches this device. The device record format and Remove device change
with the design in "Device removal" below: the removal record and its format
are retired, and a removal replaces the copy. A conflict choice applies the
rejected operations again as a new command against the current revisions; the book refuses them when they no
longer apply. Background sync uses a refresh task and silent pushes from separate
`CKDatabaseSubscription` registrations in the private and shared databases.
Low Power Mode skips both.

Automatic backup and file sync (2026-11-11): the nightly backup is the encrypted
backup format with a new code each time. The file and its code stay on this
device: the code is in the device-only Keychain (`AfterFirstUnlockThisDeviceOnly`,
not synchronizable). File sync writes the same format under one code to a folder
that the person picks; the provider gets ciphertext only. The person shows the
code once and enters it on the other device. A file that changed since this
device wrote it is never overwritten without an explicit Replace. When Automatic
backup is on, the nightly run also updates the file in the chosen folder.

In backup settings, **Delete a backup** lets the person select one local backup
or choose an exported backup in Files. The backup settings are also available
when the device has no sync session. The confirmation shows the filename.
Deleting a local backup also removes its recovery code from the device Keychain.
The app first renames the file in its directory. If key removal fails, it restores
the file when its key is still available. After an interruption it completes the
pending deletion when it next opens the backup list.
For Files, the app checks the backup format and verifies that the selected file
still has the same contents before it deletes it.

## Device removal

Status: accepted design, version 11 of the change
`revoke-removed-sync-devices` (owner decision: rotate the recovery kit and the
key when a sync device is removed; design gate passed 2026-12-05). The
implementation is in progress, so the code does not do this yet. The
design (change `revoke-removed-sync-devices`, Git history) owns
each rule and its scenarios.

Threat model. All devices of a person use one Apple Account. CloudKit has no
identity for one device, so a removed device B keeps read and write access to
the private database. B keeps each key and each kit that it held, can run
changed software, and can write, delete, or put back any record and zone that
the account can. CloudKit gives no trusted order of records.

### The anchor

The question is which removal a device that did not see it must accept: before
the removal, A and B are equal devices, and each can write a removal of the
other.

| Candidate | Why it is not sufficient alone |
| --- | --- |
| Server order (`ifServerRecordUnchanged` as compare-and-swap) | The save policy is a choice of the client; B saves with `allKeys` or deletes and writes again, and the server keeps no history |
| Server time (`creationDate`) | B deletes A's record and writes its own, or acts first |
| Pinned head on each device | B decides what a device that did not see the removal accepts first |
| Quorum of device signatures | No majority for two devices; with three, the first signer decides |
| Apple Account removes B | Stops each write of B, but the app cannot do it or check it |

Selected: the person carries a proof of the new kit to each remaining device,
and each device keeps its own copy as its memory (the pinned head). B does not
hold the new kit, a device does not accept a kit that it held, and the person
does not enter a proof of a kit that B made, so order has no function. The
proof is checked against a record that only a holder of the kit can make. The
cost is that each remaining device needs an action of the person, and that B
can take availability away. Only the Apple Account ends the writes of B: sign
out on B, or change the password and remove B from the device list. The
removal screen says this.

### Construction

- **A removal replaces the copy.** Remove device makes a new book key, a new
  kit, a new salt, and a new zone that holds the book sealed under the new key,
  from epoch 1. Nothing is sealed again under an old key, and the old kit and
  keys open nothing in the new copy. The removal record format
  (`veyrandi-sync-removal-1`) is retired. A device keeps all state of a book in
  one device-only Keychain item and writes it in one call at each entry into a
  copy, so no key of another copy stays in use.
- **Two key records.** The account key record (`book-<book ID>` in the default
  zone) is only a signal, which B can replace at any time. The zone key record
  (record name `key` in the zone of the copy) holds the same salt and book key
  under an HKDF label of its own, the parent list, and the carried keys. A copy
  is open when its zone holds its zone key record.
- **Kit proof.** A device enters a copy only when that zone key record opens
  under the whole kit, or under the kit of a grant for this device whose kit
  code equals the code that the person enters. The kit must be one that the
  device never held for the book (it keeps a kit mark for each kit); the only
  exception is its own last copy, when the zone key record equals the stored
  one byte for byte. The device finds the copy itself from the zone list; when
  more than one zone passes, it enters none.
- **Parent list and descent.** For each parent copy the zone key record holds
  its salt and an HMAC-SHA256 proof under the parent key (HKDF-SHA256 of the
  parent kit, with its own label and the book ID) over a label, the book ID,
  both salts, and the kit mark of the new kit. The list is in the authenticated
  data of the seal. The record also carries the parent keys of its list, sealed
  under a key from its own kit, so descent has no depth for an honest device.
  A list holds at most 48 entries. A device that has a last copy enters only a
  copy whose list holds a valid proof for that copy, checked in constant time.
- **Kit code and copy check.** The kit code is 10 characters (50 bits, Crockford
  base32), derived from the kit with PBKDF2-HMAC-SHA256, 600,000 rounds. A
  search for a second kit with the same code costs about 2^69 hash operations.
  One attempt tries at most 20 grants, and after 10 wrong codes the device
  accepts only the whole kit. The copy check (8 characters, HKDF of the kit)
  only names a kit when the person compares two devices; no device takes it as
  input.
- **Grant key, device list, and grants.** Each device has an X25519 key pair in
  a device-only Keychain item, kept when it moves to another copy. The device
  record (`veyrandi-sync-device-2`) holds the public key, the sync ID (the
  first 16 bytes of SHA-256 of that key), and the date of entry into the copy.
  A record is listed only when this iCloud account created it and wrote it
  last, and its account digest matches. Settings and the removal list show 16
  characters of the sync ID (80 bits). A grant, `grant-<sync ID>` in the new
  zone, holds the new kit sealed with HPKE base mode
  (`Curve25519_SHA256_ChachaPoly`) to that public key; the info holds a label,
  the book, the salt, and the sync ID. A grant gives an honest device nothing
  until the person enters the kit code.
- **Removal on device A.** Only an owner device removes. The person selects the
  devices and compares the sync ID of each device that stays with Settings on
  that device, or selects "Each other device needs the recovery kit", which
  writes no grant. A makes the new key and kit, saves a pending removal, and
  shows the new kit with its code; the person confirms its last 6 characters.
  A writes the new zone (each command, the device records, the grants), saves
  the value "step 6 started", and writes the zone key record. That write is
  the removal. A then enters the new copy and deletes the old zone. Last, A
  replaces the account key record in one conditional save as the signal, and
  lists the devices that did not confirm. Before step 6, Cancel deletes the
  unfinished zone; after it, no path deletes the new zone, and the removal
  continues at each start.
- **Stop and notice.** Before each sync a device reads the account key record,
  its own zone, and the zone list (at most 400 other zones in one sync). An
  account key record that it does not know, a missing zone of its own copy, or
  a grant of a later removal stores a stop. While the stop is stored, the device
  does not upload, download, make a zone, or write a key record. Only the
  person ends it on that device with one answer. "Yes" asks for the kit proof.
  "No" writes the key records of its own copy in a conditional save; when the
  zone of its copy is gone, it writes nothing and stores the lost-copy state,
  which offers Remove device, sync off, a new copy, and the kit entry. A notice
  without a stop shows when B only puts an old record back or deletes a zone
  key record. A device never deletes its keys and never writes to iCloud
  because of a record in iCloud.
- **Key record writes.** The account key record is written in five cases only,
  each after an action of the person on that device, and always with
  `ifServerRecordUnchanged`. No key record is saved with `allKeys` or
  `changedKeys`. A device makes a zone only at turn on and in its own removal,
  and the read of a key record never makes a zone.
- **Two removals of one copy.** Neither copy continues the other, so no device
  of one enters the other. A device that finds such a copy shows its copy
  check and asks whether a device of the person shows it. On "Yes" a joining
  removal on one device makes a copy that continues both (at most 8 other
  copies).
- **Records.** A record counts as written only when its save succeeded, or when
  the zone holds a record under that name that opens under a key of the copy.
  A device that finds, under the name of a command that it holds, a record that
  does not open or a deletion uploads the command again.
- **Start again on this device.** With sync off, this deletes the Keychain item
  and the grant key. The device then has no last copy and no kit mark, and it
  accepts each kit, also an old kit that a removed device holds.
- **Shared books.** The share is in the zone of the copy, so a removal ends
  sharing. The owner invites each member again with a new invitation secret. A member
  cannot remove a device.
- **Key separation.** HKDF-SHA256 of the kit derives, each with its own label,
  the seal of the account key record and of the epochs in the share directory,
  the seal of the zone key record, the parent key, the seal of the carried
  keys, the copy check, the kit mark, the owner part of an invitation, and the
  key that signs the keys of a member. The terms of an invitation and the proof
  of a member key each have their own label of the invitation secret.

### Limits

- B keeps each record that it held before the removal. A removal protects
  later records only.
- A remaining device stops when it reads the signal, finds its zone gone, or
  finds its grant. B can take each of these away; such a device then syncs in
  the old copy, which B reads, with no notice, until the person enters the kit
  code or the kit on it. A lists the devices that did not confirm.
- B holds each earlier kit and can make a copy under it at any time. A new
  device, a device whose Keychain item is gone (erased, restored, or the item
  did not stay after the app was deleted, which Apple does not state), and a
  device after "Start again on this device" join that copy when the person
  enters that old kit. The removal tells the person to destroy each old kit.
- Two removals of one copy: until the person makes the joining removal, the
  devices of each copy can sync in a copy that a removed device reads. Two
  removed devices that work together can hold the kit of each copy.
- Availability: B can delete or replace the account key record, a zone key
  record, a grant, a zone, or a record; make many zones or grants; make each
  conditional save fail; and keep a removal from its end. Each stop needs an
  answer of the person, and B can cause stops without limit. Only the Apple
  Account ends this.
- In the new copy, B can delete a record and put back an earlier record of the
  same copy, because an envelope holds no version. A command record that B
  deletes is uploaded again only when a device that holds the command syncs.
- Records that A cannot open, and records of an epoch that no device holds,
  are not in the new copy.
- A remaining device that did not move yet downloads the commands that B
  writes to the old copy, with any author, and uploads them when it moves.
- A device that is hostile before its removal can write device records with
  keys of its own. The 16 characters of the sync ID protect only when the
  person compares them; the option with no grants removes this limit for the
  kit.
- A person who answers "No" after a real removal, or who enters a kit or a kit
  code that B gave them, sends that device to a copy that B reads. The count of
  stops and the kit code first on the screen are hints only.
- Commands that another device uploads to the old zone after the removal
  started, and the commands of a member of a shared book, reach the new copy
  only when that device moves or the member joins again.
- A restore of an earlier device backup puts an earlier Keychain item back; the
  device can then accept a kit that it held after that backup.
- iCloud sees the key records, the zones, record counts, sizes, timing, the
  grant record names (sync IDs), and the cleartext headers.
- Apple does not document several facts that the design depends on: what a
  device gets after a zone is deleted and made again, read after write, a
  conditional save of a new record over one that exists, and that a member of
  a zone share cannot write the default zone of the owner. Task 2.4 of the
  change observes them on real iCloud accounts.

## Space deletion and copies

Deleting a space removes the local store first, under its durable receipt. The
sync key, recovery kit, and sync state of the space also leave this device. The
person chooses in the review whether iCloud also deletes its copy; the choice
starts on when sync is on. The scope is saved before the local deletion.

| Copy | Reach | Outcome |
| --- | --- | --- |
| This device | Local deletion receipt | Removed, or cleanup pending |
| iCloud | Delete the book zone in the private database, only after the receipt exists | Confirmed, waiting, denied, other account, failed, unknown, or kept |
| Other devices | Not reached; each keeps its own copy until the person deletes it there | The limit is stated before confirmation and in the result |

The enrollment stores the account and the random generation of the copy on the
device. Turning sync off retains this binding. Local deletion moves the target
into the deletion receipt before it clears the local binding. An offline request
uses the enrolled target. Without a binding, review needs a current key record
and a verified account. A retry cannot choose an account.

The private default zone holds the wrapped key and provisioning phase for each
book. Each new copy gets a custom zone named with its unique key salt. Deletion
retires the matching key with its CloudKit change tag and deletes that exact
zone. A check reads the key and the old zone in the original account. A
replacement has a different zone and key. An unknown outcome requires a check
before another delete request. Other devices keep their local records.

## Logical security records

These names describe logical requirements, not selected database tables or
wire formats. The [data model](../data-model.md) maps their ownership.

| Record | Meaning and permitted contents |
| --- | --- |
| `EncryptedEnvelope` | Opaque object and scope identity, declared current format, key epoch, object revision, assembly dependencies, ciphertext and authentication material; no readable financial content; `require(epoch:purpose:)` accepts only a current epoch for a write and also a retired epoch for a historical read, and rejects an inactive epoch record for both |
| `SpaceKeyEpoch` | Key generation identity and current, pending or retired state for one space; a pending epoch is an interrupted rotation and backs no key grant; `SpaceKeyEpoch.validate(epochs:)` requires unique identifiers and generations, at most one current and one pending epoch, retired generations below the current one and a pending generation above it; no raw key in an ordinary database field |
| `DeviceAuthorization` | Device identity, authorization evidence, status, capabilities and generation; a display name or iCloud login alone cannot grant a space key |
| `KeyGrant` | Key material wrapped for a verified authorized device or participant, tied to space, recipient, epoch and current grant; never a plaintext shared key; `KeyGrant.validate` reports each failure as its own `KeyGrantValidationError` (recipient revoked, suspended or inactive, stale access revision, a member recipient bound to its active `RoleGrant` with the same access revision, epoch retired, pending or inactive, grant inactive, or issued more than 300 seconds before the epoch record was created); a grant needs a current epoch, while an envelope read may use a retired one |
| `RecoveryDescriptor` | Recovery identity, public parameters, and protected recovery material needed by the selected protocol; the recovery secret remains user-held |

All security-critical envelope headers must have integrity protection under the
selected construction. Define nonce uniqueness, randomness, key separation,
replay/rollback detection, format validation, size limits, and consistent event
assembly. A valid ciphertext alone does not authorize a stale financial revision
or establish participant rights. Missing, damaged, unsupported, or unauthenticated
envelopes cannot publish a current balance or overwrite a valid local record.

CloudKit can observe transport metadata, account/share relationships, record
counts, sizes and timing. Document required metadata and its exposure. An opaque
identifier is not proof that records cannot be correlated.

## Device authorization and recovery

Generate encryption secrets using approved secure randomness. Keep usable local
key material in protected device storage with explicit accessibility rules. A
new device receives access through an already authorized device or user-held
recovery material after identity and scope checks; an Apple account login alone
is not the proposed app recovery secret.

Provide a user-held recovery kit and a confirmation step before relying on cloud
recovery. Do not log it, upload its plaintext, put it in shared exports, or send
it to support. A protected full backup can have a separately reviewed recovery
secret and coverage descriptor. A readable report export is a separate deliberate
disclosure, not an encrypted backup.

The default recovery policy has no operator bypass. If all authorized devices
and recovery material are lost, encrypted cloud contents remain inaccessible.
Explain this before sync enrollment and before removing the last recovery route.
The precise kit format, transfer ceremony and restore UX remain implementation
gates. This decision does not authorize deleting existing local data.

Revoking a device stops new grants and invalidates pending local work. Rotate
keys where the threat model requires it. Reconcile interrupted rotation without
publishing mixed incomplete financial effects. Recovery, iCloud sign-in, local
app lock, device revocation, backup restore, and source reconnection have distinct
states and purposes.

## Shared keys and enforceable rights

Each shared space has its own key lifecycle. Verify participant identity and
accepted scope before delivering a grant. Invitation acceptance does not grant
keys for private spaces. An invitation always has an expiry, and an expired
invitation cannot be accepted. An invitation passes `SpaceInvitation.validate` only when
the inviter holds the invite right at the current access revision, the invited
permissions are a subset of the inviter grant, and the accepting identity is the named
recipient when one is set. Define how an authorized device verifies the current
membership and how membership revisions are protected against substitution.

Remove a participant from CloudKit access and future key grants, and rotate the
space epoch for future writes according to the selected protocol. Reject offline
work from stale access generations. Revocation cannot erase plaintext, keys,
exports, or backups already held by a former member. Historical ciphertext may
need re-encryption if the reviewed threat model requires it; that is not a claim
that previous copies can be revoked.

CloudKit sharing is a candidate authority layer, with its supported participant
rights. Encryption prevents unauthorized reading; it does not enforce arbitrary
per-author edit, delete, invite, or restore roles by itself. A role may ship only
when its operations are enforceable under the reviewed remote and local design.
Unsupported custom role rules remain conditional; hiding actions is insufficient.
[CloudKit sharing](https://developer.apple.com/documentation/cloudkit/sharing-cloudkit-data-with-other-icloud-users).

### Selected shared-book design

Status: implemented and tested with fakes on 2026-11-05; device keys for members
since 2026-12-22 ([ADR 0074](../adr/0074-shared-book-device-keys.md)). A real
two-account observation is still necessary before this design can be accepted.

- **Authority.** One zone-wide `CKShare` for each shared book, with no public
  permission. iCloud admits only the people that the owner names, with read-only
  or read-write permission. CloudKit enforces this for each client.
- **Roles.** Owner, Editor (read-write), Viewer (read-only). Each role is enforceable.
  Administrator and own-record edit scope do not ship: an administrator cannot
  add a key grant without the recovery kit, and a zone share cannot limit an editor
  to the records of that editor. An editor can delete or overwrite records in the zone.
  Authentication detects an overwrite by a person who does not hold the book key.
  It does not detect an overwrite by an editor, because an editor holds the key
  and can seal a valid record, and it does not detect a deletion. The app limits
  one effect of such an overwrite: a device record counts only when the account
  that wrote it last also created it. Remove device accepts only a device of
  the account of the person, the devices that the device list shows.
- **Key delivery.** Each invitation has a new 256-bit secret. It is text that a person
  pastes, not an address that an app can claim. The share URL alone gives no key. The
  invitation goes through a channel that the owner selects, so the secret and the book name
  in it are as private as that channel. The name is there because the preview must name the
  space before the person joins. A person must hold the invitation and also be on the share
  to read the book.
- **Device keys.** The secret is only for the first join. The device that joins makes an
  X-Wing key pair, keeps the private key in its device-only Keychain item, and publishes the
  public key with proof that it holds the secret. The next sync of the owner seals the book
  keys for that public key with HPKE, signs them, and removes the keys that the secret opens.
  Each later epoch goes only to the public key. The member device accepts only keys with a
  signature of the owner key in its invitation, and then deletes the secret. The keys for an
  open invitation have the same signature. One invitation joins one device; the owner can
  invite another device of the same person. A device that is lost keeps its place until the
  owner removes the person.
- **Reply area.** The public key goes through a record that is shared only with the invited
  person, in the zone `replies-` and the name of the book zone. A Viewer therefore needs no
  write access to the book, and an Editor cannot replace the key of another person. The owner
  deletes the record at the sync that confirms the invitation or finds it revoked or expired.
  A device accepts only the reply share of its own invitation and book zone.
- **Directory.** One record in the zone holds the sealed book keys of each invitation
  and of each epoch. Only the recovery kit opens the epoch keys and the stored invitation
  secrets. The keys of one invitation open only with its secret, and after the confirmation
  only with the private key of its device. An editor can overwrite this record:
  authentication fails, no key changes, and a join stops. A grant is bound to its person, its
  expiry, and its secret or public key. A forged grant gets no new key, and only a device with the kit
  of the current iCloud copy changes the record, so an editor
  can deny service to a person, who then needs a new invitation. An editor can also put an
  older version of the record back. The owner then can seal a new epoch under the secret of
  an invitation that was confirmed, but not after its expiry, seven days after it was made. Saves name the
  version that they read, so two owner devices cannot publish different keys for one epoch.
  A new grant takes each epoch of the directory version that it is saved over, so an
  invitation that races a rotation on another owner device still grants the new key.
  The role of a pending invitation does not change: its text and its sealed terms
  state the role, so the owner revokes the invitation and sends a new one.
- **Revocation.** A removal ends iCloud access first, then rotates the book key
  to a new epoch and seals that key for the remaining people. Records after the
  rotation do not open with a key that the removed person kept. A rotation that fails
  or is cancelled runs again before the next sync: the access record of the owner
  device keeps it as pending, and an owner device without an access record gets one
  for this. When a person leaves, the owner's next sync
  detects the departure and rotates the key. Copies, exports and old keys that a former
  member already holds stay with that person.
- **Local enforcement.** `SwiftDataLedgerRepository` checks the access record of
  the book before each accepted command, and `NativeDataSnapshotService` checks it
  before each export. An unreadable record denies the write. Merges from sync do not
  pass this check. Export has no remote enforcement, because a member holds a local copy.
- **Changed access.** Each sync rechecks the role. A viewer's waiting commands stay on the
  device, are shown as not delivered, and upload once if write access returns. A removed
  person keeps a read-only local copy. The removal is rechecked at each sync, because an
  absent zone can also mean another signed-in account. Keys stay on the device until the
  book leaves it: a person cannot unlearn a key, so the rotation protects later records.
- **Replaced key.** The private key record of the book holds the book key under the recovery
  kit. A device of the owner opens it before each sync. When it does not hold the
  key of the device, the iCloud copy was deleted and made again with a new key. The
  device uploads nothing and the person joins again with the new kit. The design
  in "Device removal" replaces this check with the stop and the notice.
- **Private books.** A shared book is a new local book with its own space and
  store. A join does not read or change a private book. The link names the space,
  so a join refuses a link for a space that this device holds as a private book
  or owns. For a shared book that this device left or lost, it refuses a link
  from another owner zone. Without these checks, a person who knows the space
  identity could point a local book at a zone and a key of that person.

## Credentials and external disclosure

Financial source and AI credentials use non-synchronizing scoped Keychain items.
They are not space encryption keys and are never shared in key grants, financial
backups, exports, analysis context, or CloudKit payloads. A new device reconnects
the selected sources. This separation also applies to app-funded short-lived
provider tokens. [Keychain access](https://developer.apple.com/documentation/security/restricting-keychain-item-accessibility).

An archive never restores device-local, credential-bound or sync-state records: device authorizations, replica checkpoints, sync conflicts, key grants, encrypted envelopes, feed checkpoints, provider profiles and statistical observations. A restoring device gets a new authorization and key grant, reconnects its sources and rebuilds its checkpoints. A restore review that selects one of these records fails with a scope mismatch, whatever families the archive lists. Space members, invitations, role grants, key epochs and recovery descriptors are user-held access records and stay in the access family.

A restore review selects at least one record. A replace restore has one source space and a new-space restore never targets a space that the archive covers; a reviewed merge may combine several source spaces. Per-record revisions, an overwrite set, a preview and the authority check wait for the restore executor, which is not designed yet.

Sync encryption does not extend to a selected AI provider, spreadsheet service,
mail recipient, payment provider, or readable export after authorized disclosure.
Review recipients, fields, destination, funding and permissions independently.
No provider connection grants implicit AI consent or synchronization consent.
Diagnostics are off by default and optional diagnostics contain redacted status
only. Notifications use generic wording by default. Native authorization and a
separate explicit shared book are the selected paths; personal cloud sync cannot
automatically expose private records to a participant.

Personal data API (2026-11-11): a token is 32 random bytes, shown once. The
device keeps only its SHA-256 digest with a name, the rights (read, or read and
add), the expiry, and the revocation time, in a protected file that no backup or
sync holds. A token holds the book that was open when the person made it, and
an action refuses a token for another book. The Shortcuts actions check the
token before they read the open book or open an expense for review. The read
action returns the same rows as an export, so it also needs the export right of
the book. There is no network endpoint; a shortcut that sends the result
elsewhere is the person's choice.

Agent access: each grant on the Mac names one book and one level (read,
propose, or edit). A local agent starts the app executable in agent mode.
The connection command passes the token on standard input to the app for
registration in the device Keychain. The client stores only the grant ID.
The host can also read a token from its environment.

`VeyrandiMCP` uses the official Swift SDK on standard input and output.
It opens no network listener. The host checks access before it sends each
request to the SDK, including built-in methods and requests after
`initialize`. The SDK admission check alone does not cover an open session.
The host waits for the reply before it submits the next request. Only the
current request can use its grant level. The SDK uses its silent logger.
The time of the last request of a grant is a separate device file, so the agent
process never writes the grant file. What an agent reads leaves the device for
the model provider of that agent. This is an authorized disclosure outside the
sync encryption boundary, and the grant form states it before it makes a grant.
A change under a propose grant, and each change of more than 20 entities, waits
for review in the Mac app. An edit grant commits a smaller change without that
review, up to 100 entities in one hour; a change above that hourly total also
waits for review. A record that an agent created holds a mark. The reason of each agent
command, with the grant name, is book data and syncs with the encrypted journal.

Mac hardening (2026-12-04): the Mac app asks for Touch ID or the Mac password
before it shows a hidden book, shows the recovery kit, or makes an agent token.
A Mac with no password has no such check. The grant file and each proposal file
of the Mac app start with an HMAC-SHA256 tag over the file purpose and the file
bytes. The key is 32 random bytes in the data-protection Keychain of the device
(after first unlock, this device only, not synchronized). A file with a wrong or
missing tag is refused, so a build with no Keychain access has no agent access.
The grant file also holds a generation number under the tag, and the Keychain
holds the number of the last written file, so an earlier signed grant file is
refused. A proposal file has no such number. The tag does not stop
a process that can read that Keychain item. The Shortcuts grant file on iOS and
the development command-line tool have no tag. The agent files hold the complete
protection class, so an agent stops while the screen is locked. A setting of the
agent page, off by default, gives them the complete-until-first-authentication
class. Each store file of a book gets
the complete-until-first-authentication class on a Mac volume that supports
file protection; another volume keeps FileVault as its only protection at rest.

## Local stores and the device backup

Owner decision (2026-12-04): the local stores stay in the device backup. They
are SQLite files with no application encryption, in Application Support, with
the `completeUntilFirstUserAuthentication` protection class. Background sync,
the Shortcuts capture actions and the widgets read or write them while the
device is locked, so a stricter class would stop that work. Accepted limits:

- A device backup holds the financial records. An iCloud backup without
  Advanced Data Protection is not end-to-end encrypted, so the claim that sync
  does not depend on Advanced Data Protection does not cover the device backup.
- After the first unlock, the files stay readable to a tool that can read a
  locked device. The app lock and the hidden amounts change what a screen shows
  and what the widget snapshot holds. They do not encrypt a store.
- A person who loses the device and has no sync and no app backup restores the
  book from the device backup. This is the reason to keep it there.

## Required implementation evidence

Before enabling personal sync, observe enrollment with and without Advanced Data
Protection, device transfer, recovery, key loss, wrong recovery material, locked
protected data, interrupted grants/rotation, modified ciphertext/header, replayed
revisions, incomplete attachments, and unavailable iCloud. Show waiting-for-key,
access-revoked, damaged-data, conflict, offline and local-only states explicitly.
Never replace unreadable content with fabricated empty records.

Before shared sync, additionally observe invitation scope, read/write rights,
concurrent edits, owner transitions, removed-member offline writes, current epoch
changes, and preservation of private-space boundaries. Test every claimed role;
local UI tests cannot establish remote enforcement or a cryptographic guarantee.

Use synthetic records for deterministic tests and separately authorized devices
and cloud access for acceptance. A source review and this document prove planning
only. No paid account, entitlement, service registration or external action is
authorized by documentation. Change current pre-release formats directly; do not
add migrations or compatibility paths for earlier unreleased stores.

## Capture queues

The message capture queue (`Capture/Messages` in the App Group container) and
the Wallet inbox (`Purchases/WalletInbox` in Application Support of the app)
hold bank message text and payment data until the person reviews them. A
Shortcuts automation, an App Intent, or the share extension adds an entry, also
while the device is locked. Each entry is its own file with the
`completeUnlessOpen` protection class. A locked device can create the file, and
a stored entry cannot be read until the device is unlocked. An add reads no
other entry. The app reads and removes the entries after unlock. An entry stays
in the device backup until then.

A package test asserts the class of a written entry file on a file system that
keeps protection classes. The Simulator does not enforce data protection.

Observed on an iPhone 17 Pro Max with a passcode (2026-12-04), with a temporary
probe in a Debug build that called the two stores in probe folders of the same
containers. Nine seconds after the lock, protected data was not available. An
add to each queue passed, each stored entry file failed to open (Cocoa error
257), and each queue listed no entry. After the unlock each queue listed its
entries in the order of the adds. The probe ran in the app process, which was
open at the lock. An add from an intent that the system starts on a locked
device uses the same file calls and is not observed. On a device with no
passcode the entries stay readable.

## Checks

[Rules and their checks](../rules.md) maps the rules of this document to these checks:
[`insecure-crypto`](../rules.md#source-rules).
