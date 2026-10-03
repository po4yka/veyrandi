# J-049 — Unexpected charge through evidence review

Status: Planned.

## Goal and linked features

Help the user decide what an unexpected service charge means before taking an external action. Linked features: [F-062](../../features/experience/f-062-service-history.md), [F-111](../../features/experience-additions/f-111-recurring-charge-review.md), [F-112](../../features/experience-additions/f-112-external-cancellation-assistance.md).

## Preconditions

A synthetic tracked service has a previous price and cancellation note. Received history contains two settled charges, a temporary hold, and a later higher-priced charge.

## Main path

1. Open an attention item and inspect the source account, billing period, original currency, and settlement evidence.
2. Compare both settled charges and the hold. Review why the application proposes a duplicate or post-cancellation issue.
3. Mark an expected charge as reviewed. For the higher price, inspect effective price history and choose to update tracking or keep an unresolved issue.
4. If assistance is needed, open the eligible provider path and review its separate authorization requirements.

## Result

The user can distinguish an actual payment, a hold, and a suspected issue. Review status does not change ledger totals or prove fraud, cancellation, refund, or payment blocking.

## Recovery and alternatives

A corrected feed updates its evidence without deleting the user's issue silently. Missing exchange-rate context or partial history keeps the finding qualified. Unsupported assistance leaves evidence available for manual follow-up.

## Decisions

Choose comparison windows, variable-price rules, source correction behavior, and issue retention. External dispute and merchant-control operations require their own authorized scope.
