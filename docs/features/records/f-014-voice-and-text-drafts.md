# F-014 — Voice and text transaction drafts

Status: In the app.

## Purpose

Turn a spoken or typed sentence into records that the user can inspect. One phrase can contain several purchases, currencies, dates, or recurring instructions, so each result needs a clear confirmation step.

## Scope

- Capture a transcript and allow correction or direct text input.
- Interpret amounts, accounts, categories, dates, and optional recurrence.
- Separate one-time records from recurring-rule drafts.
- Review, edit, accept, or reject individual drafts, with an accept-all action.
- Keep voice processing consent, payload disclosure, and cancellation visible.

## Acceptance

- A sentence with several items produces separate editable drafts and saves only accepted items.
- Unclear amounts, dates, or accounts require review instead of guessed confirmed values.
- Permission denial, offline processing, timeout, quota exhaustion, or cancellation saves nothing and preserves a manual entry path.

## Dependencies and decisions

Depends on drafts, recurrence, AI consent (F-076), and localization (F-083). Decide providers, on-device eligibility, languages, temporary-input retention, and usage limits before external processing.
