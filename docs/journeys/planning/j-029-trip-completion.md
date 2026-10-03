# J-029 — Plan and close a trip

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Track trip spending in its chosen currency and review the completed trip.

[F-001](../../features/records/f-001-manual-transactions.md), [F-007](../../features/records/f-007-currencies-and-rates.md), [F-008](../../features/records/f-008-currency-converter.md), [F-017](../../features/records/f-017-attachments-and-location.md), [F-030](../../features/planning/f-030-budget-cycles-rollover.md), [F-052](../../features/planning/f-052-trip-budget-currency.md), [F-053](../../features/planning/f-053-spending-maps-merchant-visits.md), [F-069](../../features/experience/f-069-private-spaces.md).

## Preconditions

A private trip context has a budget of 200 in the reporting currency, a chosen date range, and visible travel currency defaults.

## Main path

1. Create the trip and choose which records count toward its budget.
2. Record a local-currency expense that converts to 30 using a stated rate and observation date.
3. Add optional location data and inspect the same expense in a list and on the spending map.
4. Close the trip and review spending of 30 with 170 remaining under the selected inclusion rule.

## Result

The trip total can be traced to the original amount and recorded conversion. Does closing the trip erase or revalue the expense? No. Its dates and archived context remain visible.

## Recovery and alternatives

An unavailable rate blocks the converted total. Denied location leaves entry and the list usable. Disabled Live Activities do not stop recording. A space switch never mixes personal records into the trip.

## Decisions

Define trip closure, exchange-rate history, holiday source, location precision, and optional system activity availability.
