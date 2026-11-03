## Why

The root mockup (P1 slice B1 and Budget workflows) and DESIGN.md sections 5, 6, and 12 define category envelopes inside one budget, Cover overspend, a non-blocking Check group in the budget editor, and Remove budget or envelope with an Undo notice. The native app has one limit per budget, no limit move, no allocation warnings, no budget removal, and no Undo. On 2026-11-03 the owner asked for an end-to-end native implementation of these three features.

## What Changes

- An expense-limit budget can hold envelopes: category rules with a limit. The budget limit is the sum of the envelope limits. A budget without envelopes keeps one limit for all spending.
- Cover overspend moves limit from a donor envelope to an overspent envelope for one period. A preview shows both capacities before and after and the unchanged total. Ledger records and balances do not change.
- The budget editor shows a Check group with warnings that never block Save: limits above this period's income or no income, limits above eligible cash, an envelope below what it already spent, and spending categories without an envelope.
- Remove envelope (in the editor) and Remove budget ask first. After a save or a removal, Planning shows a notice with Undo that restores the earlier budget. Undo refuses when the budget changed after the write.

## Impact

- Core: `BudgetRule.limit`, `BudgetLimitMove`, `BudgetPlan.limitMoves`, plan validation, and the stored format (wire and restore codecs). No migration: the app is unreleased.
- Application: envelope figures, Cover, removal, Undo, and Check preparation; archived budgets leave every budget read.
- UI: the envelope editor, the Check group, the Cover sheets, the removal dialogs, and the Undo notice, in English and Russian.
- Cash-mode envelope moves (handoff "Moves and recovery") stay out of scope.
