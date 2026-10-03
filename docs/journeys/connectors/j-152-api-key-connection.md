# J-152 — Connect with a restricted personal API key

Status: Planned.

## Goal and linked features

The app has only its declared read operations, with key permission verification status visible. Features: F-242, F-245, F-250.

## Preconditions

The source accepts supported personal keys with data-read permissions.

## Main path

1. Follow restricted-key setup; inspect permissions when an API provides them.
2. Enter the key through protected app UI and validate bounded access.
3. Inspect unsupported permissions, history and per-key request/nonce limits.
4. Store the scoped Keychain handle and choose accounts.

## Result

The app has only its declared read operations, with key permission verification status visible.

## Recovery and alternatives

Reject known excessive permissions. If scope inspection is unavailable, explain the uncertainty and require restricted-key setup; a failed test stores no active connection.

## Decisions

Choose the exact adapter, supported fields, account/range scope, and source-specific acceptance evidence. See [implementation tasks](../../connectors/implementation-plan.md).
