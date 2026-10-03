# F-042 — Investment valuation and allocation

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Show the estimated value and composition of holdings with explicit price dates and sources.

## Scope

- Enter manual asset prices and preserve their currency, timestamp, and provenance.
- Calculate estimated holding value separately from recorded contribution and trade totals.
- Compare current allocation with user-entered targets for asset groups or accounts.
- Expose missing or stale prices and allow a user to inspect valuation inputs.
- Show asset photos and names in list or card presentations.

## Acceptance

- Changing prices or targets updates valuation or allocation without altering trades or executing transfers.
- A missing rate or price marks the affected valuation incomplete instead of substituting a plausible zero or current-looking value.

## Dependencies and decisions

Use dated manual or verified direct-source quotes with selectable manual override and instrument/source freshness policy. Support time-weighted and money-weighted returns with stated external cash flows and unavailable states. Live source rights/coverage remain adapter gates. Automatic rebalancing is outside scope. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
