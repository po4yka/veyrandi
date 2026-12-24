# F-025 — Ledger export and portable copies

Status: In the app.

## Purpose

Export selected records directly. State coverage to distinguish a transaction list from a complete backup.

## Scope

- Export all or filtered records to a documented machine-readable format.
- Include original amounts, currencies, accepted rates, dates, accounts, labels, notes, and source references.
- Offer CSV, spreadsheet, structured bank, and plain-text outputs with documented field coverage and date, decimal, and delimiter conventions.
- State coverage for planned records, recurring rules, settings, attachments, and shared data.
- Save or share through the system file flow; show completion and retry state for long exports.

## Acceptance

- An exported sample preserves supported field values and can be checked against the selected ledger records.
- A cancelled export or unavailable destination reports the outcome without changing ledger data.
- Fields outside the chosen export format are disclosed rather than silently described as a complete recoverable copy.

## Dependencies and decisions

Depends on search, storage permissions, and spaces (F-069). Decide format documentation, attachment packaging, and current-format reimport coverage. Export is distinct from backup.
