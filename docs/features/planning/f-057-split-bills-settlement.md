# F-057 — Split bills and settlement

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Allocate a shared bill and track repayments without confusing each person's share with cash paid by the recorder.

## Scope

- Record participants, total, currency, date, and an equal or custom share.
- Show who paid, each person's liability, and outstanding amounts.
- Support partial repayments, settlement history, and links to cash records.
- Keep future shared obligations in Upcoming until their recorded payment state changes.

## Acceptance

- Shares plus explicit rounding sum to the bill total; a partial repayment updates only the relevant outstanding amount.
- An inconsistent split, unavailable conversion, or failed save blocks settlement and preserves the previous balances.

## Dependencies and decisions

Cash paid, personal consumed share, participant receivable and settlement are distinct. Shares use exact residual allocation. Reimbursement reduces receivable, not new income. Partial/cross-currency settlement, overpayment, disputes and forgiveness are explicit. Recording a participant does not invite or grant access. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
