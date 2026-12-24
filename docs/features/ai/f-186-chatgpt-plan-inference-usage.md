# F-186 — ChatGPT plan inference and usage limits

Status: In the app. No check used a live account.

## Purpose

Run analysis with the selected ChatGPT plan and show its usage path.

## Scope

- Require plan permission and the account's current model catalog; listed models do not guarantee request eligibility.
- Send reviewed financial context to the public Responses route; use streaming, disabled response storage, full required input history, and supported capabilities.
- Mark results complete only after a successful terminal response. Keep partial, failed, interrupted, and cancelled results distinct.
- Show account, model, and ChatGPT plan usage before submission. Link usage management without claiming another allowance.
- Handle shared limits, app caps, unavailable usage, policy restrictions, unsupported capabilities, and revoked authorization with distinct recovery.
- Keep standard API billing separate from application charges; failure cannot select a paid API route or purchase credits automatically.

## Acceptance

- A model list or connection badge alone cannot mark an analysis complete; a completed request retains its input scope and selected usage path.
- A limit error after streaming starts leaves the ledger unchanged and offers usage management or an explicitly selected alternative.

## Dependencies and decisions

Needs F-184/F-185, F-076, F-160/F-161/F-165/F-166. Recheck preview capabilities before implementation. Limits, model entitlement, credits, and fees need current evidence; do not invent quotas or reset times.
