# F-193 — OpenRouter recipients and route policy

Status: Implemented without live-key checks (change `add-byok-cloud-ai`, in Git history).

## Purpose

Use an OpenRouter key with controlled recipients, upstream endpoints, and billing sources.

## Scope

- Identify the route as app to OpenRouter to approved upstream endpoints; display model author separately from the service that receives data.
- Accept a user-owned OpenRouter key; treat optional upstream provider keys configured in OpenRouter as a separate account feature.
- Require explicit endpoint allowlists, supported-parameter checks, data-collection policy, retention policy, and permitted fallback before dispatch.
- Keep alternate models, shared-capacity spending, paid variants, and extra tool recipients disabled unless separately authorized.
- Consider OAuth with PKCE and state validation for setup; exchange the code securely and never put API keys in URLs.

## Acceptance

- An unavailable approved endpoint fails closed; neither a different recipient nor another billing source receives the request.
- A routed run shows OpenRouter and reported upstream identity; missing route metadata is labeled unknown, never direct access to the model author.
- If no permitted endpoint is known before dispatch, block submission. If routing fails after dispatch, record that OpenRouter received the payload; do not claim no disclosure or confirmed upstream processing.

## Dependencies and decisions

Depends on F-160, F-161, F-166, F-190, F-194, and F-195. Native callback registration and upstream-BYOK support remain open. Provider declarations, fees, allowances, routing defaults, and regional policies require current verification; an account's unverified retention declaration is not proof.
