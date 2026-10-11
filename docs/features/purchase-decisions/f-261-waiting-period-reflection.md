# F-261 — Waiting period and reflection

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Put a possible purchase on a price-based wait, with reasons and a desire rating at start and at end.

## Scope

- Start a wait from the check or a purchase plan. The wait belongs to the plan; there is no separate wishlist record.
- Select the tier from the price: below 25 no wait, 25 to below 100 one day, 100 to below 500 seven days, 500 and above thirty days. The user can edit tiers per space.
- Fix the tier at start. A later price edit does not shorten the wait. The user can extend it.
- End the wait at the same local time on the end date, in the device timezone.
- Record an optional desire rating from 1 to 5 at start and at decision, reason chips, and a note. The reflection never blocks a decision.
- Allow an early decision and record "Decided before the wait ended".

## Acceptance

- A 240.00 item started Thu 22 Oct at 19:30 gets the 7-day tier and ends Thu 29 Oct at 19:30, across the 25 Oct clock change. A price edit to 80.00 keeps that end.
- A decision on 26 Oct records "Decided before the wait ended" with ratings 4 at start and 2 at decision.

## Dependencies, defaults and gates

The wait is part of a purchase plan from [F-059](../planning/f-059-wishlists-warranties.md) and [F-201](../planned-spending/f-201-purchase-details.md); the lifecycle in [F-206](../planned-spending/f-206-plan-lifecycle.md) stays separate. A [F-265](f-265-spending-commitments.md) commitment can require a longer wait; the stricter value applies. The wait-ended reminder uses [F-066](../experience/f-066-reminder-controls.md) with generic lock-screen text. A wait cannot prevent a payment. [F-262](f-262-decision-outcomes.md) owns outcomes. Tiers are in the reporting currency and are selected defaults. See the [family overview](../../purchase-decisions/README.md), [calculation rules](../../purchase-decisions/calculation-rules.md), [domain model](../../domain-model.md), and [data model](../../data-model.md).
