---
paths:
  - Sources/VeyrandiApplication/Connectors
  - Sources/VeyrandiPersistence/Connectors
---
# financial-connectors Specification

## Purpose
Define how external financial sources connect to Veyrandi, including authorization, cancellation, and failure, so that one original request owns each completion.

## Requirements

### Requirement: Single original concurrent authorization completion
Concurrent identical completion requests MUST dispatch their source adapter once and return the same canonical original receipt. Coordination MUST compare the full pending receipt, callback and completion operation identity. A request with conflicting identity MUST fail without joining another request or disclosing its result. Each joining caller MUST pass current store authority checks before waiting and before receiving a receipt.

#### Scenario: Identical concurrent original completions
- **WHEN** two callers complete the same retained attempt with the same callback and operation while the adapter response is suspended
- **THEN** the adapter is called once, both callers receive the same original receipt, and the financial book is unchanged

#### Scenario: Conflicting in-flight request
- **WHEN** another completion reuses an in-flight operation or attempt with a different pending receipt or callback
- **THEN** it fails without another dispatch or access to the owner's receipt

#### Scenario: Owner completion during duplicate authority admission
- **WHEN** the owner completes while a matching caller is awaiting its checked current source read
- **THEN** that caller receives the original canonical result without another dispatch

#### Scenario: Current authority changes before joined disclosure
- **WHEN** a matching caller enters after an accepted source generation change
- **THEN** its stale basis fails without receiving the owner's authorization result

### Requirement: Cancellation and failure preserve original completion ownership
An initiating caller's cancellation MUST prevent acceptance of its cancelled dispatched work. A cancelled duplicate waiter MUST NOT cancel the owner. Explicit local connection cancellation MUST remain available while authorization awaits, and a cancelled generation MUST reject the late completion. Transient ownership MUST clear after completion failure without erasing a durable receipt.

#### Scenario: Local cancellation while a response waits
- **WHEN** local cancellation is accepted while the original adapter response is suspended
- **THEN** the late response cannot reactivate its old generation

#### Scenario: Owner or duplicate caller cancellation
- **WHEN** the initiating caller or a matching duplicate waiter is cancelled
- **THEN** the owner cannot accept after its own cancellation, while cancellation of only the waiter does not cancel the original dispatch

#### Scenario: Explicit original retry after failure
- **WHEN** an original completion fails and the caller explicitly retries
- **THEN** a saved receipt reconciles without redispatch, or the original unsaved operation can retry after fresh checks

### Requirement: Validated bundled capability discovery
The system SHALL discover only explicitly registered adapters with valid unique identities, reviewed HTTPS origins and callbacks, eligible regions and requested read datasets. Disabled adapters, operator-backend-only routes and changed registered manifests SHALL not be offered. An empty registry SHALL remain empty.

#### Scenario: Empty production registration
- **WHEN** no concrete adapter is registered
- **THEN** discovery returns no sources and makes no connected or live-source claim

#### Scenario: Invalid decoded or duplicate manifest
- **WHEN** registration receives an invalid decoded origin or a duplicate connector identity
- **THEN** registration fails before authorization

#### Scenario: Unsupported capability or changed description
- **WHEN** a region or dataset is unsupported, or the adapter description changes after registration
- **THEN** discovery and adapter access do not silently expand the registered capability

### Requirement: Distinct explicitly reviewed read authority
The system MUST retain the exact connection, attempt, recipient, selected datasets and source authority before authorization. Completion SHALL match that original callback and accept only inspected read-only permissions. Read grants SHALL not convey payment, trade, withdrawal or financial command authority.

#### Scenario: Wrong callback or excessive permissions
- **WHEN** a callback does not match the original attempt or inspection finds excessive or unverifiable permissions
- **THEN** no read grant becomes active

#### Scenario: Manifest or source changes during authorization
- **WHEN** the registered contract or current financial authority changes while authorization awaits
- **THEN** the completion is rejected without an activation receipt

### Requirement: Durable original operations and local CAS
Local mutations MUST use the exact current space, store, principal, access revision and financial generation plus the expected connection revision. Original operation receipts SHALL survive reopen and unknown acknowledgement. The same operation with another payload MUST be rejected without a subset mutation. The store SHALL keep the 4096 newest receipts of a book and always the receipt of the current state of each connection; an exact retry of an operation whose receipt left the store SHALL be rejected as a conflict. A connection SHALL continue only inside the access revision of its last receipt.

#### Scenario: Original acknowledgement lost
- **WHEN** the store saves an operation but its acknowledgement fails
- **THEN** lookup or exact retry returns the original receipt without a second adapter call or financial effect

#### Scenario: Failure before save or read-only storage
- **WHEN** a save fails before acceptance or storage is read-only
- **THEN** no partial connection or receipt is published

#### Scenario: Foreign or stale scope
- **WHEN** a mutation names foreign authority, stale financial facts or a competing connection revision
- **THEN** it is rejected without changing the retained connection

#### Scenario: Receipts above the retention limit
- **WHEN** a mutation is accepted while the store holds the largest number of receipts
- **THEN** the oldest receipt that is not the current state of a connection leaves the store, and the mutation is accepted

#### Scenario: Continuation after an access change
- **WHEN** a sync rebuild raises the access generation and a binding then continues an earlier authorization
- **THEN** the binding is rejected without a receipt, and the earlier connection and receipts stay readable

### Requirement: Trusted current authority time
The host and store MUST validate grant expiry using trusted current clocks after awaited work and immediately before save. Caller observation time SHALL not extend authority. Historical receipt lookup SHALL not renew a grant or redispatch authorization.

#### Scenario: Expiry during awaited work
- **WHEN** authorization or an original receipt read resumes after the grant expires
- **THEN** activation or binding is rejected without a new receipt

#### Scenario: Expiry before actual save
- **WHEN** a grant expires after validation but before the save boundary
- **THEN** pending changes roll back and original state remains unchanged

#### Scenario: Historical receipt after expiry
- **WHEN** the original accepted operation is checked after grant expiry
- **THEN** its historical receipt remains readable without active authority renewal

### Requirement: Explicit current-basis local account binding
Binding MUST use exact source account identity and an explicitly selected active local account unit with matching currency. A fresh reviewed financial generation SHALL be permitted only within the unchanged original authority; historical authorization evidence MUST remain unchanged.

#### Scenario: Invalid source account or unit
- **WHEN** the source account is unselected, the unit is foreign or inactive, or currency differs
- **THEN** no binding is accepted and no balance or record is imported

#### Scenario: Unrelated financial write before new binding
- **WHEN** an explicit binding review uses current facts after an unrelated accepted financial write
- **THEN** it can be accepted with exact current basis while preserving the earlier authorization receipt and grant

#### Scenario: Stale reviewed binding
- **WHEN** another financial write occurs after the binding review
- **THEN** the stale binding is rejected without a receipt

### Requirement: Deliberate local pending cancellation
Local cancellation MUST retain original connection identity and revision, use current checked authority, and invalidate the original callback generation. It SHALL not claim remote revocation or adapter-owned credential removal.

#### Scenario: Late callback after local cancel
- **WHEN** an earlier authorization response arrives after accepted local cancellation
- **THEN** it cannot reactivate the cancelled connection

#### Scenario: Current-basis cancel after unrelated write
- **WHEN** the exact pending connection is deliberately cancelled using fresh facts within unchanged authority
- **THEN** the original authorization receipt remains unchanged and no replacement authorization is created

### Requirement: Immutable credential-free provenance
Evidence reads MUST use an exact accepted source basis and retain checked original identities, recipients, datasets, accounts, bindings and receipt sequence. The receipt sequence of a connection MAY start at a later revision when earlier receipts left the store. A receipt of an earlier access generation of the same store SHALL stay valid evidence, so a read after a sync rebuild does not fail. Evidence SHALL exclude grants, credential handles and active callbacks. Decoding evidence MUST not grant access or create executable operations.

#### Scenario: Actual reopen and checked evidence decode
- **WHEN** original connection evidence is read after store reopen and decoded through checked structural construction
- **THEN** original facts and receipts survive without rebuilding an active grant

#### Scenario: Invalid evidence or foreign read
- **WHEN** evidence contains impossible state, invalid revision continuation, wrong bindings or foreign current authority
- **THEN** evidence construction or publication fails

### Requirement: Separate contract and live-source evidence
Controlled independent adapters SHALL prove only the host and store contract. The production registry MUST remain empty until a concrete adapter is explicitly registered and separately verified.

#### Scenario: Controlled adapter succeeds
- **WHEN** a synthetic contract adapter authorizes and binds through real temporary stores
- **THEN** the result establishes local contract behavior only and claims no live provider, native OAuth, ingestion or remote revocation outcome

### Requirement: Reviewed bundled registration

The system SHALL offer only explicitly registered connectors bundled with the app. Registration MUST identify unique connector identity, eligibility, capabilities and access requirements. Invalid registration SHALL fail before the connector is offered.

#### Scenario: Duplicate connector identity

- **WHEN** two bundled adapters declare the same connector identity
- **THEN** registration fails with an explained configuration error

### Requirement: Truthful source discovery

The system SHALL disclose supported datasets and eligibility before access. Unknown or unavailable capabilities MUST remain explicit.

#### Scenario: Operator backend required

- **WHEN** a connector requires an operator server or publisher secret that the supported direct client route cannot protect
- **THEN** the source remains unavailable under the device/iCloud/direct-connection architecture and cannot start authorization

#### Scenario: Dataset unsupported

- **WHEN** a connector supports balances but not trades
- **THEN** the source does not present trade import as available or successful empty history

### Requirement: Scoped read authorization

The system MUST use the declared source authorization route and restrict connector operations to approved reads. Credentials SHALL remain excluded from connection evidence. Known excessive key permissions MUST be rejected; unverifiable scope MUST be rejected for the read-only connector.

#### Scenario: Authorization cancelled or callback invalid

- **WHEN** authorization is cancelled or its callback does not match the pending request
- **THEN** no active connection is created

#### Scenario: Key scope cannot be inspected

- **WHEN** the provider has no permission-inspection operation
- **THEN** no read grant becomes active

#### Scenario: Excessive key permissions detected

- **WHEN** permission inspection identifies trade or withdrawal authority
- **THEN** the system rejects the key for this read-only connector

### Requirement: Explicit account binding

The system SHALL bind only selected source accounts to selected accessible destination accounts. Identity MUST be scoped by source and connection; display names SHALL NOT silently substitute for account identity.

#### Scenario: Unselected account returned

- **WHEN** a binding names a source account outside the current selection
- **THEN** the binding is rejected and no data is imported into any account

### Requirement: Local stop of a pending connection

Local cancellation of a pending authorization MUST invalidate its callback. Accepted records SHALL remain.

#### Scenario: Late response after cancellation

- **WHEN** an earlier authorization response returns after local cancellation
- **THEN** the response cannot reactivate the connection

### Requirement: Contributor extension acceptance

Shared conformance evidence MUST distinguish local tests from actual source acceptance.

#### Scenario: Missing source acceptance evidence

- **WHEN** an adapter has only synthetic fixture results
- **THEN** its evidence does not claim a live provider connection or device acceptance

### Requirement: Controlled connector disable

A disabled connector MUST NOT be offered for new access.

#### Scenario: Adapter disabled

- **WHEN** an adapter is disabled
- **THEN** discovery does not offer it
