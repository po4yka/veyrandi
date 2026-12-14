# F-221 — Scoped finance query actions

Status: Partly implemented (change `complete-native-ui-inventory`, in Git history): the Find action reads a protected catalog of bounded items; actual Siri and Shortcuts execution is not verified.

## Purpose

Return exact, permission-checked finance results for composition and system use.

## Scope

- Find records, categories, accounts, services, goals, plans, or due items with bounded filters, period, currency, and destination.
- Return explicit aggregates and evidence, not an unlabeled number; distinguish actual, forecast, valuation, and planned results.
- Keep queries read-only. Revalidate authorization when resolving saved entities and before returning content.
- Expose only selected fields; external Shortcuts output can be stored or passed to other actions beyond app control.

## Acceptance

- An empty match returns a defined empty result; a calculation with missing rates is unavailable, not zero.
- A revoked book cannot remain visible through a saved query or stale entity.

## Dependencies and decisions

Uses F-013, F-047, F-064, F-069–F-077, F-085, F-222, and F-236. Use scoped deterministic queries and stable IDs; publish only explicitly approved minimal fields. Typed result limits and eligible properties require SDK/runtime validation. See [automation contracts](../../automation/action-contracts.md) and [platform eligibility](../../automation/platform-capabilities.md).
