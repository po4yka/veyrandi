# Proposal

## Why

Apple CI on `main` fails in `swift test` at `FXKeychainTests` with `credentialStoreUnavailable` in four round-trip tests. The tests create the store with the internal `dataProtection: false` option, so their items go to the legacy default Keychain of the host user. The CI runner session has no usable login Keychain, so every write fails. A local run without a login Keychain (`HOME` set to an empty folder) shows the same four failures. On a developer Mac the same tests pass, but they write synthetic items into the login Keychain of the developer.

The iOS Simulator unit lane fails too: the unsigned test bundle has no Keychain entitlement, so nine cases fail there, including the five cases that read the store after a rejected credential. CI did not reach that lane yet, because `check.sh` failed first.

## What Changes

- The macOS round-trip tests use a temporary file Keychain that each test creates with a random password, uses and deletes. They no longer read or write the login Keychain of the host user, and they pass in a session without one.
- `FXKeychainCredentials` replaces the internal `dataProtection: Bool` option with a macOS-only internal initializer that takes a file Keychain. Every query of that store names the file Keychain. The public initializer keeps the data protection Keychain. **BREAKING** (internal): the `dataProtection:` initializer is removed; its only callers were tests.
- `identity(_:)` becomes actor-isolated, because a `SecKeychain` reference is not `Sendable`.
- The round-trip tests compile only for macOS. The iOS Simulator test host is unsigned and has no Keychain, so no Keychain round trip can run there. The validation, status-mapping and query tests still run on both platforms.
- A new test proves that a round-trip item stays out of the default Keychain search.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `test-validation`: ADDED requirement `Keychain tests isolated from the host user`.

## Impact

`Sources/VeyrandiIntegrations/Exchange/FXKeychainCredentials.swift`, `Tests/VeyrandiIntegrationsTests/Exchange/FXKeychainTests.swift`, `docs/currency-rate-integrations.md` and `docs/testing.md`. No workflow, runner, entitlement, privacy manifest or dependency change. The public API of the store does not change.
