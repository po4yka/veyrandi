---
paths:
  - Sources/VeyrandiApplication/Data
  - Sources/VeyrandiIntegrations/Data
  - Sources/VeyrandiPersistence/Data
  - Sources/VeyrandiApplication/Sync
  - Sources/VeyrandiIntegrations/Sync
  - Sources/VeyrandiPersistence/RelatedSync
  - Sources/VeyrandiCore/Domain/RecoveryRestore
  - Sources/VeyrandiUI/Data
  - Sources/VeyrandiUI/Sync
  - App/NativeSyncComposition.swift
  - App/NativePersonalSyncComposition.swift
  - App/NativeAutomaticBackupComposition.swift
  - App/NativeDeviceServices.swift
  - App/NativeOpenFailure.swift
  - App/NativeBackgroundSync.swift
  - Mac/MacBookSyncView.swift
  - Mac/MacSyncCareView.swift
  - Mac/MacSyncRemovalSheet.swift
  - Mac/MacRecoveryKitCode.swift
---
# local-data-services Specification

## Purpose
Define local data services on the device: export, backup, restore, and local source attribution. Keep financial facts exact and private, and give accurate recovery when an outcome is not confirmed.

## Requirements

### Requirement: Hidden local sources remain distinguishable without names or UUIDs
Local-book and export source selection SHALL show distinct localized neutral ordinal labels based on the complete registered descriptor order when hidden. A selected subset SHALL NOT renumber registered books. Visible mode SHALL keep each exact original descriptor name. The label projection SHALL reject duplicate, missing or foreign descriptors and SHALL confer no financial or registry authority.

#### Scenario: Two restored EUR books and one selected source
- **WHEN** two actual private restored books have adversarial same-currency names and the user hides amounts
- **THEN** local-book choices and export toggles have distinct full-registry ordinal labels; changing selected space does not reorder or renumber those choices

#### Scenario: Restore choices in hidden mode
- **WHEN** a person opens restore for a restored book while names are hidden
- **THEN** the disabled replacement control and recovery text use the registry ordinal and the file choice omits the folder name

#### Scenario: Select a replacement before deletion
- **WHEN** the first of three registered spaces is selected for deletion in hidden mode
- **THEN** the deletion review identifies space 1 and the remaining choices keep numbers 2 and 3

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
A device of the owner SHALL upload only records sealed under a key of its own iCloud copy, and only while no stop is stored on it (requirement "A device stops until the person answers"). A record of a key epoch without a key on the device SHALL hold the change token for three syncs of that epoch only; when the key arrives later, the device SHALL fetch the zone again from the start.

#### Scenario: Copy deleted and turned on again
- **WHEN** device B deletes the iCloud copy and turns sync on again, and device C with one waiting command then syncs
- **THEN** C stops, iCloud holds no record of C, and the command of C still waits

#### Scenario: Key that never arrives
- **WHEN** iCloud holds a record of epoch 7 and a device without that key syncs four times
- **THEN** the first three syncs keep the change token, the fourth moves it on, and the record stays counted as unreadable

#### Scenario: Key that arrives later
- **WHEN** the key of epoch 7 arrives after the token moved on
- **THEN** the next sync reads the record and counts no unreadable record

#### Scenario: A member leaves before another owner device syncs
- **WHEN** a member leaves a shared book and the next sync starts on an owner device that joined with the recovery kit and has no access record
- **THEN** that device removes the grant and rotates the key before it uploads any waiting command

#### Scenario: Missing key after a member removal
- **WHEN** the directory names a newer epoch and the editor cannot open its key or the grant lacks it
- **THEN** the command stays on the device and no command goes to the shared book under an older key
- **AND** after the key becomes available the command uploads once under the current key

#### Scenario: The key rotates during download
- **WHEN** an editor starts sync with a valid key and the owner rotates it during the download
- **THEN** the editor checks the role and current key again before sending any record
- **AND** a missing or damaged grant keeps the command local until the editor can send it once with the new key

#### Scenario: Book that had a member removal
- **WHEN** a device that holds epoch keys 1 to 3 of a copy moves to a new copy and then saves a record
- **THEN** the record is sealed under the key of the new copy, and the device holds no epoch key of the old copy

#### Scenario: Interrupted move
- **WHEN** a device stops while it enters a new copy
- **THEN** at its next start it holds the complete key set and state of the old copy or of the new copy, with the kit marks and the left copies that belong to it, and seals no record of one copy under a key of the other

#### Scenario: Sync state of another copy
- **WHEN** a device starts and finds a sync state that holds another salt than the copy in its Keychain item
- **THEN** it drops that sync state, starts a new one, and counts a record as uploaded only when the zone of its copy holds it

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
Remove device SHALL replace the iCloud copy of the book with a new copy under a new book key and a new recovery kit, and the removed device SHALL get neither. Only a device of the owner's iCloud account SHALL remove a device, and a record that another account writes in a shared zone SHALL change no key and no sync state. Join with the current kit SHALL let a removed device sync again. The confirmation SHALL state what the removal does and its limits.

#### Scenario: Removal during a sync of the removed device
- **WHEN** device A removes device B while B's sync is between its download and its own device record write
- **THEN** B's next sync uploads nothing, shows that sync stopped, and keeps B's records

#### Scenario: Removal from another account
- **WHEN** an editor signed in to another iCloud account writes a device record and a grant record in the zone of a shared book
- **THEN** every device of the owner keeps sync on and keeps its keys, lists no device for that record, and a removal writes no grant for it

#### Scenario: Removed device with a waiting command
- **WHEN** device B has one waiting command, device A removes B, and B then syncs
- **THEN** B uploads nothing, the new iCloud copy holds no record of that command, and the record stays on B

#### Scenario: Join after a removal
- **WHEN** a removed device joins again with the kit that the latest removal showed
- **THEN** it syncs, and the other devices list it again

#### Scenario: Removal confirmation states the limit
- **WHEN** the person asks to remove a device
- **THEN** the confirmation says that the removed device keeps the records that it already has, that each other device needs the kit code of the new kit and that only the Apple Account stops the writes of a removed device (a sign-out on that device, or a password change with the removal from the device list), and that the person does this first when a removal does not complete
- **AND** in a shared book it says that sharing stops and that the person invites the members again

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
encrypted artifact, logs or diagnostic reflection. The app SHALL show the code
in groups of four characters with no added character. A copy of the code SHALL
hold the complete code, stay on this device and expire after two minutes.
The restore form SHALL NOT cause the system to offer to save the code as a
password.

#### Scenario: Copy the recovery code
- **WHEN** the person copies the recovery code and puts it in the restore field, with or without spaces between the groups
- **THEN** the code opens the backup
- **AND** the copy does not go to other devices and leaves the clipboard after two minutes

#### Scenario: Leave the restore form without a restore
- **WHEN** the person enters the recovery code and the name of the new space, then closes the form or changes the text size
- **THEN** the system does not offer to save the recovery code as a password
- **AND** the code field hides its text

#### Scenario: Discard a prepared file
- **WHEN** the person confirms the deletion of a prepared file that is not in delivery
- **THEN** the app deletes the prepared bytes and their key, the file leaves the unfinished files, and the records do not change
- **AND** the app does not delete a file that the person saved before

#### Scenario: Real encrypted artifact and recovery
- **WHEN** the person confirms the generated recovery code and saves the encrypted synthetic snapshot
- **THEN** the real cipher authenticates and recovers the complete original snapshot with that code, the stored artifact contains no readable financial values or recovery key, and reopening the local file retains the same artifact identity

#### Scenario: Original prepared bytes survive interrupted local delivery
- **WHEN** JSON disclosure or the exact separate encrypted recovery code has been explicitly reviewed and local delivery fails, is cancelled or has an unknown outcome
- **THEN** until the person discards the file, retry retains the original prepared artifact identity, exact bytes and recovery code rather than encoding another snapshot or minting another key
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
- **AND** the message names the recovery code and tells the person to enter it again or to choose another file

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

### Requirement: Restore when the selected space cannot open

When the registry and the device settings are readable and the selected space cannot open, the failure screen SHALL offer Restore local backup together with Retry. The restore SHALL use the same recovery code, review, and confirmation as a restore from Settings. It SHALL bind its authority to the exact registry basis, because it cannot read the selected ledger. Only the failure screen SHALL permit this authority, and acceptance SHALL check that the space still cannot open. The restore SHALL create a new private space, select it, and keep the files that cannot open without a change. The receipt SHALL name the space that could not open.

#### Scenario: The selected ledger is damaged

- **WHEN** the selected ledger cannot open and the person restores a backup from the failure screen
- **THEN** the restored space opens, the damaged file keeps its exact bytes, and the registry keeps both spaces

#### Scenario: The layout changes during the restore

- **WHEN** the keyboard opens, the device turns, or the window size or the text size changes while the restore form is open from the failure screen
- **THEN** the form stays open and keeps the entered name and the selected backup

#### Scenario: The registry changes before acceptance

- **WHEN** the registry basis changes after the review of such a restore
- **THEN** the restore is rejected and no space is added

#### Scenario: Later backups and transfers

- **WHEN** a space that such a receipt names still cannot open
- **THEN** a new backup and the list of transfer spaces omit it, and the other spaces continue to work
- **AND** the local backups from before that restore stay in addition to the last seven
- **AND** the automatic run keeps the folder file from before that restore until the person uploads a new one

#### Scenario: Another space cannot open

- **WHEN** a space that no such receipt names cannot open
- **THEN** a new backup fails, reports the failure, and keeps the earlier backups

### Requirement: Nightly copy in the file sync folder

When Automatic backup is on and the person chose a file sync folder, the automatic run SHALL also update the encrypted file in that folder, at most one time after each 03:00. A failed local backup SHALL stop the copy. A file that changed elsewhere SHALL stay as it is. A file that is missing from the folder SHALL be written again. The Backup group SHALL report a file that the run could not update, also after a restart, until a copy succeeds. When Automatic backup is off, only the person starts a copy.

#### Scenario: The copy is due

- **WHEN** the automatic run starts after 03:00 and the folder has the file that this device wrote before 03:00
- **THEN** the file holds the current encrypted records and shows the new upload date

#### Scenario: The folder copy fails after the local backup

- **WHEN** the local backup is saved and the folder cannot be written
- **THEN** the local backup stays, the failure is reported, and the next automatic run tries the copy again

#### Scenario: Another device changed the file

- **WHEN** the file in the folder is not the file that this device wrote
- **THEN** the automatic run does not write it, and the person selects Restore or Replace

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

#### Scenario: Book deletion during device removal
- **WHEN** a device has started to publish a replacement key and removal is incomplete
- **THEN** both local and cloud deletion wait until removal completes
- **AND** cleanup for a deletion reviewed earlier keeps the pending removal and its keys

#### Scenario: A join stops after the device saves the new key
- **WHEN** a device joins a new copy but cannot update the separate deletion target
- **THEN** a deletion uses the account and generation saved with the new key
- **AND** the next sync repairs the separate target only in that account

#### Scenario: Replacement and account change
- **WHEN** a device retries or checks a deletion after another device creates a replacement or the person changes account
- **THEN** the replacement survives and absence on a different account cannot confirm deletion

### Requirement: Missing cloud recovery key
When an enrolled owner loses access to the cloud recovery key, sync SHALL retain local records and pending writes. It SHALL distinguish a surviving copy from a removed copy. Sync SHALL continue only after the person answers on that device.

#### Scenario: Cloud key returns
- **WHEN** the cloud key disappears while the data zone remains and the owner has a pending edit
- **THEN** the app reports the missing recovery key and sends no writes, also after the key returns
- **AND** when the person answers "No" to the question, the device writes its key record back and sends the edit

### Requirement: Silent updates for shared books
The app SHALL register silent database subscriptions in both the private and shared CloudKit databases.

#### Scenario: One subscription fails
- **WHEN** registration fails for one database
- **THEN** the app still attempts registration in the other database

#### Scenario: Silent update runs out of time
- **WHEN** the sync that a silent notification starts runs for 25 seconds
- **THEN** the app cancels it and starts no further book, and a book whose sync stops counts as a failure in the fetch result

### Requirement: Visible shared record authors
The app SHALL identify the current share participant and resolve accepted authors visible to that participant.

#### Scenario: Owner and editor exchange records
- **WHEN** the owner and an accepted editor sync a shared book
- **THEN** each device can identify the other person's records and distinguish its own records

### Requirement: Member device key for shared book keys
After a join, a member device SHALL make a key pair on the device and SHALL publish the public key with proof that the device holds the invitation secret. The owner SHALL seal book keys only for a public key with a valid proof, and SHALL sign them. The member device SHALL accept only keys that the owner of its invitation signed. The private key SHALL stay in device-only protected storage.

#### Scenario: Key rotation after confirmation
- **WHEN** the owner rotates the book key after it confirmed the device key of an Editor or a Viewer
- **THEN** the member device opens the new key with its private key
- **AND** the invitation secret opens no key of the book

#### Scenario: Substituted public key
- **WHEN** the published public key of a member with one device is replaced without the invitation secret
- **THEN** the owner seals no key for the replaced public key and shows that the member needs a new invitation
- **AND** the commands of the member device wait until it joins with a new invitation

#### Scenario: Keys without the signature of the owner
- **WHEN** an Editor replaces the sealed keys of a member or of an open invitation with other keys for the same public key
- **THEN** the member device keeps its keys, uploads nothing, and asks for a new invitation
- **AND** no device joins with the replaced keys

#### Scenario: Unusable public key
- **WHEN** a person with the invitation secret publishes a public key that no key can be sealed for
- **THEN** that invitation ends, the book key rotates, and the sync of the owner continues

#### Scenario: Damaged or older key list
- **WHEN** an Editor adds a false epoch to the directory or puts an older version of it back, and the owner syncs
- **THEN** the owner device writes the keys that it knows again and uploads its commands

#### Scenario: Owner device with another recovery kit
- **WHEN** the recovery kit of an owner device is not the kit of the current iCloud copy
- **THEN** the device changes no grant, no key, and no person, and an invitation or a removal asks for sync first
- **AND** it uploads nothing while a key rotation is open

#### Scenario: Replaced book key
- **WHEN** a sync replaces a book key of the device with another key for the same epoch
- **THEN** the device reads the full copy again and sends each of its commands that the new key does not open

#### Scenario: Older signed keys
- **WHEN** the directory holds an older sealed grant that lacks the key of the newest epoch
- **THEN** the commands of the member device wait and none goes to the book under an older key

### Requirement: Invitation secret ends after the first confirmed join
The invitation secret SHALL open book keys only until the owner confirms the device key of the member. After the confirmation the owner SHALL remove the keys that the secret opens, and the member device SHALL delete the secret. After the expiry of an invitation the owner SHALL seal no new key with its secret, and the invitation SHALL join no device.

#### Scenario: Old invitation after confirmation
- **WHEN** a person uses an invitation after the owner confirmed the device key of its member
- **THEN** the join fails as an invitation that is no longer available
- **AND** the device that tried holds no book key

#### Scenario: Join before the owner syncs
- **WHEN** a member joined and the owner did not sync yet
- **THEN** the member reads the book with the keys that the invitation secret opens
- **AND** the device keeps the secret until the first keys sealed for its public key open

#### Scenario: No device key before the expiry
- **WHEN** a person joined, their device published no key, and the invitation expires
- **THEN** the invitation ends, the book key rotates, the person stays on the book, and the owner sees that the person needs a new invitation

#### Scenario: Device key after the expiry
- **WHEN** iCloud saved the public key of a device after the expiry of its invitation
- **THEN** the owner seals no key for that device, the invitation ends, and the book key rotates

#### Scenario: Rotation after the expiry
- **WHEN** the owner rotates the book key while an invitation is open but expired
- **THEN** the secret of that invitation opens no new key, and a join with it fails as expired, also for a person who is already on the book

### Requirement: One invitation joins one device
An invitation SHALL join one device. The owner SHALL be able to make an invitation for another device of a person who is already on the book, SHALL see it until a device confirms it, and SHALL be able to revoke it. An end of that invitation SHALL keep the person and their other devices on the book.

#### Scenario: Second device of a member
- **WHEN** a member joins on a second device with its own invitation and the owner then rotates the key
- **THEN** both devices open the new key

#### Scenario: Two devices use one invitation
- **WHEN** two devices join with the same invitation before the owner syncs
- **THEN** the device that published its key first stays on the book, and the other device asks for a new invitation

#### Scenario: Join that stops halfway
- **WHEN** the app stops during a join before the device stores the keys of the invitation or makes the book
- **THEN** the device asks for an invitation, and the same invitation joins it

#### Scenario: Invitation with another owner key
- **WHEN** a member device joins its book again with an invitation that has a different owner key
- **THEN** the join fails and the device keeps its keys

#### Scenario: Revoke the invitation of a second device
- **WHEN** the owner revokes an open invitation of a person who has another device on the book
- **THEN** the book key rotates, the first device opens the new key, and the revoked invitation joins no device

### Requirement: Invitation form
An invitation SHALL be text that a person pastes into the join page. The app SHALL NOT accept an invitation through the custom URL scheme.

#### Scenario: Custom scheme invitation
- **WHEN** the app receives a `veyrandi://join` address
- **THEN** it opens no join page and changes nothing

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
- **THEN** the next launch still opens the welcome, or the example if the person selected it, and the personal ledger and registry remain absent

### Requirement: Background change of related data

A background sync that changes the ledger or the life book of a personal book SHALL make the open app read both again. A read that finishes late SHALL NOT replace a newer life book. When the life book cannot open, the sync of the ledger SHALL continue.

#### Scenario: A warranty from another device

- **WHEN** a background sync brings a warranty and no ledger change
- **THEN** the open app reads the life book again and schedules its reminder

#### Scenario: A late read

- **WHEN** a read of the life book finishes after a save of the same book
- **THEN** the app keeps the saved book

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

### Requirement: A device stops until the person answers
A device SHALL store a stop when the key record in the default zone is not one that it knows, when the zone of its copy is missing and the person did not answer "No" for it, or when another zone holds a grant of a later removal for it. While stopped it SHALL not sync and SHALL write no key record, also while sync is off. Only an action of the person on that device SHALL end the stop: an answer, a kit proof, a removal that completes, or "Start again on this device".

#### Scenario: Copy replaced by a removed device
- **WHEN** device C entered the new copy, and removed device B then replaces the key record in the default zone with a key record of its own and writes a grant for C with a kit that B chose
- **THEN** C stops and moves to no copy, because the person holds no kit code that matches
- **AND** when the person answers "No", C writes its own key record back with a conditional save and syncs with its own copy

#### Scenario: Key record that comes back
- **WHEN** device C read the signal of a removal and stopped, and removed device B then writes the old key record back
- **THEN** C's next sync uploads nothing, downloads no command, and still shows the question

#### Scenario: Key record in the preparing phase
- **WHEN** a device that holds no turn on mark for it reads a key record in the preparing phase
- **THEN** the device makes no zone and stops

#### Scenario: Old key record restored
- **WHEN** removed device B restores the key record from before its removal, and device A, which made the removal, then syncs
- **THEN** A syncs in the new copy, writes no key record, and shows the notice that the key record in iCloud is that of an earlier copy
- **AND** when the person selects "Write the key records of this copy", A writes the key record of the new copy with a conditional save

#### Scenario: Key record in the retired phase
- **WHEN** a device reads the key record of its own copy in the retired phase
- **THEN** the device stops and shows the question

#### Scenario: Zone key record deleted
- **WHEN** removed device B deletes the key record in the zone of the new copy, and a device of that copy then syncs
- **THEN** the device syncs, and shows a notice with the action "Write the key records of this copy"
- **AND** when the person selects it, the device writes the key record into its zone again

#### Scenario: Grant of a later removal
- **WHEN** device A removes device B, B writes the old key record back and makes the old zone again, and device C, whose grant is in the new zone, then syncs
- **THEN** C stops, uploads nothing, and shows first that a device was probably removed and that the kit code is necessary

#### Scenario: Copy that does not continue the copy of the device
- **WHEN** a stopped device answers "Yes", and the person enters a kit or a kit code of a copy whose key record holds no valid parent proof for the copy of this device
- **THEN** the device enters no copy, keeps the stop, shows the copy check of that copy, and says that this copy does not continue the copy of this device

#### Scenario: Other copy that the person does not know
- **WHEN** removed device B makes a zone with a grant for device A under a kit that B made, and its key record holds no valid parent proof for A's copy
- **THEN** A stores no stop, syncs in its own copy, and asks whether a device of the person shows that copy check
- **AND** when the person answers "No", the same zone gives no screen again

#### Scenario: Save that fails after the answer No
- **WHEN** the person answers "No" on a stopped device, and the conditional save of its key record fails
- **THEN** the stop ends, the device syncs in its own copy and shows the notice, and the same record in the default zone does not stop it again

#### Scenario: Grant that the person refused
- **WHEN** device C is still in the copy from before the removal of device B, B made the zone of that copy again with its stored key record and makes a zone whose key record holds a valid parent proof for that copy, with a grant for C that holds a kit that B made, C stops, and the person answers "No"
- **THEN** C syncs with its own copy, and the same zone does not stop C again

#### Scenario: Refused zone that changes
- **WHEN** the person answered "No" for a zone, and the key record or the grant for this device in that zone then changes
- **THEN** the device does not treat that zone as refused, and stops when it holds a grant of a later removal

#### Scenario: Notice for a safe change
- **WHEN** the key record in the default zone is that of a copy that the device left
- **THEN** the device syncs in its own copy and shows a notice, and stores no stop

#### Scenario: Count of stops
- **WHEN** a device stops for the third time since it entered its copy
- **THEN** the question screen says what the device read and shows the count 3

#### Scenario: Zone of the own copy is missing
- **WHEN** a device reads the key record of its own copy and the zone of that copy does not exist
- **THEN** the device stops and shows the question

#### Scenario: No with a missing zone
- **WHEN** a stopped device has no zone of its own copy in iCloud, and the person answers "No"
- **THEN** the device writes nothing, makes no zone, ends the stop, does not sync, and shows that the copy was removed
- **AND** its next start stores no stop for the missing zone

#### Scenario: Turn on after a stop for a missing zone
- **WHEN** a device stopped because the zone of its copy is gone, the person answered "No", and the person then selects "Delete iCloud copy" and turns sync on again on that device
- **THEN** the device makes a new copy whose key record holds a parent proof for the lost copy, and another device of the lost copy enters it with the new recovery kit

#### Scenario: Removal after a stop for a missing zone
- **WHEN** a device stopped because the zone of its copy is gone, the person answered "No", and the person then starts Remove device on it
- **THEN** the removal starts without a sync, counts the missing zone as deleted, and the device syncs in the new copy when the removal is complete

#### Scenario: Damaged key record
- **WHEN** the read of the key record succeeds and gives a record that the device cannot decode
- **THEN** the device stores the stop and writes nothing

#### Scenario: Sync off during a stop
- **WHEN** device C stored a stop, the person turns sync off on C, and then starts a join on C
- **THEN** C shows the question first, and refuses each kit that C held before for a copy that is not C's last copy

#### Scenario: Turn on that was interrupted
- **WHEN** a device wrote a key record in the preparing phase at turn on and stopped before the phase was active, and it starts again
- **THEN** it stores no stop and completes the turn on with the same key and the same kit

#### Scenario: Turn on over a key record without an open copy
- **WHEN** the default zone holds an active key record, no zone of the book holds a key record, and the person turns sync on
- **THEN** the device writes its own key record over it with a conditional save and makes a new copy

#### Scenario: Turn on while a copy is open
- **WHEN** a zone of the book holds its key record, and the person turns sync on on a device with sync off
- **THEN** turn on is refused, and the message names Join and the deletion of each copy

### Requirement: Device removal replaces the iCloud copy, the book key, and the kit
Remove device SHALL remove the devices that the person selects and SHALL create a new book key, a new recovery kit, and a new iCloud copy that holds the book under the new key. The person SHALL confirm the new kit before any write to iCloud. The old kit and the old book key SHALL open nothing in the new copy. The removal SHALL be complete when the new zone holds its key record. In a shared book the removal SHALL end sharing.

#### Scenario: Removed device keeps its keys
- **WHEN** device A removes device B, B keeps its book key and the old kit, and A then saves a record
- **THEN** B cannot open that record, and B still holds the records that it had before

#### Scenario: Old kit after a removal
- **WHEN** a device tries to join with the kit from before the removal, and iCloud holds no zone of the old copy
- **THEN** the join fails with the wrong-kit message and changes nothing

#### Scenario: Join with the new kit
- **WHEN** a new device joins with the kit that the removal showed
- **THEN** it syncs every record that the new copy holds, including those from before the removal

#### Scenario: Removed device writes into the new copy
- **WHEN** removed device B writes a command sealed under a key of the old copy into the zone of the new copy
- **THEN** every device of the new copy counts one unreadable record and does not have that command

#### Scenario: Record of no value under the name of a command
- **WHEN** removed device B writes a record of no value into the new zone under the name of a command before device A uploads that command
- **THEN** A does not count the command as uploaded, replaces the record with the sealed command, and a new device that joins gets the command
- **AND** when B replaces it three times, A keeps the command in its waiting set and says that another device changes the records of the copy

#### Scenario: Command save that reports a changed record
- **WHEN** the save of a command reports that the record on the server changed, and the record under that name does not open under a key of the copy
- **THEN** the device replaces that record with the sealed command and does not leave the command waiting in silence

#### Scenario: Command made during a removal
- **WHEN** the person saves a record on device A after the removal started and before it is complete
- **THEN** A uploads nothing to the old zone, and uploads that command to the new copy after the removal

#### Scenario: Removal that starts during a stop
- **WHEN** a stop is stored on device A and the person starts Remove device
- **THEN** the removal starts from the records that A holds, without a sync, and says so

#### Scenario: Deleted command record
- **WHEN** removed device B deletes the record of a command from the zone of the new copy, and a device that holds that command then syncs
- **THEN** that device uploads the command again

#### Scenario: Side store record of another device
- **WHEN** a device finds in the zone a side store record that opens under the key of the copy and differs from its local value
- **THEN** the device does not replace it by this rule, and the conflict rule of today applies

#### Scenario: Records that the removing device cannot open
- **WHEN** the person asks to remove a device on a device where two records wait for an epoch key
- **THEN** the removal shows that two records will not be in the new copy, and continues when the person confirms

#### Scenario: Interrupted removal
- **WHEN** the removal stops after the new zone was written and before its key record was written
- **THEN** no other device can enter the new copy, and the next sync of the removing device completes the removal with the same kit and the same devices

#### Scenario: Interrupted update of the deletion target
- **WHEN** the removing device saves the new sync state but cannot save the new copy generation for deletion
- **THEN** the removal stays pending until the original account saves the new target, even if the sync state already names the new zone
- **AND** while the key write or its recovery is pending, a request to delete the cloud copy waits without deleting the local book
- **AND** deleting the copy after the removal deletes the new zone before the device confirms deletion

#### Scenario: Lost reply
- **WHEN** the write of the key record into the new zone succeeds and the removing device does not get the reply
- **THEN** its next sync finds that key record in the new zone and completes the removal without a second copy

#### Scenario: Signal that cannot be written
- **WHEN** a removal is complete, and three conditional saves of the key record in the default zone fail because another device changes it
- **THEN** the removing device syncs in the new copy, saves nothing without the condition, and shows that the other devices got no signal and need the kit code

#### Scenario: No deletion after step 6 started
- **WHEN** the removing device started the write of the key record into the new zone, and the person then turns sync off or installs the app again while that key record is not in the zone
- **THEN** the device does not delete the new zone, offers no Cancel, writes the key record again, and completes the removal

#### Scenario: Sync off while the key record cannot be saved
- **WHEN** the person turns sync off after step 6 starts and all attempts to write the key record fail
- **THEN** the device keeps the pending removal and the request to turn sync off without entering the unfinished copy
- **AND** the next successful sync completes the removal and turns sync off, and the remaining devices can join with the same kit

#### Scenario: New zone deleted after step 6 started
- **WHEN** removed device B deletes the new zone after the removing device started the write of its key record
- **THEN** the removing device makes the zone again, writes the records and the key record again, and completes the removal with the same kit

#### Scenario: Removal that continues during a stop
- **WHEN** a removal is not complete and a stop is stored on the removing device
- **THEN** the removal continues without an answer, and the stop ends when the removal is complete

#### Scenario: Delete the earlier copies
- **WHEN** the person selects "Delete the earlier copies" on a device
- **THEN** the screen shows the number of zones, and the device deletes each zone of a copy that it left or of another copy that a joining removal of this device named, and no other zone; a zone that only a parent list names stays

#### Scenario: Cancelled removal
- **WHEN** the person cancels a removal after the new kit was shown and before the write of the key record into the new zone started
- **THEN** the key record in the default zone stays, iCloud holds no zone of the cancelled copy, and the screen says that the shown kit is not valid

#### Scenario: Pending removal after a reinstall
- **WHEN** the app is installed again on a device whose removal was complete in iCloud and not yet ended on the device
- **THEN** the device keeps the new zone, deletes the old zone, writes the signal, and a join with the kit of that removal enters the new copy
- **AND** when the write of the key record into the new zone had not started, the device deletes the unfinished zone and says that the removal was not done

#### Scenario: Devices that did not confirm
- **WHEN** device A removed device B and device C has not entered the kit code
- **THEN** A shows the kit code and lists C as not confirmed, until C writes its device record with its date of entry in the new copy
- **AND** when C's device record is missing in the new copy, A lists C as not confirmed

#### Scenario: Removal in a shared book
- **WHEN** the owner removes a device of a shared book
- **THEN** the new copy has no share, each member keeps a read-only local copy, and the owner can invite each member again

### Requirement: A device enters a copy only with a kit proof
A device SHALL enter a copy only with the whole kit, or with the kit code of the kit in its grant, and only when the kit opens the key record in the zone of that copy. It SHALL accept no kit that it held before, except for its own last copy. A device that has a last copy SHALL enter only a copy whose key record holds a valid parent proof for it. The key record in the default zone SHALL have no part in the proof.

#### Scenario: Remaining device confirms with the kit code
- **WHEN** device A removes device B, and the person enters the kit code that A shows on device C
- **THEN** C opens its grant, moves to the new copy, opens A's new records, and uploads its waiting commands under the new key

#### Scenario: Removed device restores the key record before a device syncs
- **WHEN** device A removes device B, B writes the old key record back, makes the old zone again, and deletes the grant for device C, and C then syncs
- **THEN** C syncs in the old copy and shows no question
- **AND** when the person enters the kit code that A shows in the sync settings of C, C moves to the new copy

#### Scenario: Join while the key record in the default zone is that of another copy
- **WHEN** a new device joins with the kit of the new copy while the default zone holds the key record of the old copy
- **THEN** the device enters the new copy, and stops at its first sync
- **AND** when the person answers "No", the device writes the key record of the new copy into the default zone and syncs

#### Scenario: Copy that is not open
- **WHEN** the person enters a kit on a device, and a zone of the book holds no key record
- **THEN** the device does not show the wrong-kit message for that zone, and says that a copy in iCloud is not open and that a device of that copy must write its key records

#### Scenario: Own last copy that a removed device made again
- **WHEN** a device with sync off joins with the kit of its last copy, and the key record in that zone differs from the one that the device stored
- **THEN** the device does not enter that copy

#### Scenario: Wrong kit code
- **WHEN** the person enters a kit code on device C that does not match the kit in C's grant
- **THEN** C changes no key, uploads nothing, and asks again

#### Scenario: Ten wrong kit codes
- **WHEN** device C got 10 wrong kit codes since it entered its copy
- **THEN** C accepts only the recovery kit

#### Scenario: Old kit in a copy of a removed device
- **WHEN** removed device B makes a copy of its own under the kit from before its removal, and the person enters that kit on device C
- **THEN** C refuses the kit, says that the newest kit is necessary, and moves to no copy

#### Scenario: Old kit in a grant
- **WHEN** removed device B makes a copy of its own under the kit from before its removal with a grant for device C, and the person enters the kit code of that kit on C
- **THEN** C changes no key and uploads nothing

#### Scenario: Grant that a removed device overwrites
- **WHEN** removed device B replaces the grant that a removal wrote for device C with a grant that holds a kit that B made, and the person enters the kit code that device A shows
- **THEN** C changes no key, asks again, and accepts the recovery kit that A shows

#### Scenario: Two zones that pass
- **WHEN** two zones hold a grant for device C whose kit has the kit code that the person enters
- **THEN** C enters no copy and asks for the recovery kit

#### Scenario: More than 20 grants
- **WHEN** more than 20 zones hold a grant for device C whose kit C never held and whose kit opens the key record of its zone
- **THEN** C derives no more than 20 kit codes and asks for the recovery kit

#### Scenario: Device without a grant
- **WHEN** the person answers "Yes" on a stopped device and no zone holds a grant for this device
- **THEN** the device asks for the recovery kit and accepts no kit code

#### Scenario: Entry without a stop
- **WHEN** device C did not stop, and the person enters the kit code of a later removal in the sync settings of C
- **THEN** C moves to the copy of that removal

#### Scenario: Two removals behind
- **WHEN** device A removes device B and later removes device D, and device C, which did not move after the first removal, gets the kit code of the second
- **THEN** C enters the copy of the second removal, because its key record holds a parent proof for the copy that C is in

#### Scenario: Removal by a device that joined after an earlier removal
- **WHEN** device A removes device B, a new device E joins the copy of that removal with its kit, E removes device D, and device C, which did not move after the first removal, gets the kit code that E shows
- **THEN** C enters the copy of E's removal, because its key record holds a parent proof for the copy that C is in

#### Scenario: Kit of another copy in the sync settings
- **WHEN** a device with sync on and no stop gets, in "Enter a new kit or kit code", the recovery kit of a copy that does not continue its own
- **THEN** the device enters no copy, keeps syncing in its own copy, and shows the copy check of that copy with the question

#### Scenario: Copy check is no input
- **WHEN** the person enters the copy check of a kit where a device asks for a kit code
- **THEN** the device changes no key and counts one wrong kit code

#### Scenario: Parent list that a removed device writes again
- **WHEN** removed device B, which holds the kit of device C's copy from its grant, writes the key record in the zone of that copy again with another parent list, and the person enters the kit code of that copy on device A, which is in the copy of another removal
- **THEN** A enters no copy, because that key record holds no valid parent proof for A's copy

#### Scenario: Copy made from the copy of another removal
- **WHEN** removed device B makes a copy whose parent list names device C's copy, with a grant for device A, which is in the copy of another removal
- **THEN** A does not count that grant as a grant of a later removal, and enters no copy with the kit in it

#### Scenario: Move deletes no zone
- **WHEN** a device that made its copy with a removal of its own moves to another copy with a kit proof
- **THEN** it deletes no zone

#### Scenario: Turn on after the copy was deleted
- **WHEN** the zone of a device's copy was deleted, and the person deletes the iCloud copy and turns sync on again on that device
- **THEN** the key record of the new copy holds a parent proof for the deleted copy, and another device of the deleted copy enters the new copy with the new recovery kit

#### Scenario: Join into a copy that does not continue the last copy
- **WHEN** a device with sync off joins with a kit that it never held, and the copy of that kit does not continue the last copy of the device
- **THEN** the device enters no copy and names "Start again on this device"

#### Scenario: Start again on this device
- **WHEN** the person confirms "Start again on this device" on a device with sync off
- **THEN** the device keeps its records, holds no kit mark and no last copy, and a join with the recovery kit of the current copy enters that copy

### Requirement: Remaining devices get the new kit in a grant
Each device SHALL publish a public key in its device record and SHALL keep the private key on the device only. A device record with another key SHALL be another device in the list. A removal SHALL write one grant with the new kit for each device that its list showed and that the person did not select, and only the private key of that device SHALL open it. The person SHALL be able to remove with no grants.

#### Scenario: Grant for another device
- **WHEN** device C reads the grant that a removal wrote for device D
- **THEN** C cannot open it

#### Scenario: Device record with another key
- **WHEN** a device record shows the name of device C with another public key than the record that device A read before
- **THEN** A lists it as another device with its own date of first read, and the list marks the two equal names

#### Scenario: Device that moves keeps its sync ID
- **WHEN** device C moves to the new copy with the kit code
- **THEN** C's device record in the new copy has the sync ID and the public key that C had in the old copy

#### Scenario: Device record with a sync ID of another key
- **WHEN** a device record holds the sync ID of device C and a public key that does not give that sync ID
- **THEN** the record counts as unreadable, is not in the list, and gets no grant

#### Scenario: Grant key after a reinstall
- **WHEN** the app is installed again on a device whose Keychain kept its grant key, and the device joins
- **THEN** its device record has the sync ID that it had before

#### Scenario: Deleted device record
- **WHEN** the device record of device C disappears from the zone after device A read it
- **THEN** A still lists C, with the mark that its record was deleted

#### Scenario: Device that joined after the list was shown
- **WHEN** a device joins after device A showed the removal list and before the removal is complete
- **THEN** that device gets no grant and needs the recovery kit

#### Scenario: Removal with no grants
- **WHEN** the person selects that each other device needs the recovery kit
- **THEN** the removal writes no grant, and each other device asks for the recovery kit

#### Scenario: Kit code with the kit
- **WHEN** the person opens "Show recovery kit" on a device of the copy
- **THEN** the screen shows the kit, its kit code, and its copy check

### Requirement: A joining removal joins the copies of two removals
When two copies continue the same copy, no device of one SHALL enter the other. A device that finds such a copy SHALL show its copy check and move nowhere. After the person confirms that copy, Remove device SHALL make a copy whose key record holds a parent proof for both, so that the devices of both enter it with a kit proof. It SHALL write grants only to devices of its own list. A removal SHALL delete only the zone that its device leaves and its own unfinished zone.

#### Scenario: Two removals at once
- **WHEN** device A removes B while device C removes D from the same copy, and both removals are complete
- **THEN** neither A nor C enters the copy of the other, with a kit code or with the recovery kit, and each shows the copy check of the other copy
- **AND** when the person confirms that copy check on A and removes D there, the key record of the new copy holds a parent proof for both copies, C enters it with its kit code, and neither B nor D holds its kit

#### Scenario: Removal on a device that did not read an earlier removal
- **WHEN** device A removed B, B took the signal and the grant away from device C, and the person later removes device D on C, whose list still shows B
- **THEN** A stops at the signal of C's removal and does not enter C's copy, also when the person answers "Yes" and enters the kit code that C shows
- **AND** when the person confirms C's copy on A and removes D there, C enters the copy of that removal with its kit code

#### Scenario: Joining removals on two devices at once
- **WHEN** the person makes the joining removal on device A and on device C at the same time
- **THEN** the key record of each new copy holds a parent proof for both old copies, neither device enters the new copy of the other, and each device deleted only the zone of the copy that it left
- **AND** one more joining removal on A makes a copy that C enters with its kit code

#### Scenario: Devices that the other copy does not list
- **WHEN** the person starts a joining removal on device A, and the device list of the other copy lacks device D of A's list
- **THEN** A's list shows D as selected with the mark that it is not in the other copy, and the person can change the selection

#### Scenario: Devices that are new in the present copy
- **WHEN** the person starts a joining removal on device C, and C first read the sync ID of a listed device after it entered its present copy
- **THEN** C's list shows that device as selected with the mark that it is new in this copy, and the person can change the selection

#### Scenario: Joining removal with no device selected
- **WHEN** the person starts a joining removal and selects no device
- **THEN** the removal makes a new copy and a new kit, and writes a grant for each device of its own list

#### Scenario: Device that only the other copy lists
- **WHEN** a joining removal on device A is complete, and device E is in the device list of the other copy and not in A's list
- **THEN** the new copy holds no grant for E, and E enters it with the recovery kit

#### Scenario: Kit of the other copy without a grant
- **WHEN** the other copy holds no grant for device A, and the person confirms that copy on A
- **THEN** A asks for the recovery kit of that copy, does not enter it, and uses it only for the parent proof

#### Scenario: Joining removal that is cancelled
- **WHEN** the person cancels a joining removal before the write of the key record into the new zone started
- **THEN** the device still shows the copy check of the other copy, and a new joining removal can start

#### Scenario: Earlier copies and a carried entry
- **WHEN** the key record of a device's copy names a parent that this device did not leave and that no joining removal of this device named, and the person selects "Delete the earlier copies"
- **THEN** the device does not delete the zone of that parent

### Requirement: Personal book sync between Mac and iPhone

The native Mac app SHALL support the same opt-in encrypted personal book as the iPhone app. The person SHALL be able to enable sync on either device and join from the other with the recovery kit.

#### Scenario: Join an existing personal book

- **WHEN** a person enters a valid recovery kit on the other device under the same iCloud account
- **THEN** the app opens the matching book and retains its other local books
- **AND** an invalid kit leaves the selected book intact

#### Scenario: Move the recovery kit without typing it

- **WHEN** a device shows the recovery kit
- **THEN** it shows the kit as a QR code that the join screen on iPhone can scan, and a Copy button
- **AND** the copied kit stays on that device and expires after two minutes; on Mac it is also marked as concealed, and it is removed when the person closes the kit or quits the app

#### Scenario: Add expenses on both devices

- **WHEN** each device records a different expense and both devices sync
- **THEN** both journals show each expense once and have the same account balance
- **AND** a repeated delivery preserves the event counts and balance

#### Scenario: An offline change waits for iCloud

- **WHEN** a person records an expense offline in a linked book
- **THEN** the expense remains in the local journal and a later successful sync delivers it to the other device

#### Scenario: Keep the local book private

- **WHEN** sync is off or the build has no iCloud entitlement
- **THEN** the person can use the local book without contacting CloudKit

### Requirement: Reconnect a kept book

The app SHALL let a person connect an authorized cloud copy after deleting its local book. The connection SHALL create a fresh local store. A retired store SHALL continue to refuse writes.

#### Scenario: Connect with a new local store

- **WHEN** the person deletes the local book and keeps its cloud copy, then connects that copy with valid recovery information
- **THEN** the app opens the cloud book in a new local store
- **AND** a reference to the retired local store still refuses writes

#### Scenario: Reconnect a shared book

- **WHEN** the person removes a shared book locally and then joins with a valid new invitation
- **THEN** the app opens the shared book in a new local store
