# F-106 — Capital growth scenarios

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Compare possible future capital values from stated assumptions without changing recorded assets or implying a guaranteed return.

## Scope

- Select starting assets and liabilities, a horizon, and planned contributions or withdrawals.
- Enter return, inflation, and cost assumptions with clear dates and sources.
- Show nominal and inflation-adjusted estimates, plus the contribution and valuation components.
- Compare scenarios and keep each result linked to its input snapshot.

## Acceptance

- With a starting amount of 100, no contributions or costs, and zero return and inflation, the end estimate remains 100; recorded net worth stays unchanged.
- A missing rate basis, invalid horizon, or unsupported conversion shows an unavailable result; changing source holdings marks retained estimates stale.

## Dependencies and decisions

Needs F-040 contributions, F-042 valuations, F-043 net worth, and F-007 rates. Decide compounding, timing, uncertainty, fee treatment, and whether public inflation inputs are optional. No investment selection, tax outcome, or automatic trade is included.
