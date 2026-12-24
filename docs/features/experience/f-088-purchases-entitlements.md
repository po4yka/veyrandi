# F-088 — Purchases, entitlements, and Family Sharing

Status: In the app.

## Purpose

Make optional paid access understandable without mixing it with financial-data sharing.

## Scope

- Plan explicit subscription, prepaid, lifetime, and optional support-purchase types.
- Show localized price, period, renewal behavior, trial terms, and covered features.
- Expose restore, pending purchase, expiry, grace, refund, and revoked-access states.
- Define free limits and shared usage rules without deleting existing data.
- Describe eligible Family Sharing purchase access separately from shared books.

## Acceptance

- A purchase presentation states whether it renews automatically and shows the verified entitlement after completion or restore.
- A pending, failed, or expired purchase cannot grant undefined rights, erase records, or reveal another family member's financial data.

## Dependencies, defaults and gates

Keep entitlement, service payer, quota and space membership independent. Preserve local records/read/export on expiry; suspend only gated paid actions. Model subscription/lifetime/trial offers and restore, but products, prices, quota values and Family Sharing need actual approved StoreKit configuration.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
