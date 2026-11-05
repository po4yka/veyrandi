## ADDED Requirements

### Requirement: Complete declared native local snapshot

The app SHALL collect a current-format snapshot from trusted accepted local
reads. Coverage SHALL distinguish person settings from book data. It SHALL
state the attachments it holds and every excluded or unsupported family
without claiming that unavailable contents were saved.

#### Scenario: Collect an accepted snapshot
- **WHEN** the person reviews a local backup of an accepted synthetic book and its declared settings and drafts
- **THEN** every included value comes from the original accepted read, coverage lists its actual contents and exclusions, and a changed source or failed read prevents a ready acknowledgement

#### Scenario: Changed retained inputs prevent a ready snapshot
- **WHEN** the registry, accepted ledger basis, raw Entry or Planning input, reviewed or cancelled command, analysis history, original imported source or person preference changes between the initial read and the required verification read
- **THEN** capture rejects rather than acknowledging the changed contents as a ready snapshot, and no input, command, preference or ledger is mutated
- **AND** the interface declares that these are stable checked reads rather than one cross-file database transaction

#### Scenario: Readable export is a separate disclosure
- **WHEN** the person reviews a current-format JSON or CSV export and selects a local destination
- **THEN** preview names the selected fields and readable disclosure, hidden presentation controls the safe default, and delivery states distinguish preparing, ready, complete, failure and unknown outcome

### Requirement: Encrypted backup keeps attachments

An encrypted backup SHALL hold the content of every attachment of the selected
books, and restore SHALL return it to the same restored records in the new
private space. The app SHALL NOT omit an attachment of a record in silence.
Export and restore reviews SHALL state the actual attachment count.

#### Scenario: Attachment survives backup and restore
- **WHEN** the person restores an encrypted backup of a book whose record has an attachment
- **THEN** the restored record has that attachment with the same type, date, size, checksum and content, under a fresh identity in the new space

#### Scenario: Tampered or partial attachment data
- **WHEN** the file is changed or cut, or an authenticated archive lists an attachment without content or with content that does not match its checksum
- **THEN** restore refuses it before any store changes

#### Scenario: Backup cannot hold an attachment
- **WHEN** an attachment is damaged, the attachment store cannot open, or the file exceeds the 128 MB limit
- **THEN** no file is offered and the screen states the reason

#### Scenario: Readable file leaves content out
- **WHEN** the person reviews a JSON or CSV export of a book with attachments
- **THEN** the file holds no attachment content, its review says so, and a damaged attachment does not stop it

#### Scenario: File history stays small
- **WHEN** a later backup includes the history of earlier prepared files
- **THEN** that history holds the size and SHA-256 checksum of each file, not its bytes, so one backup never holds another

### Requirement: Native local snapshot family coverage

The snapshot SHALL retain every actual persisted native family in the selected
scope: ledger records, budget and goal funding, exact financial values, removal
and revision history, original command receipts, entry and raw planning drafts,
unresolved reviewed commands, immutable cancellation evidence, entry defaults,
reporting currency and retained manual rate facts, person appearance and
interface choices, notification preferences, and retained analysis outcomes and
source evidence.

#### Scenario: Snapshot of a selected scope

- **WHEN** the app collects a snapshot for a selected scope
- **THEN** it retains every actual persisted native family of that scope, from ledger records to retained analysis outcomes and source evidence
- **AND** no persisted family of that scope is left out without a declaration

### Requirement: Native local snapshot excludes authority

Credentials, device authorizations, key grants, cloud checkpoints, provider
configuration, statistical source observations and live transport tasks SHALL
NOT become restorable authority.

#### Scenario: Authority is not restorable

- **WHEN** the app collects a snapshot
- **THEN** credentials, device authorizations, key grants, cloud checkpoints, provider configuration, statistical source observations and live transport tasks do not become restorable authority

### Requirement: Actual authenticated encrypted backup and user-held recovery

Local backup SHALL use real CryptoKit authenticated encryption with a fresh
independent 256-bit symmetric key per artifact and a fresh nonce. Authentication
SHALL cover the declared current format, purpose and opaque artifact identity.
Recovery material SHALL be separately disclosed and confirmed by the person
before export. The recovery code SHALL NOT appear in the ordinary database,
encrypted artifact, logs or diagnostic reflection.

#### Scenario: Real encrypted artifact and recovery
- **WHEN** the person confirms the generated recovery code and saves the encrypted synthetic snapshot
- **THEN** the real cipher authenticates and recovers the complete original snapshot with that code, the stored artifact contains no readable financial values or recovery key, and reopening the local file retains the same artifact identity

#### Scenario: Original prepared bytes survive interrupted local delivery
- **WHEN** JSON disclosure or the exact separate encrypted recovery code has been explicitly reviewed and local delivery fails, is cancelled or has an unknown outcome
- **THEN** retry retains the original prepared artifact identity, exact bytes and recovery code rather than encoding another snapshot or minting another key
- **AND** a late callback for another artifact or an earlier delivery attempt cannot acknowledge the current delivery, and preparation or a pending write never implies that a local destination received the file

#### Scenario: Resolve an unknown original delivery from its explicit late receipt
- **WHEN** the platform reports an explicit success for the same original artifact and unknown delivery attempt before another attempt begins
- **THEN** that exact receipt may resolve the unknown outcome, including after retry is selected but before a new attempt starts
- **AND** starting another attempt invalidates the earlier callback, while cancellation or an absent receipt never implies delivery

#### Scenario: Verify actual local delivery bytes
- **WHEN** the platform reports that the reviewed original file was saved to its granted destination
- **THEN** the app reads that actual destination within a bounded security-scoped stream and compares it to the immutable original bytes before confirming verified delivery
- **AND** the platform save receipt remains distinct from byte verification; unreadable, oversized, mismatched, cancelled or protected reads retain an unknown outcome and the original artifact rather than claiming the destination is absent

#### Scenario: Cancel during local preparation
- **WHEN** the preparation task is cancelled during current-format encoding or authenticated encryption
- **THEN** it returns cancellation rather than a ready acknowledgement, does not publish a delivery job or destination receipt, and leaves the accepted source stores unchanged

### Requirement: Local backup claims and input rejection

This construction SHALL NOT claim a cloud key root, device authorization,
operator recovery or provider reconnection. Invalid, oversized, damaged,
unknown-format or unauthenticated input SHALL fail before any active data
mutation.

#### Scenario: Tampered input or wrong recovery code
- **WHEN** ciphertext, authenticated header or the recovery code is changed
- **THEN** decryption or validation fails and the current registry, accepted book, settings and source files remain unchanged

### Requirement: Checked local space registry and reviewed restore

The host SHALL register and select actual local book namespaces through a
durable typed registry. Restore SHALL default to a fresh destination SpaceID
outside all source spaces. It SHALL use closed typed identity mappings and
reconstruct and validate Core financial objects before checked acceptance.

#### Scenario: Restore into an actual separate space
- **WHEN** the person confirms a validated encrypted snapshot for a new local space
- **THEN** the registry durably publishes a fresh space with typed remapped owned references and exact original financial effects, the app can select and reopen it, and the source space and original files remain intact

### Requirement: Reviewed registry commands keep original provenance

A reviewed registry command SHALL retain its original operation identity,
expected registry revision, trusted principal, store, access and book
generation. Original journals, receipts and analysis authority SHALL remain
immutable imported provenance and SHALL NOT become an active replay journal,
renewed consent or resumed dispatch. Removed financial effects and detailed
history SHALL retain their exact meaning.

#### Scenario: Original history is not execution authority
- **WHEN** a restored book retains completed, cancelled or unknown source commands, drafts or analysis outcomes
- **THEN** original evidence remains readable under the destination owner but no old command, provider request, analysis task or authorization resumes automatically

#### Scenario: Interrupted acceptance and original retry
- **WHEN** a restore acknowledgement is lost after durable acceptance
- **THEN** querying or retrying the original operation returns its durable receipt and original destination rather than creating another space

#### Scenario: Stale or cancelled review
- **WHEN** source authority, current registry revision, book generation or the selected restore scope changes, or review is cancelled
- **THEN** acceptance fails or cancels without changing current data, preferences or source files

### Requirement: Restore keeps current person preferences

Person preferences SHALL remain current by default; applying archived person
choices SHALL require an explicit compared selection and checked person-settings
generation.

#### Scenario: Archived person choices

- **WHEN** a person reviews a restore
- **THEN** current person preferences stay by default
- **AND** archived person choices apply only after an explicit compared selection and a checked person-settings generation

### Requirement: Explicit scoped local deletion
Local deletion SHALL require a complete explicit review of the selected book and owned data. It SHALL use the checked registry command boundary and preserve unrelated books, person preferences, external source archives and separately retained backups. It SHALL distinguish actual local acceptance, pending cleanup and unknown acknowledgement. It SHALL NOT claim cloud, provider, credential or other-device deletion without actual separate evidence.

#### Scenario: Delete a reviewed isolated book
- **WHEN** the person confirms local deletion of a synthetic isolated test book
- **THEN** the durable registry receipt removes that book from selection and reports its exact owned cleanup, while another book, person settings and a separately retained backup remain available

#### Scenario: Local failure or lost acknowledgement
- **WHEN** local deletion fails or its acknowledgement is interrupted
- **THEN** the original receipt and checked target determine recovery, no unrelated files are removed, and the app does not invent remote deletion success

#### Scenario: Delete also retires retained restore payload
- **WHEN** the person confirms deletion of a local book that contains imported history
- **THEN** its owned financial and provenance files and its financial payload in the registry are removed, and affected restore operations retain only their original operation identity, kind, canonical digest and destination identities as a deleted outcome
- **AND** retrying the original restore operation cannot create the retired destination again, while other books keep their own copied provenance and separately retained backups remain available as disclosed in the review

#### Scenario: Register the first fresh local book
- **WHEN** the durable registry has never been initialized and the original local ledger file does not exist
- **THEN** startup creates one actual empty ledger with a trusted owner and store identity under the same ordered store gates, and registers that exact namespace
- **AND** a present invalid ledger is not overwritten, while an existing empty registry never recreates a retired original book

#### Scenario: Delete the last local book
- **WHEN** the person confirms deletion of the last local book
- **THEN** the durable registry has no selected book, startup does not recreate the deleted namespace, and person preferences and separately retained backups remain available
- **AND** creating another local book requires a new reviewed registry command with fresh space, store and directory identities

### Requirement: Reviewed local book selection
The local registry SHALL accept book selection only from a review that fixes the current registry, current source and destination read bases and original operation identity. Acceptance SHALL recheck all three trusted sources under ordered store gates, durably retain its exact receipt and invalidate the previously mounted native context. Selection SHALL confer no financial execution or provider authority.

#### Scenario: Select and reopen a restored book
- **WHEN** the person selects an accepted restored local book from the native chooser
- **THEN** the registry durably selects its actual separate namespace and the app can mount and reopen its accepted financial values while person preferences remain in their original store

#### Scenario: Selection becomes stale or its acknowledgement is lost
- **WHEN** the reviewed registry, source or target changes before acceptance or a selection acknowledgement is lost after saving
- **THEN** stale selection makes no partial change, and original receipt lookup resolves a saved selection without replaying financial commands or creating a replacement context

#### Scenario: Native delivery uses the real entitled Simulator Keychain
- **WHEN** a dedicated Simulator exercises retained encrypted file delivery
- **THEN** the validation app uses local ad hoc signing with its own application identifier, without a signing team or paid account
- **AND** the same device-only, nonsynchronizing Keychain implementation protects the original preparation across relaunch
- **AND** an unsigned compiler build remains a separate compilation check and cannot prove Keychain operation
