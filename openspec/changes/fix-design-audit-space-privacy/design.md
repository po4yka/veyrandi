# Design

## Context

The defect came from the round 3 audit of shared spaces. DESIGN.md section 8 says a space has its own data. Section 12 says a screen never shows the data of another space. The visible Analytics already follows this rule: `D.spaceId ? '' : anInsightsSection()` and the same gate on the story, places, trips, and report rows (R3B-01). Later feature lanes appended their rows by wrapping `stSpaceScreen`, `recSpaceScreen`, and `privateAnalytics`, and they did not apply the gate.

## Decisions

- Gate on the space, not on `stOwn()`. `stOwn()` is false for Personal after setup (`stFresh()`), but that space is Personal and keeps its facts, comparison, and purchase entries; the statistics, comparison, and cancellation matrix tests depend on it. `ST.space === 'personal'` is the same test that the screen switch already uses (`ST.space !== 'personal' || stFresh()`). A shared space or any other space never shows them.
- `stSpaceScreen` runs for every space except the demo Personal, so the wrappers of `stSpaceScreen` (facts, Laptop plan, purchase routes on an empty space) and the wrapper of `recSpaceScreen` (purchase routes on a space with records) each get the gate. The demo Personal builds the same entries itself (`anInsightsSection()`, the Reports list).
- Gate the hidden Analytics at the one call site in `privateScreen()`. The base `privateAnalytics()` and its two wrappers stay unchanged, because only the Personal space may call them. The visible Analytics already follows the same rule (`D.spaceId ? '' : anInsightsSection()`, R3B-01).
- The test reads the Personal ids and names from the fixture (`D.ledger`, `D.accounts`, `D.subs`, `D.upcoming`, `OCC.seeds`, `plnList()`), subtracts what the space owns (a payee name that both spaces use, such as "Vela"), and scans the text and the `data-action` values of every root screen. It does not rely on copy alone.

## Risks

Another lane edits the tab bar CSS and the generated color regions of the same file in parallel; this change touches only the named script lines. A shared space has no Personal facts, comparison, or purchase entry in Analytics until it has its own data for them. Native checks are unrun.
