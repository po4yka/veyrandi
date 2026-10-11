# F-234 — Scheduled and contextual finance recipes

Status: Planned.

## Purpose

Run bounded bookkeeping or review tasks from eligible time and context triggers.

## Scope

- Offer templates for daily capture review, weekly totals, due-item checks, NFC cash-entry prompts, and app/location contextual review.
- Assess the iOS 27 keyboard trigger as an optional review entry point; it is not evidence of spending.
- System context can select a prompt or view, not prove a payment, presence expense, received income, or financial settlement.
- Handle missed/delayed execution, timezone changes, permission loss, and duplicate invocations; retain a manual equivalent.

## Acceptance

- A location, NFC, or time trigger creates no confirmed payment merely because it fired.
- A missed run is labeled unobserved or missed only from available evidence; a schedule is not delivery or generation proof.

## Dependencies and decisions

Uses F-036–F-039, F-066, F-118, F-167, F-224, F-230–F-231. Use explicit device-zone/date ownership and replay identity under [domain rules](../../domain-model.md), generic notifications by default, and best-effort scheduling with visible missed work. Trigger/action modes and delivery require runtime evidence. The app-open purchase check recipe belongs to [F-267](../purchase-decisions/f-267-purchase-check-shortcuts.md). See [automation contracts](../../automation/action-contracts.md) and [platform eligibility](../../automation/platform-capabilities.md).
