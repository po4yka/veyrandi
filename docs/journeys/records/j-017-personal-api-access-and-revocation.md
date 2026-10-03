# J-017 — Personal API access and revocation

Status: Planned.

## Goal and linked features

Use a scoped personal integration without granting broader space or bank authority. Uses F-094, F-024, F-022, F-069, and F-071.

## Preconditions

A supported local, user-initiated foreground interface is available on the device. The user owns a private space containing synthetic records and has an authorized local tool. No hosted service or remote always-on endpoint is present.

## Main path

1. Open integration access and inspect supported operations, fields, and scope boundaries.
2. Create a named read-only local grant for the selected space and approve the local tool through the supported interface.
3. Read the documented record list, follow pagination, and verify the result against the authorized selection.
4. Attempt a write under that read-only scope and inspect the explicit authorization failure.
5. Revoke the local grant. Repeat the read request and inspect denied access while checking that ledger records remain available.

## Result

The tool can read only permitted data while the grant is active. A read-only grant cannot edit records, access another space, or execute bank payments. Revocation disables subsequent use without deleting the ledger.

## Recovery and alternatives

Expired or invalid access, request limits, unavailable foreground execution, and partial responses produce documented outcomes. Write-enabled duplicate submissions and stale updates require reviewed recovery.

## Decisions

No hosted personal API or own server is permitted. Scope this feature to a local, authenticated, user-initiated foreground interface or supported system action. Connection lifetime and permissions are explicit; a remote always-on endpoint is unavailable under this policy. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
