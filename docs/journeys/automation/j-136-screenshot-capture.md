# J-136 — Capture a screenshot or selected table

Status: Planned.

## Goal and linked features

Capture a screenshot or selected table. Features: F-226, F-015, F-018, F-022, F-076.

## Preconditions

An eligible screenshot trigger or manual selected-content route exists. Input is synthetic and contains no credentials.

## Main path

1. Choose the automatic screenshot route or manually provide selected text/image/file content.
2. Inspect supplied content and limit processing to the intended financial evidence.
3. Extract rows and amounts through supported OCR or approved draft processing.
4. Review currency, row boundaries, duplicates, and destination before saving.

## Result

Only selected or forwarded evidence creates a traceable draft; a screenshot is not a transaction by itself.

## Recovery and alternatives

Unrelated screenshots are ignored or explicitly reviewed. Unknown source app, poor OCR, untrusted QR links, denied access, or duplicate notification evidence cannot silently create expenses.

## Decisions

Selected images use protected evidence storage, recoverable drafts and separate AI/recipient consent. Remove temporary images after handoff unless retained as selected evidence under [action contracts](../../automation/action-contracts.md). Trigger payloads, table schema and capture timing need runtime evidence.
