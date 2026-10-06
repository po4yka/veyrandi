# F-052 — Trips, travel budgets, and currency

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Plan and review a trip independently from routine spending while preserving each purchase's original currency and date.

## Scope

- Create planned, active, and past trips with destinations, dates, and a trip budget.
- Show original and converted amounts, rate provenance, and a travel currency converter.
- Review trip spending and trends without duplicating the underlying transaction.
- Link planned tickets and other trip costs through F-202/F-207; payment deadlines, booking, actual payments, and travel dates remain separate. See [planned spending](../../planned-spending/README.md).
- Optionally show destination public holidays and an active-trip Live Activity with Dynamic Island presentation where supported.
- Present a trip summary as a story page (DESIGN.md §7, owner decision of 2026-10-06).

## Acceptance

- Closing a trip preserves its records and totals while keeping routine and trip views consistent.
- Missing rates, unsupported holiday data, or disabled Live Activities produce a visible fallback in the app, not invented information.

## Dependencies and decisions

Needs currencies, budgets, record associations, and system surfaces. Decide trip timezone, overlapping trips, holiday sources, rate freshness, shared participation, and privacy of lock-screen content.
