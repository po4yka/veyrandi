# Design

## Context

See proposal.md. The runs row is added by the AI session lane, which wraps `aiPage` and inserts a grouped cell before the composer. The lead is built inside `aiPage`: the title row, the scope pill, and the route line (`button.ai-route`). The lane already post-processes the page string, so it is the one place that knows about runs.

## Decisions

- **Keep the lane as the owner.** The link is inserted by the same lane wrapper that inserted the row, at the end of the lead. `aiPage` itself stays free of run knowledge. Alternative rejected: a run count parameter in `aiPage`, which would move lane state into the base page.
- **Keep the action.** The link uses `ax-history`, so the runs sheet, its tests, and the run detail flow do not change.
- **Link, not row.** The link has no fill, no chevron, and the type of the route line, so it reads as the second line of the same block. It sits under the route line and not on it because the route text can fill the line. The height is 44 pt for the touch target.
- **Visible on every route.** The row showed on the Off route too, because the runs are local. The link keeps that rule.
- **One message.** The text is one message with a `{count}` value (EN and RU), so the middle dot and the order stay in one place.

## Public test boundaries

Rendered markup through the Node harness: no link before a run, the link in the lead after the route line with its count, no `ax-history` in the page body, the runs page opening from the link, the count after a second run, the Off route, Russian, and the 44 pt rule in the stylesheet. The Settings row is checked in the stylesheet-level source test and by the existing session tests.

## Risks / Trade-offs

- [The link is easy to miss under the route line] → accepted; the runs page is secondary, and Settings keeps its row.
- [Layout is not measured by the harness] → the browser render is recorded as not run in the handoff and the evidence.
