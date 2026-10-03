# J-017 — Personal API access and revocation

Status: Planned.

## Goal and linked features

Use a scoped personal integration without granting broader space or bank authority. Uses F-094, F-024, F-022, F-069, and F-071.

## Preconditions

The personal API is available under the selected hosting design. The user owns a private space containing synthetic records and has a tool that can store its token securely. No actual data upload is required to define this journey.

## Main path

1. Open integration access and inspect supported operations, fields, and scope boundaries.
2. Create a named read-only token for the selected space and store it in the personal tool.
3. Read the documented record list, follow pagination, and verify the result against the authorized selection.
4. Attempt a write under that read-only scope and inspect the explicit authorization failure.
5. Revoke the token. Repeat the read request and inspect denied access while checking that ledger records remain available.

## Result

The tool can read only permitted data while the grant is active. A read-only grant cannot edit records, access another space, or execute bank payments. Revocation disables subsequent use without deleting the ledger.

## Recovery and alternatives

Expired or invalid access, request limits, network failure, and partial responses produce documented outcomes. Write-enabled duplicate submissions and stale updates require reviewed recovery.

## Decisions

Choose API hosting, token lifetime, operation scopes, limits, and secure token display before implementation.
