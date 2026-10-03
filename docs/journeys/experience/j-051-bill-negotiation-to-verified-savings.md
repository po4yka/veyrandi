# J-051 — Bill negotiation through verified savings

Status: Planned.

## Goal and linked features

Assess a proposed reduction against later bills and the agreed fees, rather than treating an offer as earned savings. Linked features: [F-111](../../features/experience-additions/f-111-recurring-charge-review.md), [F-113](../../features/experience-additions/f-113-bill-negotiation-requests.md), [F-116](../../features/experience-additions/f-116-external-identity-and-sessions.md).

## Preconditions

A synthetic bill has a known baseline amount and service terms. An eligible assistance route has an explicit fee policy and a displayed request recipient.

## Main path

1. Review the current bill, protected service features, request scope, fee basis, payment timing, and any temporary authorization hold.
2. Authorize the negotiation request. Inspect pending status and the rules for withdrawal or later information requests.
3. Review a proposed reduction and its effective period. Approve any permitted service change separately before accepting the offer.
4. Compare a later observed bill with the baseline and offer. Show gross reduction, applicable fees, and supported net savings.

## Result

Projected and verified savings are distinguishable. A confirmed offer that has not reached the bill remains unapplied. Fees and authorization holds are not mistaken for ledger savings.

## Recovery and alternatives

No reduction, failed verification, or missing bill shows an unresolved result. A completed request cannot be withdrawn by changing its local status. Support follow-up retains the supporting evidence without sending an undisclosed new request.

## Selected defaults and activation gates

Model baseline bill terms, offer, disclosed fee, user approval and verified later charges. Negotiation uses an eligible direct user connection and separate service-change authority. Never assume savings from a submitted request. Provider/region/fee/rights evidence is an activation gate; no application backend.

Follow [F-113](../../features/experience-additions/f-113-bill-negotiation-requests.md) and the
[product baseline](../../product-decisions.md). Synthetic steps are acceptance
inputs; conditional provider/security routes need observed evidence.
