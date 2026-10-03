# F-187 — ChatGPT unavailable states and manual alternatives

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Keep financial work usable when direct ChatGPT plan integration is unavailable.

## Scope

- Explain application access, native callback, plan eligibility, permission, model capability, and usage failures without treating them as one sign-in error.
- Keep manual records and deterministic financial reports available without a ChatGPT connection.
- Offer a user-controlled handoff of a reviewed, minimized text summary when a supported direct route is absent; do not send or paste it automatically.
- Let the user keep a manually returned answer as a labeled note with its selected input period; require review before any separate ledger action.
- Offer another configured provider or separately billed API path only after explicit selection, consent, and applicable cost approval.

## Acceptance

- Refusing plan permission or encountering an unsupported native route leaves local records usable and sends no financial context.
- A manual handoff contains only the reviewed summary. Its answer cannot acquire verified API provenance or change records automatically.

## Dependencies and decisions

Needs F-184/F-186, F-076, F-160/F-161/F-165. Default to a reviewed local summary without automatic submission. Copy/export requires explicit destination and field approval; a manually supplied answer is labeled external and unverified. Supported handoff surfaces still need native runtime evidence. Manual use does not establish direct integration approval or access to ChatGPT conversations, memories, cookies, or private application credentials.
