# J-125 — Fund competing plans without assigning cash twice

Status: Planned.

## Goal and linked features

Fund competing plans without assigning cash twice. Features: F-204, F-040, F-100, F-101, F-102.

## Preconditions

Synthetic eligible cash is 500, of which 300 is already assigned. A new plan needs 250.

## Main path

1. Open plan funding and inspect the 200 unassigned pool, source accounts, and prior allocations.
2. Choose a 250 reservation and inspect its 50 shortage; expected earnings do not fill it.
3. Reduce the request to 200 or review moving 50 from another allocation through its owning confirmation flow.
4. Link a savings goal through the same allocation identity; show its assignment once across goal and plan.
5. Confirm the reviewed change and inspect both plans and the remaining pool.

## Result

Assignments remain bounded by actual available funding. Priorities are visible, and no money is transferred or spent.

## Recovery and alternatives

A failed save preserves earlier assignments. Shared permission loss blocks reassignment. Removing a linked goal needs reviewed redistribution; two plans cannot each claim all of its funds.

## Decisions

One target/allocation is shared by plan and goal. Explicit priority then stable identity orders proposals; partial funding and shortages remain visible. Cross-currency backing retains its original money and stated rate basis. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
