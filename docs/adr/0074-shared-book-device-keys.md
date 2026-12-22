# 0074. Device keys for the members of a shared book

Status: Accepted. The owner of the product selected the three choices below on 2026-12-22. Tests with fakes cover the design; no run between two iCloud accounts is done.

## Context

An invitation holds a 256-bit secret. Before this decision that secret opened each later book key of the member, for as long as the person stayed on the book. The invitation goes through a channel that can keep it, and another app can claim a custom URL scheme and receive an address that the person taps. A copy of an old invitation was therefore a key to each new record for a person who also reached the iCloud zone.

## Decisions

### The member device has its own key

At a join the device makes an X-Wing key pair. It keeps the private key in the device-only Keychain item of the book. It publishes the public key inside an AES-GCM seal under a key that HKDF derives from the invitation secret, so only a device with the secret can publish a key. When the owner syncs, the owner device opens that seal, seals all book keys for the public key with HPKE (`XWingMLKEM768X25519_SHA256_AES_GCM_256`), and removes the keys that the secret opens. Later epochs go only to the public key. The member device deletes the secret when the first keys that are sealed for it open.

### The owner signs the sealed keys

HPKE base mode does not show who sealed a message. An Editor can write the directory record, and a public key is not a secret, so an Editor who learns the public key of a member could give that member a false key. The owner signs the keys together with the book, the invitation and the public key. The Ed25519 signing key comes from the recovery kit through its own HKDF label. The invitation holds the public half, so the member checks the signature with a value that did not come through iCloud.

The keys of an open invitation have the same form. HKDF derives an X-Wing key pair from the invitation secret, and the owner seals and signs the book keys for that pair. A person who copied the invitation can therefore not give the member a false key. A member device refuses a new invitation for the same book that has a different owner key.

### One invitation joins one device

A public key names one device, so an invitation serves one device. The owner can make an invitation for another device of a person who is already on the book. A second device that uses the same invitation before the owner syncs finds a published key that is not its own and asks for a new invitation. The Keychain item names the invitation that gave its keys, so a join that stops halfway can run again with the same invitation.

### A private reply area for each invitation

A Viewer cannot write in the zone of the book, and an Editor can overwrite each record there. The public key therefore goes through a separate record that is shared only with the invited person, with write permission. The records are in one zone of the owner, `replies-` and the name of the book zone, and each record has its own `CKShare`. The owner deletes the record at the sync that confirms the invitation or finds it revoked or expired. An Editor and a Viewer use the same path. A deletion of the iCloud copy deletes the reply zone first, and a failure there stops the deletion, so no reply record stays behind.

We did not select write permission for Viewers in the book zone, because then iCloud would not enforce the Viewer role. We did not select a zone for each invitation, because a share of one record gives the same access rule with fewer zones.

### An invitation is text that a person pastes

The invitation is `veyrandi-invitation-` and base64url text. It is not an address, so no app can claim it. The app does not open `veyrandi://join`. A tap can open an invitation again after the app has a domain for a universal link; the work is in the [backlog](../backlog.md).

## Limits

- Until the owner device syncs after the join, the secret opens the keys that the book had. A person who copied the invitation and also reaches the zone of the book can read the records of those keys. The confirmation protects later epochs only.
- An Editor can put an older version of the directory record back. The owner device then sees an open invitation again and can seal a new epoch under its secret, but not after the expiry of the invitation, seven days after it was made. The member device keeps its keys, accepts only signed keys, and asks for a new invitation. A member device that did not see the newest epoch can upload with an older key until the owner syncs. The next sync of the owner writes its known keys again. When two owner devices made different keys for one epoch in this way, both take the key of the directory, and a device whose key changed sends its commands again. Its attachments and other related data stay under the replaced key until the next epoch, so the other devices report damaged data; the work is in the [backlog](../backlog.md). An Editor who puts the grant of a removed person back causes one more rotation at the next sync of the owner.
- An Editor can delete or damage the directory record. The member then needs a new invitation. This denies service and gives no key.
- The owner compares the time that iCloud saved a public key with the expiry of the invitation. A key that was saved in time is confirmed at the next sync of the owner, also when that sync is after the expiry.
- A person can accept an invitation and read its keys in the moment when the owner revokes it. The iCloud access of the person ends, but the key does not rotate.
- The keys for a lost or replaced device of a member stay in the directory until the owner removes the person. The app shows no list of the devices of a member.
- Each sync of the owner reads the reply zone.
- `ShareReply` is a new CloudKit record type. The production schema of the container needs it before a release.
