# Connector host and adapter architecture

Status: partly built. `Sources/VeyrandiApplication/Connectors` holds the host, the
registry, and the evidence rules. No live provider adapter exists.

## Ownership and placement

Keep normalized financial values and import decisions in the core. Put connector
orchestration, credentials, transport, persistence, and platform authentication
behind services. Source adapters translate supported provider requests and
responses. SwiftUI presents host-owned states on the main actor.

The first implementation must add only the module needed by its selected slice.
After that boundary exists, contributor adapters can live under a documented
`Integrations/<connector-id>/` convention. Each adapter has source, a manifest,
source-contract notes, and synthetic tests. This proposed path is not created
by the planning change. SwiftPM owns shared code; XcodeGen owns app composition.
An adapter does not require a separate target, executable extension, or SDK.

| Boundary | Responsibilities | Excluded authority |
| --- | --- | --- |
| Registry | Stable unique connector ID, manifest, factory, build availability, disabled state | Remote code installation or implicit data access |
| Adapter | Request descriptions, supported authentication profile, response decoding, source identity and capabilities | Ledger commits, UI prompts, arbitrary scheduling, payment execution |
| Host transport | Reviewed origins, TLS, redirects, authenticated requests, limits, timeouts and cancellation | Arbitrary user endpoints or credential forwarding across origins |
| Credential service | Keychain handles, grants, expiry/refresh, reconnect and revocation | Logs, fixtures, analytics, Shortcuts storage or plugin manifest secrets |
| Sync coordinator | Per-connection/account/dataset runs, checkpoints, retry, cancellation and generation checks | Exact background timing or success before persisted results |
| Import boundary | Validate normalized values, review corrections, match evidence, preserve labels, commit records | Provider access or guessed source identity |

Adapters are trusted compiled code in the same app process. These interfaces
reduce accidental authority; they are not a sandbox against malicious code.
Contributor review, pinned dependencies, and explicit request-origin checks
remain necessary. Do not claim isolation from a Swift protocol alone.

## Manifest and registration

Proposed metadata fields are requirements for the future manifest validator:

| Group | Required information |
| --- | --- |
| Identity | Connector ID, display name, maintainer, source-contract revision, provider API revision, source documentation and license |
| Eligibility | Supported region/account/instrument types, minimum OS, direct or intermediary route, approval/service status |
| Capabilities | Accounts, balance types, transaction states/history, holdings, fills/trades, transfers, fees, income, pagination and corrections |
| Access | Authentication kind, exact read scopes, required key permissions, approved request/auth origins, callback policy and recipient |
| Coverage | Earliest history, rolling limits, supported datasets, date semantics, refresh bounds and unsupported events |
| Operations | Limits, page bounds, checkpoint strategy, revocation support, credential validation, disable policy and troubleshooting |
| Economics | Data terms, required account tier, disclosed fees, and backend requirement |

The [product decisions](../product-decisions.md) select the languages of F-083 and EU, US, RF
and Georgia as target markets. A manifest must state actual source eligibility
within each market, not infer it from the app language. A route needing an
operator backend stays unavailable; providers must support the reviewed direct
client or provider-hosted authorization route without publisher secrets.

Unknown capabilities stay unknown or unsupported. Reject duplicate IDs, malformed
origins, incomplete authority declarations, and registry/manifest disagreement
before a connector is offered. Build and API revisions describe the current
contract; do not add old app-schema decoders or migrations before publication.

## Proposed adapter operations

Expose describe/eligibility, prepare authorization, discover accounts, read a
bounded dataset page or snapshot, validate access, and revoke where supported.
Use typed errors: unsupported, needs authorization, rate limited, temporary
failure, access denied, incomplete data, changed schema, and cancelled.
An unsupported operation is not an empty successful result.

Source-defined balance and history capabilities differ. Operations return typed
page envelopes and source evidence; the host chooses the selected accounts,
authorized ranges, network policy, review, storage, and next invocation.
Adapters have no writable ledger handle. Token handles and transport callbacks
are scoped to the current connection and selected operation.

## Execution and lifecycle

Use structured async work and per-connection mutable state under an actor.
Serialize overlapping runs for the same account/dataset; keep independent scopes
bounded. Cancellation, connection generation, and current permission checks must
apply before accepting a result and before commit. Pausing or unlinking invalidates
an in-flight run so its late response cannot restart ingestion.

Store a page and its accepted checkpoint consistently. Advance only after the
page is durably staged or committed under the selected policy. User review need
not block reading every page when a durable review queue exists. Page parsing,
staging, review, and ledger commit have distinct observable outcomes.

Manual refresh is the initial reliable entry. Background refresh is best effort
and reports freshness, not a continuous feed. App suspension and network loss
must leave a resumable outcome. Operator push/webhook receivers are outside the
accepted no-server boundary.
Any provider-owned event route needs its own supported client contract; no app
can promise uninterrupted receiving while suspended.
Apple does not guarantee execution at a requested earliest date.
[Scheduling contract](https://developer.apple.com/documentation/backgroundtasks/bgtaskrequest/earliestbegindate),
[background strategies](https://developer.apple.com/documentation/backgroundtasks/choosing-background-strategies-for-your-app).

## Public tests

Test registry validation, scoped authorization, request-origin control, normalized
source pages, durable checkpoint transitions, review/commit outcomes, stale run
rejection, and disconnect through public services. Synthetic provider payloads
must express unsupported events and failures as well as success. Add a real
adapter only after its source-specific contract and access prerequisites are met.
