# J-158 — Pause and disconnect without losing accepted history

Status: Planned.

## Goal and linked features

Access stops locally and remote revocation status remains truthful. Features: F-075, F-091, F-249, F-250.

## Preconditions

A selected connection has credentials, staged evidence and accepted records.

## Main path

1. Choose pause or disconnect and inspect data retention.
2. Stop new requests and invalidate queued/in-flight runs.
3. Remove local credential handles and request documented remote revocation when disconnecting.
4. Inspect remote outcome and retained records; choose deletion separately if wanted.

## Result

Access stops locally and remote revocation status remains truthful.

## Recovery and alternatives

Late responses cannot resume import. Unsupported or failed remote revocation shows provider-side guidance without claiming success.

## Decisions

Choose the exact adapter, supported fields, account/range scope, and source-specific acceptance evidence. See [implementation tasks](../../connectors/implementation-plan.md).
