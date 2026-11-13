## Purpose

Provide a provider-neutral, explicitly registered boundary for reviewed source reads, local bindings and durable read-only evidence. This stage does not import financial records or activate a concrete provider.

## ADDED Requirements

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
Local mutations MUST use the exact current space, store, principal, access revision and financial generation plus the expected connection revision. Original operation receipts SHALL survive reopen and unknown acknowledgement. The same operation with another payload MUST be rejected without a subset mutation.

#### Scenario: Original acknowledgement lost
- **WHEN** the store saves an operation but its acknowledgement fails
- **THEN** lookup or exact retry returns the original receipt without a second adapter call or financial effect

#### Scenario: Failure before save or read-only storage
- **WHEN** a save fails before acceptance or storage is read-only
- **THEN** no partial connection or receipt is published

#### Scenario: Foreign or stale scope
- **WHEN** a mutation names foreign authority, stale financial facts or a competing connection revision
- **THEN** it is rejected without changing the retained connection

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
Evidence reads MUST use an exact accepted source basis and retain checked original identities, recipients, datasets, accounts, bindings and receipt sequence. Evidence SHALL exclude grants, credential handles and active callbacks. Decoding evidence MUST not grant access or create executable operations.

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
