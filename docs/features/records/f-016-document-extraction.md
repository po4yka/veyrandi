# F-016 — Invoice and statement document extraction

Status: In the app.

## Purpose

Convert selected documents into reviewable finance records. Invoices and bills can describe obligations rather than paid expenses; statements can contain many records that need duplicate checks.

## Scope

- Select a PDF or text document, with additional text-bearing formats subject to support decisions.
- Extract transaction candidates from invoices, bills, and bank statements.
- Keep source pages or passages available beside candidate amounts and dates.
- Choose whether a candidate is a planned obligation or a confirmed record.
- Pass multi-record results through file-import validation and duplicate review.

## Acceptance

- An unpaid invoice becomes a planned item unless the user explicitly records a payment.
- A statement preview shows individual candidate records and allows corrections or exclusions.
- An encrypted, unsupported, incomplete, or unreadable file reports its limitation and creates no hidden records.

## Dependencies and decisions

Depends on document access, drafts, import review, and processing consent. Decide supported PDF, TXT, RTF, and ODT content, processing location, document retention, and limits without copying arbitrary allowances.
