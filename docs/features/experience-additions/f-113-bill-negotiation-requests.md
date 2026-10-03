# F-113 — Bill negotiation and savings verification

Status: Planned.

## Purpose

Plan an optional request to reduce a service bill while keeping proposed savings separate from confirmed financial results.

## Scope

- Show eligibility, request recipient, current service, supporting bill, and user preferences.
- Present applicable fee basis, timing, authorization holds, cancellation limits, and any renewal request separately.
- Require approval for submission and for changes to service terms or features.
- Track request status, negotiated offer, effective period, and evidence from later bills.
- Show projected gross savings, fees, and verified net savings as distinct values.

## Acceptance

- A synthetic offer does not reduce ledger expenses until an observed bill supports the result; the view explains its fee basis.
- A failed request, unapplied discount, or withdrawal shows its state and follow-up route without claiming achieved savings.

## Dependencies, defaults and gates

Model baseline bill terms, offer, disclosed fee, user approval and verified later charges. Negotiation uses an eligible direct user connection and separate service-change authority. Never assume savings from a submitted request. Provider/region/fee/rights evidence is an activation gate; no application backend.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
