# F-049 — Period comparison and year review

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Explain change across time with comparable periods and a review that names its evidence and calculation rules.

## Scope

- Navigate previous months, years, custom ranges, and all-time records.
- Compare totals, category trends, average spend, top merchants, and saving rates.
- Produce a derived annual review from available records and identify partial coverage.
- Optionally show a financial progress indicator with its defined inputs and formula.
- Present a month review as a story page (DESIGN.md §7, owner decision of 2026-10-06).

## Acceptance

- A period comparison states both date ranges and retains the same filters in drill-down.
- A partial year, zero denominator, or missing data produces a qualified result rather than an unsupported percentage or progress score.

## Dependencies and decisions

Needs reports and historical budgets. Decide equal-length comparison, annual-review timing, progress formula, and optional inflation-adjusted analysis with a chosen data source and explicit assumptions. F-147 supplies compatible published inflation context without rewriting recorded amounts.
