# F-094 — Personal data API and access tokens

Status: Planned.

## Purpose

Read authorized financial data and submit records from personal tools. Make interface rights visible and revocable.

## Scope

- Create named personal tokens with read or write rights and selected space coverage.
- Document supported records, fields, amounts, currencies, dates, pagination, and errors.
- Validate submissions through duplicate review and the selected confirmation policy.
- Show active grants and revoke individual tokens without deleting accepted ledger records.
- Report authorization failures, request limits, partial results, and conflicting updates.

## Acceptance

- A read-only token reads permitted records and cannot create, change, or delete them.
- Revoking a token denies its next request while existing ledger data remains available.
- A repeated submission or stale update reports its outcome without an unexplained duplicate or lost edit.

## Dependencies and decisions

Depends on records, import review (F-024), and space access (F-069–F-071). Decide hosting, available operations, token lifetime, scopes, limits, and conflict handling. Keep tokens out of logs and exported reports. This interface gives no authority to execute bank payments.
