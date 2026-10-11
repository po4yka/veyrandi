# J-172 — Finish a wait, buy, and confirm the matched actual with variance

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Decide to buy after a wait, confirm the matching expense, and inspect the variance.

[F-262](../../features/purchase-decisions/f-262-decision-outcomes.md), [F-207](../../features/planned-spending/f-207-plan-actuals.md), [F-022](../../features/records/f-022-capture-review-and-reconciliation.md).

## Preconditions

A Shopping item has last price 240. Its wait ran 1 to 8 Nov. These Shopping actuals exist in the same currency: 240 on 30 Oct, 300 on 9 Nov, and 252 on 10 Nov. The 252 came from a draft that the user confirmed in capture review.

## Main path

1. Open the item on 10 Nov, after the 252 is saved, and choose Buy now. Inspect that Buy now first shows the existing match candidates and creates no expense.
2. Inspect the candidates. The window is 240 ± 10%, which is 216 to 264. The 252 passes: same currency, same category, on or after 1 Nov. The 240 on 30 Oct is before the wait start. The 300 on 9 Nov is above 264.
3. Review the 252 candidate. A candidate is not proof. Confirm the link.
4. Inspect the variance: 252 − 240 = 12 over the last price. The estimate 240 stays beside the actual 252.
5. Open the Shopping totals. Inspect that 252 is counted once.

## Result

The item is Bought and links to one confirmed actual of 252. The variance is +12. No second expense and no not-spent amount exist.

## Recovery and alternatives

If the user rejects the candidate, the item stays Ready to decide. If no candidate fits, "Add new" opens the filled Expense form, and its save creates the one actual. A failed link save keeps the actual and the item state. Editing the actual to 255 makes the variance 15. Deleting the actual returns the item to Ready to decide.

## Selected defaults and activation gates

The match window is ± 10% of the last price. Possible duplicates follow the reviewed choices of F-022. See [calculation rules](../../purchase-decisions/calculation-rules.md), [domain rules](../../domain-model.md), and [logical data](../../data-model.md).
