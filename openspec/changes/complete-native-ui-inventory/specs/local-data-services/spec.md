## ADDED Requirements

### Requirement: Complete declared native local snapshot
The app SHALL collect a current-format snapshot from trusted accepted local reads. The snapshot SHALL retain every actual persisted native family in the selected scope: ledger records, budget and goal funding, exact financial values, removal and revision history, original command receipts, entry drafts and defaults, reporting currency and retained manual rate facts, person appearance and interface choices, notification preferences, and retained analysis outcomes and source evidence. Coverage SHALL distinguish person settings from book data. It SHALL declare absent attachment content and every excluded or unsupported family without claiming that unavailable contents were saved. Credentials, device authorizations, key grants, cloud checkpoints, provider configuration, statistical source observations and live transport tasks SHALL NOT become restorable authority.

#### Scenario: Collect an accepted snapshot
- **WHEN** the person reviews a local backup of an accepted synthetic book and its declared settings and drafts
- **THEN** every included value comes from the original accepted read, coverage lists its actual contents and exclusions, and a changed source or failed read prevents a ready acknowledgement

#### Scenario: Readable export is a separate disclosure
- **WHEN** the person reviews a current-format JSON or CSV export and selects a local destination
- **THEN** preview names the selected fields and readable disclosure, hidden presentation controls the safe default, and delivery states distinguish preparing, ready, complete, failure and unknown outcome

### Requirement: Actual authenticated encrypted backup and user-held recovery
Local backup SHALL use real CryptoKit authenticated encryption with a fresh independent 256-bit symmetric key per artifact and a fresh nonce. Authentication SHALL cover the declared current format, purpose and opaque artifact identity. Recovery material SHALL be separately disclosed and confirmed by the person before export. The recovery code SHALL NOT appear in the ordinary database, encrypted artifact, logs or diagnostic reflection. This construction SHALL NOT claim a cloud key root, device authorization, operator recovery or provider reconnection. Invalid, oversized, damaged, unknown-format or unauthenticated input SHALL fail before any active data mutation.

#### Scenario: Real encrypted artifact and recovery
- **WHEN** the person confirms the generated recovery code and saves the encrypted synthetic snapshot
- **THEN** the real cipher authenticates and recovers the complete original snapshot with that code, the stored artifact contains no readable financial values or recovery key, and reopening the local file retains the same artifact identity

#### Scenario: Tampered input or wrong recovery code
- **WHEN** ciphertext, authenticated header or the recovery code is changed
- **THEN** decryption or validation fails and the current registry, accepted book, settings and source files remain unchanged

### Requirement: Checked local space registry and reviewed restore
The host SHALL register and select actual local book namespaces through a durable typed registry. Restore SHALL default to a fresh destination SpaceID outside all source spaces. It SHALL use closed typed identity mappings and reconstruct and validate Core financial objects before checked acceptance. A reviewed registry command SHALL retain its original operation identity, expected registry revision, trusted principal, store, access and book generation. Original journals, receipts and analysis authority SHALL remain immutable imported provenance and SHALL NOT become an active replay journal, renewed consent or resumed dispatch. Removed financial effects and detailed history SHALL retain their exact meaning. Person preferences SHALL remain current by default; applying archived person choices SHALL require an explicit compared selection and checked person-settings generation.

#### Scenario: Restore into an actual separate space
- **WHEN** the person confirms a validated encrypted snapshot for a new local space
- **THEN** the registry durably publishes a fresh space with typed remapped owned references and exact original financial effects, the app can select and reopen it, and the source space and original files remain intact

#### Scenario: Original history is not execution authority
- **WHEN** a restored book retains completed, cancelled or unknown source commands, drafts or analysis outcomes
- **THEN** original evidence remains readable under the destination owner but no old command, provider request, analysis task or authorization resumes automatically

#### Scenario: Interrupted acceptance and original retry
- **WHEN** a restore acknowledgement is lost after durable acceptance
- **THEN** querying or retrying the original operation returns its durable receipt and original destination rather than creating another space

#### Scenario: Stale or cancelled review
- **WHEN** source authority, current registry revision, book generation or the selected restore scope changes, or review is cancelled
- **THEN** acceptance fails or cancels without changing current data, preferences or source files

### Requirement: Explicit scoped local deletion
Local deletion SHALL require a complete explicit review of the selected book and owned data. It SHALL use the checked registry command boundary and preserve unrelated books, person preferences, external source archives and separately retained backups. It SHALL distinguish actual local acceptance, pending cleanup and unknown acknowledgement. It SHALL NOT claim cloud, provider, credential or other-device deletion without actual separate evidence.

#### Scenario: Delete a reviewed isolated book
- **WHEN** the person confirms local deletion of a synthetic isolated test book
- **THEN** the durable registry receipt removes that book from selection and reports its exact owned cleanup, while another book, person settings and a separately retained backup remain available

#### Scenario: Local failure or lost acknowledgement
- **WHEN** local deletion fails or its acknowledgement is interrupted
- **THEN** the original receipt and checked target determine recovery, no unrelated files are removed, and the app does not invent remote deletion success
