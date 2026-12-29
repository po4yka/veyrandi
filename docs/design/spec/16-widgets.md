# 16. Widgets

This file holds section 16 of the [Veyrandi design](../../../DESIGN.md) router.

A widget keeps one block of the app available on the Home Screen, the Lock
Screen, in StandBy, and in Control Center. **Owner decision (2026-11-22):** widgets
show real amounts and names. On a locked device and in hidden mode, the system
mask covers the values. The Shows
column below lists the scope facts of each widget; the Figure, Caption, and
Content rules give its amounts and names. A widget opens
the selected space and destination. Check full-color, tinted, and clear Home
Screen appearances, the Lock Screen, a stale snapshot, and larger text.
The [widgets feature](../../features/experience/f-084-home-lock-widgets.md)
owns the scope and platform gates.

| Widget | Families | Shows | Opens |
| --- | --- | --- | --- |
| Cash flow | small, medium, large | The financial period. | Overview, the space and the period |
| Budget | small, medium, large; inline, circular, rectangular | The period and days left. | Planning |
| Accounts | small, medium, large | The number of selected accounts. | Capital, Accounts, or one account |
| Upcoming | medium, large; circular, rectangular | Counts and dates for planned payments. | Planning, Upcoming |
| Net worth | small, medium | The as-of date. | Capital |
| Trip | small, medium | The day count and dates. | The trip page |
| Life time | small; inline, rectangular | The day count of the life-time estimate and the work time of this month as life spent; the small widget adds its as-of date. | Overview |
| Add entry | Control Center, Lock Screen control, Action button | Opens entry with the current space prefilled. | Entry |

- Configuration: a widget has the space, and where it applies the period, the budget,
  the account set, or the trip. The defaults are the current space of the app and the
  current period. A medium or large widget states the space at the trailing edge
  of its header, or in its caption when a total takes that edge. A small widget
  keeps a compact space identifier in its header and the period or as-of date in
  its caption. These fields remain visible at larger text sizes.
- Figure: the hero figure style of section 2, in Allo Bold. It is 34 points on a
  small widget and 36 points on a medium or large widget (the exception to the sizes
  of section 2). The currency is 0.58 of the digit size, in the caption color, on
  the
  baseline. An estimated or converted figure carries "≈" (section 2, number
  display). A small widget and a Lock Screen widget show
  whole units (owner decision 2026-10-05). A medium or large widget shows the exact
  amount. The accessible value is exact. The figure scales down as one unit, to 0.7
  of its size, when it does not fit its width; the currency scales with it. A row or
  a secondary figure uses the system font: Subheadline semibold for a figure, Caption
  2 for its label.
- Caption: the period or the as-of date, then the space. No summary sentence: the
  sentence surfaces of section 4 stay in the app, and the figure with the caption
  carries the result of a widget. Status words follow section 5: On pace shows
  nothing, Ahead of even pace shows the warning symbol with the amount, Over shows
  the negative symbol. A medium widget shortens the status to Ahead of pace by the
  amount, a small widget to Ahead of pace. A list that does not show every item
  states the count, such as 3 of 4 accounts.
- Header: the block symbol in the secondary label color and the block name in the
  footnote style semibold. The block symbol is flat with one solid part, as a tab symbol is (section 2). The Budget widget shows the name of its budget there. The space, the period, or a total sits at the trailing
  edge, as the configuration rule above states.
- Content: at most three figures or counts, one chart, one list, and no text link. A
  share strip with its rows counts as one list. An over envelope row shows the
  negative symbol and Over with the amount in its trailing column and no tick. The
  other rows show the amount left. The tinted and clear looks keep the symbol and
  the word. A widget row is 34 points tall. This height is for widgets only: an
  in-app row is a 44-point target (section 11).
  A chart in a widget keeps the meaning of section 5 in the widget idiom. It has no axis,
  no rule, and no label inside the plot. Lines have round caps, and a soft fill under
  a line is 8 percent of the ink. The weekly columns show the recorded expense of
  each week, not the daily Over time chart of the app. They are capsules on light
  tracks with the income marker and, on a large widget only, the week labels. The
  pace chart shows the
  cumulative spending as a smooth curve with the end point and the even-pace line. The
  amount ahead of or behind the pace sits in the status line, not in the plot. The
  share strip has its rows as the legend. The trend line keeps the tinted current
  period with its heavier stroke and end dot. A list row is 34 points high. It has the glyph on a neutral circle, the name, a
  secondary line, and the amount, with no hairline. A planned item keeps its ring. A row of the
  Upcoming widget has the mark of its service (section 2), or the glyph of its category
  when it has no service. A subscription with no service and no category has the loop, and
  another item with no category has the calendar. With masked names each row has the loop or
  the calendar, because a mark or a category glyph can tell the name.
- Surface and color: the system widget background in both appearances, concentric
  corners, no gradient, and no glass drawn by the app. Color marks meaning only:
  category colors on glyphs, bars, and the strip, the positive color on income, the
  warning and negative colors with their symbols. The mark shows the current period
  of the trend line and the share of a budget bar. The solid colors the Add control,
  because the system draws the control on its own dark or light platter; the trip cover
  uses the cover colors.
- Tinted and clear Home Screen looks: the system reduces the content to white levels
  on the person's tint or on glass. The hero figure and the chart ink are accentable;
  category colors become opacity steps, and the icon and the name keep categories
  apart. Income keeps its marker shape. The clear look draws no background of its
  own.
- Lock Screen: vibrant rendering. A circular widget shows a count over its
  symbol. A rectangular widget shows the block name and a short fact.
- StandBy uses the small layouts at system scale with the system's colors.
- Privacy: a widget shows its amounts and names (owner decision 2026-11-22,
  above). On a locked device and in hidden mode, the system mask covers the
  values; counts, days, and dates can stay. This replaces the earlier rule that
  names, amounts, and financial marks stay in the app. The decision does not
  cover Live Activities: they keep generic content. An app lock replaces each widget with the block name and lock symbol.
  **Owner decision (2026-12-22):** the shopping list and weekend budget Live Activities keep generic content, like the trip. The
  shopping activity shows "Shopping list" and the count of checked items out of all items, with no list name, amounts, or
  unknown-price mark. The weekend activity shows "Weekend budget" and its dates, with no name or amounts, with or without a budget.
  The person starts each from its page and ends it there. Recording the checkout, archiving the list, or the end of the
  window ends it; while the app lock is on, no such activity runs, as for the trip, and its control is disabled and gives the reason; turning the lock off starts it again. The system gives the app no way to end an activity
  while the app is not running, so the stale date shows "Update needed".
  **Owner decision (2026-11-24):** hidden mode and the app lock reach a widget at
  its next render. The app removes the snapshot and asks the system for a new
  render at once, but the system gives no confirmation, so an earlier render can
  stay visible on an unlocked device for a short time. A full-color small widget
  with no background can be in StandBy or in CarPlay; it shows the same content
  as the Lock Screen and has the same privacy mark.
- Life time: **Owner decision (2026-11-27, change `add-life-time-outputs`):** the Life time widget is off until
  the person turns on "Show in widget" in Personal facts, Life-time estimate. The switch explains that the system can show
  the values on the Lock Screen and on a paired device. Before the opt-in the widget says Turned off and shows no value.
  The snapshot holds only the day count with its calculation date and the work time of the month with the period and the
  as-of date; no profile input leaves the app. The widget marks the values privacy sensitive. Hidden mode, the app lock,
  the opt-out, and a deleted profile remove the values from the snapshot and request a reload. The day count carries
  "≈" (section 7). The "Show day count in Personal facts" switch does not change the widget.
- Stale data: the caption shows the time of the data, such as Updated 08:12.
  Each local midnight has its own timeline entry, so day counts stay current.
- Other states: a placeholder redacts the figure and the caption on the same layout.
  A locked app shows the block name, the lock symbol, and Locked with no figure. An
  empty block states the fact, such as Nothing planned. An Incomplete total shows
  the word and the reason, such as 1 rate missing, with the neutral symbol.
- Action: the whole widget opens its destination with its space and period, and the
  app shows that scope. The first release has no interactive widget other than the
  Add control; a widget never edits data in place. Cover overspend and other
  secondary actions stay in the app.
- Larger text: the figure and the caption stay. A small widget drops its bar, its
  secondary figures, and its status. A list shortens to the rows that fit. Nothing
  truncates to an unreadable fragment. At a text size above Large, a row with a
  glyph is as tall as its text, and the list of a medium or large widget keeps at
  least one row. The count in the caption is the count of the shown rows. The large
  Cash flow widget adds the categories that it does not show to Other.
- Accessibility: each widget is one VoiceOver element. Its string gives the name,
  the space, the exact figure, the caption, and the status. It also summarizes the
  chart or the list in one phrase. Each colored element keeps its text or symbol
  equivalent.
- Localization: each caption and status is one localized string with typed
  placeholders. Russian can change the order. The hero figure follows the locale
  rules of section 2.
- Motion: the system transitions only. A widget re-renders with its snapshot and has
  no digit roll.
- Not in the first release: an insight widget, an interactive budget or account
  widget, and widget suggestions from Smart Stack. Each needs its own specification.
- The palette and restrained trip-cover stickers follow section 9. **Owner
  decision (2026-11-22):** the sign of a difference stays with the digits, as
  section 2 states, in widgets too. The proposal of a sign at the currency size
  is closed.

## Checks

[Rules and their checks](../../rules.md) maps the rules of this document to these checks:
[`widget-entry`](../../rules.md#source-rules), [`widget-control`](../../rules.md#source-rules), [`widget-motion`](../../rules.md#source-rules), [`widget-families`](../../rules.md#repository-rules).
