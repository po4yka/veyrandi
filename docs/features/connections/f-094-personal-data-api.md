# F-094 — Personal data API and access tokens

Status: In the app.

## Purpose

Read authorized financial data and submit records from personal tools. Make interface rights visible and revocable.

## Scope

- Create named scoped grants for a reviewed foreground/local interface, with read or write rights, expiry and selected space coverage. Internet-hosted tokens are not available under the no-server architecture.
- Document supported records, fields, amounts, currencies, dates, pagination, and errors.
- Validate submissions through duplicate review and the selected confirmation policy.
- Show active grants and revoke individual tokens without deleting accepted ledger records.
- Report authorization failures, request limits, partial results, and conflicting updates.

## Acceptance

- A read-only token reads permitted records and cannot create, change, or delete them.
- Revoking a token denies its next request while existing ledger data remains available.
- While the app lock is on, the read actions (Read records with a token, Export records) return a locked failure
  and no records. A valid token or device authentication does not replace the lock of the app.
- A repeated submission or stale update reports its outcome without an unexplained duplicate or lost edit.

## Dependencies and decisions

Depends on records, import review (F-024), and space access (F-069–F-071). The [accepted infrastructure](../../product-decisions.md) excludes an operator-hosted API. Scoped expiring grants, current access/version checks and durable command replay are mandatory. Local transport, safe expiry mechanics, protected-data access and runtime limits require evidence; an always-on external endpoint is unavailable. App Intents and selected file export are alternatives. See [integration availability](../../architecture/integrations.md#availability-without-an-operator-server). Keep tokens out of logs and exported reports. This interface gives no authority to execute bank payments.
