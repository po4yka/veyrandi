# F-160 — AI provider selection and routing policy

Status: Planned.

## Purpose

Choose an eligible processing route for each financial task with visible identity, capability, recipients, and payment basis.

## Scope

- Separate on-device processing, approved platform cloud, ChatGPT plan usage, each user-key provider profile and eligible app-funded direct profiles. Preserve payer independently from model and recipient.
- Show active account/workspace, model capability, language, context limits, network need, data policy, and funding source where applicable.
- Offer local-only and selected-recipient policies. A missing capability or limit cannot silently switch model, recipient, account, or payment route.
- Require renewed review when a route expands data disclosure or charges. Preserve a manual report alternative.

## Acceptance

- A local-only request on an unavailable device remains unavailable; it cannot reach a cloud provider.
- A ChatGPT plan limit does not trigger a paid API request; switching requires a valid, separately chosen route and payload review.

## Dependencies and decisions

The [product decisions](../../product-decisions.md) require both user-funded and app-funded options without an operator backend. [Provider contracts](../../ai/byok-providers.md) define availability gates; unsupported app-funded authentication or spending enforcement cannot be replaced by an embedded publisher key.

Uses F-076, F-089, F-180–F-188, and F-190–F-195. Default fallback is disabled; an explicitly selected alternative needs a renewed scope, recipient and funding check. Capability discovery, freshness and model access require current provider evidence. Model listing is not proof of entitlement. No provider or dependency is enabled by this plan.
