# F-002 — Account transfers and fees

Status: In the app.

## Purpose

Record account movement without counting the principal as income or spending. Show fees as separate expenses so movement and its cost can be checked separately.

## Scope

- Choose different source and destination accounts and record both sides as one linked transfer.
- Show both currencies, amounts, and the accepted exchange rate for a cross-currency transfer.
- Add an optional fee with its paying account, currency, and expense category.
- Preserve transfer values and the rate accepted at the time of entry.
- Use the same transfer rules for savings contributions and withdrawals.

## Acceptance

- A same-currency transfer changes both account balances and leaves income and expense totals unchanged apart from fees.
- A cross-currency transfer shows the two accepted amounts; later rate refreshes do not alter them.
- An invalid destination or failed save creates neither a partial transfer nor a fee alone.

## Dependencies and decisions

Depends on accounts, account units and manual events. Principal and fees commit, edit, trash and restore together. Fees may use a selected paying account unit in their own currency. Retain both accepted FX amounts and basis; residual rounding is explicit. Cross-space transfers need authority over both books and one correlated event per space, with atomic local linked result or explicit pending/conflict state. Recorded transfers do not initiate bank payments. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
