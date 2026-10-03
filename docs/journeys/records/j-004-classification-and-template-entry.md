# J-004 — Classification and template entry

Status: Planned.

## Goal and linked features

Reuse a merchant rule and a template while keeping account and label choices visible. Uses F-009, F-010, F-011, F-012, F-001, and F-069.

## Preconditions

The active private space has a cash account, a Food category with a Cafe subcategory, a Work tag, and a saved coffee template. A merchant rule proposes the Cafe subcategory.

## Main path

1. Open the template from an entry action. Check its amount, account, currency, and category.
2. Enter the merchant and inspect the matching rule proposal.
3. Change the amount to 4.50 and remove the Work tag for a personal purchase.
4. Review any conflict between the template and merchant rule. Keep the explicit user correction.
5. Save, search for the new record, and open the category report.

## Result

One 4.50 payment uses the selected account and Cafe subcategory. The removed tag is absent. The template and rule did not create a payment before confirmation.

## Recovery and alternatives

An archived account, unavailable category, or inaccessible space blocks confirmation and offers a valid replacement. An uncertain merchant match remains a proposal. Cancelled entry changes no totals.

## Decisions

Explicit priority controls deterministic rules. Equal-priority contradictory rules require review. Broader reclassification and suggested new rules require acceptance; saved history never changes from a default edit. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
