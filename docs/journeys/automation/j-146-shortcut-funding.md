# J-146 — Inspect or fund a goal and match an obligation

Status: Planned.

## Goal and linked features

Inspect or fund a goal and match an obligation. Features: F-235, F-040, F-100, F-102, F-204, F-207, F-220, F-232.

## Preconditions

A synthetic goal/plan has eligible funds and an existing obligation or actual transaction to inspect.

## Main path

1. Query contribution, funding, or due-item state with explicit account/book scope.
2. Prepare an assignment or payment-link proposal using its existing core owner.
3. Inspect pool availability, allocation identity, and actual/planned distinction.
4. Confirm the eligible change and return the linked result without another expense.

## Result

Funding, transfer, contribution, and payment matching remain distinct reviewed operations.

## Recovery and alternatives

Insufficient cash, duplicate links, unavailable rates, revoked rights, or changed source data stops the affected operation. No automatic bank transfer or payment is initiated.

## Decisions

Specify action subset, review, allocation identity, atomicity, and matching contracts.
