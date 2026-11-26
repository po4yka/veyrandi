## ADDED Requirements

### Requirement: Payload-bound synchronized receipts
A sync receiver SHALL compare repeated operation identities with the accepted command and surface a conflict for different content.

#### Scenario: Payload-bound synchronized receipts
- **WHEN** two devices send different commands with one identity
- **THEN** the receiver reports the conflict

### Requirement: Incremental ledger storage
A single local command SHALL persist its changes atomically without rewriting the whole ledger archive.

#### Scenario: Incremental ledger storage
- **WHEN** one expense is added to a populated book
- **THEN** the changed records and receipt survive a restart

### Requirement: Expired ledger payload removal
After the recovery period, local storage SHALL remove expired event payloads and owned attachments while preserving replay protection and preventing resurrection by sync.

#### Scenario: Expired ledger payload removal
- **WHEN** an expired removed event is encountered after restart
- **THEN** its content is absent from new backups and a repeated command cannot restore it

#### Scenario: Expired records from a restored book
- **WHEN** an event from an imported book expires
- **THEN** local source evidence and future backups omit its content while preserving unrelated records

#### Scenario: Delete an existing backup
- **WHEN** the user selects an existing managed or exported backup and confirms its filename
- **THEN** the app deletes that selected backup and removes its locally managed recovery key if present
- **AND** cancellation or a changed external file leaves the selected file intact

## MODIFIED Requirements

### Requirement: Reviewed registry commands keep original provenance

A reviewed registry command SHALL retain its original operation identity,
expected registry revision, trusted principal, store, access and book
generation. Original journals, receipts and analysis authority SHALL remain
immutable imported provenance and SHALL NOT become an active replay journal,
renewed consent or resumed dispatch. Removed financial effects and detailed
history SHALL retain their exact meaning. At expiry, the local copy SHALL remove the expired
event payload from source evidence and historical delivery facts. It SHALL retain
unrelated records and receipt identities. The user SHALL control removal of
existing backup files through a separate confirmed operation.

#### Scenario: Original history is not execution authority
- **WHEN** a restored book retains completed, cancelled or unknown source commands, drafts or analysis outcomes
- **THEN** original evidence remains readable under the destination owner but no old command, provider request, analysis task or authorization resumes automatically

#### Scenario: Interrupted acceptance and original retry
- **WHEN** a restore acknowledgement is lost after durable acceptance
- **THEN** querying or retrying the original operation returns its durable receipt and original destination rather than creating another space

#### Scenario: Stale or cancelled review
- **WHEN** source authority, current registry revision, book generation or the selected restore scope changes, or review is cancelled
- **THEN** acceptance fails or cancels without changing current data, preferences or source files
