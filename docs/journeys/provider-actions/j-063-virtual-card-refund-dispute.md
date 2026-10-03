# J-063 — Use a virtual card and track a later refund or dispute

Status: Planned.

## Goal and linked features

Choose an eligible card route and follow an actual charge through refund or dispute. Features: F-003, F-017, F-022, F-092, F-132, F-133.

## Preconditions

A supported provider offers card controls. A purchase can use either a supported recurring card or a single-use card, with visible restrictions.

## Main path

1. Review recurring-payment and deposit restrictions before opening the provider card route. Complete card selection there.
2. When the charge appears, review and reconcile the actual payment. Store its source reference without card security data.
3. If goods are missing or a promised refund is absent, review merchant contact and existing evidence. Explicitly authorize any provider dispute submission.
4. Follow the submitted case. If a partial or full refund is confirmed, link it to the original charge and match the later feed.

## Result

The purchase and each confirmed refund appear once. A replaced or single-use card does not erase the charge history or imply loss of refund eligibility.

## Recovery and alternatives

Use a supported reusable route if single-use restrictions exclude the purchase. A declined, pending, rejected, or unknown dispute leaves the paid charge intact. If more evidence is required, show its deadline and destination without sending new material automatically.

## Decisions

Refunds use linked accepted amounts on their financial dates under [domain rules](../../domain-model.md); expected refunds do not change available money. Evidence is protected and explicitly selected for each submission. Provider eligibility, card restrictions, case statuses and retention terms need current evidence. Conditional future scope.
