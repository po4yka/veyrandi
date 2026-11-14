## Context

See proposal.md - Why. The comparison used the root mockup at text size L, light and dark, English, and the
native example book on an iPhone 18 Pro Simulator (iOS 27.0, en_IE). DESIGN.md owns the decisions; the mockup
and its handoff fill the gaps that DESIGN.md leaves open.

## Goals / Non-Goals

**Goals:** the five differences that show on every root: the amounts symbol, the cut-off collapsed title, the
period stepper, and the command buttons in the root lists.

**Non-Goals:**

- The example banner. DESIGN.md section 3 keeps "the example banner and its exit" on the roots, so the mockup
  has the defect there, not the app.
- A Planning period stepper. The native Planning lead uses the current budget period, and Upcoming, Plans, and
  Goals keep their own scopes (DESIGN.md section 4). A stepper that moves no figure would mislead. A later
  change can add one when the budget lead can show a past period.
- The per-screen differences of each root and the Add sheet.

## Decisions

- **Amounts symbol shows the state.** The handoff row "Hide and show amounts" sets `hidden ? "eye.slash" : "eye"`
  for the toolbar and the More menu. The label keeps the action, so VoiceOver still reads what a tap does.
- **Avatar leaves with the Menu.** `RootChrome` already tracks whether the space Menu is in view to show the
  space name as the inline subtitle. The same value removes the avatar item, as the mockup rule
  `.past-title .toolbar .tb.avatar` does. Alternative: an Add button without its label. Rejected: the app-shell
  spec keeps the Add label on iPhone.
- **One stepper slot.** `NativeRootHeader` has a trailing slot that Overview uses. Transactions and Analytics use
  the same slot. Analytics moves its existing stepper with its period menu and bounds; Week, Month, and Year stay
  in the lead.
- **Transactions month.** The month is part of the Transactions state in `ShellState`. The results use the
  month as the date range only when the query has no date or day filter and Search is off. Alternative: write
  the month into `query.start` and `query.end`. Rejected: it would show a date filter token and clear with the
  filters.
- **Commands in More.** Planning already gives More its items through the `planningMenu` environment value.
  Transactions and Capital do the same. Each root keeps the sheets and the state of its forms, so More only
  calls the root. The UI tests reach a moved command through one helper that opens More and taps the item with
  the same identifier.
