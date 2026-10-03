# J-126 — Move a plan after reviewing budget impact

Status: Planned.

## Goal and linked features

Move a plan after reviewing budget impact. Features: F-205, F-033, F-034, F-203, F-204.

## Preconditions

A saved plan has a payment date and estimate. The forecast includes dated obligations and separately labeled expected income.

## Main path

1. Open impact and inspect the current forecast basis, funded cash, existing commitments, and missing inputs.
2. Compare the current date with a later payment window or a lower-cost variant.
3. Inspect balance paths, possible shortfalls, contribution needs, and assumptions without changing the saved plan.
4. Choose a scenario and review the proposed date or estimate change.
5. Confirm the plan revision; review any allocation change separately.

## Result

The accepted plan changes timing or cost explicitly. The forecast remains an estimate and creates no transaction.

## Recovery and alternatives

Unknown income dates, stale rates, or missed obligations qualify the result. Rejecting a scenario keeps the original plan. A funded goal, linked bill, or paid stage is never deducted twice.

## Decisions

Use stated financial-day/window basis, selectable minimum balance, deadlines and uncertainties. Save a scenario snapshot; accept changes separately with expected revisions. A negative projected balance is a deficit, not silently zero. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
