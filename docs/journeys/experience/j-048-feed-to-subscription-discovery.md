# J-048 — Received ledger history through subscription discovery

Status: Planned.

## Goal and linked features

Turn evidence from an authorized transaction feed into a reviewed tracking record without duplicate payments. Linked features: [F-060](../../features/experience/f-060-subscription-records.md), [F-110](../../features/experience-additions/f-110-ledger-subscription-discovery.md), [F-111](../../features/experience-additions/f-111-recurring-charge-review.md).

## Preconditions

A synthetic selected account contains three monthly settled charges for one merchant and one unrelated purchase. The feed is read-only, and no candidate has been accepted.

## Main path

1. Receive authorized history and show its coverage, freshness, source account, and reconciliation status.
2. Open a proposed monthly service. Inspect the matching charge dates, amounts, currency, suggested interval, and uncertainty.
3. Correct the service name and accept the candidate. Link the tracking record to its evidence while preserving all original transactions.
4. Refresh the same feed, then dismiss an unrelated candidate. Inspect existing services and the dismissed candidate's visible treatment.

## Result

One accepted service appears with a next expected event. No payment is created by discovery, and a repeat feed does not create a second service. Manual entry remains available.

## Recovery and alternatives

Incomplete history, missing consent, or a reversed charge produces qualified evidence rather than a certain commitment. A service already entered manually must be reconciled before another record is accepted.

## Selected defaults and activation gates

Run detection locally over authorized accepted observations. Default candidates need three similar merchant/currency charges and an interval; variable-price evidence shows ranges. Recompute on new evidence, preserve dismissals by pattern, and require review before creating a contract. Direct bank sources remain individually gated.

Follow [F-110](../../features/experience-additions/f-110-ledger-subscription-discovery.md) and the
[product baseline](../../product-decisions.md). Synthetic steps are acceptance
inputs; conditional provider/security routes need observed evidence.
