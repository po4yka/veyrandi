# J-151 — Authorize a source through a browser flow

Status: Planned.

## Goal and linked features

Approved read access is separate from account selection and import. Features: F-090, F-242, F-250.

## Preconditions

The selected adapter supports an approved native authorization route.

## Main path

1. Inspect scopes and source/intermediary recipient.
2. Complete the supported browser/code flow with request binding and PKCE.
3. Validate the callback and current grant; store only a scoped credential handle.
4. Continue to account selection.

## Result

Approved read access is separate from account selection and import.

## Recovery and alternatives

Cancellation, invalid state/redirect, expired code, unavailable backend or denied scopes leaves no active connection.

## Decisions

Choose the exact adapter, supported fields, account/range scope, and source-specific acceptance evidence. See [implementation tasks](../../connectors/implementation-plan.md).
