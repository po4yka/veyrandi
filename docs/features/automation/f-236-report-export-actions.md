# F-236 — Report, fact, and export shortcut outputs

Status: In the app.

## Purpose

Make scoped finance reports usable downstream with explicit data-disclosure boundaries.

## Scope

- Return period summaries, validated facts, selected records, and eligible text/file outputs through existing report/export owners.
- Include period, currency, coverage, source age, and actual/planned basis; facts retain their statistical provenance.
- Review export scope and permitted fields before emitting sensitive content. Output to Shortcuts is already disclosure outside the app's private store.
- Keep recipient delivery, messaging, mail, Notes, spreadsheet, and cloud steps user-selected. App deletion cannot recall copies retained by downstream actions.
- Define temporary-file protection and cleanup explicitly; exported-file removal is not enabled by default by every system output type.

## Acceptance

- Unavailable statistics return an unavailable fact, not a model-generated rank.
- A requested export cannot include another book, credentials, hidden attachments, or an unapproved complete database snapshot.

## Dependencies and decisions

Uses F-025–F-026, F-047–F-049, F-074–F-078, F-095, F-118, F-140–F-153, F-220–F-221. An export previews explicit coverage, destination and disclosure; temporary files are removed after completed handoff or cancelled/expired work under [action contracts](../../automation/action-contracts.md). Creation and delivery have separate identities/results. Supported output formats and destination receipts need provider/runtime evidence. See [automation contracts](../../automation/action-contracts.md) and [platform eligibility](../../automation/platform-capabilities.md).
