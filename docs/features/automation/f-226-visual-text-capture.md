# F-226 — Screenshot and selected-content finance capture

Status: Planned.

## Purpose

Start an inspectable draft from a selected image, text, or supported screen context.

## Scope

- Use the conditional iOS 27 screenshot trigger; keep manual share-sheet and existing screenshot entry alternatives.
- Accept selected text, images, supported on-screen entity/text content, OCR tables/lists, or file-based QR/barcode input where available.
- Review extracted amount, currency, merchant, row boundaries, source, and destination through existing capture owners.
- Minimize image retention. Never assume the trigger identifies the source app or that every screenshot is financial; codes and links are untrusted.

## Acceptance

- A screenshot unrelated to finance is ignored or retained only as an explicitly chosen candidate.
- A screenshot and notification of the same charge create duplicate candidates rather than two automatic expenses.

## Dependencies and decisions

Uses F-015–F-018, F-021–F-022, F-076, F-224. Only selected images/text become protected evidence and recoverable drafts under [domain rules](../../domain-model.md). External OCR/AI needs separate field/recipient consent. Trigger payloads, OCR quality and table limits need runtime evidence. See [automation contracts](../../automation/action-contracts.md) and [platform eligibility](../../automation/platform-capabilities.md).
