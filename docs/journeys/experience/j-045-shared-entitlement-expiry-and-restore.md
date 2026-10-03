# J-045 — Paid access through shared expiry and restore

Status: Planned.

## Goal and linked features

Explain paid access changes across an owner and an offline member without loss of financial records. Linked features: [F-071](../../features/experience/f-071-shared-access-boundaries.md), [F-073](../../features/experience/f-073-sync-status-recovery.md), [F-076](../../features/experience/f-076-ai-consent-usage.md), [F-088](../../features/experience/f-088-purchases-entitlements.md).

## Preconditions

Synthetic actors share a book under an approved role policy. A purchase is pending, and the member has an offline queued edit. Exact prices and quotas are not specified.

## Main path

1. Inspect a purchase presentation and pending state. Verify completion before enabling the covered capability.
2. Use the capability and display the applicable quota owner and remaining status.
3. Expire the owner's entitlement while the member is offline. On reconnect, show the changed access and treatment of the pending edit.
4. Restore an eligible purchase and verify its entitlement. Revisit the book and any suspended action after the approved access rules are reapplied.

## Result

Financial records remain intact. Verified purchase rights and shared-book permissions are displayed separately. Restored access follows current authority and does not expose another family member's private book.

## Recovery and alternatives

A failed or pending restore cannot grant paid rights. Revoked membership still restricts access after purchase restoration. Unresolved queued work remains visible under the chosen recovery policy.

## Selected defaults and activation gates

Expiry preserves financial records, local read/export and pending drafts; paid service creation can pause with a visible reason. Removed-member work becomes unresolved and cannot publish under stale authority. Limits and paid offers require actual configuration before enablement, independent of membership.

Follow [F-071](../../features/experience/f-071-shared-access-boundaries.md) and the
[product baseline](../../product-decisions.md). Synthetic steps are acceptance
inputs; conditional provider/security routes need observed evidence.
