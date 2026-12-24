# F-023 — File import mapping and validation

Status: In the app.

## Purpose

Bring selected records into the ledger through inspectable mapping. Product file import is separate from internal schema changes.

## Scope

- Preview delimited, spreadsheet, or bank files; planned formats: CSV, TSV, TAB, TXT, XLS, XLSX, OFX, QFX, and QIF.
- Map type, currencies, rate, account endpoints/types, categories, groups, tags, payees, notes, and recurrence. An imported emoji maps to a Lucide category icon or is dropped (DESIGN.md §2).
- Choose date formats, decimal notation, and amount-sign conventions explicitly.
- Preview new accounts or labels before creating them.
- Show row counts and validation errors, including missing conversion rates.

## Acceptance

- A valid sample maps to the expected amounts, dates, currencies, and account types.
- Unsupported formatting, missing fields, or a required rate without a value marks the affected rows as failed.
- Mapping and validation alone create no accounts, labels, recurring rules, or confirmed transactions.

## Dependencies and decisions

Depends on ledger fields, currencies, and recurrence. Decide parser and field coverage. Bank files can supply mappings; ambiguous tables need explicit mapping and date formats. Never use an unexplained rate of one.
