# F-093 — Transaction category splits

Status: Planned.

## Purpose

Assign payment parts to categories or tags. Preserve the source and its account effect while reports use the reviewed parts.

## Scope

- Split an expense or income into linked amounts with separate categories and tags.
- Show the original total, allocated amount, remainder, and conversion details.
- Retain shared source evidence and allow notes or attachments on individual parts.
- Allow a reviewed part to represent a transfer, such as cash received with a purchase.
- Edit or undo a split and preview its effects on balances, budgets, and reports.

## Acceptance

- Splitting a 60.00 payment into 35.00 and 25.00 keeps one 60.00 account effect and two category contributions.
- Confirmation rejects a nonzero remainder or an invalid required rate.
- Undo restores one source-linked record without duplicating the payment or its attachments.

## Dependencies and decisions

Depends on transactions (F-001), currencies (F-007), categories (F-009), and feed review (F-092). Decide mixed-currency allocation, split limits, refund links, and deletion behavior. Participant debts and repayment belong to split bills (F-057).
