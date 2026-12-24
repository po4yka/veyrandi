# Candidate finance action contracts

Status: target contract. A name below can be a proposed action. The installed actions
are in `App/SystemSurfaces/Intents`, and the [living specs](../development-workflow.md)
own their behavior.

## Required contract for every action

Define localized title and parameter summary, operation class, exact typed
inputs/outputs, destination, current authorization, confirmation, protected-data
policy, supported modes/processes, minimum OS, network/AI use, source identity,
replay handling, cancellation, and observable failures. An action's placement
in a workflow never grants another action its authority.

Use explicit book/account identities and typed date/currency values. Apple
`IntentCurrencyAmount` provides Decimal amount and ISO currency code; the core
still validates precision, supported currency, rounding, and account compatibility.
Required parameters may prompt. A background workflow must supply required input
or fail/defer explicitly; optional values do not authorize guessed defaults.
[Parameters](https://developer.apple.com/documentation/appintents/adding-parameters-to-an-app-intent),
[amount](https://developer.apple.com/documentation/appintents/intentcurrencyamount/amount),
[currency](https://developer.apple.com/documentation/appintents/intentcurrencyamount/currencycode).

## Proposed vocabulary

| Action group | Inputs and result | Canonical behavior |
| --- | --- | --- |
| Create expense/income/transfer draft | Explicit money, dates, book/accounts, classification → draft entity and unresolved fields | F-001/F-002/F-004/F-007/F-021 |
| Extract selected financial text/image | Selected content, source and allowed processing → bounded draft collection | F-014–F-018/F-076; model output remains reviewable |
| Save a reviewed draft | Draft identity/version, current access and approved policy → actual record plus outcome | F-001/F-003/F-022; no duplicate retry |
| Find records and get period totals | Bounded filters and inclusion/rate basis → entities or exact scoped summary | F-013/F-047; no write |
| Get budget/goal/service state | Category/goal/service and period → capacity/progress/due summary | F-030–F-040/F-060–F-065; forecast differs from received cash |
| Create/find a purchase or expense plan | Typed intention, estimate/date/source → draft or confirmed plan under selected policy | F-200–F-203; no order or payment |
| Update/hold a plan or compare timing | Plan version and reviewed changes → plan or scenario result | F-205/F-206; actual records survive |
| Prepare funding or contribution | Eligible goal/plan/category and amount → reviewed proposal/result | F-040/F-100–F-102/F-204; no bank movement inferred |
| Prepare a recurrence or postpone occurrence | Rule/occurrence, date/timezone and reviewed exceptions → draft/result | F-036–F-039; no payment from a due date |
| Link a recorded payment | Existing record, obligation/plan, partial allocation → reviewed link result | F-037/F-207; no second expense |
| Create a report or return a financial fact | Authorized period/records/fields → text, summary or eligible file | F-025/F-026/F-047/F-140–F-153; provenance and gaps retained |
| Prepare AI review | Selected scope and eligible route → review request or eligible local result | F-160–F-167; no automatic remote/paid fallback |

Useful composition is capture → normalize → validate → inspect → save → query.
Defaults can come from a reviewed profile; picker visibility is not authorization.
Titles, parameter summaries and results in each language of F-083 are required; regional provider
availability still depends on the selected source. A reviewed profile can select
a device-local default, but cannot distribute credentials or key grants through
Shortcuts. Mandatory encrypted sync does not authorize publishing finance data
to system surfaces.
Entity/property queries support system selection and generated Find actions.
Every saved reference must resolve to current accessible data. Names are display
labels, not identifiers. Do not copy a private ledger or entire receipt tree into
entity properties. [Entity queries](https://developer.apple.com/documentation/appintents/entity-queries),
[composition sample](https://developer.apple.com/documentation/appintents/acceleratingappinteractionswithappintents).

## Results and mutations

Return type, identity, status, warnings, scope, and relevant source/calculation
references. Distinguish empty, blocked, failed, cancelled, deferred, partial,
unknown, draft-created, and saved outcomes. File export and downstream delivery
are separate results. Error text must not expose secrets or raw source content.
Two identical amounts do not prove duplicate identity. Persist known operations
in the app and use existing reconciliation for uncertain cross-source matches.
[Result types](https://developer.apple.com/documentation/appintents/intentresult).

Review is the default for ambiguous capture and generated drafts. An optional
complete-input deterministic recording policy needs explicit user configuration,
source provenance, validation, and replay rules. It does not verify bank settlement.
AI output cannot choose accounts, approve itself, or silently commit generated
financial proposals. Funding and actual-link writes use existing domain owners.

Interactive results must render without side effects. Snippet evaluation may
repeat; a separate explicit intent performs mutation. Correctness cannot depend
on a dialog/static snippet always being shown by Siri AI. If required review is
unavailable, open an eligible in-app review or stop. [Snippet behavior](https://developer.apple.com/documentation/appintents/displaying-static-and-interactive-snippets),
[confirmation](https://developer.apple.com/documentation/appintents/appintent/requestconfirmation()).

## Publication to system surfaces

Use a small App Shortcuts discovery set; the full action library can remain
composable. The compiler exposes declared metadata; packaging and execution
location need the runtime guide. Do not add an unused extension or adopt a
nonexistent finance schema. Existing system shortcuts, App Shortcuts, triggers,
donations, Spotlight indexing, and on-screen context have separate lifecycles.
[App Shortcuts](https://developer.apple.com/documentation/appintents/app-shortcuts),
[runtime behavior](https://developer.apple.com/documentation/appintents/configuring-the-runtime-behavior-of-your-app-intents).

Minimize private display metadata and completed-action donation. Apple documents
anonymized shortcut metadata extraction for model training; system publication
is not equivalent to keeping all data in the app's private store. Remove stale
index/donation entries when access or content changes. Expose only selected visible
context, and do not donate raw receipts, secrets, or balances by default.
[Provider privacy](https://developer.apple.com/documentation/appintents/appshortcutsprovider),
[donation/discovery](https://developer.apple.com/documentation/appintents/donations-and-discovery).

## Selected lifecycle defaults

Use stable app entity and operation IDs, current scope checks and durable command
results under [domain rules](../domain-model.md). Manual batch writes are atomic;
an import can commit an explicitly reviewed valid subset atomically and preserve
other rows for review. Similar payloads never substitute for operation identity.
Use the same date roles, captured device zone, optional categories and explicit
currency units as foreground entry.

Default to foreground authenticated review. A versioned user-approved profile
can post complete deterministic input unattended while it is active and only for
a deterministic write action; ambiguous/generated drafts require review. An
approval needs the record revisions the reviewer saw and holds only while every
one still matches and the access revision is unchanged. A saved outcome needs a
committed command of the same operation. Undo is an eligible version-checked inverse command, not deletion
of unrelated work. Removed records use 30-day trash. Cancelled or interrupted
writes first resolve their saved outcome before retry.

Temporary export/capture files have an app-owned lifecycle. Remove them after
completed consumption or cancelled/expired handoff, preserve only needed protected
evidence in app storage, and clean abandoned temporary files on resume. A file
handed to another app cannot be recalled. Saved profiles contain references and
policy, not credentials or encryption keys. Diagnostics are off by default;
notification wording is generic unless the user enables disclosure.

## Scheduling and external delivery

There is no operator scheduler, webhook receiver, email relay or hosted personal
API. Scheduled recipes rely on eligible device execution or a provider-owned
service configured by the user. A schedule does not prove execution. Coalesce
missed summaries, show last observed outcome and offer foreground recovery.
Sending to a spreadsheet, file or messaging destination requires a separate
reviewed recipient and field policy; a report file result alone grants no delivery
authority. Preserve request identity and unresolved delivery status before retry.

## External shortcut handoff

F-237 can open a reviewed named shortcut through the system URL scheme. Default
to no input; outbound text or clipboard content requires a separate disclosure
decision. A callback is untrusted workflow output. Validate its route and pending
request, then resolve app-owned operation state; never save returned text merely
because the callback reports success. Missing return remains unknown. This path
is distinct from typed app actions and the iOS 27 widget launcher.
