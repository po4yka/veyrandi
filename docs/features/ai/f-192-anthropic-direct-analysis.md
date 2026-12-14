# F-192 — Direct Anthropic API analysis

Status: Implemented without live-key checks (change `add-byok-cloud-ai`, in Git history).

## Purpose

Use the user's Anthropic API account with explicit direct access and billing identity.

## Scope

- Use Messages API with the required authentication, API version, content type, and workspace context.
- Translate content blocks, tool requests, usage, refusal, stop reasons, and stream errors into the common analysis contract.
- Retrieve models and inspect capability and retention requirements before dispatch.
- Explain API training and retention terms separately; preserve model and feature exceptions and unresolved policy differences.
- Keep hosted execution, files, search, and additional recipients disabled until their data flow and cost receive explicit authorization.

## Acceptance

- A multi-workspace credential without its required workspace stops before financial context is sent and offers a corrective account choice.
- A model that requires retention incompatible with the user's policy is unavailable; the app cannot relax privacy or choose a replacement silently.
- Truncated output remains incomplete and cannot authorize a transaction, payment, or numerical result unsupported by local tools.

## Dependencies and decisions

Depends on F-160 through F-166, F-190, F-194, and F-195. The API supports bearer credentials and a legacy key header. Native user-owned key handling needs review against provider guidance. App Attest is the conditional app-funded direct variant under [provider contracts](../../ai/byok-providers.md): short-lived Messages-only tokens bill the registered app workspace. Registration, entitlements, spending enforcement and device acceptance remain gates; no funded request is enabled. No blanket zero-retention claim is permitted.
