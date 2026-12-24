# F-151 — Statistical retrieval, updates, and offline use

Status: In the app.

## Purpose

Retrieve approved statistics without replacing valid results with incomplete or incompatible data.

## Scope

- Use bounded queries or selected bulk releases with metadata, request identity, and retrieval time.
- Select the latest compatible, nonmissing release and period; expose manual refresh and optional scheduled refresh within iOS background limits.
- Respect access limits, cache directives, supported validators, timeout, cancellation, and bounded retry with backoff.
- Validate type, fields, units, coverage, completeness, and revision identity before publication.
- Retain a permitted last valid snapshot for labeled offline use; handle withdrawn or expired snapshots explicitly.
- Record local checksums; verify publisher checksums or signatures only when supplied.

## Acceptance

- A synthetic complete revision becomes active atomically and identifies which derived facts require recalculation.
- A partial response, failed validation, rate limit, or interrupted update preserves an allowed valid snapshot or shows unavailable data; it cannot claim successful refresh.

## Dependencies, defaults and gates

Use direct bounded public retrieval or a licensed bundled/user-provided release, without an application backend. Before activation fix source-specific payload/cadence/retry/retention limits and authentication of releases. Publish only validated complete snapshots; retain permitted last-good offline data and label freshness.

Use the [fact family](../../insights/README.md),
[product baseline](../../product-decisions.md), and
[domain calculation rules](../../domain-model.md).
