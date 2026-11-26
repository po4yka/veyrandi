## ADDED Requirements

### Requirement: Credential checks on subsequent transmissions

Each subsequent provider transmission SHALL use the credential approved for the original operation and stop if that credential is no longer active.

#### Scenario: Credential checks on subsequent transmissions

- **WHEN** a provider asks for a retry and the user removes or replaces the key
- **THEN** the client stops before another send.

### Requirement: Complete provider catalog pagination

A paginated refresh SHALL succeed only when the provider reports the end of the list.

#### Scenario: Complete provider catalog pagination

- **WHEN** a continuation repeats or remains after the page limit
- **THEN** the app reports an incomplete refresh and preserves the last complete catalog.

### Requirement: Concurrent refresh for one credential

A late refresh SHALL preserve a newer accepted catalog for the same credential. Consumers SHALL use the accepted catalog.

#### Scenario: Concurrent refresh for one credential

- **WHEN** an older refresh completes after a newer one
- **THEN** the picker and routing use the newer result.

### Requirement: Recoverable cleanup after key activation

Once new credentials are active, a failure to remove the old secret SHALL preserve the new connection and allow cleanup to resume.

#### Scenario: Recoverable cleanup after key activation

- **WHEN** the old Keychain entry cannot be removed after the replacement settings are saved
- **THEN** the app continues to configure the new account and can remove the unused secret later.

### Requirement: Model selection under a spending limit

The app SHALL use verified tariffs for supported models when available and explain an unknown price before selection with an active spending limit.

#### Scenario: Model selection under a spending limit

- **WHEN** a model has no verified price and a monthly limit is active
- **THEN** the app prevents selection for that limit and identifies the missing price.
