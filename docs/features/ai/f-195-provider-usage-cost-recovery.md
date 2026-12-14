# F-195 — Provider usage, cost, and error recovery

Status: Implemented without live-key checks (changes `add-byok-cloud-ai` and `add-ai-token-counts-and-costs`, in Git history).

Implemented on 2026-11-03:

- The data review counts input tokens with OpenAI (`POST /v1/responses/input_tokens`) or Anthropic (`POST /v1/messages/count_tokens`) only when the person asks, because the count sends the same request. OpenRouter has no count endpoint, so its estimate stays the UTF-8 byte bound.
- `NativeAIPriceList` keeps the standard prices of OpenAI and Anthropic text models, last checked on 2026-11-26, with long-context prices (OpenAI above 272,000 input tokens, Claude Haiku 5.5 above 100,000). Model-list prices come first. Batch, flex, fast mode, cache, and regional prices do not apply to these requests. With a monthly limit, the app requires a known price before it can select or use a cloud model. [OpenAI API pricing](https://developers.openai.com/api/docs/pricing) and [Claude API pricing](https://platform.claude.com/docs/en/about-claude/pricing).
- Without a reported charge, the charge of the reported tokens is calculated at the dated prices and labeled as calculated. Reasoning tokens are in the reported output tokens.
- Each answer is added to a monthly total per provider on this device, shown on the provider page. The provider account stays the record of the charge.
- Not verified: the live count responses, and the price table against a real invoice.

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
