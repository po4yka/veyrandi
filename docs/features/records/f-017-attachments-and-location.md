# F-017 — Transaction attachments and location

Status: Attachments implemented (OpenSpec change `add-record-attachments-and-ai-usage`). Record location is implemented by name and Apple Maps search (`complete-native-ui-inventory`, task 3.2); the current place is planned in task 4.4b.

## Purpose

Keep supporting context with a record so the user can verify it later. Photos, documents, and optional location must remain separate from the amount and from permission to send content elsewhere.

## Scope

- Attach photos or documents without requiring recognition.
- View, replace, and remove an attachment from transaction details.
- Optionally record a selected or permitted purchase location.
- Show whether attached content is local, synchronized, or unavailable.
- Include attachments in export only through an explicit coverage choice.

## Acceptance

- Adding or removing an attachment does not change the transaction amount or its payment state.
- A missing attachment or denied location permission leaves the financial record readable and editable.
- Removing shared content explains its scope and does not delete unrelated records.

## Dependencies and decisions

Depends on storage, permissions, sharing, and exports. Decide file types, size limits, retention, location precision, and shared deletion behavior. Financial images and location must remain outside diagnostics.
