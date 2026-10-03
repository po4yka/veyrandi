# J-054 — External identity through session revocation

Status: Planned.

## Goal and linked features

Protect remote service access while preserving local-only financial tracking and separate permissions. Linked features: [F-067](../../features/experience/f-067-onboarding-guest.md), [F-077](../../features/experience/f-077-private-display-lock.md), [F-089](../../features/experience/f-089-permissions-service-status.md), [F-116](../../features/experience-additions/f-116-external-identity-and-sessions.md).

## Preconditions

A synthetic application account has an authorized mobile session and a future external service awaiting identity verification. Local records can be used without that service.

## Main path

1. Open the service and review its verification purpose, recipient, required fields, retention, and manual alternatives.
2. Complete the defined provider-hosted flow and inspect the returned verification state. Confirm that it applies only to the selected service.
3. Inspect available account sessions and identify the current session. Revoke a second synthetic session and observe confirmation or pending status.
4. Return to local tracking, then attempt the service from the revoked session. Require the defined sign-in recovery before restoring remote access.

## Result

Remote access and local biometric unlock have distinct states. Revocation does not delete the ledger or imply withdrawal of a separate bank consent. Identity details are absent from general financial notes and diagnostics.

## Recovery and alternatives

Failed verification, lost second authentication factor, or unavailable revocation shows a provider recovery route without bypassing protection. Local tracking follows its own lock policy and remains usable under that policy.

## Decisions

Choose account provider, factors, session visibility, revocation guarantees, recovery, and identity retention. No mandatory local-only identity check is introduced.
