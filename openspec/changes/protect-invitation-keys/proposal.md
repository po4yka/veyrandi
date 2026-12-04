# Proposal

## Why

The 256-bit secret in a `veyrandi://join` invitation link stays the key-wrapping credential of the member for each later key epoch, and the link travels through a chat or mail channel that can keep it. Another app can also claim the custom URL scheme and receive the link. The security audit of 2026-12-04 found both conditions.

## What Changes

- A member device makes its own key pair after a join. The owner seals each later book key for the public key of that device, not under the link secret.
- The link secret opens the book keys only until the owner confirms the device key. Then the owner removes the grant keys that the secret opens, and the device deletes the secret.
- **BREAKING** The invitation link becomes a universal link on a domain of the owner. The `veyrandi://join` form is removed. The `veyrandi://open` navigation links stay.
- **BREAKING** The share directory format changes. Current shared books are development data and are made again.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `local-data-services`: adds requirements for member device keys, the life of the invitation secret, and the invitation link form.

## Impact

- `Sources/VeyrandiApplication/Sync` (sharing service, join, key refresh, link model), `Sources/VeyrandiIntegrations/Sync` (CryptoKit sealing, Keychain, CloudKit directory), `App/VeyrandiApp.swift` and the entitlements (associated domains).
- A domain with an `apple-app-site-association` file. This is an external resource that the owner supplies.
- `docs/architecture/security-and-recovery.md`, section "Selected shared-book design".
- No new package dependency: CryptoKit holds the X-Wing HPKE suite.
