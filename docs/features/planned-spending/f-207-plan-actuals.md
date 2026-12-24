# F-207 — Plan payments, refunds, and reconciliation

Status: In the app.

## Purpose

Connect intended costs with actual records and inspect variance without counting a payment twice.

## Scope

- Match existing transactions or create reviewed drafts through the ledger owner; allocate partial amounts to components and milestones.
- Preserve plan estimates beside confirmed paid amounts, remaining obligations, and variance. Count each confirmed amount once across plan, ledger, trip, and budget.
- Enforce total transaction allocation limits; a transaction can cover several plans without duplicating its whole amount in each.
- Link refunds, deposits returned or retained, reversals, and cancelled transactions to their actual records. Recompute funding and coverage through owning rules.

## Acceptance

- Linking a confirmed 300 advance to a 900 obligation leaves 600 unpaid; it does not add another 300 expense or erase the original estimate.
- A transaction edit invalidates dependent totals. Expected refunds do not increase cash until recorded; cancelling a plan leaves its confirmed records intact.

## Dependencies and decisions

Use exact many-to-many component/obligation payment links capped by eligible actual amounts. Default refund-period reporting and lifetime purchase net are separate. Consume or release funding through one accepted command; stale/partial coverage conflicts require review. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
