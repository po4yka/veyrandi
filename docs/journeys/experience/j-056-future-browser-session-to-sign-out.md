# J-056 — Future browser review through session expiry and sign-out

Status: Planned.

## Goal and linked features

Plan a larger-screen review path that respects the same data scope and remote access controls as mobile. Linked features: [F-069](../../features/experience/f-069-private-spaces.md), [F-073](../../features/experience/f-073-sync-status-recovery.md), [F-082](../../features/experience/f-082-accessible-adaptive-ui.md), [F-116](../../features/experience-additions/f-116-external-identity-and-sessions.md), [F-117](../../features/experience-additions/f-117-future-browser-access.md).

## Preconditions

A synthetic user has two private books and an authorized account. Future browser access is approved only for this planning scenario; no browser application or target exists.

## Main path

1. Sign in through the approved account flow and choose one book. Inspect its source freshness, period, and currency labels.
2. Open the report with keyboard navigation, then drill into a source record. Compare its dated basis with the mobile view.
3. Start an allowed edit and simulate session expiry before submission. Show the expired state and handle the unfinished input under the approved privacy policy.
4. Reauthenticate if desired, reconcile the edit, then sign out. Inspect navigation history and cached financial content under the defined clearing policy.

## Result

Only the chosen book is accessible under its permission rules. Session expiry cannot silently save an edit, and sign-out ends remote access without deleting mobile records.

## Recovery and alternatives

Connection failure shows stale data clearly. An unsupported capability offers a defined mobile path. A shared computer cannot retain accessible financial content contrary to the chosen session policy.

## Selected defaults and activation gates

Keep browser access as a conditional future feature. It needs a backend-free protected device/user-provider mechanism, E2EE key access, explicit scope and cache/session clearing. If no mechanism meets this contract, show unavailable; do not introduce an application backend or deploy a web service.

Follow [F-117](../../features/experience-additions/f-117-future-browser-access.md) and the
[product baseline](../../product-decisions.md). Synthetic steps are acceptance
inputs; conditional provider/security routes need observed evidence.
