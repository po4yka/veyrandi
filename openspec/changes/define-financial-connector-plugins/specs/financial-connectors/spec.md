# Spec Delta

## Purpose

Let users and contributors connect reviewed financial sources through explicit read-only capabilities, scoped access, and a common extension contract.

## ADDED Requirements

### Requirement: Reviewed bundled registration

The system SHALL offer only explicitly registered connectors bundled with the app. Registration MUST identify unique connector identity, eligibility, capabilities and access requirements. Invalid registration SHALL fail before the connector is offered.

#### Scenario: Duplicate connector identity

- **WHEN** two bundled adapters declare the same connector identity
- **THEN** registration fails with an explained configuration error

#### Scenario: No executable remote installation

- **WHEN** a remote manifest requests an unbundled adapter or new executable behavior
- **THEN** the system reports unsupported and installs no executable code

### Requirement: Truthful source discovery

The system SHALL disclose supported accounts, datasets, history, recipients, fees and prerequisites before access. Unknown or unavailable capabilities MUST remain explicit. Unsupported sources SHALL offer existing manual or file recovery.

#### Scenario: Operator backend required

- **WHEN** a connector requires an operator server or publisher secret that the supported direct client route cannot protect
- **THEN** the source remains unavailable under the device/iCloud/direct-connection architecture, cannot start authorization, and offers manual or file recovery

#### Scenario: Dataset unsupported

- **WHEN** a connector supports balances but not trades
- **THEN** the source does not present trade import as available or successful empty history

### Requirement: Scoped read authorization

The system MUST use the declared source authorization route and restrict connector operations to approved reads. Credentials SHALL remain protected and excluded from logs, exports and fixtures. Known excessive key permissions MUST be rejected; unverifiable scope MUST be disclosed before use.

#### Scenario: Authorization cancelled or callback invalid

- **WHEN** authorization is cancelled or its callback does not match the pending request
- **THEN** no active connection is created

#### Scenario: Key scope cannot be inspected

- **WHEN** the provider has no permission-inspection operation
- **THEN** the system explains the verification limit and requires restricted-key setup

#### Scenario: Excessive key permissions detected

- **WHEN** permission inspection identifies trade or withdrawal authority
- **THEN** the system rejects the key for this read-only connector

### Requirement: Explicit account binding

The system SHALL ingest only selected source accounts into selected accessible destination accounts and ranges. Identity MUST be scoped by source and connection; display names SHALL NOT silently substitute for account identity.

#### Scenario: Unselected account returned

- **WHEN** a page contains data from an account outside the current selection
- **THEN** the data is rejected and is not imported into any account

#### Scenario: Reconnect identity uncertain

- **WHEN** a reconnected source cannot prove the former account identity
- **THEN** the system requests reviewed mapping and preserves accepted history

### Requirement: Reviewed transport and recipients

The system MUST restrict authenticated requests and redirects to the reviewed origin policy. Source access SHALL NOT imply permission to share finance data with AI, cloud, diagnostics or Shortcuts recipients.

#### Scenario: Cross-origin credential redirect

- **WHEN** a provider request redirects outside the allowed credential origin policy
- **THEN** no credential is sent to the new origin and the request fails visibly

#### Scenario: Recipient changes

- **WHEN** an adapter requires a new intermediary or broader data scope
- **THEN** access waits for reviewed disclosure and authorization rather than silently expanding

### Requirement: Local stop and truthful revocation

Pause or disconnect MUST stop new ingestion and invalidate in-flight acceptance. Disconnect SHALL remove local credentials and report supported remote revocation outcomes accurately. Accepted records SHALL remain unless deletion is separately selected.

#### Scenario: Late response after disconnect

- **WHEN** an earlier run returns after disconnect
- **THEN** the response cannot stage or commit data or restart the connection

#### Scenario: Remote revocation fails

- **WHEN** local credential removal succeeds but remote revocation fails
- **THEN** local access remains stopped and remote revocation is shown as unconfirmed

### Requirement: Contributor extension acceptance

The contributor contract SHALL let an independent source adapter supply manifest, normalization, source-specific tests and registration without changing ledger rules or generic sync for that provider. Shared conformance evidence MUST distinguish local tests from actual source acceptance.

#### Scenario: Add a second independent adapter

- **WHEN** a contributor adds a second source using the current shared contract
- **THEN** only adapter source, manifest, source tests, registration and required build wiring need source-specific edits

#### Scenario: Missing source acceptance evidence

- **WHEN** an adapter has only synthetic fixture results
- **THEN** its evidence does not claim a live provider connection or device acceptance

### Requirement: Controlled connector disable

A disabled connector MUST start no requests and accept no late ingestion. Its state SHALL explain coverage and recovery while preserving accepted records. An app update MUST NOT silently expand authorization.

#### Scenario: Adapter disabled with history

- **WHEN** an adapter becomes disabled while accepted history exists
- **THEN** history remains available and new access is blocked with an explained state
