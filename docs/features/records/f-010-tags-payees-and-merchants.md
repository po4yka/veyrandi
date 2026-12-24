# F-010 — Tags, payees, and merchant names

Status: In the app.

## Purpose

Add meaning beyond a category. Tags connect records across categories; payees and merchant names help users find repeated purchases or payments.

## Scope

- Attach several tags and an optional payee or merchant to a transaction.
- Create and edit these labels during entry or in their management lists.
- Keep user-edited merchant names distinct from imported source text.
- Set default tags for a category and review them in new drafts.
- Filter records by a tag or payee without changing their financial classification.

## Acceptance

- A tagged transaction remains in its category and appears in each selected tag filter without duplicate accounting.
- Editing a merchant name keeps the original capture reference available for review.
- Removing a used label does not delete its transactions or silently change their amounts.

## Dependencies and decisions

Use one counterparty identity with merchant, recipient, person and client roles plus reviewed aliases. Tags link to events or components without another movement. Archive used labels; removal retains required historical identity. Changed defaults affect future drafts only. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
