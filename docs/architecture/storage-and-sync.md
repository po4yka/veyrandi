# Storage and sync

The app stores financial records in SwiftData and syncs them through encrypted
CloudKit records. Local tests exercise personal sync, shared-book permissions,
conflicts and recovery with synthetic devices. A live exchange between two
Apple accounts still needs device verification.
The [product decisions](../product-decisions.md) and
[security and recovery contract](security-and-recovery.md) set the accepted scope.

The [financial model](financial-model.md) owns money and record meaning.
[Local storage](../features/experience/f-072-local-record-storage.md),
[sync recovery](../features/experience/f-073-sync-status-recovery.md), and
[backup and restore](../features/experience/f-074-backup-restore.md) define the
planned user outcomes. A selected framework must prove those outcomes.

## Initial local candidate

Use the local-only SwiftData ledger adapter behind `LedgerRepository`. Its
observed acceptance, replay, rollback and two-instance serialization checks are
recorded in `openspec/changes/archive/2026-11-15-complete-native-ui-inventory/evidence.md`.
Each commit saves changed ledger rows, the command receipt and the book header in
one transaction. A repository checks the header token before it reuses a read.
The event ID and operation ID identify event and receipt rows within the
book. Position specifies their order. A read checks each key against its
payload. A cold read still loads the complete book. The in-memory index
locates commands, events and the identities used to validate expense appends.
Receipt and revision rows can use lossless compression. Their full logical
contents remain available for replay and history. Manual exchange rates retain
individual rows in correction order. The sync store updates individual receipt
and pending-command rows when their contents change.
When a trash group reaches 30 days, the next writable access removes its ledger
payloads. Event and operation identities prevent a late replay. Opening the book
also retires the corresponding local attachments. The next backup excludes the
removed content from the book and its retained source history. Deleting an
existing backup requires a separate file selection and confirmation. Backups
store imported source history in compressed blocks. The decoder checks both the
size of each expanded block and the total expanded history before restoring it.

The app coordinates access to each store URL across processes. Operations that
need more than one store acquire the URLs in stable order. The records App Intent
opens an existing identity, registry and ledger for reading. Writable app sessions
perform trash maintenance for the selected book and its related stores.
The CLI creates its own book identity under the same file coordination rules.
Domain values, commands, and read projections must not
depend on `ModelContext` or persistence model objects. The adapter owns mapping,
context lifetime, save policy, and error translation. This proposal does not
approve a generic repository layer, cloud entitlement, or persistence extension.

The interface exposes bounded operations required by the product: read a scoped
snapshot, commit a reviewed command with an operation identity and expected
versions, find its prior outcome, and validate a declared current-format export
or restore. It returns saved, rejected, conflict, failed, or declared partial
results. A view cannot infer persistence from an optimistic in-memory mutation.

Keep local-only configuration explicit. Adding a cloud capability must not
silently enable synchronization of financial data. Credentials, evidence files,
and derived caches need their own ownership and lifecycle rather than being
included in every persisted financial model.

## Commit contract and evidence gate

Apple describes `ModelContext.transaction` as running a closure and then saving
pending inserts, changes, and deletes. That short contract does not establish
the full financial rollback behavior required here. Do not claim all-or-nothing
effects merely because an adapter calls this method. [Apple transaction reference](https://developer.apple.com/documentation/swiftdata/modelcontext/transaction(block:)).

Before choosing the adapter for ledger commitment, observe these boundaries:

- A transfer and its fee cannot leave an undisclosed partial account effect.
- A save failure preserves entered values and does not display a saved balance.
- A retried operation, including one interrupted after persistence but before
  acknowledgement, returns its prior result without duplicate movements.
- An atomic batch either has all declared effects or none. A deliberately partial
  import records its accepted subset and precise failed or excluded rows.
- Relaunch restores the same accepted operation state and consistent projections.
- Invalid or damaged current-format restore input is rejected before mutation;
  cancellation preserves existing records and shared contents.

Define isolation from unrelated pending context changes. Test thrown command
errors, failed saves, cancellation boundaries, interrupted acknowledgement, and
relaunch with the chosen current SDK. If observed behavior cannot satisfy a
contract, change the adapter or narrow the accepted operation before shipping.
Do not hide uncertainty behind a success dialog or an in-memory balance update.

Source ingestion separates received, validated, committed, and acknowledged
states. Advance a provider page cursor only after its declared local outcomes
and reconciliation state are persisted. A cursor cannot mean that every source
row became a confirmed expense. Keep rejected rows and retry policy explicit;
an interrupted page is recoverable through operation identity and source scope.

## Files, credentials, and recovery

Store credentials in Keychain with an explicitly non-synchronizing configuration.
Separate them by service, user, workspace, and connection where required. Do not
include credentials in database exports, attachments, logs, snapshots, or cloud
records. Credential deletion and provider revocation are different operations.

Store attachments in a separately managed protected file area. The database
retains identifiers, ownership, provenance, and availability. Define the selected
file protection and locked-state behavior before enabling a capture action.
Database and file writes are not assumed to share one atomic commit: use a
declared staging and recovery policy for incomplete files and references.

Backups state their space, record, settings, and attachment coverage. Validate
the complete current-format input and preview effects before a restore command.
Keep backup recovery separate from synchronization and provider reconnection.
An unavailable attachment leaves the financial record readable with a clear gap.
The app encrypts ledger commands, Life data and attachments before upload.
Attachment lists carry metadata. The app fetches the encrypted body when a person
opens the attachment. Overview and Purchases use the person's private database.
Key grants, device authorization and user-held recovery follow
[security and recovery](security-and-recovery.md).

Retention and deletion are scoped policies with authority checks. A local reset,
uninstall, sync opt-out, or participant removal is not proof that cloud records,
provider copies, backups, and other devices have been deleted. Preserve unrelated
work and report pending remote deletion according to the authorized feature.

## Write ownership and system entry points

Start with the host app as the financial write owner. System entry points use a
foreground or explicit handoff path for approved writes. Widgets consume minimal
dated read snapshots and expose freshness or unavailable state. A widget snapshot
is not a second ledger or a source of write authority.

An actor can serialize mutable adapter state inside one process. It is not a
cross-process lock for an app, widget, App Intent extension, or later companion.
Do not introduce shared-store multiwriter access as a side effect of an App Group.
Before adding background or extension writes, define interprocess coordination,
store access, idempotency, protection, cancellation, and recovery, then observe
concurrent failure cases. Future writers remain a separate implementation gate.

## Optional personal synchronization

Synchronization is opt-in, with mandatory end-to-end encryption
and visible opt-in account, container, status, pending work, and local-only alternatives. Local save success is distinct from
upload acknowledgement and from another device receiving the change. Sync must
not overwrite a reviewed correction or label an unresolved conflict as current.

Evaluate local persistence and cloud transport separately. Do not enable automatic
SwiftData cloud sync for plaintext financial models. An application-encrypted
envelope transport is the candidate for the required trust boundary; automatic
sync is not a selected ledger transport.
Apple documents that CloudKit cannot enforce unique constraints, requires optional
relationships, and does not guarantee atomic relationship changes. Automatic
sync therefore does not provide domain uniqueness or complete financial-event
assembly. Those invariants still need application validation and reconciliation.
[Apple SwiftData sync contract](https://developer.apple.com/documentation/swiftdata/syncing-model-data-across-a-persons-devices).

Do not weaken required domain values because transport relationships are optional.
An incomplete downloaded event remains incomplete until its required data is
available and checked. Decide conflict detection, event revisions, operation
deduplication, change checkpoints, deletions, and consistent projection publication
before selecting automatic sync or a separate transport adapter.

## Implemented personal sync

The sync unit is one accepted ledger command, encrypted as described in
[security and recovery](security-and-recovery.md). Sync is off by default and
per book. A large command uses a CloudKit asset on the same record. Its ciphertext
has the same authenticated header as an inline command. The ledger transaction
retains rejected command bodies before the device advances its sync cursor.
Saving a record never waits for iCloud; a row shows "Waiting to sync"
until iCloud acknowledges its command. The app syncs when it becomes active,
after a save, and every two minutes while it is active.

Every device applies all commands in one fixed order: order number, then commit
time, then command identity. A device gives a new command the next order number
after the newest command that it has, so the clock of a device cannot put a
command before a command that its device knew. The commit time orders only
commands with one number, such as two offline edits, and it stays the instant at
which a command applies. A command that sorts after the local ones is appended. A command that
sorts before a local one rebuilds the book from all commands in that order; the
rebuild raises the store access generation, so every older read and prepared
review becomes stale. A command that the order rejects (for example, two offline
edits of one record) is skipped on every device, so all devices keep the same
book, and the device shows it as a sync conflict until the person dismisses it.
Dismissing only hides the message: every device keeps every rejected command and
tries it again in each rebuild, so dismissing on one device cannot split books.
A record that fails authentication stays counted as unreadable until a readable
version arrives. An expired change token starts the fetch again from the start.

An order number cannot jump. A device raises the order by one for each command, so
each order below the order of a command exists. A command whose order is more than
1,048,576 (`NativeSyncCommand.maximumOrderGap`) above the newest accepted command
before it in the fixed order is refused on every device and shows as a sync conflict.
A refused command does not raise that order. The allowance covers commands that are
refused or that a device cannot read. The rule uses the commands only, not the
state of one device, so all devices refuse the same commands. A person who holds the
book key therefore cannot send one command that brings the order of a book to its
limit (2^62) and stops later commits. A device uploads its waiting commands in the
fixed order.

A sync runs in this sequence: check the key, download and merge, then upload.
Before each sync, a device of the owner compares its key with the key record in
iCloud. When the iCloud copy was deleted and another device turned sync on again,
the zone has a new key. The device then uploads nothing, keeps its waiting
commands, and reports that the person must turn sync off and join again with the
new recovery kit (`NativeSyncError.keyReplaced`). The join uploads the waiting
commands under the new key. A member of a shared book is not checked this way: a
link secret does not open the key record, and iCloud ends the access of a member
when the zone goes. The download comes before the upload, so a removed device reads
its removal before it sends a command. A fetch that fails stops the sync before
the upload, and the commands wait. The accepted device removal design replaces
the key check with a stop and a notice, and the removal record with a new copy;
its implementation is in progress
([Device removal](security-and-recovery.md#device-removal)).

A record of a key epoch that the device has no key for stays counted as
unreadable. It holds the change token for three syncs of that epoch
(`NativeSyncEngine.keyWaitLimit`), so that a key in transit can arrive; each of
those syncs fetches the same changes again. After that the token moves on. When
the key of such an epoch arrives later, the device fetches the zone once from the
start and reads the records. The sync state keeps the count for each epoch.
A reviewed restore installs a baseline in its new destination book. The baseline contains
the restored financial records and imported receipts. It carries a fresh identifier that
each later snapshot retains. Turning on personal sync creates a key and recovery kit
for the destination space. A new replica reads the encrypted baseline and replays the
destination journal. A book without a valid baseline must reproduce its records from its
journal before it can turn on sync.

A second device joins with the recovery kit. When the kit names another book, the
device verifies the kit against iCloud first, then adds a new local book with that
identity next to its books and opens it. Turn on saves the key and kit on the
device before iCloud gets the key record, so an interrupted Turn on resumes. Turning sync off on a device removes its
key and progress; iCloud and the other devices keep their copies.

## Shared books and authority

A shared book is one zone-wide `CKShare` on the zone of the book. The participant
reads the zone through the shared database. The
[selected shared-book design](security-and-recovery.md#selected-shared-book-design)
holds the keys, roles and revocation; fakes test it, and it is not observed on real
accounts yet.
Apple's sample demonstrates invitations, participant view/edit access, stopping
sharing, and removal of participation. It does not validate this application's
full owner/member/delete/invite/restore role matrix or SwiftData shared-book
integration. [Apple sharing sample](https://developer.apple.com/documentation/cloudkit/sharing-cloudkit-data-with-other-icloud-users).

The app has no operator server. CloudKit-supported permissions and the reviewed
key/command design must define enforceable remote authority. Hiding an action
in the UI
does not enforce a restriction against another client. Enable a product role only
when the selected mechanism can enforce its allowed operations; unsupported roles
or transitions need a different contract before shared writes are offered.
Invitations and synchronization do not expose a member's private spaces implicitly.

Keep offline edits and concurrent revisions in a recoverable conflict queue.
After revocation, owner changes, or account switching, recheck scope and authority
before accepting delayed work. An access-generation token can reject stale local
callbacks after an await; it does not replace server authorization or cancel a
write already accepted remotely. Record unresolved in-flight outcomes for review.

## Next decisions and limits

The first local phase includes accounts and currency units, opening balances,
operations and correction, transfers, optional categories, multiple fiat currencies,
attachments and file import. Prove each bounded vertical slice and then their
combined commit, restore, batch, replay and relaunch contract with synthetic
records. Later sync and sharing each need
separate permissions, device, conflict, deletion, and protection evidence.
Personal sync uses the CloudKit container `iCloud.dev.po4yka.veyrandi` in the
private database; the app entitlement names it. Shared books use the same container
and its shared database, with no new entitlement. This document creates no other
schema, environment, entitlement, or credential store. TDD applies when executable behavior enters scope.

Until first confirmed App Store publication, change the current design directly
and use fresh development/test stores. Do not add migrations, legacy decoders,
or backward compatibility paths. This rule does not authorize deleting existing
local records or another contributor's stores.

## Source folders

The folders of `Sources/VeyrandiPersistence` have this order. A folder uses
only folders of an earlier item in this list. `Life` also uses the money wire
of `Purchases`, and the three folders at the end of this section use each
other.

1. `Store`: the store foundation. It holds the persistence error, the book
   directory and its file protection, the store gate, and the local book
   registry record that the gate reads to refuse a deleted book.
2. `Ledger`: the ledger wire format, the ledger store, and the related-ledger
   access that the other book stores use.
3. The stores of one feature each: `Attachments`, `Analysis`, `Connectors`,
   `Entry`, `Life`, `Overview`, `Planning`, `Preferences`, `Purchases`, and
   `Agent`.
4. `Sync`: the sync state and the sync journal of one book.
5. `RelatedSync`: the sync of the documents of a book other than the ledger.
   It uses the feature stores.
6. `Data`: the local data registry, export, restore, and deferred delivery.
   It uses all the stores.

Three folders still use each other: `Ledger`, `Attachments`, and `Sync`. When
the ledger store purges an event, it retires the attachments and the sync
payloads of that event. The ledger store also writes the sync snapshot in its
book header. The attachment store and the sync state read the ledger store.
Each of these ties needs a design decision before it can change.

## Checks

[Rules and their checks](../rules.md) maps the rules of this document to these checks:
[`keychain-scope`](../rules.md#source-rules), [`swiftdata-cloud-sync`](../rules.md#source-rules), [`model-container-owner`](../rules.md#source-rules), [`cloudkit-container`](../rules.md#repository-rules).
