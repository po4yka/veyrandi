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

Needs debt records, transaction links, calendars, and participant permissions. Decide reimbursement budget treatment, shared access, dispute adjustments, overpayments, currency settlement, and whether recording a split invites another person.
