# F-090 — Read-only account connections

Status: Planned.

## Purpose

Bring balances and history into the ledger through a user-approved connection. State coverage before access is granted.

## Scope

- Find eligible institutions by region, account type, and service availability.
- Explain read-only access, data recipients, requested fields, and any required entitlement.
- Use the supported authentication flow and its additional verification steps.
- Select accounts and an import start date; preview balances, available history, and currencies.
- Match connected accounts to ledger accounts and review overlapping records.

## Acceptance

- Connecting one selected account imports only its available history from the accepted start date.
- Cancelling authentication creates no active connection or confirmed transactions.
- An unsupported institution, account type, or unavailable service shows a manual or file-import alternative.

The [connector family](../../connectors/README.md) defines extensible bundled
adapters, authorization, source contracts, sync, and contributor acceptance.

## Dependencies and decisions

Depends on accounts (F-005), import review (F-024), privacy boundaries, and service status (F-089). Target markets and no-server restrictions follow [product decisions](../../product-decisions.md). Account binding is explicit and identity-based under [source contracts](../../connectors/source-contracts.md); specific provider access, auth and fees require live source evidence. Read-only consent grants no authority to move money or change bank records. Other supported account services can use this flow.
