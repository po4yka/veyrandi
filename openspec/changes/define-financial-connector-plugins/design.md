# Design

## Context

See `proposal.md`. The current core has identity only; no account store, ledger,
import service, connector host, or transport exists. F-090–F-092 and financial
owners are planned. This request adds contracts and tasks, not working adapters.
Read the [architecture](../../../docs/connectors/architecture.md) and
[source contracts](../../../docs/connectors/source-contracts.md) for detailed ownership.

## Goals / Non-Goals

**Goals:** A stable tested extension path, exact source evidence, bounded access,
resumable review, and truthful connection coverage.

**Non-Goals:** Download executable plugins, choose or connect a real institution,
add a server/dependency, move money, execute trades, import personal data, implement
all catalog features, or preserve old unreleased schemas.

## Decisions

- Bundle reviewed Swift adapters and a validated explicit registry. Downloaded
  code is not the selected extension mechanism on iOS. Data-only configuration
  cannot add arbitrary request scripts or executable behavior.
- Keep normalization and source request descriptions in adapters; host-owned
  transport and credential handles enforce reviewed origins and scoped access.
  Compiled adapters share the app process and require trusted source review.
- Use a capability manifest rather than a uniform bank-only data assumption.
  History, balances, holdings, fills, fees, corrections and unsupported activity
  vary by source. An unsupported read must not return an empty success.
- Initial source operations are read-only. Native OAuth, restricted API keys and
  supported provider-hosted intermediaries are distinct access profiles. The
  accepted product architecture has no operator backend. Sources requiring one
  remain unavailable; supported direct routes need no embedded publisher secrets.
- Existing account/import/trade services own financial effects and user edits.
  Add those prerequisites as bounded slices before claiming end-to-end ingestion.
  A connector receives no writable ledger reference.
- Separate source evidence, staged candidates, reviewed records and committed
  effects. Persist page/checkpoint transitions atomically and make coverage explicit.
- Scope identity by connector/connection/account/dataset. Reuse reconciliation
  for uncertain overlaps; amount/date equality is insufficient source identity.
- Use structured async work, serialized per-scope runs and refresh, cancellation,
  generation invalidation and current access checks at staging and commit. Do not
  promise exact background schedules or continuous network receiving.
- Accept a second independent adapter through source, manifest, tests, registration
  and build wiring. A required new shared capability needs a separate contract
  change rather than a provider branch inside generic finance behavior.

## Public test boundaries

Registry validation, eligibility, access setup, request-origin policy, account
binding, normalization, staged-page/checkpoint persistence, import acceptance,
correction/overlap review, and stop/revocation are public service boundaries.
Tests assert observable values and outcomes through these boundaries; they do
not mirror private implementation or use canned success as integration proof.

Synthetic data supports test-first host and adapter slices. Real access tests need
separate authorized credentials and provider eligibility. UI/e2e/screenshot tests
cover discovery, cancellation, mapping, partial/error state, reconnect and stop.
The implementation task list records red then minimal green for each slice.

## Risks / Trade-offs

- Source API not available to a public app → declare eligibility and required approval.
- Native secret or protected aggregator token cannot be protected → unavailable unless a reviewed supported direct client route exists; no operator server is permitted.
- Shared API-key nonce or rate policy conflicts → declared source serialization/key-use rules.
- Contract changes silently drop data → fail visibly, review current adapter and disable when needed.
- Checkpoint advances past failed persistence → one durable page transition and retry evidence.
- Snapshot double-counts trades or liabilities → distinct dataset/balance semantics and existing owners.
- Review becomes an alternate ledger → canonical import and financial command boundaries.
- Background work is delayed → expose freshness and manual recovery.

## Implementation sequence and pre-release policy

Select one bounded vertical slice and its prerequisites before apply. Implement
only required modules, then one eligible adapter and a second independent source
through the shared contract. Change current schemas directly; add no migrations,
legacy decoders or backward compatibility layers. No local data deletion is authorized.
Source/provider API revisions remain explicit external contracts.
