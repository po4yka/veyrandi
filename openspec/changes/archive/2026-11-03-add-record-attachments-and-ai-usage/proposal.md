# Proposal

## Why

F-017 asks for photos and documents kept with a record, and the receipt method of
AI-assisted entry offers to keep its image. F-195 asks for dated cost estimates and
reported usage of paid AI routes. AI-assisted entry opened from a trip saved its
records without the trip link. Three planned AI routes need outside registrations
that do not exist yet.

## What Changes

- Record attachments: a per-book attachment store (photos as JPEG, PDF documents,
  up to 10 MB, SHA-256 checked) with Add photo, Add document, view, and remove on
  the record page. Hidden mode hides attachments. The receipt review has "Keep
  the image with the record".
- AI cost and usage: a dated estimate before a cloud request when the model list
  has prices, and the usage and charge that the provider reported after it. Ask
  AI keeps the reported usage with the stored result.
- Trip link: Save selected links each record to the trip that Add was opened
  from; a link that fails keeps the record in Drafts, where opening it retries.
- Settings > AI analysis lists ChatGPT plan, Apple Private Cloud Compute, and
  Anthropic paid by Veyrandi as not available, with what each one needs.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ledger-models`: adds record attachments, AI cost and usage, and the trip link
  of AI-assisted entry.

## Impact

New `attachments.sqlite` book store (listed with the other book stores, so book
deletion removes it; restore does not write it). No new dependency.
