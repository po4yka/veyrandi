# Proposal

## Why

The lead of the Transactions root is the period row and the summary tiles. It does not show where the weight of the period is before a scroll. The owner selected the form Fringe for the day line on 2026-11-29, from the audit and the four lab variants of [the day line record](../../../../docs/design/lumen-elements-dayline.md): one thread for the period, a strand below it for the spending of each day, and a stem above it for the income. The owner also selected that a tap on a day filters the list and that the line is static. The form exists only in the DEBUG lab with synthetic data. This change puts it into the Transactions root as element 6 of [the integration plan](../../../../docs/design/lumen-elements-integration.md).

## What Changes

- The Transactions root shows the day line below the period row and above the record count, while Search is off.
- The lengths use the rows of the report that the Over time chart uses, in the reporting currency. A filter of the root limits the rows to the records of the result set.
- The period is the selected month, or the date range of the filters when it has a start and an end. A period of more than 62 days shows one slot for each calendar week. A period of more than 366 days, or a date range with one open end, shows no day line.
- A tap on a day with records sets the day filter of the list; a second tap on that day removes it. The line stays on the screen with each day of the period. A tap on a week sets the date range of the filters to that week.
- One large day has a break mark and its amount, with the scale rule of the Over time chart.
- Hidden amounts, an incomplete day, a period with no records, days after today, Increase Contrast, and a right-to-left layout each have a form.
- The day line is one adjustable accessibility element with a spoken value.
- The lab page `dayLine`, its variants, and its launch arguments are removed.
- Not in this change: a drag that scrubs the days, a loop, a response to a tilt, the mood of the light of the root from the difference of the period, and a month slot for a period of more than one year.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `app-shell`: the Transactions root gets the day line with its data, its selection, its states, and its accessibility; the summary tiles are below the day line.

## Impact

- `Sources/VeyrandiUI/DesignSystem`: new files for the math and the drawing of the day line, which use the thread kit (`LumenThreadPaint`); the lab files of the day line are removed, and the lab gallery loses its page.
- `Sources/VeyrandiUI/Finance`: a new type that makes the slots from the report rows.
- `Sources/VeyrandiUI/Destinations`: `TransactionsRoot` shows the day line and loads its data.
- `Sources/VeyrandiUI/Resources/Localizable.xcstrings`: the spoken text of the day line in English and Russian.
- Tests: host tests of the math, snapshot tests of each state, and a UI test of the selection.
- Documents: section 6 of DESIGN.md, the decision log, the Lumen elements plan, the integration plan, and the day line record.
- No new data access, permission, dependency, or stored format.
