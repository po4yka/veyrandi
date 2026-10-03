# F-147 — Published cost and purchasing-power context

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Explain a recorded amount with comparable published statistics and price indexes.

## Scope

- Use accepted official expenditure, earnings, consumer-price, and purchasing-power records with geography, population, units, and periods.
- Show an amount as a labeled share of a compatible expenditure or earnings aggregate; preserve household/person and mean/median distinctions.
- Convert nominal amounts between reference periods with compatible price indexes, showing formula and index values.
- Keep basket inflation separate from an individual item price or personal inflation; keep purchasing-power units separate from market currency conversion.
- Expose provenance; suppress unsupported context instead of substituting typical values.

## Acceptance

- With compatible synthetic indexes of 100 and 110, an earlier amount of 80 has a later basket equivalent of 88; the recorded amount remains 80.
- Missing, nonpositive, revised, or incompatible inputs show unavailable or qualified context. No source aggregate becomes an assumed personal wage or required living cost.

## Dependencies, defaults and gates

Only an approved matching basket/index and transformation can establish context. Keep annual/monthly, household/person, mean/median and price-year meanings explicit. No guessed item prices or unsupported geographic comparison. Snapshot source vintage and rounding.

Use the [fact family](../../insights/README.md),
[product baseline](../../product-decisions.md), and
[domain calculation rules](../../domain-model.md).
