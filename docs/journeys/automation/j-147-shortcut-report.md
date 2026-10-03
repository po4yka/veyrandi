# J-147 — Export a scoped report or validated fact

Status: Planned.

## Goal and linked features

Export a scoped report or validated fact. Features: F-236, F-025, F-026, F-047, F-140–F-153, F-076.

## Preconditions

The user chooses an authorized scope and output format; downstream recipients are not assumed approved.

## Main path

1. Select book, period, currency, included fields, and text or eligible file result.
2. Inspect summary/fact provenance, incomplete coverage, and sensitive-data preview.
3. Approve emission to Shortcuts; choose any further Notes, file, message, or mail step separately.
4. Inspect actual export result and keep downstream delivery status distinct.

## Result

The exported content retains its scope and provenance without exposing another book or secret.

## Recovery and alternatives

Missing statistics produce no fabricated rank. Cancelled export emits nothing; interrupted output remains explicit. After emission, app deletion cannot recall downstream copies.

## Decisions

Explicit field, destination and delivery review governs export. Remove temporary files after completed handoff or cancelled/expired work; creation and delivery remain distinct results under [action contracts](../../automation/action-contracts.md). File types and external receipts need runtime/provider evidence.
