# Design

## Context

Use the numbered P2 findings in the final 2026-10-07 audit. The combined draft and
interaction findings contain independent defects and receive separate commits.
Source: DESIGN.md sections 4, 6 and 12; F-044 and F-084; product-decisions week-start
preference; domain-model debt credit balance; capital-life-models specification.

## Goals / Non-Goals

Repair observable mockup behavior and conflicting prose. Do not implement native
finance screens or extend the audit to unconfirmed clipping, overdue status,
chart interpolation, or new platform variants.

## Decisions and scenarios

1. WHEN root review settings change with an open draft, THEN typed fields survive.
2. WHEN Close, Cancel, or Escape dismisses a changed root draft, THEN Keep editing
   retains it and Discard explicitly abandons it; clean dismissals stay direct.
3. WHEN a record opens from a source list, THEN Back restores that list, scroll,
   and focus without changing the selected period or space.
4. WHEN Recorded opens Add record, THEN record input shows selected date and space,
   and the subscription route remains distinct. Save is an in-memory simulation.
5. WHEN a subscription draft visits repeat or service selection, THEN unrelated
   values and trial survive; presets apply only explicitly and discard remains explicit.
6. WHEN a small widget is stale, THEN its space and period/as-of remain readable;
   freshness is additional. Hidden and generic surfaces retain their privacy rules.
7. WHEN a financial widget is stale, THEN accessible content reports the same
   freshness warning as visible content without exposing hidden data.
8. WHEN list rows are omitted initially or by height fitting, THEN a shown/total
   count describes the actual visible rows and the total remains the full scope.
9. WHEN a repayment exceeds the debt, THEN the design previews the resulting
   credit balance for confirmation. Example: 100 - 70 - 40 gives credit 10.
10. WHEN the calendar week-start preference changes, THEN weekday order and grid
    placement follow it. Monday is only the demo default.
11. WHEN Planning selects a day, THEN the shared day-grouped agenda scrolls in place;
    Expand changes the visible calendar extent, not the data scope.
12. WHEN a root summary sentence is activated, THEN it opens the matching detail.
    The handoff identifies current composition, interaction sources, and open gaps.

## Public test boundaries

Use the existing Node mockup runtime from Python unittest. Exercise actual event
handlers and generated content with synthetic data. Observe a failing assertion
before each executable repair, then run the same test after it. Prose corrections
use source comparison and link checks; production TDD is not applicable.

## Risks / Trade-offs

Browser navigation was denied in this chat with an explicit no-workaround policy.
Do not use an alternate browser, local server, renderer, or indirect execution.
Generated-content and event tests cannot prove layout, native material, VoiceOver
speech, or device-lock behavior. Record these unrun checks in the handoff.
Keep each worker's files disjoint; only the parent stages and commits on main.
