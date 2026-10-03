# F-101 — Budget reallocation and overspending cover

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Change budget priorities with a visible source and destination, then cover overspending without changing the original expense.

## Scope

- Move funded amounts between categories or from the unassigned pool, with a preview of both available amounts.
- Show cash overspending separately from unfunded card purchases and future target shortfalls.
- Record the amount, period, source, destination, and time of each confirmed allocation change.
- Warn when taking money from a future period or a protected obligation creates another shortage.

## Acceptance

- Moving 30 from a category with 50 available to one overspent by 30 produces available amounts of 20 and zero; account cash and spending stay unchanged.
- An insufficient source, conflicting change, or failed save keeps both allocations unchanged and explains the problem.

## Dependencies and decisions

Needs F-100 funding, F-031 categories, F-030 periods, and F-105 card reserves. Decide permission rules, reversal history, future-period effects, and which obligations require an extra confirmation.
