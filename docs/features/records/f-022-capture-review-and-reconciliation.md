# F-022 — Capture review and reconciliation

Status: In the app.

## Purpose

Review assisted entry, missed events, and source evidence. Distinguish duplicate candidates from separate purchases.

## Scope

- Keep captured drafts in a review list with source, date, destination, and errors.
- Compare candidate duplicates across automation, files, bank feeds, manual entry, and recurring plans.
- Present paired values and the reason for a possible match.
- Allow correction, confirmation, rejection, or linking to an existing record; review possible own-account transfer pairs and cash withdrawals.
- Show capture status and support comparison with issuer statement records.

## Acceptance

- A repeated event or retried save does not create a second confirmed record without an explicit reviewed choice.
- A possible duplicate can be kept when the evidence shows two separate purchases.
- A missing trigger, partial capture, or cancelled review is visible and never presented as complete payment coverage.

## Dependencies and decisions

Use scoped source identity, payload-bound operation IDs, saved match/separate decisions, and many-to-many plan/obligation payment links. Amount/time similarity is a candidate signal, never proof. Source correction cannot overwrite reviewed values. Automatic posting requires a deterministic explicit profile; no model grants itself authority. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
