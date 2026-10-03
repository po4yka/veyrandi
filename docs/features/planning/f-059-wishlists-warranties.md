# F-059 — Wishlists and warranty records

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Keep intended purchases and product cover information separate from completed spending, with dates and costs the user can inspect.

## Scope

- Create wishlist items with price, currency, notes, image, and optional target date.
- Show estimated work hours from a selected job and optionally connect a savings goal.
- Record purchase links, warranty start and end dates, supporting documents, and reminders.
- Preserve bought, postponed, removed, and expired states without initiating a purchase or claim.
- Reuse F-200–F-208 for the dedicated purchase/expense planning screen, estimates, funding, scenarios, and actual-payment reconciliation. This feature retains wishlist and warranty evidence; see [planned spending](../../planned-spending/README.md).

## Acceptance

- Marking an item bought links a confirmed transaction; planned price changes do not rewrite that transaction.
- Missing pay, currency, or warranty dates produce an unresolved estimate or reminder state rather than assumed coverage.

## Dependencies and decisions

Needs jobs, goals, attachments, and reminder settings. Decide work-hour basis, warranty evidence, document privacy, expiration rules, and whether warranty reminders share the common event calendar. F-144 extends work equivalents to actual purchases; F-145 shows separate saving-period equivalents.
