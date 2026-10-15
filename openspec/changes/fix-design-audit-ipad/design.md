# Design

## Context

DESIGN.md section 11 sets the iPad rules: regular width from about 700 pt, the sidebar visible from about 1100 pt and an overlay below, dashboard columns that follow the window width with compact tiles of at least 180 pt, a list and a detail pane for Transactions only, one content column that grows to the readable width on the other root screens, and menu bar commands with a visible route each. The layout is checked in headless Chrome renders of the five iPad profiles (`profile=ipad11p`, `ipad11l`, `ipad13p`, `ipad13l`, `ipadsplit`), in EN and RU, at the default size and at xxL, in light and dark. The template tests do not simulate layout; they check the state functions and the attributes that the CSS reads.

## Decisions

- One width source for charts: `ipdChartW()` stays the only helper. A lead chart fills the lead; sentences and rows keep a readable measure of 720 pt.
- Dashboard flow: the six compact tiles form one full-width strip (3 or 2 across), and the other blocks sit in a row-major grid in the order of Customize, with fewer columns when a column would be narrower than 380 pt. The count of columns never exceeds the page blocks of a screen.
- Pushed pages (account, subscription, plan, debt, and the like) are one readable column, like the record page. The account page does not get a second pane: DESIGN.md allows a list and a detail pane for Transactions only.
- The Transactions list pane keeps its band over the whole toolbar row. The inline title leaves the list toolbar when it cannot fit. A regular-width Transactions screen opens on the newest record.
- The sidebar is an inset glass panel with a capsule selection that carries the tint (owner decision 1); the overlay sidebar has a visible scrim.
- Keyboard commands: a shortcut overlay, the state that iPadOS shows when the person holds the Command key, plus a review panel row to open it. Every command keeps its visible control.

## Risks / Trade-offs

Layout is checked in headless Chrome, not in the native app. Real Liquid Glass, VoiceOver, hardware keyboard behavior, and the native menu bar are unrun.
