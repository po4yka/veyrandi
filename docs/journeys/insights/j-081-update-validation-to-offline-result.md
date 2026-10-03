# J-081 — Statistical update through offline recovery

Status: Planned.

## Goal and linked features

Update a permitted statistical snapshot without exposing partial revisions as valid facts. Linked features: [F-148](../../features/insights/f-148-personal-fact-feed.md), [F-150](../../features/insights/f-150-statistical-source-contracts.md), [F-151](../../features/insights/f-151-statistical-data-retrieval.md), [F-153](../../features/insights/f-153-statistical-provenance-and-availability.md).

## Preconditions

A synthetic approved source permits retained snapshots. One valid revision supports a saved fact. A proposed newer revision has the same declared metric scope; no live retrieval is performed by this scenario.

## Main path

1. Use manual refresh or an eligible iOS background refresh to find the latest compatible, nonmissing period. Request a bounded update under its cache and validator rules.
2. Receive an incomplete response and reject publication after validation. Keep the previous permitted snapshot identifiable.
3. Retry under the defined backoff policy. Validate the complete response, metadata, coverage, and revision identity before activating it atomically.
4. Recalculate affected facts, then go offline. Open an eligible result with its snapshot, reference year, and stale-data explanation.

## Result

Only a complete accepted revision becomes active. An interrupted request cannot mix old distribution data with a new population count. Offline use follows source permissions and freshness rules.

## Recovery and alternatives

Rate limits, invalid types, changed definitions, and cancelled requests remain visible. A no-store channel requires another permitted snapshot route or an unavailable result. A local checksum detects content changes without proving publisher identity.

## Selected defaults and activation gates

Use direct bounded public retrieval or a licensed bundled/user-provided release, without an application backend. Before activation fix source-specific payload/cadence/retry/retention limits and authentication of releases. Publish only validated complete snapshots; retain permitted last-good offline data and label freshness.

Follow [F-151](../../features/insights/f-151-statistical-data-retrieval.md) and the
[product baseline](../../product-decisions.md). Synthetic values do not establish
real population coverage or production provider approval.
