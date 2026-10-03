# F-046 — Deposit interest estimates

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Explain interest on a user-recorded deposit without treating an estimate as a bank-confirmed payment.

## Scope

- Record deposit principal, currency, rate, term, and relevant dates.
- Show estimated accrued and expected interest separately from confirmed interest income.
- Allow manual receipt of interest and link it to the income record.
- Expose the calculation assumptions and any unavailable rate or term.

## Acceptance

- Changing a rate or term updates the displayed estimate without creating an income transaction.
- An invalid rate, ambiguous compounding rule, or missing period blocks the estimate with a clear explanation.

## Dependencies and decisions

Support simple/compound interest, capitalization intervals, ACT/365, ACT/360 and 30/360 bases, effective rates, fees, manual withholding and early-close terms. Estimates stay separate from accepted received interest. No jurisdiction rule is assumed. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
