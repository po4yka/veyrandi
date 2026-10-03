# J-025 — Record and value an investment

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Record an asset trade, then compare its current value and allocation with the original cash movement.

[F-002](../../features/records/f-002-transfers-and-fees.md), [F-025](../../features/records/f-025-ledger-export.md), [F-041](../../features/planning/f-041-investment-trades-shares.md), [F-042](../../features/planning/f-042-investment-valuation-allocation.md), [F-043](../../features/planning/f-043-net-worth-assets-liabilities.md), [F-047](../../features/planning/f-047-reports-filters-drilldown.md).

## Preconditions

An investment book has 100 cash and no holdings. The user can enter quantities and dated prices; no automatic trade execution is configured.

## Main path

1. Record buying two units for 20 each and link the total cash movement of 40.
2. Enter a later price of 25 per unit with its observation date and source.
3. Inspect holding value 50, remaining cash 60, and current allocation beside user-entered targets.
4. Drill into the trade and valuation histories, then export the selected recorded data.

## Result

Current assets total 110 under these inputs. The trade cost remains 40; the valuation change creates no income receipt. Does a target allocation execute another trade? No.

## Recovery and alternatives

An invalid quantity or sale above holdings blocks save. A missing or stale price labels valuation incomplete; historical trade and cash data remain readable.

## Decisions

Retain exact quantities, fees, quote/rate dates, selected cost-basis/return method and economic-position identity. Instrument-specific quote freshness and direct-source rights remain gates. Current values recalculate after edits; snapshots show staleness. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
