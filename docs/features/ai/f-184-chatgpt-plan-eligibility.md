# F-184 — ChatGPT plan eligibility and connection

Status: Implemented without a live account check (change `connect-chatgpt-plan`). Eligibility: owner decision 2026-12-21 in [ChatGPT plan access](../../ai/chatgpt-plan.md).

## Purpose

Let an eligible user connect a ChatGPT plan through an approved application route.

## Scope

- Check the application's distribution, registration, supported callback, and current OpenAI access conditions before offering plan connection.
- Explain identity sign-in separately from permission to use an eligible Plus or Pro plan and available credits.
- Use the approved registration flow. For the documented open-source route, retain the issued user/workspace client identifier and a stable runtime host identifier.
- Show unavailable, identity-only, permission-required, and plan-enabled states separately; a connected identity does not prove inference access.
- State that sign-in supplies no ChatGPT conversation or memory access. Financial input selection and consent remain separate.

## Acceptance

- An approved route with verified identity and the required granted scope can show plan-enabled status; a missing scope shows permission required.
- An unsupported application route or native callback cannot start plan inference or advertise unconditional subscription support.

## Dependencies and decisions

Needs F-076, F-089, F-160, and F-185. The app uses the published plan-use path with the documented loopback callback: its source is public and it runs locally (owner decision 2026-12-21). A paid feature for this route or a server between the device and OpenAI needs an access request first. No API key, private application token, or browser cookie substitutes for registration.
