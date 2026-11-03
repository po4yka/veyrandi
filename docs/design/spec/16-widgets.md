# 16. Widgets

This file holds section 16 of the [Veyrandi design](../../../DESIGN.md) router.

A widget keeps one block of the app visible on the Home Screen, the Lock Screen, in
StandBy, and in Control Center. It shows the block name, one figure, one caption, and
one chart or list on the system widget background, neutral first. It is not a second
dashboard. It repeats a block of section 4 or section 5 with the same defined
figure, and it opens that block.
The [widget mockup](../mockups/widgets.html) of 2026-10-07 shows the set in the full-color, tinted, and clear Home Screen looks. It also shows the Lock Screen, Control Center, hidden mode, a stale snapshot, and a
larger text size. The [widgets feature](../../features/experience/f-084-home-lock-widgets.md)
owns the scope and the platform gates.

**Design defaults for the set:**

| Widget | Families | Shows | Opens |
| --- | --- | --- | --- |
| Cash flow | small, medium, large | The Difference of the period. Medium adds Income and Expense with the weekly expense columns. Large adds the week labels and the share strip with its rows as one list: the three largest categories and Other (the exception to the grouping of section 5). | Overview, the space and the period |
| Budget | small, medium, large; inline, circular, rectangular | Remaining of the main budget, the days left, the bar with the even-pace tick, and the pace status. Medium adds the pace chart. Large adds the envelopes with their status. | Planning |
| Accounts | small, medium, large | The total of the selected accounts as of today. Small shows two accounts. Medium lists three of four with the total at the trailing edge. Large lists up to six. | Capital, Accounts, or one account |
| Upcoming | medium, large; circular, rectangular | The next planned occurrences with the ring icon of a planned item. Medium shows three with the 14-day total. Large shows six. | Planning, Upcoming |
| Net worth | small, medium | Net worth as of today with the change since the last month end. Medium adds the trend line with the tinted current period. | Capital |
| Trip | small, medium | The cover, the days until the start or the days left as the figure, the name, the dates, and spent of planned during the trip. | The trip page |
| Add entry | Control Center, Lock Screen control, Action button | Opens entry with the current space prefilled. | Entry |

- Configuration: a widget has the space, and where it applies the period, the budget,
  the account set, or the trip. The defaults are the current space of the app and the
  current period. A medium or large widget states the space at the trailing edge
  of its header, or in its caption when a total takes that edge. A small widget
  keeps a compact space identifier in its header and the period or as-of date in
  its caption. These fields remain visible at larger text sizes.
- Figure: the hero figure style of section 2, in Geist Bold. It is 34 points on a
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
  footnote style semibold. The space, the period, or a total sits at the trailing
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
  secondary line, and the amount, with no hairline. A planned item keeps its ring.
- Surface and color: the system widget background in both appearances, concentric
  corners, no gradient, and no glass drawn by the app. Color marks meaning only:
  category colors on glyphs, bars, and the strip, the positive color on income, the
  warning and negative colors with their symbols. The tint marks the current period
  of the trend line and the Add control; the trip cover uses the cover colors.
- Tinted and clear Home Screen looks: the system reduces the content to white levels
  on the person's tint or on glass. The hero figure and the chart ink are accentable;
  category colors become opacity steps, and the icon and the name keep categories
  apart. Income keeps its marker shape. The clear look draws no background of its
  own.
- Lock Screen: vibrant rendering, monochrome. By default a Lock Screen widget shows
  generic output: days left, counts, and dates, with no amount, no name, and no
  share mark. Names, amounts, and financial marks require explicit permission in
  the app's Settings for Lock Screen and StandBy output. The app marks permitted
  financial content with `privacySensitive`; the person's system privacy settings
  control its redaction. This permission does not authenticate the person, and the
  modifier alone does not guarantee that content stays hidden until unlock. See
  [Apple's widget privacy guidance](https://developer.apple.com/documentation/widgetkit/creating-a-widget-extension#Hide-sensitive-content).
  Hidden mode and app lock still take priority under the privacy rule below.
  Native lock enforcement needs platform validation before release. A circular
  widget is a gauge with the value only, or a count over the symbol. A rectangular
  widget has a title line, one bar or one fact line, and one status line with its
  symbol. The Add entry control can take a Lock Screen control slot.
- StandBy shows the small layouts at system scale without the widget background,
  monochrome red at night, with the Lock Screen privacy rule.
- Privacy: hidden mode (section 12) applies before the snapshot leaves the app. The
  currency symbol stays next to the hidden value, and the tracks stay. The marks,
  the share strip, the income marker, and the words about pace hide. A locked
  app shows the widget name with the lock symbol and no figure.
- Stale data: when the snapshot is older than its refresh policy, the caption shows
  the time of the data, such as Updated 08:12. It stays in addition to the period or
  as-of date and space. Totals and figures stay. The timeline has an entry at each
  local
  midnight, so day counts stay true without a data refresh. A widget never shows an invented current value and
  never claims a refresh that did not happen.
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
  truncates to an unreadable fragment.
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
- The palette and restrained trip-cover stickers follow section 9. The sign of a
  difference at the currency size remains a proposal; section 2 keeps the sign
  with the digits.
