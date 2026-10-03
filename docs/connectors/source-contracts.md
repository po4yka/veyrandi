# Financial source contracts and ingestion

Status: Planned. Provider behavior must be verified for each real adapter.

## Authorization and coverage

Support declared native OAuth, scoped personal API keys, or an explicitly approved
provider-hosted intermediary route with supported direct client authentication.
The latter introduces a recipient and fees; it is not a transparent local bank
API. A route requiring an operator backend is unavailable under the
[product decisions](../product-decisions.md). Native clients cannot protect embedded
client secrets. Never collect banking passwords or seed phrases, scrape login
screens, or reuse browser cookies as integration credentials.

OAuth uses the documented browser flow, exact callbacks, request binding, and
PKCE for public native clients. API keys must have approved data-read permissions and
no trading, withdrawal, or administrative authority. If permission inspection
exists, verify it; otherwise disclose that the host cannot verify the key's
scope and require restricted-key setup. Do not describe a broader key as safely
read-only merely because this app uses read endpoints.

Native OAuth uses an external/system browser and code-flow PKCE; an embedded
static secret cannot establish confidential client identity. Verify the actual
provider registration rather than assuming every OAuth API supports this route.
[RFC 8252](https://www.rfc-editor.org/rfc/rfc8252.html),
[OAuth security BCP](https://www.rfc-editor.org/rfc/rfc9700.html),
[system authentication session](https://developer.apple.com/documentation/authenticationservices/aswebauthenticationsession).

Choose accounts and history ranges before import. Access to one account never
authorizes another account, shared book, or AI recipient. Describe direct and
intermediary recipients, history retention, and provider access rules separately.

## Normalized evidence

| Value | Required meaning |
| --- | --- |
| Source identity | Connector, connection, account, dataset, provider ID and revision; IDs are scoped, never a merchant name alone |
| Monetary value | Exact decimal amount, currency/unit, sign convention, original value, precision and fee treatment; no binary floating-point transport |
| Time | Provider event/booking/value times where supplied, zone or date-only precision, retrieval time and unknown values |
| State | Source-supported pending, booked, reversed, corrected or deleted semantics; unknown is explicit |
| Balances | Available, current, ledger, credit, collateral or other reported basis; timestamp and coverage, no substitution between types |
| Provenance | Selected range, endpoint/API revision, source evidence reference, parsing warnings and actual coverage |

Source evidence and user classifications are separate. Store only needed source
fields; optional raw evidence has explicit retention and protection. An upstream
edit never overwrites a user correction without conflict review. A missing item
is not deletion unless a complete source snapshot or explicit event proves it.

## Exchange and investment datasets

Treat balances, positions, orders, fills/trades, deposits, withdrawals, transfers,
fees, and rewards/income as separate capabilities. Orders are intentions; fills
are executed activity. A position snapshot is not the full trade history.
Unsupported derivatives, loans, staking, rewards, internal wallets, or margin
activity must not silently become ordinary purchases or zero balances.

Asset identity uses provider identifiers and, where relevant, network plus token
contract; a ticker alone is ambiguous. Preserve exact quantity, quote/base asset,
fee asset, and time. Prices are separately dated evidence; a balance without a
price remains unvalued. Provider data does not supply a universal tax calculation.

One trade may have base/quote legs and a fee leg. Group linked legs under a stable
source operation where possible; use existing cash/trade owners to avoid double
counting a purchase and its cash movement. Transfers between owned accounts,
exchange wallets, or networks require explicit matching and fee treatment.
Preserve transaction/network identity and confirmation/reversal status where
supplied. Pending settlement or chain confirmation is not finality by assumption.

## Incremental refresh and backfill

Track cursor/high-water evidence per connection, account and dataset. Declare
pagination order, boundary inclusivity, history limits, maximum page/window,
correction lookback, and checkpoint expiration. Calendar time alone is not a
reliable deduplication key. Show older unavailable history as a gap; file/manual
import can complement a feed with normal reconciliation.

Use bounded pages and persist progress before advancing. A page with malformed
records is failed or explicitly partial; do not silently discard the records
and mark complete. Retry only safely repeatable reads under bounded backoff and
provider limits. Concurrent token refresh must not lose a rotated credential.

Some feeds require a whole multi-page change batch before accepting its final
cursor. Preserve the batch start cursor, durable page progress, and final accepted
source cursor separately. If the source reports a mutation during pagination,
restart from its declared batch boundary; do not publish incomplete replacement
effects or advance the final cursor. Reconcile linked removals/additions across
the complete batch before committing financial effects.

Personal-key request signing can require monotonic ordering per key. Coordinate
requests within the host and declare dedicated-key or multi-device restrictions;
the app cannot coordinate unrelated external clients that reuse the same key.
Do not silently synchronize credentials to another device.

An expired cursor starts a reviewed bounded rescan, with existing source identity
and revisions used for reconciliation. It does not erase accepted records or
pretend to restore unavailable history. Distinct equal-value purchases remain
distinct. A pending-to-booked transition uses a provider linkage when available;
uncertain linkage goes to review rather than amount-only automatic merging.

## Revocation, failure and privacy

Pause is separate from disconnect and deletion. Stop new requests, invalidate
in-flight runs, clear local credential handles, and attempt documented remote
revocation. Show unsupported, failed, or unconfirmed remote revocation accurately.
Retain accepted ledger records unless deletion is separately selected; declare
what happens to queued drafts, retained source evidence, and diagnostics.

No raw financial payload, authorization code, signature, token, private key,
account identifier, or user label belongs in logs or committed fixtures. Host
transport enforces approved origins and redirect rules. Provider error bodies
are untrusted input. Diagnostics report sanitized outcome, time, and coverage;
AI analysis receives imported records only under its separate scope consent.
