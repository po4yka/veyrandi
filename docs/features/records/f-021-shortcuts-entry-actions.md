# F-021 — Shortcuts and system entry actions

Status: In the app.

## Purpose

Offer transaction tasks through system surfaces with the same validation rules. Return a clear result and retain a visible in-app entry path.

## Scope

- Expose transaction actions for expense, income, transfer, and draft creation.
- Allow fixed fields or prompts for amount, category, account, tags, note, and date.
- Support eligible Siri, Action Button, Control Center, and Lock Screen entry.
- Provide Back Tap routes for prompted entry or selected screenshot extraction.
- Allow a standalone test run before enabling an automation.
- Use F-220–F-237 for typed contracts, entities, composition, setup, execution/review, and planning/report extensions; ledger behavior remains owned here. See [automation](../../automation/README.md).

## Acceptance

- Running an action uses the same amount and account validation as manual entry.
- An incomplete action asks for the missing field or returns an error rather than guessing a payment.
- Lock restrictions, denied permissions, cancellation, or unsupported system surfaces retain a usable in-app equivalent.

## Dependencies and decisions

Depends on entry, drafts, permissions, and system integration. Decide per-surface availability and background execution. Query widgets and the planned Watch interface and the native Mac interface belong to their own planned platform features.
