# Design

## Context

See proposal.md for the motivation. Today `NativeSharingService.storeJoinedKeys` saves the link secret as the member kit, and `NativeSharingService+Keys` seals each epoch key under HKDF of that secret. All sealing is symmetric (AES-256-GCM). The share directory is one record in the zone that each editor can overwrite; authentication detects a forged grant. The deployment targets are iOS 27.0 and macOS 26.0, so the CryptoKit X-Wing types need no availability gate.

## Goals / Non-Goals

**Goals:**

- A leaked link gives no key after the first confirmed join.
- A later epoch key opens only on a device that holds a private key which never left that device.
- Another app cannot receive an invitation link.

**Non-Goals:**

- Device authorization and shared-key recovery for the owner (still proposed in security-and-recovery.md).
- Hiding share metadata from CloudKit.
- A change to roles or to the CloudKit share model.

## Decisions

1. **X-Wing HPKE for member grants.** The owner seals an epoch key with the CryptoKit HPKE suite X-Wing (ML-KEM-768 with X25519), HKDF-SHA256, AES-GCM-256, in base mode. The info string binds the format, the space, the invitation and the epoch. Alternative: P-256 or X25519 HPKE. Rejected: the grants stay in iCloud for years, and X-Wing costs nothing more in code. Alternative: a new symmetric secret that the device makes. Rejected: the owner needs it, so it must travel sealed under the link secret, and a recorded link then still opens it.
2. **Proof with the invitation secret.** The member device publishes `{public key, seal}` where the seal is AES-GCM under HKDF(link secret, info `member-key`) with the space, the invitation and the public key as authenticated data. The owner opens the stored link secret with the recovery kit (it already does this for the grant terms) and checks the seal. This stops an editor who replaces the public key.
3. **The secret ends at confirmation.** The owner then deletes `grant.keys` that the secret opens and marks the invitation as confirmed. The member device deletes the secret when the first HPKE grant opens. A join with a confirmed invitation maps to `revoked`.
4. **One invitation for one device.** A second device of the same member needs a new invitation. Alternative: an enrolled device endorses the next device with a signature. Rejected for now: it adds a signing key and a new record type. The owner must confirm this limit before task group 2 starts.
5. **Universal link.** `https://<domain>/join#<payload>` with the same payload as today. The fragment does not reach the server. The app handles it in `onOpenURL` and with the associated-domains entitlement. `isInvitation` stops accepting the custom scheme.
6. **Root key hygiene.** Each use of the link secret and of the recovery kit gets its own HKDF info label. The raw bytes are never an AES key.

## Risks / Trade-offs

- [The owner is offline for a long time] → the member keeps the link secret until the owner syncs; the exposure window is that time, not the life of the book.
- [The domain is lost or its association file is wrong] → invitations stop opening the app; the join sheet keeps a paste field for the link text.
- [An editor deletes the member key record] → denial of service only; the member publishes it again at the next sync.
- [X-Wing private key storage] → a generic Keychain item, `AfterFirstUnlockThisDeviceOnly`, because background sync opens grants while the device is locked. The Secure Enclave is not used: it holds no X-Wing key that the app can use for HPKE open in the background.

## Open Questions

- The domain name for the universal link. The owner supplies it before task group 4.
