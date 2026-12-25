# 2. Native foundation and identity

This file holds section 2 of the [Veyrandi design](../../../DESIGN.md) router.

Use native navigation, toolbars, forms, lists, sheets, pickers, menus, search,
keyboard behavior, and system feedback. Put the distinct visual identity in
financial graphics, context artwork, readable comparisons, and meaningful
transitions. Keep controls familiar across sections.

**Owner decision (2026-11-22):** the app is light, translucent, and uncluttered.
A chart, ledger row, or amount card is not glass.
[Section 9](09-visual-system.md#surfaces-glass-and-light) owns the three layers,
their rules, and the [stage boundary](09-visual-system.md#stage-boundary). Follow
[Apple Materials guidance](https://developer.apple.com/design/human-interface-guidelines/materials)
and [Apple brand guidance](https://developer.apple.com/videos/play/wwdc2026/251/).

**Owner decision (2026-12-21):** **Allo** is the one typeface of the app: hero
figures, summary sentences, rows, forms, block titles, captions, and chart labels.
It replaces the Geist display face and the system font for content (the 2026-10-06
split). Bundle the Regular, Medium, SemiBold, and Bold faces of Allo locally with
the original OFL 1.1 license; see the [font resource notice](../../typography.md).
Use Dynamic Type: every style is a custom font that scales with a native text
style. `Font.allo(_:weight:)` and `VeyrandiTypography.font` are the only ways to
make text; a view does not use `.font(.custom(...))`. Display styles `heroLead`,
`hero`, `heroLeadSymbol`, `heroSymbol`, `summary`, and `summaryCard` keep their sizes.
Native navigation bars, system-owned controls, and SF Symbols retain system typography
and behavior. Keep native glyph fallback enabled for scripts outside the bundled
font coverage.

**Owner decision (2026-11-15):** text starts from a small, fixed set. Add a
style or a weight only when a screen needs it, and record the reason.

| Role | Text style | Size / leading at the default Dynamic Type size |
| --- | --- | --- |
| Small: secondary lines, metadata, notes | Footnote | 13 / 18 pt |
| Medium: list rows, block titles, controls | Subheadline | 15 / 20 pt |
| Large: primary reading text, form values | Body | 17 / 22 pt |

- Weights: Regular, and Medium for emphasis. Do not use Semibold, Bold, or Heavy
  for text outside the display styles. Caption styles (Caption, Caption 2) map to Footnote; chart axis labels keep Caption.
- Colors: two text roles only. Default text uses the label color (`.primary`).
  Subtle text uses the secondary label color (`.secondary`). Section 9 owns the
  color tokens; do not use a literal text color such as `#000000` or `#666666`.
- All three styles are set in Allo and scale with Dynamic Type (section 11). Do not use a fixed size.
- Exceptions that stay: the Allo display styles above, the native large title and
  other navigation typography, the compact tile figure (semibold, owner decision
  2026-10-12), chart axis labels in Caption (section 5), the example questions of
  Ask AI in the summary style (section 7), and the app name on the welcome in Large
  Title, Medium, because that screen has no navigation title (section 12).
- **Owner decision (2026-11-22, Lumen wins):** a Lumen card title and a Lumen scope
  line use the styles of the
  [Lumen foundation](../overview-visual-foundation.md#typography). They are
  exceptions to the table and the weight rule above.
- Existing views that use another style or weight, such as Caption in a row or
  Headline as a block title, are recorded debt. Move a view to the set when a
  change touches it.

**Design default:** Allo has the narrow no-break space (U+202F), the lari sign (₾), and Cyrillic (checked on 2026-12-21). A test renders a hero figure and a percent in Russian and in GEL. It checks line height and the absence of a visible gap.
**Design default:** emphasize a main amount with size and weight. The amount at the
top of the record page is a Allo Semibold figure of 22 pt that scales with Title 2;
it is not a hero figure. In all cases,
use aligned digits where figures are compared, and keep currency and period
visible. Use short, useful copy. A lively insight explains something specific;
it does not judge the person's worth or present an estimate as certainty.

**Design default:** a hero figure is the Overview difference or the amount
Left of the budget. It is also the figure at the top of an account, trip, or net worth page,
or a report total. It
shows its digits in Allo Bold with tabular figures. **Owner decision (2026-10-12):**
a compact Overview tile figure is not a hero figure. It uses the system font,
semibold, with tabular figures, so that the tiles do not compete with the lead hero.
The currency symbol or code of a hero figure is
smaller, at 0.58 of the digit size, in Medium weight. It uses the caption color
(`--cap`) for financial text. The secondary label color (`--label2`) is also
suitable; both meet the text floor (section 9). It sits on the digit baseline.
The locale sets the order, for example
"€1,234.50" and "1 234,50 €". The sign stays with the digits. The figure becomes
smaller as one unit, and a currency symbol never stands alone on a line. VoiceOver
reads one value. A currency code that is not the reporting currency stays at caption
size or larger. In hidden mode, the symbol stays next to the hidden value. Ledger
rows and other amounts use one style. **Owner decision (2026-10-06):** the Overview
difference stays a hero figure above the summary sentence, and the sentence does not
repeat it.

**Owner decision (2026-10-07):** the sign uses the size, weight, and color of the
digits; a negative sign is U+2212. A hero is 48 points on a lead sheet and 34 points
on a card in the page. **Design default:** both sizes scale with the Large Title
text style. **Exception:** a widget hero is 34 points on a small widget and 36 points
on a medium or large widget (section 16). **Owner decision (2026-11-22, Lumen
wins):** on a screen that shows the light, the hero and the card figure use the
size, weight, and tracking of the
[Lumen foundation](../overview-visual-foundation.md#typography). The 48 and 34
point values and their tracking below stay for each screen that does not yet show
the light. "Lead sheet" in this section now
means the lead of such a screen (section 9).

**Design default (2026-11-03):** Allo tracking is set per size, in em, so that it
scales with the font and Dynamic Type: -0.03 em for the 48 pt lead hero, -0.02 em for
the 34 pt card hero and the 34 and 36 pt widget heroes, and -0.012 em for the summary
sentence. The sign, the currency, and a summary chip keep 0. `VeyrandiTypography` uses these
values. The
[typography skill](../../../.agents/skills/typography/SKILL.md) tells why a custom
face needs its own tracking. Native evidence: the `DifferenceCard` snapshot
candidates of profile `xcode27.1-ios27.0`, recorded and inspected on 2026-11-03; an
L/xxL RU Dynamic Type render on a device stays open.

Number formats follow the rules in Number display below.

**Design default for copy:** a status banner has a title of two or three words and
one action, for example "Moved to Trash · Undo". It stays until the next action or a
dismiss and has no timer. An empty state puts its action in place. App text uses no
exclamation marks and no emoji. Russian text uses sentence case, native words, and a
lowercase «вы». Localize whole phrases with their case and plural forms. Do not
join translated parts or change the case of localized text in code. Show a name that
a person entered exactly as typed.

**Owner decision (2026-10-14):** English text also uses sentence case. Capitalize
the first word and names. Names include Veyrandi, Face ID, and the name of a screen,
block, or place, such as Planning, Cash flow, or Trash. English text uses no em
dash. Use a
period, a colon, a comma, or a separator dot (·). For a range of dates, use the text
of the date interval formatter. Russian text keeps the dash that its grammar needs.
This rule is for app text; a label that the system supplies keeps its own case.

**Money words.** The [word list](../word-list.md) gives one English and one Russian
word for each money idea, with the words that it replaces. Use it for each visible
string that names money.

**Fixed English names.** These names keep their capital letter in running English
text, so a test can check the rule. The list is the test source; add a name here when
a screen, block, or place gets one.

- Product and system: Veyrandi, Face ID, Settings, Trash, Customize, Ask AI.
- Destinations: Overview, Transactions, Planning, Capital, Analytics.
- Blocks: Cash flow, Accounts, Upcoming, Categories, Context, Insights, Plans, Week,
  Top spending, Net worth, Liabilities, Assets, Goal. Use these names everywhere. The
  block and its tile are Liabilities, never Debts. The tile of the first goal is Goal.
  A single item is a debt or a goal in lower case.
- Chart modes and views: Flow, Over time, Planned, Recorded.
- Status words: Estimate, Incomplete, Planned, Deficit, Over, Reached.
- Palettes: Slate, Sage, Stone, Graphite.

The technical identity is `Veyrandi`, with bundle identifier
`dev.po4yka.veyrandi`. SDK availability and the deployment floor remain manifest
concerns. An iOS 27 visual reference does not itself change supported OS versions.

### Number display

The [numerical contracts](../../numerical-contracts.md) own arithmetic, conversion,
and the one rounding step. The `ios-amount-display` skill turns these rules into
SwiftUI. Percent rules are in section 4. This subsection owns how a figure looks.

**Owner decision (2026-10-05):** Veyrandi has no global setting that hides minor units.
Lists and details show exact values. A compact surface, such as a widget or a chart
axis, can show whole units; its accessible value stays exact.

**Design defaults:**

- Minor units: the currency sets them, not the locale. EUR has 2, JPY has 0, and KWD
  has 3. An exact figure shows every minor unit of its currency.
- Whole units: the domain rounds once to a whole unit, half-even, and the view never
  rounds. A value of 65.87 shows as 66 on a compact surface. A whole-unit figure is
  not an estimate and has no "≈". Its accessible value is exact.
- Zero: zero is a value and has no sign. A value that rounds to zero at the shown
  precision shows as 0.00 or 0, never as "−0.00".
- Large values: no abbreviation such as "1.2M". A figure shows every digit that the
  domain accepts, with the group separators of the locale.
- Shrink floor: a hero figure shrinks as one unit to 0.7 of its size. Below that, a
  compact surface shows whole units, and a lead sheet or a detail keeps shrinking to
  the Body size. A figure never truncates or wraps.
- Symbol or code: the locale sets the symbol and its position. Use the ISO code when
  one screen shows two currencies that share a symbol, or when the symbol is
  ambiguous in the locale.

**Owner decision (2026-10-14, estimates):** every estimated or converted figure
carries "≈" before the whole figure, including a leading sign or currency symbol.
A no-break space follows it, for example "≈ €66.00" and "≈ 66,00 €". The word
Estimate appears once, as the state word in the hero caption of a screen or card.
The detail of that caption says why the figure is an estimate. A sentence, a row, a tile,
and a chart label use "≈" and do not repeat "estimated" or "Estimate". The accessible
value says "about" before the amount. Planned keeps its own word (section 5).

### Icon roles

Use **SF Symbols** for actions, including toolbars, menus, and native controls.
Use the five Veyrandi tab symbols for the root destinations. Use **Lucide** for
category and context identity, including expense categories and trips. Keep one icon
family within category and context collections. These content icons do not replace
the symbols of native controls.

**Owner decision (2026-10-05, 2026-12-24):** a category uses a Lucide icon, or a
Veyrandi drawing in the same style where the Lucide details merge at 20 pt or Lucide has
no clear icon for the object. Veyrandi offers 91 category icons and no emoji: on their
own page of the category editor on iPhone and iPad, and in a menu on the Mac. The tag,
which is the start value, is first; the others are in nine groups by subject. The page
opens at the selected icon. No icon looks like another one, or like the question mark of
Uncategorized, at 20 pt. A category color comes from the category identity set of
section 9, and the name always shows with it.

**Owner decision (2026-12-23, glass thread):** a category icon is one line of glass:
a dark rod with a narrow strip of light inside the line. It has the label color, no
tile, and no category color. In a list row it is 20 pt in a column 24 pt wide. The
planned ring, the calendar disc, the map pin, the sentence chip, and the category chips
of the entry form keep the category color. The category rows of Categories and tags
have a disc in the category color: it shows which part of the strip above is which
category, because the strip shows a name only after a tap. A widget row has the
secondary label color.
With Increase Contrast the line is plain and has its full color.
Uncategorized is a question mark in a circle, a transfer is two opposite arrows, and a
subscription is two arrows in a loop.

**Owner decision (2026-12-25, service marks):** a subscription of a known service shows
the Veyrandi drawing of the current official logo of that service, as a glass thread
with no color of the brand. The mark replaces the two arrows in each place that shows
the subscription, and in a transaction that is linked to it. A service with no drawing
shows its first letter in a rounded square. When amounts are hidden, the mark of a
subscription shows no service. A disc of a subscription chart or of the review shows
the mark directly, or the first letter of the name when there is no drawing.

**Owner decision (2026-12-23, tab symbols):** each tab symbol shows the object of its
screen with one solid part: four tiles, a list, a calendar page, a bank building, and
a line chart. It is flat, so it is different from a category icon. The Accounts and
Upcoming widgets and the notification of a due payment use the same bank and calendar.
App Intents accept system symbols only and keep the system calendar.

**Owner decision (2026-12-25, one family):** an icon that names an object in a row is a
glass thread: Setup guides, Connections, Personal facts, batch edit, What's new, and the
link rows of Planning have the same icons as the Settings root. A widget header and
Review in the Mac sidebar have a flat symbol with one solid part, as the tabs do. An
action keeps its SF Symbol. One object has one drawing in the app: the gift of What's new
is the category gift, the setup guides are the category book, purchases and access is the
category shopping bag, a purchase decision is the scale, a trip is a suitcase in the
widgets, batch edit, and What's new, life time is an hourglass, financial independence is
a sunrise, and a budget is a pie. One action has one symbol on each platform.

An icon supports a readable name; it does not carry essential meaning through
shape, color, or movement alone. Match optical size, stroke weight, and alignment
to the surrounding content. See [iconography](../../iconography.md) for asset
preparation, licenses, and native integration requirements.

## Checks

[Rules and their checks](../../rules.md) maps the rules of this document to these checks:
[`system-text-style`](../../rules.md#source-rules), [`system-text-weight`](../../rules.md#source-rules), [`literal-text-color`](../../rules.md#source-rules), [`approx-space`](../../rules.md#source-rules), [`bundled-fonts`](../../rules.md#repository-rules).
