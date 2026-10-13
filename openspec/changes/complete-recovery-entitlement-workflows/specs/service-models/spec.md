## ADDED Requirements

### Requirement: Mockup sync acknowledgement and storage recovery
The artifact SHALL expose scoped local save failure and retained drafts, queued/uploaded/device-received states, storage-full, background/deferred, protected-data, key/account/access loss and bounded retry. Known operation identity SHALL prevent duplicate delivery. Unknown outcomes SHALL resolve the original receipt before retry. Conflicts SHALL retain both versions and require current authority.

#### Scenario: Storage and deferred delivery
- **WHEN** an offline EUR 8.00 expense is locally saved then cloud storage is full or execution is deferred
- **THEN** EUR 992.00 and one local expense remain, and remote acknowledgement is pending

#### Scenario: Unknown upload and duplicate receipt
- **WHEN** the same upload is interrupted and later resolved and delivered twice to an authorized device
- **THEN** one operation receipt and one device application exist

#### Scenario: Stale authority or conflicting revision
- **WHEN** a queued operation loses access or meets a competing record revision
- **THEN** it remains unresolved and no stale upload or silent overwrite occurs

### Requirement: Mockup complete backup and scoped restore
The artifact SHALL expose selected-book complete current-format snapshots with all canonical record families, settings, drafts and attachment coverage plus non-restorable exclusions. Confirmed new-space restore SHALL apply actual snapshot contents with scoped identity/link remapping. Replacement SHALL require current owner review and retain newer data in a separate recovery copy. Invalid, incomplete, incompatible or wrong-key snapshots SHALL fail before mutation. Archive restore SHALL not activate credentials, device/replica state, consent or entitlement.

#### Scenario: Restore an immutable snapshot
- **WHEN** a EUR 992.00 snapshot is followed by a EUR 3.00 source expense and restored as a new book
- **THEN** the restored book is EUR 992.00 with its snapshot records and the source stays EUR 989.00

#### Scenario: Restore failure or stale review
- **WHEN** validation fails, local storage fills, interruption precedes commit, or scope/authority changes
- **THEN** existing data remains intact and retry/reconciliation is explicit

#### Scenario: Complete coverage
- **WHEN** a full backup is reviewed
- **THEN** all ten families and actual included contents are listed, with explicit excluded credentials and runtime authorities

### Requirement: Mockup deletion and user-owned file lifecycle
The artifact SHALL expose confirmation of exact local/book/cloud/provider scope and separate pending/failed/unknown/confirmed deletion outcomes, original-identity recovery, retained independent copies, and current ownership checks. User-owned encrypted-file setup SHALL disclose account/file/recipients/key consequences, authorize an eligible device, and retain local data across missing/damaged/conflicting files, lost key or revoked storage access.

#### Scenario: Scoped remote deletion
- **WHEN** a book or selected service copy is removed locally while remote deletion fails or is unknown
- **THEN** the exact pending remote scope and original retry/check path remain visible without claiming global deletion

#### Scenario: Disconnect and recover file access
- **WHEN** file storage access is revoked or a file/key is invalid
- **THEN** local financial records remain and recovery does not delete a remote file or infer device authorization

### Requirement: Mockup entitlement and purchase restoration
The artifact SHALL expose synthetic subscription/prepaid/lifetime/support offers with visible price/period/renewal/trial/features and separate verified purchase/restore receipts. Pending, failed, unknown, expired, grace, refunded and revoked states SHALL not grant undefined authority or delete records. Entitlement, payer/quota, Family Sharing and book membership SHALL remain independent.

#### Scenario: Verify or restore a purchase
- **WHEN** a matching synthetic verified receipt completes a purchase or restore request
- **THEN** only its named paid capabilities are granted and financial balances/membership are unchanged

#### Scenario: Pending expiry and revoked membership
- **WHEN** a purchase/restore is pending or an owner entitlement expires while a member has queued work
- **THEN** local records/read/export and the queue remain; paid actions pause and restored purchase rights cannot restore revoked book access
