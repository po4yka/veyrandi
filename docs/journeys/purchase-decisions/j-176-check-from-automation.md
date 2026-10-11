# J-176 — Check a purchase from an "App is opened" automation

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Run the purchase check when a shopping app opens, and start a wait only after confirmation.

[F-267](../../features/purchase-decisions/f-267-purchase-check-shortcuts.md), [F-260](../../features/purchase-decisions/f-260-purchase-check.md), [F-234](../../features/automation/f-234-context-recipes.md), [F-221](../../features/automation/f-221-query-actions.md), [F-232](../../features/automation/f-232-action-review.md).

## Preconditions

An "App is opened" automation exists for one shopping app. It runs "Check a purchase" with item, price, currency, and category. The Shopping envelope has 50 left. The device supports the trigger.

## Main path

1. Open the shopping app. The automation asks for the item "Headphones", the price 90, and the category Shopping.
2. Inspect the read-only snippet. Shopping left: 50. After the purchase: 50 − 90 = −40, "Over by 40", labeled as a check preview, not an actual. Buy now, Wait, and Skip have equal weight.
3. Render the snippet again. Inspect that no record is created.
4. Tap Wait. The review shows the real input: Headphones, 90, Shopping, one-day tier (25 to below 100), end time one day later. Confirm. Wait starts a wait only after the user confirms.
5. Open the app. Inspect the wait in the Waiting list. No expense exists.

## Result

The check ran as a read-only result. Only the confirmed Wait wrote a record. Opening the app is not evidence of a purchase.

## Recovery and alternatives

A cancelled dialog is a no-write result. A locked device shows generic text without amounts. A missed run is labeled missed only when evidence exists; the manual check stays available. A missing rate shows the line as unavailable. A missing price or category is asked for, never assumed; without a category, the envelope line is unavailable. A revoked space returns no result.

## Selected defaults and activation gates

The snippet is read-only and Wait needs confirmation. The trigger needs runtime evidence before it is offered; see the [family guide](../../purchase-decisions/README.md) and [calculation rules](../../purchase-decisions/calculation-rules.md). Also see [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
