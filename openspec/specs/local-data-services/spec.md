# local-data-services Specification

## Purpose
Define local data services on the device: export, backup, restore, and local source attribution. Keep financial facts exact and private, and give accurate recovery when an outcome is not confirmed.

## Requirements

### Requirement: Hidden local sources remain distinguishable without names or UUIDs
Local-book and export source selection SHALL show distinct localized neutral ordinal labels based on the complete registered descriptor order when hidden. A selected subset SHALL NOT renumber registered books. Visible mode SHALL keep each exact original descriptor name. The label projection SHALL reject duplicate, missing or foreign descriptors and SHALL confer no financial or registry authority.

#### Scenario: Two restored EUR books and one selected source
- **WHEN** two actual private restored books have adversarial same-currency names and the user hides amounts
- **THEN** local-book choices and export toggles have distinct full-registry ordinal labels; changing selected space does not reorder or renumber those choices

#### Scenario: Invalid descriptor lookup
- **WHEN** a duplicate ID/store/location, foreign descriptor or missing SpaceID is supplied
- **THEN** label projection fails closed and does not disclose a raw name or UUID

#### Scenario: Original retained file scope
- **WHEN** the current registry selection or order differs from a retained artifact's source order
- **THEN** hidden file labels follow the immutable original archive source order and never invent historical registry attribution

#### Scenario: Visible originals and accessibility
- **WHEN** the user shows amounts or navigates source controls through accessibility
- **THEN** visible descriptor names remain exact, stable control identifiers distinguish the same source, and the current local book has a selected semantic trait

### Requirement: Empty native export scope stays editable
A person SHALL be able to select a local book after deselecting all export books while disclosure is permitted and the session is idle. Empty scope SHALL disable every creation command. Changing selection SHALL NOT capture or dispatch a file.
#### Scenario: The final book is deselected
- **WHEN** an idle person deselects the final book
- **THEN** the scope switch remains enabled and creation commands remain disabled
- **AND** selecting a book again enables creation without creating a file or changing financial records

### Requirement: Unconfirmed export outcome has an accurate recovery explanation
A native export whose delivery outcome cannot be recorded SHALL explain that file delivery is unconfirmed and direct the person to check the original file. It SHALL NOT claim a permission or lock failure from an outcome-recording failure. It SHALL preserve original artifact identity and bytes and SHALL NOT recapture or deliver automatically.
#### Scenario: Delivery outcome write fails
- **WHEN** outcome retention fails before save or after save with a lost acknowledgment
- **THEN** the UI explains the unconfirmed delivery and retains Check original file
- **AND** original lookup recovers its saved outcome or unknown state without another capture or platform dispatch

### Requirement: Failed native restore preparation can be authoritatively abandoned
A failed protected-intent retention SHALL preserve its immutable original candidate and SHALL offer deliberate discard. Discard SHALL submit that exact review to the actual authoritative recovery store. The store SHALL check current registry basis and original source store/principal/access binding under ordered gates. An exact missing intent SHALL receive a durable cancellation marker. A mismatched digest, foreign scope or blocked write SHALL reject without clearing the candidate or another intent.

#### Scenario: Retention fails before save
- **WHEN** preparation captures the original candidate and protected-intent persistence fails before save
- **THEN** deliberate discard cancels the same reviewed operation durably, unlocks only its input, and never restores financial records

#### Scenario: Retention acknowledgement is lost
- **WHEN** retention saves the original intent but acknowledgement fails
- **THEN** discard uses its original operation/digest and removes only that protected input without minting a replacement

#### Scenario: Original restore already accepted
- **WHEN** authoritative discard finds a same-digest accepted receipt
- **THEN** the Session reconciles Saved and preserves that original receipt instead of cancelling accepted financial records

#### Scenario: Abandonment is blocked
- **WHEN** cancellation persistence fails or source identity/access changes
- **THEN** the original candidate remains and file/name choices stay bound for original retry or checked discard

#### Scenario: Different review or another pending intent
- **WHEN** a review reuses an operation identity with different canonical payload or another original is pending
- **THEN** the mismatched review is rejected and unrelated pending inputs are preserved

### Requirement: Preparation retry inspects the authoritative original before resealing
The Session SHALL inspect the exact original review under the source, registry and intent gates before a repeat retention. The checked outcome SHALL distinguish absence, pending input, cancellation, accepted receipt and deleted receipt. Unavailable lookup SHALL not mean absence. Pending input SHALL be decrypted with the user-held code and matched to the original review, artifact and ciphertext before publication. A saved original SHALL reconcile without dispatch.

#### Scenario: Before-save retry
- **WHEN** the first retention fails before save and checked inspection finds the exact original absent
- **THEN** explicit retry retains that original review without changing its operation or private destinations

#### Scenario: Lost acknowledgement retry and restart
- **WHEN** the original retention saved and acknowledgement failed
- **THEN** retry and later restart recover the exact protected carrier and ciphertext without resealing or financial dispatch

#### Scenario: Blocked or cancelled original
- **WHEN** inspection is unavailable, the recovery code is wrong, the source access changed, or an original cancellation/deletion marker exists
- **THEN** retry preserves the candidate and never treats that outcome as absence or reuses cancelled authority

### Requirement: Opening a reconciled restore selects its exact destination
A reconciled accepted restore SHALL preserve its original receipt. Explicit Open restored space SHALL publish a current registry read selecting the first exact destination in that receipt. If another book is selected, the Session SHALL use the authoritative registry selection boundary with current source and destination identities. Missing, deleted, foreign or changed destination identities SHALL reject without publishing an unrelated book or replaying financial writes.

#### Scenario: Retry reconciles after a different book is selected
- **WHEN** retention acknowledgement was lost, the original restore was accepted, another book was selected, and preparation retry finds the accepted original
- **THEN** Saved preserves that original receipt and explicit Open restored space selects its exact destination without changing either ledger

#### Scenario: Discard reconciles after a different book is selected
- **WHEN** checked discard finds the accepted original after another book was selected
- **THEN** it reconciles Saved and explicit Open restored space selects the original receipt destination, preserving its identity and both ledgers

#### Scenario: Destination selection fails before save
- **WHEN** explicit Open prepares the exact receipt-destination selection and persistence fails before save
- **THEN** retry submits the same reviewed selection operation, changes registry selection once, and opens that receipt destination without repeating restore or financial writes

#### Scenario: Destination selection acknowledgement is lost
- **WHEN** selection is saved but its first acknowledgement is lost
- **THEN** explicit retry replays the same selection operation and receipt, does not advance registry revision again, and opens the exact restored destination

### Requirement: Private restore review identifies retained backup facts
Before confirmation, the native private restore review SHALL show the captured backup date and each source book's accepted event, trash, draft, pending command review and analysis counts from the immutable archive. These facts SHALL describe retained source history and SHALL NOT imply execution authority or activation. Hidden destination names SHALL have stable neutral ordinals.

#### Scenario: Equal opening balances with different retained contents
- **WHEN** a person reviews a captured archive before private restoration
- **THEN** the review shows capture date and all retained family counts, including zero
- **AND** the facts come from that archive rather than the live financial book

#### Scenario: Hidden multi-book review
- **WHEN** amounts are hidden and the review contains several destinations
- **THEN** each destination has a distinct neutral ordinal without exposing its entered name

### Requirement: Restore review facts meet the normal text contrast floor
Regular text for backup date, counts, currency and opening balance SHALL meet the DESIGN.md4.5:1 normal contrast floor on the actual review surface. These immutable read-only values SHALL remain legible without requiring Increase Contrast.

#### Scenario: Standard light private restore review
- **WHEN** the person reviews a private restore in standard light appearance
- **THEN** regular date, count, currency and opening-balance values meet at least4.5:1 contrast against their surface

### Requirement: Personal end-to-end encrypted iCloud sync
Sync SHALL be off by default and per book. Each accepted command SHALL leave the device only as an authenticated encrypted envelope under a book key that never leaves the device in plaintext. A record that fails authentication SHALL be counted and never applied.

#### Scenario: Ciphertext only
- **WHEN** a book with an account named "Synthetic account" and an expense of 12.50 syncs
- **THEN** no iCloud record contains either text

#### Scenario: Forged record
- **WHEN** one ciphertext byte of a command changes in iCloud
- **THEN** the joining device reports one unreadable record and does not have that command

### Requirement: Upload only under the key of the iCloud copy
Before each sync, a device of the owner SHALL compare its book key with the key record in iCloud. When the key record holds another key, the device SHALL upload nothing, SHALL keep its waiting commands, and SHALL tell the person to join the book again. A record of a key epoch without a key on the device SHALL hold the change token for three syncs of that epoch only; when the key arrives later, the device SHALL fetch the zone again from the start.

#### Scenario: Copy deleted and turned on again
- **WHEN** device B deletes the iCloud copy and turns sync on again, and device C with one waiting command then syncs
- **THEN** C fails with the key-replaced state, iCloud holds no record of C, and the command of C still waits

#### Scenario: Key that never arrives
- **WHEN** iCloud holds a record of epoch 7 and a device without that key syncs four times
- **THEN** the first three syncs keep the change token, the fourth moves it on, and the record stays counted as unreadable

#### Scenario: Key that arrives later
- **WHEN** the key of epoch 7 arrives after the token moved on
- **THEN** the next sync reads the record and counts no unreadable record

### Requirement: Recovery kit enrollment
Turn on SHALL create a recovery kit that the person confirms. Another device SHALL read the book only with that kit; a wrong kit or a kit for another book SHALL change nothing.

#### Scenario: Wrong kit
- **WHEN** a device joins with a kit of the right book but other random bits
- **THEN** the join fails with a wrong-kit message and sync stays off

### Requirement: Convergent order and visible conflicts
Every device SHALL apply commands in the order of order number, then commit time, then command identity. A device SHALL give a new command the next order number after the newest command that it has, so a command sorts after each command that its device knew, whatever the device clocks say. A command that the order rejects SHALL be skipped on every device and shown as a sync conflict. A command whose order number is more than 1,048,576 above the newest accepted command before it in the fixed order SHALL be refused on every device, so one command cannot bring the order of a book to its limit.

#### Scenario: Two offline edits
- **WHEN** device A edits a record at 10 s and device B edits the same record at 20 s, both offline, and both then sync
- **THEN** both devices keep A's edit, B shows a conflict for its own change, and A shows a conflict for the other device's change

#### Scenario: A device clock ahead of another
- **WHEN** device B, with a clock 200 s ahead, saves an account, device A receives it, and device A then saves a record that needs that account at an earlier time by its own clock
- **THEN** the command of A sorts after the command of B on every device, and both devices keep both records

#### Scenario: Order number that jumps
- **WHEN** a device with one command of order 1 receives a command of order 2^62
- **THEN** the command is refused and shown as a conflict, and the next commit of the device takes order 2

### Requirement: Waiting-to-sync marker
A record row SHALL show "Waiting to sync" while iCloud has not acknowledged its command, and no marker after the acknowledgement.

#### Scenario: Local save
- **WHEN** a synced device saves a new expense
- **THEN** its row shows the marker until the next sync uploads it

### Requirement: Device removal
Remove device SHALL stop sync on the removed device at its next download, even when that device was syncing while it was removed. Only a removal from the iCloud account that owns the device SHALL stop it; another account's removal SHALL change nothing and SHALL count as one unreadable record. Join with the kit SHALL let a removed device sync again. A removal SHALL NOT change the book key, and its confirmation SHALL say that a device that ignores the removal can keep reading and changing the space.

#### Scenario: Removal during a sync of the removed device
- **WHEN** device A removes device B while B's sync is between its download and its own device record write
- **THEN** B's next sync stops sync on B and keeps B's records

#### Scenario: Removal from another account
- **WHEN** an editor signed in to another iCloud account writes a removal for device B of a shared book
- **THEN** B keeps sync on and reports one unreadable record

#### Scenario: Removed device with a waiting command
- **WHEN** device B has one waiting command, device A removes B, and B then syncs
- **THEN** B stops sync, iCloud holds no record of that command, and the record stays on B

#### Scenario: Join after a removal
- **WHEN** a removed device joins again with the kit of the book
- **THEN** it syncs, and the other devices list it again

#### Scenario: Removal confirmation states the limit
- **WHEN** the person asks to remove a device
- **THEN** the confirmation says that the device stops sync and deletes its keys when it next connects, and that a device that someone else holds can ignore this and keep reading and changing the space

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

### Requirement: Responsive file sync

File-provider work SHALL run away from the interface. A failed new bookmark SHALL preserve the accepted folder and its state.

#### Scenario: Responsive file sync remains correct

- **WHEN** A provider is slow or a chosen folder cannot be retained
- **THEN** The interface stays responsive and the accepted destination survives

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

### Requirement: Durable sync conflicts
The ledger SHALL retain each rejected command through a failed sync-state write.

#### Scenario: Interrupted merge
- **WHEN** a local edit loses an offline conflict and the next sync-state write fails
- **THEN** a retry shows the rejected edit and sends it to the other device

### Requirement: Large encrypted commands
A locally accepted command above the inline field limit SHALL sync as a complete authenticated record.

#### Scenario: Large expense between small expenses
- **WHEN** a device syncs two small expenses and one expense with a large note
- **THEN** a second device receives all three with their exact contents

### Requirement: Delete only the reviewed cloud copy
Every destructive request and its confirmation SHALL refer to the original account and physical copy generation.

#### Scenario: Replacement and account change
- **WHEN** a device retries or checks a deletion after another device creates a replacement or the person changes account
- **THEN** the replacement survives and absence on a different account cannot confirm deletion

### Requirement: Missing cloud recovery key
When an enrolled owner loses access to the cloud recovery key, sync SHALL retain local records and pending writes. It SHALL distinguish a surviving copy from a removed copy.

#### Scenario: Cloud key returns
- **WHEN** the cloud key disappears while the data zone remains and the owner has a pending edit
- **THEN** the app reports the missing recovery key, sends no writes, and can send the edit when the key returns

### Requirement: Silent updates for shared books
The app SHALL register silent database subscriptions in both the private and shared CloudKit databases.

#### Scenario: One subscription fails
- **WHEN** registration fails for one database
- **THEN** the app still attempts registration in the other database

### Requirement: Visible shared record authors
The app SHALL identify the current share participant and resolve accepted authors visible to that participant.

#### Scenario: Owner and editor exchange records
- **WHEN** the owner and an accepted editor sync a shared book
- **THEN** each device can identify the other person's records and distinguish its own records

### Requirement: Scoped storage and independent restore

Local data services SHALL validate archive structure independent of JSON formatting, authorize each financial operation, and preserve readable source evidence. A restored personal book SHALL start sync with its own authority. Related book data SHALL travel only within its authorized scope.

#### Scenario: Equivalent archive representation

- **WHEN** current archive JSON uses different whitespace or key order
- **THEN** restore validates the same structure, values and scope

#### Scenario: Mixed permissions

- **WHEN** a command includes an effect outside the current grant
- **THEN** the store rejects the whole command

#### Scenario: Restore into an independent book

- **WHEN** the destination starts personal sync
- **THEN** its new replica receives the destination data without obtaining source authority

### Requirement: Independent local book startup

The iOS app SHALL open a valid local ledger when AI preferences are unavailable. Background discovery SHALL read existing personal books without creating the initial personal registry or ledger.

#### Scenario: AI preferences cannot open
- **WHEN** the AI preferences store cannot open
- **THEN** the ledger remains available and the AI operation reports the storage failure

#### Scenario: Background refresh in the example
- **WHEN** the app receives a background refresh before the person starts a personal book
- **THEN** the next launch still opens the example and the personal ledger and registry remain absent

### Requirement: CSV delivery for a book
Both CSV delivery paths SHALL check the export permission of the selected book before releasing its records. Monthly files SHALL have distinct paths for distinct books.

#### Scenario: CSV export permission
- **WHEN** a viewer or editor requests a CSV through Shortcuts or the spreadsheet page
- **THEN** the app refuses delivery. An owner can export the same records.

#### Scenario: Distinct monthly files
- **WHEN** two books with the same display name and UUID prefix deliver a CSV for the same month to one folder
- **THEN** each book keeps its own file. Another delivery from the same book updates that book's file.

### Requirement: Review-bound conflict decisions
A decision SHALL cover the reviewed book, access and affected versions. A difference outside the event list SHALL never be reported as equality. Repeated acceptance SHALL create at most one resolution.

#### Scenario: Two opening corrections
- **WHEN** the same opening is changed to 100 and 200 offline
- **THEN** review shows both amounts and the person can select either

#### Scenario: Stale or interrupted choice
- **WHEN** another correction follows the comparison
- **THEN** choosing the rejected version requires fresh review and retrying an already accepted decision after interruption leaves its revision unchanged

### Requirement: Scoped record delivery
The app SHALL require export permission in the selected book for record CSV and PDF delivery, isolate concurrent files and retain the meaning of classifications and fees.

#### Scenario: Shared book
- **WHEN** the person requests a record export
- **THEN** an owner can receive the selected output and an editor or viewer cannot

#### Scenario: Mixed spending
- **WHEN** the person exports a 60 and 40 split or a transfer with a fee
- **THEN** each part is identifiable and the principal is distinct from the fee

### Requirement: Verify the final decision and delivery
A conflict choice SHALL match the accepted decision. A record export SHALL keep the selected book, current export authority and separate cash and allocation amounts until handoff.

#### Scenario: Two open reviews
- **WHEN** the first review completes and a second submits the opposite choice
- **THEN** the app rejects that choice without changing the accepted version

#### Scenario: Related record edits
- **WHEN** a conflicting edit creates a related payee or place
- **THEN** the person can review and apply the complete supported edit together

#### Scenario: Permission changes during delivery
- **WHEN** a book loses export permission while the delivery job starts
- **THEN** the app withholds the bytes and leaves no successful delivery

#### Scenario: Settings CSV
- **WHEN** Settings exports a split expense
- **THEN** the file identifies the allocations separately and counts the movement once

#### Scenario: Single foreign movement
- **WHEN** two versions have equal original amounts but different debits
- **THEN** review identifies both account effects and respects amount hiding

#### Scenario: Account statement PDF
- **WHEN** a transfer has a fee on the source account
- **THEN** the destination statement excludes the source fee allocation

### Requirement: Explain rejected changes and keep export meaning
Sync SHALL allow a safe decision on an incompatible category. Exports SHALL preserve economic amounts and scope.

#### Scenario: Conflict after a category change
- **WHEN** an offline expense can no longer use its category
- **THEN** the person can identify the problem and keep the current book without applying an invalid expense

#### Scenario: Two payees on a transfer
- **WHEN** a payee belongs to the fee or principal
- **THEN** conflict comparison identifies the component

#### Scenario: A retained deposit has no new cash movement
- **WHEN** a person exports a retained deposit
- **THEN** the retention and cash movement remain distinct and allocations cannot multiply the retained amount

#### Scenario: Delivery loses permission
- **WHEN** a cancelled delivery cannot resume because permission changed
- **THEN** the person can prepare a different authorized export without disclosing the cancelled file

#### Scenario: Rename a book
- **WHEN** a person exports the same month again after a rename
- **THEN** the same file is replaced and private mode conceals identifying paths

### Requirement: Independent restore selections

Restore SHALL keep a separate copy for each file selection.

#### Scenario: Independent restore selections

- **WHEN** a second restore starts before the first selection is released
- **THEN** neither selection can replace or remove the other copy
