# Keep Personal data out of other spaces in the root mockup

## Why

The Analytics root of a shared space (Family with records, Home) showed Personal content: the "Personal facts" row, "Reviews to answer", "Purchase patterns", and a "Laptop plan, Incomplete" card. With amounts hidden, the Analytics of Family also showed the Personal insights, the subscriptions total, the September story, and the purchase report rows. DESIGN.md section 8 (spaces) and section 12 (privacy) say that a space shows only its own data.

## What Changes

- Each late wrapper that appends Personal-only rows and cards to Analytics is gated on the open space being Personal (`ST.space === 'personal'`): the "Personal facts" row (`saEmptyBase`), the Laptop plan card (`wbSpaceScreenBase`), and the purchase routes (`pdEmptyAnalyticsBase`, `pdSpaceAnalyticsBase`).
- The hidden-amounts Analytics page calls `privateAnalytics()` only in the Personal space. That page is built from Personal fixtures: the insights with the subscriptions total, the September story, and the purchase report rows.
- A Node test renders every root screen of Family (with records) and Home, in English and Russian, with amounts shown and hidden, and asserts that no Personal record id, plan, subscription, account, or fact entry point appears. Other tests check that the Personal space, with demo records and after setup, keeps its entries.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. The change applies DESIGN.md sections 8 and 12 to the root mockup. It changes no production or workflow contract; skip_specs applies.

## Impact

Only `docs/design/mockups/root-screens.html` (the space gates), its handoff, one test module, and this change. No Swift, provider, database, or dependency change. The Personal space (demo and after setup) is unchanged.
