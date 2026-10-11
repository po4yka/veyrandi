# F-267 — Purchase check from Shortcuts and Siri

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Run the purchase check as an App Intent and from an "App is opened" automation.

## Scope

- Expose "Check a purchase" with item, price, currency, and category parameters. Ask for a missing price or category; never assume a value. Without a category, the envelope line is unavailable.
- Return a read-only snippet with the budget left and the allowance after the price as a check preview, and Buy now, Wait, and Skip with equal weight.
- Wait starts a wait only after the user confirms, in the snippet or in the app. Each other write also needs a confirmation. Rendering the snippet again creates nothing.
- Give an "App is opened" recipe in the setup guides. The user selects the apps and turns on the automation in Shortcuts.
- Follow amount hiding and space permissions. Show generic text on a locked device.

## Acceptance

- "Check a purchase: headphones, 90.00 EUR, Shopping" shows "Shopping: 50.00 left · Over by 40.00 after", then Buy now, "Wait 1 day", and Skip. Tapping Wait asks for confirmation; Cancel writes nothing.
- An "App is opened" run that the user dismisses creates no record and no draft.

## Dependencies, defaults and gates

The calculation is [F-260](f-260-purchase-check.md); the query is read-only under [F-221](../automation/f-221-query-actions.md); the confirmation follows [F-232](../automation/f-232-action-review.md); the recipe extends [F-234](../automation/f-234-context-recipes.md). A trigger is not evidence of spending. The app cannot create or turn on a personal automation for the user. Snippet modes, the confirmation surface, and the "App is opened" trigger need runtime evidence on each supported iOS version; see [platform eligibility](../../automation/platform-capabilities.md). Each path keeps an in-app equivalent. See the [family overview](../../purchase-decisions/README.md), [calculation rules](../../purchase-decisions/calculation-rules.md), [domain model](../../domain-model.md), and [data model](../../data-model.md).
