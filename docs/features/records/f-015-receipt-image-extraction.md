# F-015 — Receipt image extraction

Status: In the app.

## Purpose

Create an expense draft from a receipt image while keeping the original evidence available for comparison. Recognition is an input aid; it does not establish that a payment occurred.

## Scope

- Capture an image with the camera or select a photo or screenshot.
- Crop or choose the relevant receipt area before processing.
- Extract candidate amount, date, currency, and merchant with editable fields.
- Support review of multiple totals, poor images, and localized receipt text.
- Offer attachment retention separately from text extraction.

## Acceptance

- A readable image produces a draft with visible extracted fields and no confirmed transaction until accepted.
- Several plausible totals or unreadable fields are flagged for correction against the image.
- Camera denial, failed processing, quota exhaustion, or cancellation keeps the ledger unchanged and provides another entry path.

## Dependencies and decisions

Depends on drafts, attachments, AI consent (F-076), and localization (F-083). Decide image types, languages, retention, provider, and whether failed attempts consume an allowance.
