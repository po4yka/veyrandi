# Design

## Context

`Place` (name, optional `GeoLocation`, optional address) exists in `Domain/Life/Contexts.swift`, but only a `ContextLink` can point at it. The Places report needs a place for each record. Core reports group rows by day, category, counterparty, purpose, currency, and account. Core reports already remove events that are excluded from reports, and they keep refunds apart from expenses (`netSpending = expenses - refunds`). The mockup did not follow these rules.

## Decisions

- **The place belongs to the event annotations.** `LedgerEventAnnotations` gets `place: ScopedReference<Place>?`, with a default of `nil`. A record happens at one place, so an event-level field gives the at-most-one rule by its shape. A link entity, such as a `TagLink`, could hold many places for one event and needs its own lifecycle. `LedgerEvent.init` checks the space of the reference, as it does for other scoped references. The ledger book does not check that the place exists, because places are not in the ledger catalog. This matches `ContextLink`, which also refers to places only by scoped reference. The reader resolves the name, the address, and the position.
- **The report row carries the place.** `FinancialReportRow.place` is copied from the event. `FinancialReportGrouping.place` and `FinancialReportGroupKey.place(ScopedReference<Place>?)` use the existing group calculation, so place groups get the same expense, refund, net spending, and coverage rules without new arithmetic. Group order uses the same id comparison as category, counterparty, and account, with the absent key first.
- **There is no place selection filter.** No current screen filters the report to one place, so `FinancialReportSelection` does not change.
- **Mockup identity.** The mockup keeps places in a store with keys. A record refers to a place by `placeKey`. The record also keeps the place name in `location` for display. The Places report groups by `placeKey` and uses `recIsSpend` and `actualSum`, the ledger rules for spending, refunds, and exclusion.
- **Position from search.** The mockup Location editor shows saved places and synthetic Apple Maps results for the typed text. A chosen result keeps its address and position. A name kept without a result becomes a place without a position, which the report lists under Not on the map. A new place is added only in the same write as its record. A retyped name keeps the current place. The full name of exactly one saved place picks that place. Native work maps the search to `MKLocalSearchCompleter` and `MKLocalSearch`, and the current place to Core Location and reverse geocoding.
- **Privacy text.**
  - The consent says what Veyrandi saves: the place and its map position, with the record.
  - The Location level says that search and the map use Apple Maps, which receives the search text or the map area.
  - In a shared space, the Location level also says that members see the place.
  - The text no longer claims that the data stays on the person's devices.

## Public test boundaries

- Swift Testing through `LedgerEvent`, `FinancialReportEngine.calculate`, and `FinancialReport.grouped(by:)`, with synthetic events.
- Mockup behavior through `tools/tests/test_root_mockup_places.py` and the record location tests in `tools/tests/test_root_mockup_records.py`, both run by the harness `tools/tests/mockup_runtime.cjs`.
- `DraftReviewDetails.annotations(applying:)` copies the place of the draft associations, so an event accepted from a draft keeps its place.

## Risks

- A place that is removed later stays referenced by old events. The reader shows such a group as a place without a position until place editing is designed (open decision "Place edit and merge").
- No native screen reads the new fields yet. These tests prove only the Core contract.
