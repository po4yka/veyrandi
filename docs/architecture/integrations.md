# Integrations and system entry points

Status: target architecture. Currency rates, statistics, file import, the personal
API, widgets, and App Intents are implemented; the connector flows remain planned.

Use the [architecture overview](../architecture.md), [module contracts](module-contracts.md),
[financial model](financial-model.md), [storage and sync](storage-and-sync.md), and
[execution and privacy](execution-and-privacy.md) for the common boundaries.
The [connector family](../connectors/README.md) and
[automation family](../automation/README.md) own detailed contracts and journeys.

## Compiled contributor adapters

A financial plugin is reviewed Swift source bundled in an application build.
App composition registers a stable connector identifier, manifest, and factory.
Users receive code through an app update. Local or reviewed data-only
configuration can enable a bundled adapter; it cannot
install executable code or arbitrary provider scripts. No operator configuration
server is selected.

The proposed contribution location is `Integrations/<connector-id>/Sources/`,
with its manifest, source contract and tests beside it. A selected slice defines
explicit SwiftPM/XcodeGen wiring; the path does not register an adapter by itself.
An adapter needs no separate target, SDK or extension. Compiled adapters share
the app process; protocols do not sandbox malicious code.

Each manifest declares source/API revision, maintainer, data rights, eligibility,
datasets, history limits, read scopes, approved request and authorization origins,
authentication route, fees, backend requirements, and unsupported operations.
Reject duplicate IDs and incomplete authority declarations before discovery.
Unknown coverage remains unknown. Registry presence does not prove provider access.
See [connector architecture](../connectors/architecture.md) and
[contributor acceptance](../connectors/contributing.md).

## Host and source responsibilities

| Owner | Responsibility | Boundary |
| --- | --- | --- |
| Source adapter | Describe supported requests, decode responses, normalize source evidence | No ledger handle, UI prompt, autonomous retry, or financial execution |
| Integration host | Auth sessions, credential handles, approved transport, origin/redirect checks, pagination and retry | Only current selected source, accounts, datasets and read rights |
| Application | Eligibility, authorized scope, run orchestration, review, reconciliation and commit commands | Recheck authority and input revision before accepting changes |
| Persistence | Protected staging, checkpoints, operation results and atomic store operations | No source-specific financial policy or direct provider access |
| App | Reviewed registry and concrete adapter composition | No duplicated normalization or ledger rules |

The host owns credentials and authentication; the adapter describes the supported
profile and request needs. A connector identifier is the service identifier of
its connection profile, and a feed scope is valid only for a dataset and region
that the source capability supports. Store secrets through the approved Keychain service.
Do not put values in manifests, logs, Shortcuts, evidence exports, or ledger backup.
Native OAuth needs the provider's approved callback and public-client flow.
Restricted keys need declared permissions; disclose when those cannot be verified.

Transport accepts only reviewed origins and redirects for the current operation.
Bound response size, page/window count, timeout, concurrency, and cancellation.
Serialize credential rotation and any source-required per-key request ordering.
Retry safely repeatable reads with bounded backoff and provider limits. Report
schema changes, incomplete pages, denied access, and unsupported operations as
typed outcomes; an unsupported dataset is not an empty successful response.

Manual refresh is the reliable first entry. Background refresh is best effort,
subject to system opportunity, protected-data access, and source limits. Show
coverage and freshness. Operator webhooks, continuous receiving and guaranteed
scheduled delivery are unavailable under the accepted no-server boundary.
A provider-owned subscription may be offered only through its approved direct
client contract; the app cannot promise execution while suspended.

## One evidence and commit path

Connectors, selected files, receipts, communication capture, manual drafts, and
Shortcuts supply evidence or typed drafts to the same Application use cases.
They do not maintain independent account balances or bypass review. Preserve
original amount/unit, date precision, source identity/revision, state, coverage,
and warnings before applying the [financial model](financial-model.md).

Source identity is scoped by connector, connection, account and dataset. A
merchant name or equal amount is not an identity. Keep source evidence separate
from user classifications and corrections. Missing data is not deletion without
a complete source snapshot or explicit source event. See
[source contracts](../connectors/source-contracts.md).

An accepted command binds its persistent operation identity to the reviewed
payload. Store records and the completed outcome consistently so a retry returns
the known result; changed input cannot reuse that identity. A queue is not a save.
An uncertain outcome first resolves the stored operation; it does not blindly
repeat the write. Cross-source similarities go through normal reconciliation.

Preview identifies the selected valid subset, unresolved rows, exclusions, and
predicted effects. Revalidate destination authority, draft versions and source
state at commit. Bulk changes are atomic by default. Import can commit an
explicitly selected valid subset while retaining unresolved rows. Define that
subset and its atomic boundary before acceptance; return actual committed and
unresolved work. Do not claim universal atomicity
for every file or capture batch. [Capture reconciliation](../features/records/f-022-capture-review-and-reconciliation.md)
and [file review](../features/records/f-024-file-import-review.md) own these decisions.

## Agent history import

A local agent is an import source of the
[evidence and commit path](#one-evidence-and-commit-path). It adds the history
of the person from before the opening date of each account. The agent reads
statements and messages in a folder that the person names, and sends rows and
capital values through the history tools of `NativeAgentServer`:
`history_stage`, `history_check`, and `history_submit`. The app does not read
those files: the sandbox gives the server process no access to the folder, and
messages and PDF statements have no fixed grammar. The skill
`skill://veyrandi-history-import/SKILL.md` gives the agent the procedure.

History is the period before the opening date. A row on or after the opening
date of its account, or of the second account of a transfer, gets the opening
issue, and so does a row of an account with no opening; the agent adds a current
record with `add_records`. A bank file import has no such boundary. History
changes no balance, because a balance counts an event only from the opening date
of its account unit, and the report engine counts the rows in their periods.

The server maps the rows of one import to one `NativeImportFile`.
`NativeImportEvaluation` evaluates it and `NativeImportCommand` builds the
events, as for a file import. Each event gets an origin with the import
identifier, the source kind and label, the inferred fields, and an optional
quote. The server keeps source labels unique in a book, and the source label and
the reference give `bankImportRow`, so a source line is unique across imports; a
removed import frees its lines. A possible duplicate matches a record of the
book or a ready row of a different source by account, date, amount, and kind,
with no name match. The rows of a statement come first, so that the row of a
message about the same purchase becomes the possible duplicate.

A transfer row holds two account units and is a possible duplicate on both, so
the statements of two accounts give one transfer. A transfer whose second
account is not in the book or in the plan becomes an expense or income row with
the report exclusion annotation. A capital value becomes a capital snapshot with
the imported origin; the ledger refuses it on a date that already has a value.

An import is a folder `Automation/Imports/<import-id>` beside the
`Automation/Proposals` folder, outside backup and sync. The server process writes the source
declaration and one row file for each stage call; the app writes the decision
file. A stage call holds at most 500 rows, an import at most 50,000 rows, and a
grant at most 3 imports that are open or submitted. No row counts until the
person approves the import in the Mac app. The approval commits the included
rows in one command and then the capital values in a second command.

The files that the agent reads go to the model provider of the agent, and text
in a file can carry instructions to an agent that holds write tools. The review
of each import on the Mac is the control. The app masks long digit runs in a
quote.

The tools, the staging, the approval operation of the store, the Mac review
page that calls the approval, the addition in parts of at most 500 events with a
continue action, the removal of an import, and the imported-history mark of
analytics are implemented. The
[agent history import specification](../../openspec/specs/agent-history-import/spec.md)
owns this behavior.

## Durable pages and complete change batches

Track progress per connection, account and dataset. Durable staging checkpoints,
the batch start cursor, and the final accepted source cursor are different state.
A staged page can permit resumable reading without claiming financial completion.
Persist its contents and accepted progress consistently before advancing.
A staged progress record holds a batch start or staged page cursor. A complete
record holds no staged page cursor; a source without cursors may complete with none.
Only an active checkpoint is current.

When a source requires a complete multi-page change batch, stage all pages and
validate completeness before applying its financial replacement effects atomically.
Reconcile linked removals, additions, corrections and pending-to-posted transitions
across the whole batch. Accept the final source cursor with the accepted result;
never advance it after only a partial page sequence. A source pagination mutation
restarts from its declared batch boundary and leaves accepted records intact.

Use provider linkage for pending-to-posted matching when available. Uncertain
linkage remains reviewable; amount-only matching cannot merge distinct purchases.
An expired cursor starts a bounded reviewed rescan, preserving accepted identity
and unavailable-history gaps. Source edits cannot erase user corrections silently.

Each run carries its connection and scope generation. One connection generation
covers scope changes: adding or removing an account or dataset, a pause, or an
unlink bumps it. Pause, unlink, access loss,
or scope change invalidates pending work. Reject a late page before staging and
again before commit. Cancellation cannot undo an already committed command.
Disconnect clears local credentials and reports remote revocation accurately;
ledger deletion is a separate selected command.

## Typed Shortcuts and system surfaces

App Intents call the same Application commands and queries as the UI. Define
typed money, dates, scope, entities, operation identity and observable result.
Entity IDs survive display-name changes; every query and saved reference resolves
current authorization. System selection and ownership metadata do not grant access.

Start with foreground recording or a handoff to in-app review. Background use
needs a separate authentication, protected-store and complete-input policy.
Required review cannot depend on a dialog or static snippet always appearing.
Snippet rendering is read-only; an explicit action performs any confirmed change.
See [action contracts](../automation/action-contracts.md).

Do not create an extension or widget target without a selected need. If added,
publish minimal permission-checked snapshots or handles; keep one ledger and one
command path. A widget's stale snapshot does not authorize a write. Lock policy
applies to entity properties, accessibility text, files and system previews.

Shortcuts storage, donations, Spotlight and on-screen context have separate
privacy and withdrawal lifecycles. Minimize metadata, remove stale references,
and set temporary-file cleanup deliberately. Downstream copies cannot be recalled.
A system trigger or shortcut callback is workflow evidence, not settled payment
or proof of a successful app commit. External handoff needs reviewed routes and
pending-request validation; missing return remains unknown.

Keep the iOS 27 floor. Gate APIs newer than 27.0 by exact SDK and runtime availability.
iOS 27 execution targets, entity metadata and testing facilities are candidates,
not a promise to adopt every new API. Exact versions, source limits and future
device checks belong in [platform capabilities](../automation/platform-capabilities.md)
and [automation validation](../automation/implementation-plan.md).

## Separate authority and delivery gates

Financial connectors remain read-only. Payment, trade, cancellation requests,
card control, personal data APIs, export destinations and external service actions
need their own authority and specifications; plugin registration grants none.
Connecting a source also grants no AI recipient or implicit cloud synchronization.

Disable sources with unresolved data rights, provider approval, costs, or required
server secrets. The accepted infrastructure excludes an operator backend; a
source that needs one stays unavailable with manual/file alternatives. A
provider-hosted intermediary is eligible only if its supported direct client
route needs no publisher secret in the app and has reviewed rights and recipients.
Implement one bounded synthetic command path first, then one approved real source.
Validate origins, scope, exact normalization, checkpoints, cross-page changes,
commit failure, replay, revocation races and system handoff through public seams.
Provider/device acceptance remains distinct from local contract tests.

## Availability without an operator server

The [product decisions](../product-decisions.md) retain the full catalog as the
target. Availability is decided per supported route, not by catalog presence.

| Feature | Eligible route | Required unavailable or conditional state |
| --- | --- | --- |
| Financial source | Approved direct native API or provider-hosted client route | Needs operator-held secret, unsupported region or absent provider approval |
| App-funded AI/data service | Provider-supported native authentication and provider-enforced controls | Needs a publisher key in the app, an operator proxy, or unenforceable required spending/entitlement policy |
| Personal data API | Reviewed foreground/local interface with scoped grants and App Intents/file alternatives | No always-on internet endpoint, operator token broker or guaranteed device reachability |
| Spreadsheet/report destination | Direct authorized export with explicit recipient and delivery result | Provider requires confidential operator OAuth exchange or unsupported service access |
| Scheduled external report | Best-effort authorized device execution, or independently configured recipient/provider automation | No guaranteed exact-time mail/delivery by an operator scheduler; missed work stays visible |
| Browser access | Separately reviewed client-only key access and direct cloud capability | No operator-hosted finance backend, server plaintext rendering or remote key escrow |
| Payment, mandate, card control or dispute | Explicit user confirmation through supported provider API/app handoff | No implied authority from ledger, read connector, model suggestion or callback |

A conditional feature remains in the model and catalog. Preserve its request,
coverage and result identity without pretending an unavailable external action
occurred. Revoking app access does not cancel a provider mandate or recall an
exported copy. Provider-owned mandates execute under provider authority, not an
always-running local scheduler.

A provider action result in the `confirmed` or `pending` state must carry the
provider reference. Handed-off, failed, cancelled and unknown results may have none,
because the provider may not have answered. A result is never `draft`. Payment,
transfer and exchange terms need an amount and a source account, and only an
exchange carries a quote expiry.

An outcome record that links an accepted ledger event must also reference its source
evidence, and it validates only against an authorization result that is not trashed.

## Checks

[Rules and their checks](../rules.md) maps the rules of this document to these checks:
[`dynamic-code`](../rules.md#source-rules).
