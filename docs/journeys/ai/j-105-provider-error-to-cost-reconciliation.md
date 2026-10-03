# J-105 — Provider error to cost reconciliation

Status: Planned.

## Goal and linked features

Recover from an API failure while preserving scope, recipient authorization, and an honest account of possible charges. Links: [F-195](../../features/ai/f-195-provider-usage-cost-recovery.md), [F-190](../../features/ai/f-190-secure-byok-profiles.md), [F-193](../../features/ai/f-193-openrouter-route-policy.md), and [F-166](../../features/ai/f-166-run-history-control.md).

## Preconditions

A synthetic remote run has an approved profile, route, scope, and cost estimate. Processing can fail or disconnect. No automatic credit purchase is authorized.

## Main path

1. The app records dated price evidence and starts one approved request with a non-sensitive run identifier.
2. A rate-limit response identifies a transient limit and a retry hint. The app offers a bounded delay on the same approved route.
3. A later attempt times out after partial output. The run becomes incomplete, and charge status becomes unknown.
4. The user sees that another attempt might incur an additional charge and can stop or retry.
5. Available provider usage or generation metadata is retrieved through a bounded read and attached to the attempt.
6. The result separates estimates, calculated cost, reported charges, and unsettled amounts.

## Result

Each attempt remains visible. An error cannot become a successful answer or an invented zero charge. Financial records and purchase entitlements remain unchanged.

## Recovery and alternatives

Invalid or expired credentials return to setup. Exhausted credit stops retry. A cancellation stops app work but may leave billable provider processing. Missing settlement evidence stays unknown. A new model, recipient, or payment source needs fresh review.

## Decisions

Use bounded source-declared retries and preserve each attempt identity. Local reservations are estimates, not guaranteed provider quota; uncertain settlement stays unknown. Diagnostics are off by default and redacted under [product decisions](../../product-decisions.md). Provider retry hints, usage receipts and settlement APIs need current evidence. This scenario performs no paid request.
