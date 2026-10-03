# F-045 — Credit cards and manual credit indicators

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Represent card obligations and repayments clearly, with optional user-entered credit information that has no implied lender authority.

## Scope

- Track a card account, liability, spending records, repayment dates, and statement periods.
- Link installments and repayments without duplicating purchase expenses.
- Show amounts owed and available information about scheduled repayments.
- Allow a manually entered credit score or dial with source and observation date.

## Acceptance

- A card repayment reduces the linked liability while leaving original purchase spending unchanged.
- An invalid score, stale observation, or incomplete statement is labeled; no calculated lender score or guaranteed credit improvement is claimed.

## Dependencies and decisions

Later card accounts use signed balance, displayed debt and explicit positive overpayment. Separate old debt, statement principal, interest/fees and repayment reserve. Manual credit indicators retain source/date and do not imply a provider score. Direct provider availability remains a gate. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
