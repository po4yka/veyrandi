# F-053 — Spending maps and merchant visits

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Add a location-based view of recorded spending that remains useful when location access is unavailable.

## Scope

- Associate a transaction with an optional user-selected or permitted location and merchant.
- Show spending markers and selected merchant details within a chosen period.
- Aggregate merchant visits, amounts, and top-merchant trends with record drill-down.
- Provide a list equivalent and controls to remove location metadata.

## Acceptance

- A map selection opens the same merchant records and total as the equivalent filtered list.
- Denied location access, missing coordinates, or unavailable map content keeps manual entry and list review usable.

## Dependencies and decisions

Needs transaction locations, merchant identity, and privacy settings. Decide location precision, retention, grouping of merchant names, map provider, offline behavior, and whether background access is needed.
