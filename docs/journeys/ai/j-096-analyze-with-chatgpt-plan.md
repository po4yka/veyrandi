# J-096 — Analyze with a ChatGPT plan and recover from limits

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Complete a permitted analysis and recover without changing its billing path silently.

[F-161](../../features/ai/f-161-analysis-scope-coverage.md), [F-165](../../features/ai/f-165-grounded-output-quality.md), [F-186](../../features/ai/f-186-chatgpt-plan-inference-usage.md), [F-185](../../features/ai/f-185-chatgpt-authorization-sessions.md), [F-187](../../features/ai/f-187-chatgpt-unavailable-alternatives.md), [F-076](../../features/experience/f-076-ai-consent-usage.md).

## Preconditions

An approved route has verified plan permission. Synthetic totals contain income 200 and expenses 120. No request has run in this fixture.

## Main path

1. Select the period and review the minimized totals, context, recipient, and purpose.
2. Inspect the account, supported model, and ChatGPT plan usage label. Grant the separate financial-data consent.
3. Submit through the approved Responses route with response storage disabled and streaming enabled. Supply the required context without unsupported preview fields or tools.
4. Read progress as provisional. Accept a successful terminal completion before labeling the analysis complete; retain its period and input provenance.
5. If a shared-limit error arrives after stream start, mark the run failed, preserve the input selection, and offer Manage usage.

## Result

Completed analysis yields a reviewed derived answer. A failed run yields no completed answer or automatic ledger action. The model list alone proves only discovery.

## Recovery and alternatives

Unsupported capabilities require a changed request; temporary service errors allow bounded retry. Cancellation and interruption stay distinct. A different paid API path requires fresh selection and approval; no automatic credit purchase occurs.

## Decisions

Confirm current model entitlement, preview capabilities, usage status, credit treatment, and fee disclosures. Do not infer remaining allowance or reset time from a generic limit error.
