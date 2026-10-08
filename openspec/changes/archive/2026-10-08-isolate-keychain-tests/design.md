# Design

## Context

`FXKeychainCredentials` is the production credential store; it uses the data protection Keychain. The unsigned macOS package test host has no data protection Keychain entitlement (`errSecMissingEntitlement`), so the round-trip tests used the internal `dataProtection: false` option, which sends every query to the legacy default Keychain: the login Keychain of the host user. The runner `ci-mac` runs jobs in a session where that Keychain cannot be used, and `docs/ci.md` already says that the runner account must not hold personal keychains. Public test boundary: the `FXKeychainTests` suite in `swift test` and in the Simulator unit lane.

## Decisions

### A temporary file Keychain owned by the test

Each round-trip test creates a file Keychain in the temporary folder with a random password (`SecKeychainCreate` leaves it unlocked and does not add it to the user search list), passes it to the store, and afterwards deletes it with `SecKeychainDelete` and removes the folder. The store adds `kSecUseKeychain` and `kSecMatchSearchList` with that Keychain to every query. A probe showed that update-then-add, update, copy and delete work with both keys in one dictionary, also with `HOME` set to an empty folder, and that the default search finds no item.

The file Keychain API is deprecated since macOS 10.10, and the build treats warnings as errors. The test calls it through a protocol whose witnesses are marked deprecated, so the call sites have no deprecation warning. Only test code calls the deprecated functions; production code uses only `kSecUseKeychain` and `kSecMatchSearchList`, which are not deprecated.

### macOS-only seam

`SecKeychain`, `kSecUseKeychain` and `kSecMatchSearchList` with Keychain references are macOS only, so the internal initializer and the stored reference are inside `#if os(macOS)`. A `SecKeychain` is not `Sendable`, so `identity(_:)` becomes actor-isolated instead of `nonisolated`. The tests that inspect a query read it on the actor of the store through an `isolated` parameter and return only `Sendable` values. `docs/testing.md` keeps test APIs out of production sources; this internal initializer replaces the existing internal `dataProtection:` option and adds no public API, because a test cannot route the store to another Keychain without it.

### Rejected alternatives

- A workflow step that creates a Keychain and makes it the default: it changes persistent user preferences of the runner account, does not fix the Simulator lane and keeps local tests writing to the developer login Keychain.
- A Keychain password in CI secrets to unlock the runner login Keychain: it adds a secret and keeps the dependency on the host user.
- Moving the round trip to the Simulator: the unsigned unit test bundle has no Keychain entitlement there (observed: nine failures).
- An in-memory fake of the Security functions: it would not test the real Keychain.

## Risks / Trade-offs

- The macOS file Keychain is not the data protection Keychain of iOS, so the round trip proves the query composition and the store logic, not iOS Keychain semantics such as `kSecAttrAccessible`. This was already true for `dataProtection: false`. A signed host test remains outside the current validation policy.
