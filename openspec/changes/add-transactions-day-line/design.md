# Design

## Context

The owner selection of 2026-11-29 gives the form (Fringe), the response to a tap (a filter), and the rest state (static). The lab has the math with host tests (`LumenLabDays`) and a drawing on the lab kit. The shared hero kit is on `main`; the day line needs only its thread paint (S5). The Transactions root loads its records with `NativeTransactionQuery`, which has a day filter and a date range, and it shows the tokens of the filters. The Over time chart of the Overview root reads the days of `NativeOverviewProjection.report` in the reporting currency.

## Goals / Non-Goals

**Goals:**

- The Transactions root shows Fringe with real data in each state of the record: a usual month, one large day, spending above the income, the first days, a long period, and no records.
- A tap filters the list, and the line stays on the screen.
- The line agrees with the list: a filter of the root limits the line to the same records.

**Non-Goals:**

- A drag that scrubs the days. Each step changes the filter and loads the list again, and a list has its own scroll gesture.
- A loop, a highlight band, and a response to a tilt (owner decisions of 2026-11-28 and 2026-11-29).
- The mood of the light of the root (S7). The plan names it for this root, and the task of this change limits the kit to S5.
- A month slot. The report of the Over time chart has a limit of 366 days, so calendar weeks are sufficient.

## Decisions

- **Data from the report rows.** `NativeTransactionDayLine` calls `NativeFinancialReport.calculate` for the period, as `NativeOverviewProjection.report` does for the Over time chart, and sums its rows for each day: income, expense less refunds, and the expense of each category. It keeps only the rows of the records that the query of the root returns, and with a category filter only the rows of that category, so the line and the summary tiles count the same records. The alternative, the totals of `NativeTransactionDay`, has one line for each currency and no rates, so it gives no single unit.
- **The line does not follow the day filter.** The data task uses the query with no day filter and its own key, so a tap does not load the line again and the line keeps each day of the period.
- **Calendar slots.** A period of 62 days or less has one slot for each day. A longer period has one slot for each calendar week, with the first weekday of the locale. `LumenDayLine` takes the count of days before the first week start, so it needs no calendar type and stays testable on the host.
- **A tap on a week sets the date range.** The query has one day filter and one date range. A week slot sets the range to its days, and the line then shows the seven days of that week. The date token removes the range. The range that the person set before is not kept.
- **The largest category colors the strand.** The end of a strand takes the color of the category with the largest expense in the slot, as in the lab. With Increase Contrast the strand is ink.
- **Incomplete slot.** A slot with a row that has no rate draws no strand and no stem; the thread across the slot is a dashed track, as the plan states.
- **Life-time unit.** The lengths stay in money, because a length is a share of the period. The spoken value and the break amount show no money while the unit is time or while amounts are hidden.
- **A load keeps the line.** While the book, the rates, or Hide amounts change, the root shows the last line of the same filters and the same period until the new one is ready, so the rows below do not move.
- **Static canvas.** One `Canvas` with no clock. It draws again only on a change of the data, the selection, or the environment.
- **Place in the list.** The day line is a row of its own above the filter tokens, so the token row that a tap adds does not move the line. Its state is in the root, so the load of the list after a tap does not remove it.
- **The lab.** The lab math moves to `LumenDayLine` with no DEBUG condition and loses the parts of the variants that the owner did not select. The lab page, the variants, the presets, and the launch arguments are removed. The synthetic states move to the snapshot tests.

## Risks / Trade-offs

- [The second query for the line reads the records of the period again] → It runs off the main actor, only on a change of the period, the filters, or the book.
- [A week tap replaces the date range of the person] → The date token shows the new range. A later change can keep the first range if the owner asks.
- [No trace on a device] → The form is static and has 62 strokes at most. The device look is a gate of the integration plan and is not a part of this change.
