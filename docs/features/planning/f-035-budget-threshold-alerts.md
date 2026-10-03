# F-035 — Budget thresholds and spending alerts

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Warn when recorded spending or a stated forecast crosses a selected limit, with enough context to understand the warning.

## Scope

- Set alerts for total budgets, category envelopes, and remaining daily capacity.
- Distinguish an actual overspend alert from an estimate of future overspending.
- Show the amount, period, threshold, and contributing records in an in-app detail.
- Provide notification controls and prevent repeated warnings for an unchanged crossing.

## Acceptance

- A threshold crossing opens the matching budget and explains whether it used actual or forecast values.
- Denied notification access leaves an in-app warning available; a reversed transaction updates the alert state.

## Dependencies and decisions

Needs budget calculations and notification settings. Decide warning levels, reset behavior, delivery timing, shared-space recipients, and privacy of notification text.
