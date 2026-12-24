# F-205 — Plan affordability and timing scenarios

Status: In the app.

## Purpose

Compare plan timing against other obligations with visible cash-flow assumptions.

## Scope

- Reuse forecast rules to show expected balance paths, unpaid plan milestones, existing bills, debt commitments, funding, and expected receipts.
- Compare earlier/later dates, lower/higher estimates, priority orders, and alternative variants. Show monthly contribution needs when a compatible funding basis exists.
- Keep scenarios separate from saved plans. Apply selected changes only after review; funding changes use their existing confirmation path.
- Show shortfalls, incomplete coverage, and assumptions. A sufficient forecast is not a guarantee that a purchase is safe or affordable.

## Acceptance

- Moving a payment into another period changes that scenario only; it creates no expense and does not alter the saved deadline until accepted.
- A linked bill or funded goal is counted once. Missing income dates or rates make the affected scenario incomplete rather than definitely affordable.

## Dependencies and decisions

Use financial-day/time-window assumptions, selectable balance floor and priority, unpaid stages once, uncertainty and retained input snapshot. Negative projected balance is a visible deficit. A scenario cannot change plan, funds or deadline until separately accepted. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
