# J-016 — Split a purchase and cash transfer

Status: Planned.

## Goal and linked features

Allocate one mixed purchase across categories and distinguish cash received from spending. Uses F-093, F-009, F-002, F-092, and F-047.

## Preconditions

A synthetic card account holds 200.00 and a cash account holds 10.00. One settled 60.00 card charge includes 35.00 Food, 15.00 Home items, and 10.00 cash received. The user has source evidence for these allocations.

## Main path

1. Open the source-linked charge and choose Split.
2. Enter 35.00 and 15.00 expense parts with their categories. Inspect the remaining 10.00.
3. Assign the 10.00 part as a transfer to the cash account. Review the allocation total and account effects.
4. Confirm and inspect the grouped parts, original source, balances, and expense report.
5. Preview Undo split. Confirm only after inspecting the effect on category totals and the cash transfer.

## Result

After split confirmation, the card balance is 140.00 and cash is 20.00. Expense totals include 50.00; the 10.00 transfer is excluded. The original 60.00 source payment remains traceable.

## Recovery and alternatives

A nonzero remainder, missing account, or unavailable conversion blocks confirmation. Source refresh must not discard allocations silently. Cancellation preserves the prior record.

## Decisions

The mixed event and all movements edit/trash/restore as one atomic group. Classification shares do not create cash. Accepted FX bases remain fixed; refund links and coverage use eligible parts. Participant reimbursement uses F-057. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
