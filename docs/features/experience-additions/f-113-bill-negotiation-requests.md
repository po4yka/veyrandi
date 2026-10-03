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

## Dependencies and decisions

Depends on F-111, F-116, and bill evidence. Provider, regions, fee policy, negotiation authority, offer approval, and verification rules remain open. No negotiation service, payment collection, or external request is implemented by this plan.
