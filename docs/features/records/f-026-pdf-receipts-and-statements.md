# F-026 — PDF receipts and statements

Status: In the app.

## Purpose

Produce readable transaction evidence and period statements. Describe recorded facts without implying an official issuer receipt, tax invoice, or payment authorization.

## Scope

- Create a PDF summary for one transaction, including its type and payment state.
- Generate filtered account or period statements with opening and closing values.
- Show original amounts, currencies, conversion details, and applicable totals.
- Choose whether notes, merchant, location, attachments, category totals, or report charts appear.
- Preview the result before saving or sharing it.

## Acceptance

- A sample PDF matches the selected records and identifies planned items separately from confirmed payments.
- Multi-page output has readable headings, totals, and unclipped text in supported languages.
- An empty selection, failed generation, or cancelled share reports its state and creates no ledger changes.

## Dependencies and decisions

Depends on exports, account calculations, dates, and privacy controls. Decide statement totals, language, attachment treatment, and document layout. Broader charts and AI report explanations belong to reporting features.
