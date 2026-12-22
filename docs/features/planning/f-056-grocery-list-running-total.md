# F-056 — Grocery lists and running totals

Status: Built. The lists, the running basket total, the reviewed checkout, the shortcut, and the Live Activity work in the app; shared edits are later scope.

## Purpose

Help the user manage a shopping list and estimate the basket cost before recording a confirmed purchase.

## Scope

- Create items with quantities, estimated prices, checked state, and optional categories.
- Show a running basket total and distinguish unknown prices from zero prices.
- Provide a grocery shortcut and optional Live Activity for the active list, including Dynamic Island presentation where supported.
- Create a reviewed transaction after checkout; retain the list as separate planning data.

## Acceptance

- Checking an item updates the basket estimate, and recording checkout creates one explicitly confirmed transaction.
- A missing price, failed save, or denied Live Activity access is visible; the usable in-app list remains available.

## Built scope

- The App Shortcut "Open shopping list" opens the newest open list, by creation date, because lists store no change date. With no open list it opens Life tools. An open list is not archived and has no recorded checkout.
- The shopping list page starts and ends a Live Activity. It shows "Shopping list" and the checked items out of all items, in the Dynamic Island too. It has no list name, amounts, or unknown-price mark ([widgets](../../design/spec/16-widgets.md)). Recording the checkout, archiving the list, or an app lock ends it. When Live Activities are off, the page says so and the list stays usable.

## Dependencies and decisions

Support explicit quantities/units, discounts and user-entered tax. Checkout links one accepted actual and preserves estimated versus actual values. List completion does not record a purchase. Shared edits use later space rights; system activity limits require observed platform evidence. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
