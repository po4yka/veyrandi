# J-103 — OpenRouter setup to constrained route

Status: Planned.

## Goal and linked features

Use an OpenRouter key with approved recipients and billing. Links: [F-193](../../features/ai/f-193-openrouter-route-policy.md), [F-190](../../features/ai/f-190-secure-byok-profiles.md), [F-195](../../features/ai/f-195-provider-usage-cost-recovery.md), and [F-160](../../features/ai/f-160-provider-selection.md), [F-161](../../features/ai/f-161-analysis-scope-coverage.md), and [F-166](../../features/ai/f-166-run-history-control.md).

## Preconditions

The synthetic user has an OpenRouter account. The user permits OpenRouter and one exact upstream endpoint, requires the chosen retention policy, and has not authorized shared-capacity or model fallback.

## Main path

1. The user supplies an OpenRouter key, or selects a considered OAuth setup path.
2. OAuth, if implemented, uses a system authorization session, S256 PKCE, state verification, and a validated callback; code exchange returns a user-controlled key.
3. The app distinguishes this key from upstream provider keys managed in OpenRouter and explains separate costs and settings.
4. The preview shows both recipients, the endpoint allowlist, required parameters, privacy filters, and billing policy.
5. After approval, the app sends only the permitted context with the selected route restrictions.
6. Reported route metadata identifies the actual endpoint and cost status in the result.

## Result

The completed answer retains its routed identity. The model author's name never hides OpenRouter's role or an unknown upstream endpoint.

## Recovery and alternatives

An expired OAuth code restarts setup without leaking the verifier. If no eligible endpoint is known, block submission. A routing failure after dispatch can still disclose the payload to OpenRouter; report upstream processing as unconfirmed. Missing metadata is labeled unknown. Changing recipients, paid variants, or shared-capacity policy requires fresh authorization.

## Decisions

Native callback support, upstream-BYOK scope, and route-verification evidence remain open. Account declarations do not independently prove retention compliance.
