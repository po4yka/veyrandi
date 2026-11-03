# F-195 — Provider usage, cost, and error recovery

Status: Implemented without live-key checks (OpenSpec change `add-byok-cloud-ai`).

## Purpose

Explain estimates, app allowances, provider charges, and failures separately.

## Scope

- Show dated price evidence, estimated input and maximum output cost, currency, and known cache, reasoning, tool, route, or service-tier charges.
- Preserve reported usage and provider cost when available; label calculated cost, delayed settlement, and unknown charges separately.
- Distinguish invalid credentials, account permission, exhausted credit, key limit, rate limit, model mismatch, overload, timeout, refusal, and partial streams.
- Honor retry hints with bounded backoff; exclude authentication, policy, and billing failures from blind retry.
- Account for repeated attempts and ambiguous completion; never buy credits, raise limits, switch to paid models, or change recipients automatically.

## Acceptance

- A rate-limit error permits a bounded retry on the same authorized route; an exhausted-credit error stops and preserves the draft.
- A timeout keeps charge status unknown until evidence arrives; retry requires review when the first request might have completed.
- Cancellation stops app work through F-166 but does not promise zero provider charges or reverse completed processing.

## Dependencies and decisions

Depends on F-076, F-088, F-160, F-166, and F-190 through F-194. User-funded and app-funded routes use distinct account, entitlement and cost identities under [provider contracts](../../ai/byok-providers.md). Estimate margins, local spending guardrails, provider-enforced limits, retry bounds and price refresh need implementation evidence; local caps cannot enforce a global app-funded quota. Provider credit differs from app subscriptions and consumer AI plans.
