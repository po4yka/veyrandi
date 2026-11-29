## Context

`NativePlanningLead` gives a `NativeBudgetPace` only when the budget period has today and the pace is ready. The pace has the cumulative spending of each day to today, the limit, and the even pace line that knows the planned payments. The lab record selected the form: the wedge, the thread edge with one exact curve, a pitch of 4 pt, neutral threads above the even pace, the exact scale below the baseline, and a running light on the overspend.

## Goals / Non-Goals

**Goals:**

- One hero in the main budget block, drawn with the hero kit, with one loop.
- The same exact reading as the two marks that it replaces: the remaining part of the limit, the level of each day, and the side of the even pace.
- A day selection with a spoken value.

**Non-Goals:**

- A category color on a spent thread. `NativeBudgetPace` has no spending of a day by category; a spent thread ends in its own color.
- A dashed line for a planned payment. The pace has no list of planned items; the even pace line gives the end of each track.
- A tap that opens the budget detail, and a ring on a press and hold.
- A change of the budget detail page or of a budget row.
- A device trace. The session that merges the element arranges it.

## Decisions

- **Math in a host file.** `LumenReserve` and `LumenReserveFlow` are in `LumenReserveMath.swift` with no platform condition, so the host tests reach them. The view maps `NativeBudgetPace` to plain numbers; no budget type enters `DesignSystem`.
- **The end of a track comes from the even pace line.** The line is piecewise linear through the value at the end of each day, so a planned payment takes its threads inside its own day. With no line (a planned payment with no rate) the tracks end on a straight wedge.
- **The mood comes from the exact status.** Over the limit is deficit, ahead of the even pace is neutral, and each other state is surplus. The status is the one that the text below the mark states, so the color and the text agree.
- **Layers.** Glow (dark appearance only), tracks with the exact curve, lit threads with the kit band, the overspend with the ink bleed, and the running lights in the kit clock. Only the lights draw in the loop.
- **A data change moves two numbers.** The view animates the total and the limit; `LumenReserve.settling` puts the moving total on the last day. A change of an earlier day shows at once. This needs no state and no stored previous value.
- **Selection.** A tap selects the day below the finger and a second tap clears it; a press of 0.25 s and a drag scrubs and clears at the end. This is the gesture of the Upcoming runway, and it leaves the scroll of the list free.
- **The weight of a thread has an upper limit of 2.6 pt.** The kit line follows the text size with no limit, and 24 threads in a pitch of 6 pt join above that weight.

## Risks / Trade-offs

- The hero is in a row of the Planning list, on its veil, and not on the open page as the Overview hero is. → The owner sees it on the device; a move out of the section is a different change.
- The kit run draws no light on a thread that is shorter than 3 pt, and a light is visible on a short overspend thread for a small part of each turn. → Reported to the kit owner.
- The loop of the reserve was measured only in the lab form. → The device trace of the merge session is the gate.
