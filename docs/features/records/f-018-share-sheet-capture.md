# F-018 — Share sheet capture

Status: In the app.

## Purpose

Start a draft from selected content in another app. Show destination, currency, extracted fields, and retained evidence before the user accepts the record.

## Scope

- Accept eligible images, receipt text, emails, documents, and webpage content through the share sheet.
- Show what content will be processed and retain only the selected material.
- Choose account, destination space, and transaction currency in the draft.
- Use the appropriate image, document, or text extraction path.
- Return a clear save, cancel, or error result to the user.

## Acceptance

- Sharing a receipt image opens an editable draft with the chosen destination and currency.
- Sharing a URL does not upload unrelated page or account content without an explicit disclosed action.
- Unsupported content, unavailable destination, or cancellation leaves the ledger unchanged and preserves another entry path.

## Dependencies and decisions

Depends on drafts, extraction, attachments, and privacy consent. Decide accepted content types, extension storage access, network fetching, and behavior when the main app is locked or unavailable.
