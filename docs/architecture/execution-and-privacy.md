# Execution and privacy

Status: accepted contracts. The ledger commands, the opt-in personal sync, and the
provider routes follow them in code; the other flows here are planned. See the
[overview](../architecture.md) and [module contracts](module-contracts.md).

## Commands and queries

A command carries an explicit space, operation ID, typed input, expected record
versions where relevant, and origin. Current authority comes from trusted app
state; caller fields do not grant rights. Display names are not record identities.

1. Resolve space, records, and current access.
2. Validate precision, currencies, dates, scope, and required versions.
3. Resolve known retries by operation identity; ambiguous overlap enters review.
4. Prepare a domain change from validated data and deterministic rules.
5. Recheck authority, versions, cancellation policy, and run generation at commit.
6. Persist the change and its replay result under one transaction policy.
7. Publish the actual saved outcome and invalidate dependent queries.

An operation ID identifies a request within its defined origin and scope. Similar
amounts do not prove one payment. A reused ID with changed input is a conflict.
Define replay retention and deletion so a later retry cannot recreate deleted data.

Queries share scope, access, money, and period rules. They return coverage,
versions, calculation basis, source references, and warnings alongside values.
No records differs from denied access, incomplete data, and an unavailable rate.
Rendering a result or interactive system snippet never performs a write.

## Presentation and snapshots

Views and observable presentation models remain on `MainActor`. A screen owns
selection, filters, drafts, progress, and recoverable errors. It does not own a
second ledger or calculate another version of a report total.

Use explicit states: idle, validating, needs review, applying, saved, blocked,
failed, cancelled, deferred, partial, and unknown where applicable. A successful
preview is not a save. Preserve drafts after write failure; show actual saved
items after a partial outcome. Avoid one loading flag for these different states.

Report cache identity includes space, access generation, input revisions, filters,
calculation policy, rate versions, and valuation dates. Statistics and model
outputs also include dataset or model/route identity. An invalidated result must
not appear current under a changed scope.

## Concurrency and cancellation

Use structured async work. Actors can coordinate a connection, model run, or
write process. Pass validated values across isolation, not live persistence
objects. Do not use detached work to hide isolation errors.

Bound independent work by account, dataset, or run. Serialize overlapping work
when required. A source can require ordering per credential across connections.
Follow [connector execution](../connectors/architecture.md).

Long operations have a run ID, generation, scope, and cancellation outcome. Space
changes, access removal, connector pause, or recipient changes invalidate the
affected work. Reject late results before presentation and commit. An actor does
not make a read-check-write sequence atomic across suspension; recheck versions
at the storage commit interface. It also does not coordinate other processes.

Cancellation before commit prevents the proposed write under the selected policy.
After commit, return the saved outcome or resolve it by operation identity.
Cancellation does not undo an accepted record, reverse a remote effect, or prove
that a model request incurred no charge.

Background execution is best effort. Foreground refresh is the first reliable
route. Show accepted data and remaining work. A scheduler request is not evidence
that a task ran, a reminder arrived, or a source is current.

## Data and authority controls

| Flow | Required control |
| --- | --- |
| Local records/attachments | Storage and file protection, scope, retention, deletion, restore checks |
| Credentials | Scoped Keychain handles; exclude from prompts, logs, exports, backups, shared spaces |
| Source requests | Approved origins/recipients, read scopes, bounded transport, revocation status |
| Public statistics/prices | Approved metric request; do not send personal records or comparison inputs |
| Remote model context | Selected fields, route, recipients, funding, consent, bounded retrieval |
| Shared spaces | Mandatory encrypted contents, verified key grants and enforceable local/CloudKit rights; see [security and recovery](security-and-recovery.md) |
| Widgets, notifications, search, shortcuts | Minimum published fields, current access, lock state, display privacy |
| Diagnostics | Optional redacted evidence; no raw finance content, prompts, source bodies, secrets |
| Life-time profile | One device-only file with complete file protection and no device backup; absent from sync, shared spaces, exports, AI requests, logs, and diagnostics; one action deletes the profile data |
| Export/restore | Explicit coverage, destination, disclosure/replacement preview, delivery outcome |

Local use stays useful when optional permissions or networks fail. A failed route
cannot silently change recipient, model, funding, space, or paid action. Enforce
transport and tool restrictions outside generated text. Imported content is untrusted.

No operator backend or credential proxy is permitted. Only approved direct
provider routes and iCloud transport are candidates. A route requiring an app
server remains unavailable; see [product decisions](../product-decisions.md).
Sync encryption does not protect plaintext deliberately disclosed to an external
recipient. Require separate field, recipient and purpose consent for that flow.

Paid feature access and data membership are separate rights. A purchase, shared
purchase, or sign-in does not grant access to a space. A read-only connector cannot
become a payment or trade interface through metadata.

Hide sensitive values across text, accessibility values, charts, popovers, app
previews, implemented widgets/notifications, and share previews. A rank remains
sensitive when exact money is hidden. Hiding does not change saved inputs.

## Future acceptance checks

- Retry an accepted command: one account effect and the original outcome.
- Retry changed input: an explicit conflict.
- Change versions or access during review: reject or refresh the proposal.
- Switch scope during query/import/generation: no stale values or commits.
- Cancel around commit: report the durable outcome accurately.
- Deny permission or fail storage/network: preserve draft and usable routes.
- Hide data: check VoiceOver, previews, export, and each implemented system surface.
- Inject attachment instructions: keep tools inside authorized scope.

These are planned checks. Follow [AI privacy](../features/experience/f-076-ai-consent-usage.md),
[display protection](../features/experience/f-077-private-display-lock.md), and
[testing](../testing.md). Update manifests and usage descriptions when actual data
use changes. End-to-end encryption is a required sync contract, with implementation evidence
needed before enabling sync. Do not claim remote erasure beyond observed scope.

## Checks

[Rules and their checks](../rules.md) maps the rules of this document to these checks:
[`network-outside-integrations`](../rules.md#source-rules), [`observable-off-main-actor`](../rules.md#source-rules).
