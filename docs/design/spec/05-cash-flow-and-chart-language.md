# 5. Cash flow and chart language

This file holds section 5 of the [Veyrandi design](../../../DESIGN.md) router.

The main block shows income, expense, and their difference, with period, scope,
and reporting currency, with a summary sentence (section 4). Its segmented mode
control selects **Flow** or **Over time**. Keep the summary and calculation scope
stable while the chart changes. **Owner decision (2026-10-06):** on Overview, the
block starts with the current month and Over time. Flow stays available in the mode
control and in the Cash flow report. **Design default:** remember a user's
subsequent mode choice.

Flow shows how pooled income moves to categories or contexts and to the
difference. It does not represent an expense twice in one total.
Over time shows recorded income and expense over a readable time axis. Selecting
a period, category, or context opens the relevant breakdown and source records.

**Design default:** Flow pools the income sources into one Income node, then shows
categories and a Difference node. It draws no band from a source to a category,
because a recorded expense does not identify its source income. No category is
its own node, small categories group into Other, and a shortfall is its own labeled
node. The Income node and the source nodes use the positive color, and category
nodes use their category colors. The Difference node and a shortfall node are
neutral and keep their words. The Cash flow report uses the same Flow and Over time
control and component as the block. It opens in the mode last used on the block.
**Owner decision (2026-11-11):** in hidden mode, Flow shows neutral capsule tracks
only: one Income track the full plot height and, on the right, equal neutral
tracks with one Difference track, whatever the sign of the difference. It shows no
category names, colors, bands, amounts, or Show as list.

**Design default:** each Flow label sits beside its node. A node owns a row as tall
as its label or its node, and both are centered in that row. The plot can grow by a
quarter before the nodes shrink. Flow, its list, the Categories strip, and the Top
spending ring use one grouping. It is the four largest categories and Other. A
single leftover category stays its own part. **Exception:** the large Cash flow
widget shows the three largest categories and Other (section 16).

**Owner decision (2026-10-11):** Over time shows the recorded expense of each day of
the period as one ink column. The columns share one zero-based scale, in the idiom
of a Swift Charts bar chart. It replaces the weekly paired Income and Expense
columns of
the 2026-10-04 decision, because one salary day flattened every other column. A
dashed rule marks the average expense per covered day, with an "avg" capsule in the
label gutter. The columns are thin capsules (the column rule below). A dot in the positive color
under the baseline marks each day with recorded income; the date labels are below
the dots. The days after today show a
short track stub only and cannot be selected. When the largest day is more than
twice the next largest day, the scale fits the next largest day. The largest column
reaches the top of the plot with a break and shows its amount. The readout above the
plot follows the Health app header: a small label, a large value, the dates, and a
line of parts. At rest it shows the daily average, with the month spent and the
income as parts. With a selection it shows the money spent on that day, with its
categories and any income as parts. The parts carry the colors of the marks, so the
chart needs no separate legend. The week chips are removed; Show as list stays and
lists the days with records.

**Owner decision (2026-10-11, interaction and motion):** a selection in Over time
dims the other columns. It drops a thin guide line from the top of the plot to the
selected column. It splits that column into its categories in their category
colors, largest at the bottom, with small surface gaps. An income day rings its
dot. This replaces the quiet band for this chart. When the person switches to Over
time or steps the period, the columns rise from the baseline one after another on
the stagger token. Then the average and the dots fade in. A first view, a screen
visit, shown amounts, a selection, a scrub, or a hover replays nothing. Reduce Motion
shows the chart at once.

**Owner decision (2026-10-11, subscription plan):** the 12-month subscription plan
is a radial plot with a By month and By subscription control. It has a readout like
Over time and a list equivalent in the rows below. The full recipe is in
[chart recipes](../chart-recipes.md#subscription-plan-owner-decision-2026-10-11).

**Owner decision (2026-10-11, subscription review and cost views):** a Subscription
review page and a cost page extend the plan. They add decisions, checks, a renewal
calendar, a charge stream, and a what-if. Their states are words, never colors, and
hidden mode
hides the views and keeps the names. The full recipe is in
[chart recipes](../chart-recipes.md#subscription-review-and-cost-views-owner-decision-2026-10-11).

**Owner decision (2026-10-14):** the price-change mark in the charge stream is drawn
in chart ink, not in the tint. It shows an arrow symbol (up for an increase, down
for a decrease) and the new price as text. This replaces the tint mark of the
2026-10-11 decision and keeps the chart neutral first.

**Design default (audit 2026-10-11):** the day slider says the day's categories
with their amounts, the split that a selection shows. The axis labels the first
day, each week start of the person's setting, and today.

**Design default:** tap a day to select it. Drag along the plot to scrub day by day.
The native build gates the drag with a touch and hold when it competes with the
scroll view. On a pushed page the hold wins over the back swipe. A pointer that
hovers previews a day without a selection, and leaving
the plot restores the previous state. The Selected card then shows the record count
of the day, Show operations, and Clear selection. List rows make the same selection.

**Owner decision (2026-10-05):** charts are neutral first.

- **Owner decision (2026-12-22):** the columns of the daily chart, the
  Week tile, the Net worth tile, and the Upcoming card are capsules 4 pt wide
  (`NativeChartStyle.columnWidth`), so that they agree with the thread marks. A
  column has one plain color: the ink, the mark for the current period or the
  selected day, or the category color in Upcoming and in a split day. It has no
  gradient, light, or glow. A daily chart of more than 31 days keeps columns of 0.62
  of the slot. The touch target is the full slot, not the column.
- Columns and bars of a neutral measure use the neutral chart ink on a neutral
  rounded track. Each column
  has its own track from the baseline to the top of the plot. The column fills the
  track from the bottom with the same corner shape. A track shows the scale of the
  plot, not a limit. The daily columns of Over time are the exception (2026-10-11):
  they draw without tracks. The Week tile keeps its tracks, because it shows
  seven days and the days after today are tracks only.
- A share strip of parts that are not categories, such as the asset mix, uses ink
  strengths by rank. They keep 3:1 against their surface, and the rows name the
  parts.
- A category breakdown shows a share strip above its ranked rows. The strip is one
  row of solid category segments in rank order, with small gaps and rounded ends on
  the whole strip.
  **Owner decision (2026-11-11):** the leading segment shows its category name and
  share in the on-identity color when the segment is at least 90 pt wide and the
  text fits. Otherwise the rows name the segment. The strip stays hidden from
  VoiceOver; the rows are its equivalent.
  The Categories report has the cloth in place of the strip (owner decision
  2026-12-24).
- **Design default (2026-12-24):** the cloth is the mark of the Categories report.
  It shows the cumulative spending of each category across the days of the period,
  one band on the other, with the largest category at the base. It has the grouping
  of the share strip: the four largest categories and Other. The band is a bundle of
  threads in the ink color of the chart. A category color is at the end of the band
  only, beside the icon of the category. The top line is the total, in the mark with
  an end dot. The earlier period is a thin, solid, neutral line on the same days, and
  the comparison sentence has a short piece of that line as its key. Where that line is
  above the top line, a plain fill in the track color shows the difference. When a
  compared day of the earlier period has a missing rate, there is no line and no fill.
  - **Owner decision (2026-12-25):** the marks fill the plot, with no space for days
    that did not come. The last counted day is at the end of the plot, and the earlier
    period stops at the same day. When more than a quarter of the counted days are
    before the first record of the two periods, the plot starts at that record. The
    dates below the plot are the days that it shows. The largest value of the plot has
    its full height. A custom period shows each of its days, because the report counts
    its records after today.
  - A tap on a band selects its category. The band moves to the base, gets its
    category color, and the neutral line becomes the earlier period of that category.
    The higher of the two has the full height of the plot. The other bands go away, and
    the row of the category gets a plate. For Other, each of its rows gets a plate in
    the gray of Other. The icons of the other categories stay at the end of the plot,
    dim and with equal space, and a tap on one selects its category. A tap on the plot
    clears the selection.
  - A touch and hold, then a drag, moves the end of the period to the day below the
    finger. The amount, the comparison, the rows, and the threads show the report as
    of that day. The top line has the round glass marker and the dotted guide of a
    selected value (owner decision 2026-11-23). A release brings back the complete
    period. The hold wins over the back swipe of the page.
  - With no selection, a line below the comparison names the category with the
    largest change and its signed amount, as Overview does. During a selection the
    plot takes the height of that line.
  - A row shows the name, the percent, and the amount, and below them the days with
    spending and the signed change. The day lines of all rows have one length and one
    scale, and they cover the same days as the cloth, so a day is at one place in
    each row. A report with one category shows no percent. The change has no status
    color. A category with spending only in the earlier period has a row after the
    others, with no percent and no page to open.
  - Hidden amounts show a low bundle of equal neutral threads and no rows. An
    incomplete total, or a category with a negative amount, shows no cloth and no
    percent, and a caption gives the reason. At an accessibility text size the day
    line is on its own line in each row, and the cloth has no dates below it.
- **Owner decision (2026-12-22):** the rows of a change by category have a bar with
  a sign. All bars share one scale and one zero line, which is a thin tick. An
  increase goes to the trailing side and a decrease goes to the leading side of a
  neutral track. The bar has the category color, and the signed amount states the
  direction in text. It has no status color and no entrance motion.
- A budget bar can show an even-pace marker: a thin tick in the label color at the
  even-pace share of the limit (the even-pace rule below).
- A trend line of one measure, such as net worth or a balance, draws the earlier
  periods in the neutral color. It draws the current period in the palette mark, with a
  heavier stroke and an end dot (section 9). These are two solid lines that meet at
  the start of the current period.
  **Owner decision (2026-11-29):** the hem, the mark of the net worth history, is
  this trend line: its earlier periods are neutral in light and in dark
  appearance (owner decision 2026-12-21). The hem is still at rest. On
  the hem the lit part of the selected ray is the dotted guide of the selection
  marker. The [hem record](../lumen-elements-hem.md) has the form.
- **Owner decision (2026-11-29):** the spectrum is the hero mark of the Analytics
  root. Show it when the period has two or more expense categories. For one
  category, open its records from a named row. Keep the complete breakdown
  in the Categories report. The expense of the period comes in as one bundle of 24 threads, goes
  through a glass prism, and divides into one group of threads for each of the
  four largest categories and Other. It takes its groups, their order, and their
  colors from the grouping of the share strip and the Flow chart. Each group ends
  at a label with the name, the amount, and a whole percent, and the label is its
  legend. Each category with an amount has one thread or more. A tap on a group
  or its label opens the records of the category; the mark keeps no selection.
  The Other group opens the Categories report, because Other has no records
  page. A touch and hold, then a drag, moves a focus from group to group. With
  hidden amounts the mark is a neutral fan of equal groups with one neutral
  track for each label: it shows the count of the groups and no share. With an
  incomplete total or a negative category it shows no fan and no percent, and a
  caption gives the reason. With Increase Contrast a group is a solid band with
  no threads. At an accessibility text size, or when a group would rise at 45
  degrees or more, a ranked list with one bar for each group replaces the fan;
  with hidden amounts at an accessibility text size the mark shows the neutral
  threads and the caption only. The
  [spectrum record](../lumen-elements-spectrum.md) has the geometry and the
  values.
  **Owner request (2026-12-21):** the threads and the body of each group have the
  ink color of the chart, with no category color, no glow, and no moving light.
  A category color stays on the head of each branch and on the face line, where
  the mark tells the categories apart. The press keeps its dimming of the other
  groups. Increase Contrast draws the same marks with heavier ink.

**Design defaults for these charts:**

- Income uses the positive color, a category uses its category color, and other
  measures use the ink. In a breakdown of income categories only, each category
  uses its identity color. Where income and expense show together, as in Flow, Over
  time, and ledger amounts, income uses the positive color.
- The period that contains today is the current period. A period after today with
  no planned or estimated value shows its track only and cannot be selected. Planned
  or estimated values in such a period use the planned stripes in the series color.
- A selection shows as a quiet neutral band behind the selected periods. The
  columns do not change color, size, or opacity. Over time is the exception
  (2026-10-11). It dims the other days and splits the selected day into its
  categories, and its readout shows the values. Other charts show them in their
  selected-value detail. In hidden
  mode, the tracks stay and the marks hide.
- **Owner decision (2026-11-22):** on a screen that shows the light, a selection
  follows the [Lumen foundation](../overview-visual-foundation.md#widgets). The
  selected day of Over time is in the mark, and a selected strip segment grows
  and glows. These are exceptions to the selection rule above and to the share
  strip rule below.
- **Owner decision (2026-11-23):** a selected value on a line chart shows a round
  glass marker on the line and a dotted guide down to the baseline. Section 10
  (Chart scrub) states its size, colors, and motion. The readout states the date
  and the exact amount.
- The share strip uses the grouping of the rows. The rows are its legend and its
  accessible equivalent. The strip does not show in hidden mode, with an incomplete
  total, or when a category has a negative net amount. A caption gives the reason;
  in hidden mode it says only that amounts are hidden. A selected row keeps its
  segment at full strength, and the other segments become fainter.
- The even-pace basis is the planned-aware line of the
  [product decisions](../../product-decisions.md) (Budget even pace, 2026-11-09):
  each known planned payment counts in full on its due day, and the rest of the limit
  spreads evenly by calendar day. The marker sits at the even-pace amount of today
  as a share of the limit, also for a budget with dated planned payments. When a
  planned payment has no rate, the pace is unknown, and no line, tick, or status
  shows. On pace shows the tick only. "Ahead of even pace"
  with a warning symbol shows when the spent share is above the even-pace share and
  the limit is not reached. An over budget shows "Over" with the negative symbol and
  no tick. Hidden mode hides the tick and the words about pace.
- A progress ring uses the ink, or the category color for a category.
- The goal mark shows the progress of a goal. **Owner decision (2026-11-29):** it
  replaces the progress ring of a goal ([decision log](../decision-log.md)). It is a
  bundle of threads that a glass lens gathers to one target point. The light goes
  along the threads from the leading side, and the funded share is the part of the way
  that the light has gone. Below the target the light stops before the target point, 8
  pt in the tile and 10 pt on the goal page, and the target point is an empty ring.
  Only a reached goal has the light on the whole way and a full target point; a goal
  above its target has the same mark, and the percent states the difference. The lit
  threads have the palette mark in each state, and no status color. The Overview tile
  has the compact form with 10 threads across the tile; the goal page has the large
  form with 24 threads. In hidden mode the threads have no light and the target point
  is empty.

Recorded cash movement, planned payments, transfers, investment valuations,
available spending, and net worth have different meanings. Keep their labels
and calculation bases distinct. Finance rules own aggregation and conversion;
a diagram does not define those rules. Reports explain included and excluded
records and indicate missing or stale valuation/rate inputs.

**Design defaults for charts:**

- Use bars or ranked rows for category comparison, lines for trends, and calendar
  or timeline views for due events. Use a flow diagram where it explains allocation
  or movement. Rings support a single clear progress measure.
- Give each chart a title, period, units, legend where needed, and exact-value
  detail. Data labels remain readable in the supported layout.
- A selected mark reveals a value and relevant records. Provide visible actions
  for filtering, reset, and detail; gestures can accelerate them.
- Supply a text summary and list/table equivalent. A custom flow chart needs its
  own accessible node order and relationships.
- Use empty, insufficient-data, partial, and unavailable states with correct
  meanings. A valid zero differs from a missing value.
- A column chart with a negative period draws one zero line across the plot:
  gains rise from it and losses hang below it. A valid zero draws the track
  only; a missing value draws a dashed empty track. Shown and spoken percents of
  one total are the same numbers (percent rules, section 4). A part with a
  negative value hides the share strip, and a caption gives the reason.
- Planned and estimated parts of bars and areas use one striped pattern at 135
  degrees in the series color. A line becomes dashed after a today divider.
  **Owner decision (2026-11-03):** where recorded and planned values show together,
  a direct label names the planned part, for example "Planned +€24.99" at the end
  of the dashed line, or each series has a label with its value, for example "Next
  12 months, planned: €787.44". The chart has no key sentence (Simplicity standard,
  section 1). A planned value keeps the word Planned in
  its text. An estimated value carries "≈" (Number display, section 2).
- **Owner decision (2026-12-04):** a column of a period that holds records of a
  history import is hollow: an outline in the series color with a faint fill of
  that color, on its usual track. A thin bracket above each run of hollow columns
  carries the direct label "Imported" (RU "Импорт") in the label color. A compact
  tile marks only its chart and has no word for it. The accessible value of a
  marked value says "imported history". A period with no imported records, and
  each value when the person excludes imported history, has no mark. A page
  whose values have no column states the history in words: when its period holds
  imported records, the line "Includes imported history" (RU "С импортированной
  историей") in the secondary label color is under the period, on the Analytics
  lead and on the Cash flow, Categories, and Week-over-week pages. It pairs with
  the line "Without imported history". The spectrum, the share strip, and the
  period comparison line do not change. In Analytics, only the day chart of the
  Cash flow page has the hollow columns, and the label "Imported" is shown once,
  over the longest run; the same chart on Overview has no mark, because Overview
  always counts imported history. The
  history import design (change `add-agent-history-import`, Git history)
  has the compared forms.
- A period comparison shows cumulative expense lines on one day-of-month axis.
  The complete earlier period is a thin, solid, neutral line. The current period is
  a heavier solid line in the palette mark up to today, with an end dot at today. A
  label shows the difference at today. Keep the totals table.
- **Owner decision (2026-12-24):** the gather mark is the lead of the page of one
  category. It is the period comparison above with the current period as threads: 24
  threads in the ink are the total, and each thread leaves the bundle on the day on
  which the total passed its part and runs to today. A thread has a head in the
  category color on that day, so the form and not the hue tells the days apart. The
  quiet track with a thin neutral edge behind the threads is the usual level, which
  is the median of the same days of three earlier periods or more, or the previous
  period when there are fewer. The track has its name in the space after today. A tap
  selects a day, shows the glass marker, and keeps the records of that day on the
  page. With hidden amounts, the time unit, a missing rate, or a total that is not
  above zero, the mark is the axis with one equal tick for each day with records. The
  [requirement](../../specs/native-charts.md) has the states.
- A signed delta names its comparison period, for example "+12% vs August" or
  "€40 less than last week". A signed transaction amount is a value, not a delta.
- Analytics reports use a Week, Month, and Year control and the period row of
  section 3 with an In progress line. A custom range stays in Filters. A year in progress
  shows a partial-year state. Week follows the person's week-start preference. The
  scope caption shows once.
- Every period control, which includes the period row of a root and each period
  stepper, stops at the data bounds. The earliest period is the period that contains
  the earliest record, including imported history and opening balances. The latest
  period is the current period, or the latest period with a future-dated record. A
  stepper turns off Previous and Next at these periods. The accessible label
  names the end, and the period menu still reaches any period.
- A ring or a round-capped bar below its target keeps a visible gap. The arc gap is
  at least two stroke widths, so at least one stroke width of track shows between
  the round caps. Only a reached target closes the ring. A part smaller than its cap
  stays hidden. The text and the accessible value stay exact.

### Planning and Capital screens

**Design defaults:**

- The main budget block keeps Left (after overspend) as its main figure. **Owner decision (2026-11-29):** below the figure and the sentence it shows one mark, the reserve, in place of the compact pace chart and the 14 pt spent bar. The block states the even-pace amount once, outside the sentence, and the amount ahead of the even pace at today.
- The reserve is a bundle of 24 threads that is the limit, across the days of the period. The count of lit threads at today is the remaining part of the limit, with one thread at least while an amount remains. A thread has its light from the first day to the place where the cumulative spending passed its part; the spending of a day goes across the slot of that day on a curve through the exact total of each day, and one hairline at that exact level goes through the ends of the threads. A spent thread ends in a short trace that lifts from the bundle and fades. After its light a thread is a dim track to the day on which the even pace takes its part, so the bundle narrows to the last day and a planned payment takes its threads on its own day; nothing extrapolates the spending. **Owner request (2026-12-21):** the lit threads have the ink color of the chart, with no mood gradient, no glow, and no moving light; only the part over the limit has the overspend color. The side of the lit front against the tracks is the cue with no color.
- Spending over the limit shows in the reserve as threads below the baseline in the negative color, on the same scale as the bundle, with one thread at least. The reserve has room below the baseline only while such a thread shows. When a save or a Cover flips the budget from within to over its limit, that part plays the ink bleed of section 10 once; the envelope rows update at once.
- A tap on a day of the reserve, or a press and a drag, selects that day: the main figure shows the amount that remained after the day with its date, one line shows the spending of the day, and the part after the day is dim. With hidden amounts the reserve shows its tracks only. The reserve is one accessibility element with the adjustable action; its value states the spending, the limit, and the date, or the selected day.
- The budget detail keeps the pace chart with cumulative actual spending, an Even pace line, the limit as a rule, and a today marker. The series is a daily step line. With the forecast on, only known planned items after today show, as dashed steps; the chart does not extrapolate. The chart rules above give the even-pace basis.
- An envelope bar uses its category color, or the mark for a total budget, on a
  neutral track. It has the even-pace marker of the chart rules above. An over
  envelope uses the negative color with its symbol and Over.
- **Owner decision (2026-10-05):** a custom month start applies only to budget
  periods. Reports and Cash flow keep calendar months until the domain model defines
  report months.
- An over envelope offers Cover overspend. It opens a reallocation preview with a
  source picker (nothing preselected), an editable amount, and before and after
  values. The confirm button names the amount. The assignments change only after
  the save succeeds; a failed save keeps them and offers Retry. A protected reserve
  is a source only after a reviewed release.
- Upcoming is one agenda: a week strip above the day-grouped list, with Expand for
  the month grid. At accessibility sizes, show the seven dates as rows below the
  week controls. Selecting a day scrolls the list. Scrolling leaves the selection
  unchanged. Use two letters for weekday headings. Keep the locale and
  week start of the book. A past day with no item has no tile fill and no action. Its number
  keeps the secondary ink. Show a day total only for multiple payments, also in the
  month grid list.
- **Owner decision (2026-12-23):** the payments below the week, on the
  Upcoming page, and in the Planned month are one card. The day number and the
  short weekday are at the leading edge, and the payments of the day are beside them.
  A day with no payment takes no space. This replaces the card per day, and the date
  below the amount on the Upcoming page. The collapse of the decision below stays.
- **Owner decision (2026-12-17):** Upcoming in Planning keeps the collapse in
  [the timetable reference](https://appllama.io/r/e9ta8z) and uses the app's
  design system. The native bar keeps Back, the title, and the book control.
  Use the Planning day tiles and category rings. The next item and its card
  figure sit on the open page between the week and the payment rows. As the
  rows move up, the lead shrinks, blurs, and fades. The two parts of the veil
  meet at the center, then at the edges. The week then takes less space.
  The tile height changes from 60 to 50 pt. The mark changes from 24 to 18 pt.
  Keep the date at the same text size. Reverse the sequence on the way back. With Reduce Motion, scroll the content
  without the effect.
- **Owner decision (2026-11-11):** the Overview Upcoming block leads with a
  runway: fourteen day tiles from today under weekday initials (two letters where space permits), above its
  rows. A tile uses the month grid tile language. The runway is one accessibility
  element that names the range and each day with an item, its count, and its total.
  The rows stay the exact equivalent. Hidden mode drops the totals from the label;
  the tiles keep the schedule.
- The month grid is one sheet with two views on the same grid. Planned shows
  scheduled items, subscriptions, the weekly plan, and repayments. Recorded shows
  the expenses of the month. The lead of the sheet holds the title row with the period
  stepper and the Planned / Recorded control. It also holds the hero (the month
  total of the current view), one caption, two figures, and the grid. The
  day-grouped list follows, with the day sum
  in each group header. Weeks follow the person's week-start preference; Monday
  is the default. The month and week use the same tiles with continuous
  16 pt corners. Keep at least 44 pt per column. Use 4 pt between columns,
  3 pt where space is tight and 6 pt on wide layouts. Limit the grid to 484 pt. Use rows at accessibility
  text sizes or when seven targets do not fit.
  A tile with an item takes the tile color of the item and holds
  one round disc with an ordinary rim: a thin line in the tint or the neutral
  color, and no glass (owner decision 2026-11-22; glass is not a content surface,
  section 9). A busy day pairs a smaller disc with a "+N" count. Keep the
  mark or recorded value above the date, with a gap of 4 pt. If the value
  does not fit, use an activity dot and keep the full accessible value.
  Put the date in a separate row, 8 pt from the trailing edge. Use footnote
  with digits of equal width. **Owner decision (2026-11-08):** no merchant
  logos in the first release; this replaces the logo disc of the decision of
  2026-10-07. Every item shows the category glyph in the on-identity color on a
  disc in the category color (section 9); a subscription of a known service shows
  its service mark there (section 2). The ring of a planned occurrence stays in
  the list rows. Today shows its number in the on-tint color on the tint pill. Days
  outside the month stay muted and empty. The selected day has a keyline in the
  label color, 1.5 pt wide (2 pt with Increase Contrast). Move this line when
  selection changes. With Reduce Motion, update the selection in place. The sheet's one action is a
  glass capsule at the bottom (the one glass action of a sheet, section 9). Each tile is one accessible element with the day,
  the count, and the sum.
- **Owner decision (2026-10-15):** the Add subscription picker shows a tracked
  service as a tile that reads "Added". A tap opens that subscription. The picker
  offers no tracked service as a new candidate, so it cannot create a duplicate.
- Each occurrence has a menu with actions in a fixed order; swipe gives Postpone
  and Skip. Approve changes the status in place after success, and handled items
  move to a collapsed group. **Owner decision (2026-11-22):** after Approve, the
  glass undo banner of records and budgets shows. Undo deletes the created record
  and returns the occurrence to pending. The banner shows in the sheet of the
  occurrence and stays above the tab bar after the sheet closes.
- **Owner decision (2026-10-05):** a planned occurrence shows its category icon in
  a solid ring of the category color, with no filled tile. This applies in every
  list, including Overview Upcoming and Transactions. The ring remains visible on
  its surface at the graphics floor of 3:1 (section 9). It is never dashed, so it
  does not look like the
  No category icon; a planned occurrence with no category uses a solid neutral ring.
  The row keeps full opacity, and the amount stays in the label color. A
  future-dated actual has the icon with no ring and the label "Dated after today".
- **Owner decision (2026-10-15):** a list of planned payments shows one caption:
  "Planned payments are not paid yet" (RU "Запланированные платежи ещё не
  оплачены"). A list that holds only planned income shows "Planned income is not
  received yet" instead. The caption sits above the list. Each planned row shows the category
  only, without "Planned, not
  paid". The accessible label of the row still says that it is planned and not
  paid. This applies to Planning, the Upcoming list, and the upcoming calendar. It
  replaces the row line "{Category} · Planned, not paid" of the taste decision of
  2026-10-12. A list that mixes planned and recorded rows, such as search results,
  has no caption. There a planned row keeps the words in its secondary line. A
  renewal row keeps "Renews", and a row before today keeps "Handled".
- Account detail shows the balance and its records first and puts account
  management in a More menu.
- An account unit below zero shows a Deficit status and its signed balance. The
  Accounts footer keeps the signed total and adds a separate Deficits line. A
  deficit shows per unit, never after conversion. Account detail offers Cover with a
  transfer. It also offers Reconcile and Add a record, because a missing record can
  cause a negative balance.
- Net worth history keeps the two-point comparison below three snapshots. From
  three snapshots it shows the hem with a range control that offers only covered
  ranges and All (owner decisions 2026-11-28 and 2026-11-29). Each snapshot is one
  vertical on one scale: its assets above the zero line, its liabilities below it.
  The part between the zero line and the net worth is lit in the mood colors, and
  the net worth line is the edge of that light. The mark has no amount axis; the
  readout of a selection gives the date, the net worth, the assets, and the
  liabilities. A Snapshots list is the list equivalent. On Capital the root shows its
  three newest rows, and "Show all" and "Show as list" open the full list. An incomplete snapshot
  breaks the line and the light. The line follows the trend-line rule above. With
  hidden amounts the mark shows tracks of one height with no line. The Capital
  lead has no balance bar: the rays of the newest snapshot state the two parts.
- Holding detail shows its result as a bundle of 24 threads. The left side is the money
  paid and the right side is what it became. Paid threads that the holding keeps go
  straight to the right edge. A gain adds threads above them in the positive color. A
  loss breaks threads off below them in the negative color. The threads of sold units
  leave the bundle and end with a head, and the threads of income rise above it. An
  unknown price or cost makes its side dashed; it is not a zero. Amounts in different
  currencies have no mark. The mark shows no history and has no axis. The rows below it give each amount and are the list
  equivalent, and a tap on a row dims the other parts. With hidden amounts the mark
  shows neutral threads of one count.
- **Design default (2026-12-24):** Financial independence shows the savings line and the
  target line on one time axis, and a dot where they meet. The axis starts at "Now", so
  the whole line is a projection: it is solid, and the area below it has the planned
  stripes. A dashed line is only the result of a trial cost, with a hollow dot. An input
  that is not given shows two dashed tracks; it is not a zero. The result text next to
  the plot gives the time, the target, the amount left, and the delay, and it is the
  equivalent of the plot. With hidden amounts the page shows no plot.
- Debt detail shows a repayment timeline. A planned step never changes the
  remaining amount. The repayment sheet offers the next planned amount, the remaining
  amount, and a custom amount. An amount above the remaining debt previews the
  resulting credit balance and requires explicit confirmation before saving.
  Invalid input requests correction. A failed save preserves the input and the
  saved debt balance, and offers Retry.
