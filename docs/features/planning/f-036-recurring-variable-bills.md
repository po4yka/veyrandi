# F-036 — Recurring rules and variable bills

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Describe repeating expenses or income as rules that produce planned occurrences, with explicit changes for variable amounts.

## Scope

- Create daily, weekly, monthly, yearly, custom-interval, and weekday-based schedules.
- Set a start, optional end, account, category, currency, tags, and notes.
- Pause, resume, end, or edit a rule while preserving its occurrence history.
- Use an estimated amount for a variable bill and correct the individual occurrence when known.

## Acceptance

- Editing a future amount or date changes future occurrences while previously confirmed records retain their recorded values.
- An impossible schedule or missing account blocks activation and identifies the field to fix.

## Dependencies and decisions

Use effective-dated rule terms and occurrence identity. Month-end clamps by default with selectable skip. Captured zone is stable; DST adjustments are disclosed. Pause skips its interval; optional catch-up is explicit. Paid history is not rewritten by rule changes. Variable amount remains unresolved until accepted. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
