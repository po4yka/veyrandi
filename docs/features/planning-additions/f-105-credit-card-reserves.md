# F-105 — Credit card repayment reserves

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Show cash set aside for card repayment separately from card debt, purchase expenses, and the card credit limit.

## Scope

- Link a cash reserve to each card and show reserved, owed, and unfunded amounts.
- For a funded card purchase, move its budget allocation from the spending category to the repayment reserve.
- Treat an unfunded purchase as a liability increase with a visible reserve shortfall.
- Reverse allocation effects for refunds and corrections; record repayments as transfers that consume the reserve.

## Acceptance

- A funded card purchase of 40 reduces category availability by 40 and raises the reserve by 40; repayment reduces cash and liability without adding another expense.
- A repayment above the reserve or a failed update shows failure or a shortage; it cannot mark the card fully funded.

## Dependencies and decisions

Funded purchases move allocation to repayment reserve atomically; repayments consume it as transfers without another expense. Initial debt has separate opening/target. Refunds, statement credits, interest, overpayment and corrections preview their distinct spending/liability/reserve effects. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
