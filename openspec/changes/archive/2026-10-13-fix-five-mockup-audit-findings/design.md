# Design

## Context

See proposal.md for scope. The HTML artifacts use separate in-memory fixtures.
The current widget rule removes the space at xxL. A narrow small header truncates
the Russian Cash flow name. Ask AI places fixture notices and route-off examples
inside the app layer. The review notes use one incomplete acceptance list.

## Goals / Non-Goals

Keep the selected designs and existing exact figures. Change no native screen,
provider, financial rule, storage format, or palette proposal.

## Decisions

- Keep the full space name in the four medium two-column headers. Use a
  4 pt header gap and the existing short Net worth title in that narrow column.
  The accessible label keeps the full block name. Allow small header names to wrap at xxL instead of
  choosing a new Russian label.
- Keep the default route-off page limited to its reason and Settings action.
  Use the existing review-panel state selectors for fixture examples. Enabled
  routes retain suggested questions and their normal review path.
- Keep only product instructions on the default Ask AI route states. Describe
  the prototype limits once in the review layer.
- Record the hero size and avatar decisions separately from unsettled monogram
  details. Leave other proposals outside this bounded repair.
- Call Select-state synchronization separately from panel text generation.

## Test boundaries

The public boundaries are rendered widget geometry and generated root app/review
content with dispatched events in the existing mockup runtime. Add one regression
before each behavior slice and observe red and green. Source-only documentation
corrections have no production TDD boundary. Browser checks cover EN/RU, L/xxL,
shown/hidden/stale widget states, and the default AI off page.

## Risks / Trade-offs

- A wrapped header uses more height: inspect its figure, caption, and margins.
- Existing tests open route-off examples through app buttons: move those test
  journeys to the existing explicit review controls, preserving their assertions.
- HTML cannot prove native widget or VoiceOver acceptance: record the native gaps.
