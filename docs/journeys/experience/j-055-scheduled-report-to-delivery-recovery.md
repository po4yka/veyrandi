# J-055 — Scheduled report through delivery failure and recovery

Status: Planned.

## Goal and linked features

Send only an approved periodic report and make generation and delivery failures understandable. Linked features: [F-025](../../features/records/f-025-ledger-export.md), [F-026](../../features/records/f-026-pdf-receipts-and-statements.md), [F-047](../../features/planning/f-047-reports-filters-drilldown.md), [F-118](../../features/experience-additions/f-118-scheduled-report-delivery.md).

## Preconditions

A synthetic private book contains expenses and income for one completed period. No report schedule or recipient is authorized. The future delivery route remains a product decision.

## Main path

1. Select the book, period, filters, timezone, report format, and recipient. Preview categories, tags, balances, and other sensitive fields.
2. Authorize the displayed schedule and delivery scope. Inspect the next run and the ability to pause before generation.
3. Generate a synthetic report at the cutoff. Record its currency basis and generation state, then simulate a delivery failure.
4. Correct the recipient under the approved verification policy and retry the identified report once. Pause the schedule and inspect future delivery status.

## Result

The recipient receives only the selected report after authorized delivery succeeds. The audit distinguishes generated, sent, and accessible states. Pausing prevents future jobs under the approved timing policy.

## Recovery and alternatives

Revoked book access blocks a pending report. Failed delivery does not trigger unlimited retries or expose unrelated balances. Already delivered copies follow the declared retention limitations.

## Selected defaults and activation gates

Create report snapshots locally with scoped recipients, selected formats, explicit delivery consent and unique attempt identities. Unattended delivery is conditional on supported direct user-service scheduling; iOS background time is not a delivery guarantee. No application mail/link server. Retry must not duplicate a known delivery.

Follow [F-118](../../features/experience-additions/f-118-scheduled-report-delivery.md) and the
[product baseline](../../product-decisions.md). Synthetic steps are acceptance
inputs; conditional provider/security routes need observed evidence.
