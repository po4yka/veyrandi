# 4. Modular dashboard

This file holds section 4 of the [Veyrandi design](../../../DESIGN.md) router.

The dashboard is a personal arrangement of content blocks. Each block has a
clear question, title, data scope, and route to detail. Content determines its
height and suitable width. Users select blocks and order; the app selects layout.
At larger text sizes, compact blocks can become full-width rows.

**Design default (2026-12-21):** the initial arrangement starts with cash flow,
then Week, then one card of four rows (Net worth, Liabilities, Assets, and the first
goal), then Accounts and Upcoming payments. Top spending, Categories, Context, and
Insights are not in the initial arrangement; Customize offers each of them under Add
blocks. A person who already saved an arrangement keeps it. Show a useful empty state
where input is missing. Optional investment, subscription, and other blocks are
available through customization. Their lack of data must not become a fabricated
financial result.

| Block | Main result | Presentation | Follows the period control |
| --- | --- | --- | --- |
| Cash flow | Income, Spent, and Difference for a selected period | Summary sentence and two chart modes | Yes: the selected period |
| Accounts | Named balances with currencies | Compact rows: name, balance, currency | No: balances as of today |
| Upcoming payments | What is due, when, and why | Compact event list | No: its own scope line, for example the next 14 days |
| Categories | Where spending is concentrated | Share strip, ranked rows, and exact values | Yes: the selected period |
| Context | Cost, budget, and progress of a trip or event | Expressive cover and summary | No: the dates of the context |
| Insights | One supported personal observation | Fact, visual explanation, detail action | No: each insight names its own basis |
| Capital | Reviewed assets, liabilities, and net worth | Optional summary and trend | No: as of today |
| Plans | Budget or goal position | Optional progress and next action | No: the period of the budget or goal |
| Week | This week's recorded expense and the change from the same days of last week | Compact tile: daily columns on tracks | Yes: the last week of the selected period |
| Top spending | Where this week's money went | Compact tile: a ring of category segments with the top category's symbol inside and a short legend | Yes: the same week as Week |
| Net worth | This month's change | Row of the facts card: the change, the month | Yes: the change in the selected month |
| Liabilities | What is owed, its change since the first snapshot, and the next payment | Row of the facts card: the amount owed, the change in words, the next payment | No: as of today |
| Assets | What is owned | Row of the facts card: the total | No: as of today |
| Goal | The progress of the first goal | Row of the facts card: the saved amount and the percent; with no goal, the action New goal | No: the goal has its own dates |

**Owner request (2026-10-11), changed in part by the decision of 2026-12-21 below:**
Net worth, Liabilities, Assets, and the goal are rows of one card, and only Week and
Top spending are tiles with a chart. The rest of this paragraph states the tiles of
2026-10-11. Compact tiles follow Cash flow in the initial
arrangement, two in a row, and each answers its own question (audit 2026-10-11).
Week shows the expense of the week with today and compares it with the same days
of last week. Top spending shows this week's spending as a ring of category
segments; the month's categories stay in the summary sentence and the Categories
block. Net worth shows the change by month and splits this month's change into
Difference (income minus spent) and Valuation change. Liabilities shows what is owed as a trend line with its
direction in words, under the name that Capital uses. Assets shows a neutral share
strip with its largest parts, and the first goal shows the goal mark. A tile
header with a symbol, the title, and a chevron opens the detail. At larger text
sizes the tiles use one column. Customize treats each tile as a block. The Top
spending ring is an exception to the chart defaults of section 5, and the
accessible label lists every category.

**Owner decision (2026-12-21, density and form):** the Overview root has a shorter
initial arrangement, and its blocks differ by form. Three SwiftUI
variants were compared on the real screen: a shorter list of tile cards, one card of rows with the
chart card kept, and the same rows on the open page with no Week
([decision log](../decision-log.md)). The card of rows is the recommended variant and
is implemented; the owner's choice is open. The form
follows the content, as in [section 9](09-visual-system.md#surfaces-glass-and-light),
"Fewer surfaces":

- A block with a chart keeps its card: Cash flow, Week, and Top spending. A tile shows
  a short scope line only where its scope differs from the page period, and the line
  leaves out the year that the period control already states (Week: "Sep 21 – 24").
- Net worth, Liabilities, Assets, and the first goal are facts with one figure each.
  Next to each other they are the rows of one card. A row has the title, one
  secondary line only where it carries a value (the month of the change, the change
  since the first snapshot with the next payment, the percent of the goal), the figure,
  and a chevron. A row has no date line and no chart, and it opens the same detail as
  the tile did. The figure of a row uses the row size; the large figure stays on the
  hero and on the chart cards.
- An arrangement that a person saved keeps its order and visibility, and its four
  fact blocks show as the rows in the same card when they stand together.

**Owner decision (2026-10-14, tile scope):** the Overview follows its one period
control, and the last column of the block table states which blocks follow it. Week
shows the last week of the selected period, which is the current week when the
period is current. Top spending shows the same week. Net worth shows the change in
the selected month. The words "this week" and "this month" in this section mean
these scopes. The other blocks keep their own scope and say so in their scope line.

**Design default:** a tile title is a heading, like a section title. Its one button
opens the detail. Week opens the daily records, and Top spending opens the week's
categories. Net worth opens the snapshots. Liabilities and Assets open their rows as
on Capital. The goal opens its figures with a route to Planning. The figure is the
main
result; the scope line says only when or over what period. A reached goal shows
Reached with a check, and its percent stays exact.

**Owner decision (2026-10-11, percent precision):** a compact Overview tile shows
whole percents, and the parts of one total add up to 100% (largest remainder). The
full category views keep two decimals. They are the Categories block with its strip
and rows, a category page, Analytics, the insights, and the sheets that a tile
opens.
**Owner decision (2026-10-12):** outside the full category views, percents are
whole. This covers a percent on a secondary line, a caption, or a change label, such
as a share of assets or a price change.
**Owner decision (2026-10-14, percent rules):** this decision resolves the conflict
between the rules above and the spoken-percent rule of section 5. It replaces the
exact accessible value of the decision of 2026-10-12.

- Compact surfaces show whole percents: the Overview tiles, the widgets, and a
  percent on a secondary line, a caption, or a change label. The parts of one total
  add up to 100 by the largest remainder method.
- Full views show two decimals: the Categories block, a category page, Analytics, the
  insights, and the sheets that a tile opens. The parts of one total add up to 100.00
  by the largest remainder method at 0.01.
- The spoken value equals the shown value. The detail shows the exact ratio.
- **Owner decision (2026-11-29):** the labels of the spectrum, the hero mark of
  the Analytics root, show whole percents that add up to 100. The label is a
  compact surface on a full view; the Categories block below it keeps two decimals.
- One percent sign rule serves every view. In Russian, a narrow no-break space
  (U+202F) sits between the number and the sign. In English no space does. A
  test records the string that the platform formatter gives for Russian. Where the
  formatter gives another space, one shared function sets U+202F.

**Design default:** keep the saved arrangement in all modes. In the default
arrangement for the current month, show a trend only with two or more complete
days of nonzero net spending. Otherwise put Accounts after Cash flow. Keep the
summary and its detail action. With amounts visible, link up to three records
below the summary or open longer lists with one action. Keep the chart modes
in detail. Compare weeks only when the earlier period has spending or a refund.
Show a category breakdown only for multiple categories. Keep the reason and
next action for incomplete data. Hide groups that disclose the sign of a balance. Keep
the goal action and populated context, payment and capital blocks. A person with
write access can start a first goal directly from this action. A change to the
block order or visibility takes precedence over this default.

For a future month, keep the path to capital history and explain that the
month has not started. Omit the daily average and trend from the default view.

For past periods and custom arrangements, use these rules.
Each block has a version for each mode, or none when the mode has nothing true to
show. Cash flow leads when it is first in the order and is a section otherwise, in
every mode. In hidden mode the tiles keep their column tracks and the threads of the
goal mark with no light, and show no figure, share, direction, or category name. An empty past period keeps the blocks whose
values do not come from its records: Accounts, Upcoming, the context, Net worth,
Assets, the goal, and Liabilities. Week and Top spending show their empty states
when their week has no records. **Design default (2026-12-19):** in a month that
ended, in every arrangement, Overview omits Week and Top spending: the last week of
such a month can be one day.

Expose a visible Customize action. In edit mode, offer Add, Hide, and Reorder.
Drag has a clear handle and soft settling feedback. Menu-based movement and
keyboard/VoiceOver equivalents offer the same result. Hiding a block changes
presentation only; it retains source records.

**Design default:** a Hide control states where the hidden content stays available.

**Owner decision (2026-10-04):** on iPhone, Customize is one ordered list with
native list reorder. It has the sections On the dashboard, Hidden, and Add blocks,
and the actions Cancel and Done.

**Design default:** do not add a custom lift or jiggle. The row menu and VoiceOver
actions include Move up, Move down, Move to top, and Move to bottom. Announce the
new position. Hide, Show, and Add change rows in place. A dashboard with all blocks
hidden shows its own state with a route to Customize.

**Owner decision (2026-10-15):** the row menu is the native SwiftUI Menu, and iOS
sets the height of its rows. This document fixes no value. The iOS 27.0 probe
measured 42 pt rows. The small-target report on those rows is accepted as
native.

**Design default:** layout preferences belong to the person and selected space.
A participant's rearrangement does not rearrange another person's dashboard.
Space changes are explicit and replace the visible scope together. Avoid showing
stale values from the previous space during loading. At the selection, the old
content leaves at once and the scroll goes to the top. The new content, or block
frames with static placeholders, appears as one unit. No figure animates from one
space's value to another's, and the latest selection wins.

### Summary sentence card

**Owner decision (2026-10-06):** a summary sentence card states the main result of
a screen or a block in one or two short sentences. Data spans use the label color,
and connective words use the secondary label color. Brightness, not hue, sets the
hierarchy. A sentence can contain an inline chip that names an entity, such as a
category, an account, or a trip. A screen shows at most one summary sentence card;
a story page (section 7) is its own form.
Rows or a chart follow it. The `DifferenceCard` snapshot tests show the
Overview hero and its sentence in the value, state, text size, and hidden cases.
Chip kinds, sentences with several chips, and count, percent,
days, and pace heroes stay proposals (section 15). The card surface is settled:
see Surface below.

**Design defaults:**

- Use: the card appears on Overview in the Cash flow block only. It appears on
  Planning in the main budget block and on Capital in the net worth block. It also
  appears on a trip or event page and in the detail of an insight. Other blocks on
  the same screen use a figure and a caption. Ledger rows,
  tables, forms, and chart labels stay numeric. On Overview, the Difference hero
  sits above the sentence; the sentence gives Income, Spent, and the largest
  category.
- Content: at most three amounts or counts and one chip. Amounts are exact and use
  tabular digits. A name or a date can also use the label color. The sentence
  states a fact. It does not judge the person, and it needs no greeting.
  Example, where bold marks the label color: "You spent **€372.00** of your
  **€400.00** limit through 24 Sep, with **6 days** left."
  **Owner decision (2026-10-07):** when two categories share the largest amount, the
  sentence names both in the label color and shows no chip.
- Type: Allo SemiBold in the Title 2 text style (22 points at the default size),
  with a line height of 1.2. An amount in a sentence uses the sentence size and
  weight, with its currency at the same size. The hero figure style applies to a
  standalone figure only. All data spans use the label color, income
  included. The chart and the rows below the sentence carry the positive color.
  **Owner decision (2026-11-29):** the name in a chip uses the size and the weight
  of the sentence. This replaces Allo Medium at 0.86 of the sentence size.
  **Owner decision (2026-10-07):** on a card in the page, the sentence uses the
  Title 3 text style (20 points).
- Period chip (owner decision 2026-11-27): in the life-time unit, the Overview lead
  shows the expense time of the period in a plain neutral capsule. It has no glyph,
  no action, and no separate accessibility stop; the category chip keeps its
  entity and its menu.
- Chip: a mark and short text in a capsule shape, with its height set by the line.
  **Owner decision (2026-11-29):** the mark of a category is a round bead with no
  tilt. The bead is a solid disc of the category color with the glyph (Lucide) in
  the on-identity color and a thin rim of light on the lit side. It has no
  reflection, colored edge, or inner light: the owner rejected the glass form of
  the lab (2026-11-29). The owner has not confirmed the solid disc yet
  ([chip record](../lumen-elements-chip.md#state-2026-11-30)).
  **Owner decision (2026-12-21):** the chip has no trail of light. Each chip is
  a closed capsule with the neutral fill, and the bead is the one colored part
  of a category chip. The chip of another entity has a neutral bead. The
  chip text uses the label color. In a right-to-left layout the bead is at the
  right end. With Increase Contrast or Reduce
  Transparency the bead of each chip has no rim and the capsule is a closed opaque
  fill; Increase Contrast adds a line of 1 pt in the color of the bead. The one unit of
  each inner space is one eighth of the capsule height: one unit from the bead to
  the capsule edge, two units from the bead to the name. The
  [chip record](../lumen-elements-chip.md) holds the measured values, and the token
  source holds the strength of the light with its contrast check. The plain form
  of the fit rule keeps the glyph with the first word; there the glyph uses the
  category color for a category or the label color for another entity. **Owner decision (2026-10-07):** the glyph of an inline chip is a
  custom symbol made from the Lucide icon. It scales and aligns with the text.
- **Owner decision (2026-10-06):** a chip shows its capsule only when the whole chip,
  with the punctuation after it, fits on one line. Then the chip does not break.
  When it does not fit, the chip shows its glyph and words without the capsule. The
  line can then break between the words of the name or before the amount. An amount
  never breaks.
- Surface: a card or a lead block at the top of the screen, on the veil or the open
  page ([section 9](09-visual-system.md#surfaces-glass-and-light)). No gradient or
  texture of its own, and no Liquid Glass.
- Action: the whole card opens the detail. A chip is not a separate control. Its
  destination is a custom VoiceOver action and a context menu item of the card.
  Other secondary actions are in the context menu and the detail, not in text
  links on the card.
- Localization: each sentence is one localized string with typed placeholders and
  plural forms. Russian can change the order of the spans. Do not join parts. Put a
  chip where a name keeps its typed form, for example after a colon or a Russian
  dash. The app does not decline a name that a person entered. A dash does not start
  a line. A separator dot does not start or end a line. A date does not break
  between its day and its month. A count is its own plural phrase. **Owner
  decision (2026-10-07):** the Incomplete sentence names the records with a count
  phrase that no verb depends on. Example: "The expense is incomplete: no current
  rate for 1 record in GEL."
  **Owner decision (2026-10-14):** when an amount follows a chip, the connector is a
  colon flush to the chip, in English and in Russian. Example: "The largest share
  went to Housing: €752.50." The chip is Housing. No dash and no comma take the
  place of the
  colon.
- Accessibility: VoiceOver reads the sentence as one element with exact values,
  without icon names. The sentence wraps at all Dynamic Type sizes. Names and
  amounts in a sentence do not truncate. At accessibility sizes a chip can move to
  its own line.
- **Owner decision (2026-10-06):** in hidden mode, a sentence has a hidden variant
  that names the subject and states that amounts are hidden. It removes amounts,
  signs, and direction words. It does not name a category or another entity by
  rank, so it shows no chip. **Owner decision (2026-10-15):** when the hidden
  sentence makes the card shorter, the card animates to its new height (Card height
  in section 10).
- States: empty, partial (Incomplete), estimate, and error each have their own
  sentence. The estimate state uses the hero caption Estimate and "≈" on the
  figures, as in Number display. A period without records shows the state word No
  records
  in place of the hero. **Owner decision (2026-10-07):** a future month without
  records does the same.
- Motion: when a value changes, only the changed digits roll, as in Amount update
  (section 10). Words do not animate. A replaced chip plays the chip cast
  (Chip change in section 10). A change of state,
  such as Incomplete or Estimate, crossfades the whole sentence. Hiding and showing
  amounts follow Hide or show amounts in section 10. No reveal, typing, or stagger on
  first view.

### No budget

**Owner decision (2026-12-16):** "Left" is the part of a budget limit that is not
spent. With no budget, the place of "Left" offers to set a budget. The app does not
calculate "Left" from an account balance. **Design default:** it also does not
estimate "Left" from income or from earlier spending. The offer is the one action "Set a budget" (RU "Задать бюджет"),
with no amount and no zero. In a space that the person cannot change, the place says
that there is no budget and has no action.

**Design default (2026-12-19):** the place of "Left" and the change from the
previous month are rows below the Cash flow hero, so both answers are on the first
screen. "Left" names the first expense-limit budget and its last day, and opens
the budget. It shows only when the selected month contains today. The change
compares equal days: the days of the selected month up to today against the same
first days of the previous month. It names the category with the largest change and
opens a page with the change of each category. When a rate is missing, the row
says that the comparison is incomplete and shows no amount.

### Block content

**Owner decision (2026-10-06):** a block answers one question. It shows its title,
its main result, and the rows or the chart that explain the result. The scope shows
once for a screen, and explanations of rules and calculations move to the detail.

**Owner decision (2026-12-01, day-count block):** the day-count block of the
life-time estimate has the full width and puts the range first. It shows the
range in years ("30 to 50 years"), a band from the 10th to the 90th percentile
with a mark at the median, the day count with "≈" as the secondary value, and one
caption with the calculation date. The block is one button that opens the
life-time estimate page. Overview adds it once, when the profile first has an
estimate; with no profile the block is not in the list of blocks to add. The owner
compared it with a tile and with a block that shows the count as the large figure
([section 7](07-reports-facts-and-ai-dialogue.md) has the estimate rules).

**Design defaults:**

- Scope: the screen header or its period control shows the period, the space, and the
  reporting currency once. A block shows a scope line only when its scope differs
  from the screen, for example "Next 14 days", as one short phrase. On Overview, the
  first block in the arrangement carries the screen scope. A block whose period
  differs, such as a budget with a custom month start, keeps its period phrase.
- Explanations: a rule or a calculation note moves to the detail or the report.
  Examples are transfers that are not counted, a conversion basis, and included
  records. Where
  the rule changes how a person reads the shown figure, an Info button shows it in
  place. **Owner decision (2026-10-07):** on the Overview Difference card, the
  conversion basis of an Estimate is a context menu item and a custom accessibility
  action. It is not an Info button. A status word that changes the meaning, such as
  Incomplete or Estimate, stays.
- Caption: **owner decision (2026-10-07):** a caption uses the secondary label color.
  Only a status word that changes the meaning, such as Estimate or Incomplete, uses
  the label color.
- Navigation: the block header, with a chevron, opens the detail or the report.
  Secondary routes, such as Open report, See all, and Show forecast, move to the
  header menu, the context menu, and the detail. Show as list stays on the block
  (owner decision of 2026-10-04). One action that resolves a state, such as Add
  rate, Categorize, or Cover overspend, can stay as a button.
- Rows: a row shows its name, one secondary line, and its amount. A converted amount
  goes to the secondary line; further actions go to swipe actions and the row menu.
