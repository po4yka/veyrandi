# J-094 — Connect an eligible ChatGPT plan

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Connect an eligible plan through an approved route and distinguish identity from inference permission.

[F-160](../../features/ai/f-160-provider-selection.md), [F-184](../../features/ai/f-184-chatgpt-plan-eligibility.md), [F-185](../../features/ai/f-185-chatgpt-authorization-sessions.md), [F-187](../../features/ai/f-187-chatgpt-unavailable-alternatives.md), [F-076](../../features/experience/f-076-ai-consent-usage.md).

## Preconditions

The application route and native callback are approved. A synthetic user has an eligible plan. This condition is a planning fixture, not evidence of current iOS support.

## Main path

1. Open AI connection settings. Inspect application eligibility and separate identity and plan-use permissions.
2. Choose Continue with ChatGPT. Start a fresh browser transaction with state, nonce, and PKCE. For the documented dynamic route, use its valid bootstrap and stable host identifier.
3. Select the intended account and workspace at the provider. Approve the requested plan-use permissions.
4. Validate the callback, exchange its code with the issued identifier, verify identity, and inspect the granted scopes.
5. Activate the connection and show plan-enabled status. Explain that financial context still requires separate selection and consent.

## Result

The connection identifies an authorized account and workspace. It proves neither a completed analysis nor access to ChatGPT conversations or memories.

## Recovery and alternatives

Decline, missing permission, invalid callback, or unsupported registration stops inference. Keep any earlier verified session unchanged. An unsupported native route offers J-097 without repeated authorization attempts.

## Decisions

Confirm iOS callback acceptance, distribution eligibility, access approval, identity linking, and secure storage before implementation. Do not substitute another application's credentials.
