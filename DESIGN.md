# Veyrandi design

Status: design baseline from the owner's interview on 2026-10-03, with dated owner
decisions through 2026-11-03.
First release: iPhone and iPad. Visual direction: current native Apple design,
with iOS 27 and iPadOS 27 as the design reference.

This document defines the planned experience. The app implements part of it with
native flows; a screen counts as validated only when its own check says so. The
owner decisions are explicit. Details marked **Design default** are selected to make the baseline
concrete and can be refined without replacing the owner decisions.

## 1. Product purpose and confirmed decisions

Veyrandi helps a person understand their overall financial position and cash flow,
where money goes, and what spending means in a personal context. It includes
expenses, income, investments, subscriptions, planning, and AI-supported analysis.
The tone is curious and lively. Clear data, interesting comparisons, expressive
graphics, and responsive motion work together. Test for the tone of copy: an insight
names one specific fact with its period and basis. It uses no judging word and
follows the copy rules of section 2.

| Area | Owner decision |
| --- | --- |
| Simplicity | Simple purpose, architecture, design, and implementation; each word on a screen carries content; each decision serves the user, the developer, and the next agent (2026-11-03) |
| Identity | Veyrandi, consistently throughout the project |
| Devices | iPhone and iPad in the first release |
| Languages and markets | EN/RU; EU, US, Russia and Georgia |
| Infrastructure | Device, iCloud and direct user connections; no application backend |
| Cloud protection | Mandatory E2EE for financial synchronization |
| Priority | Overall financial picture and cash flow |
| Context | Useful category breakdowns and complete event costs, including trips |
| Personal facts | Country/global financial comparisons and earning-time equivalents |
| Home | Modular dashboard; add, hide, and reorder blocks |
| Composition | Expressive main blocks with compact supporting blocks |
| Block size | Determined by content; no manual size presets |
| Navigation | Overview, Transactions, Planning, Capital, Analytics |
| Palette | Four muted palettes from one recipe: Slate (default), Sage, Stone, and Graphite; the tint keeps one hue in light and dark appearance and meets the text floor (2026-10-13) |
| Color use | Neutral first: content color marks categories, income, errors, and warnings; the palette tint marks interactive controls, the current period of a trend line, and context covers; each color cue has a non-color cue (2026-10-05, 2026-10-13) |
| Typography | Geist for hero figures and summary sentences; the system font for other content (2026-10-06) |
| Summary sentence | At most one summary sentence card per screen, with optional inline chips (2026-10-06) |
| Block content | One question per block; scope once per screen; explanations in detail (2026-10-06) |
| Story pages | Month review, debt payoff, and trip summary as story pages (2026-10-06) |
| Gradients | None in app surfaces; launcher material studies and the selected Norn companion have narrow exceptions in section 9 (2026-10-16); a transient monochrome mask is not a gradient (2026-10-17) |
| Theme | Follow the system; allow manual light or dark appearance; each custom color has light, dark, and Increase Contrast values that pass the contrast gate (2026-10-13) |
| Transaction entry | Input-method chooser by default; amount-first and full-form alternatives |
| Analysis | Insight cards and detailed reports with varied charts and animations |
| Conversation | AI dialogue is an additional analysis route |
| Editing | Add and edit source data from both reports and AI dialogue |
| AI changes | Preview and explicit confirmation of the selected changes |
| Events | Dedicated pages for trips and other life contexts |
| First launch | Short currency, account, and opening-balance setup before dashboard |
| Motion | Soft and spring-like |
| Spaces | Personal and shared spaces with their own data and dashboards |
| Protection | Normal opening; optional lock and quick sensitive-data hiding |
| Cash flow block | Income, expense, and difference summary with Flow / Over time views; Over time first on Overview (2026-10-06) |

Each section marks its owner decisions as **Owner decision (date)** and keeps them in
force. The [decision log](docs/design/decision-log.md) lists by date what each round of
decisions covered, from 2026-10-03 to 2026-11-03.

The [product decisions](docs/product-decisions.md) record full-scope defaults and
conditional service gates. Account balances can be negative and multi-currency;
show deficits separately, original currencies and the single app reporting
currency. Financial, local event and bank dates remain distinguishable in detail.
Future accepted actuals are labeled and excluded from today's balance. Optional
categories, recoverable drafts and 30-day trash must remain reachable.

The [product brief](docs/product-brief.md), [feature catalog](docs/features/README.md),
and [journey catalog](docs/journeys/README.md) own the functional scope. This
baseline sets the experience across that scope; it does not declare every catalog
feature ready for release. The [development workflow](docs/development-workflow.md)
requires bounded implementation specifications and observed tests.

The [root-screen mockup](docs/design/mockups/root-screens.html) of 2026-10-07 shows
the five root screens on iPhone. Each has one grouped-background lead sheet. The
sheet holds the large title, the period control, the hero figure, the summary
sentence where section 4 allows one, and the chart. Plain sections with inset
hairlines follow. The sheet is the surface of the
first block in the Customize order. The owner accepted restrained sticker accents
on 2026-10-08; Slate is the default palette since 2026-10-13. Paper remains the default lead surface;
the Ink variant remains a proposal. The daily Over time chart with income dots
replaced the income marker proposal on 2026-10-11 (section 5). The owner accepted
the 48 pt hero of the lead sheet on 2026-10-07 (section 2). The mockup is a review aid;
this document and the linked contracts keep ownership of the decisions.
The [design documentation index](docs/design/index.html) collects the rules of this
document with specimens. It also collects every mockup under one shared review
state, the open proposals, and the evidence. Its map is
[docs/design/README.md](docs/design/README.md).

### Simplicity standard

**Owner decision (2026-11-03):** Veyrandi aims for the finish of Linear's website
and Apple Notes: a simple purpose, a simple architecture, a simple design, and a
simple implementation. Three readers open every screen: the user (UX), the
developer who maintains it (DX), and the agent that edits it next (AX). Each
decision makes the experience better for all three at once and breaks no current
behavior. A decision that helps one reader at the cost of another is incomplete.

Each word on a screen carries content: a value, a name, a state, a choice, or an
action. Apply this test to each new screen and to each screen that a change touches:

- Layout captions: a label that only explains the layout is a defect. When a screen
  needs a caption to make sense, the layout is broken. Change the order, the
  grouping, the title, or the control, and remove the caption.
- Taglines and helper text: remove them. A field shows its purpose with its label,
  its placeholder, and its keyboard; a block shows it with its title and its result.
- Secondary labels: keep a secondary line that carries a value, such as a converted
  amount, a date, or an account. Remove a secondary label that repeats or describes
  the primary one.
- Content captions stay. The scope phrase, the as-of date, a status word such as
  Estimate, and the reason that a value is absent or hidden tell what the data is,
  not how to read the screen.
- Rule and calculation notes move to the detail ([Block content](#block-content),
  section 4).

## 2. Native foundation and identity

Use native navigation, toolbars, forms, lists, sheets, pickers, menus, search,
keyboard behavior, and system feedback. Put the distinct visual identity in
financial graphics, context artwork, readable comparisons, and meaningful
transitions. Keep controls familiar across sections.

Liquid Glass serves navigation and controls. Use native material for the tab bar,
sidebar, toolbar, and suitable control groups. Financial content uses stable,
readable surfaces. A chart, ledger row, or amount card does not become glass merely
because the app uses Liquid Glass. Related custom glass controls may form one
functional group; keep content hierarchy and contrast clear. Follow
[Apple Materials guidance](https://developer.apple.com/design/human-interface-guidelines/materials)
and [Apple brand guidance](https://developer.apple.com/videos/play/wwdc2026/251/).

**Owner decision (2026-10-06):** **Geist** is the display typeface for hero figures
and summary sentences (section 4). Rows, forms, block titles, captions, chart
labels, and other content use the system font with semantic text styles. Bundle
the Regular, Medium, SemiBold, and Bold faces of Geist locally with the original
OFL 1.1 license; see the [font resource notice](docs/typography.md). Use Dynamic
Type for both faces. `VeyrandiTypography.font` gives the system content styles and
the card caption and state word styles. It also gives the Geist display styles
`heroLead`, `hero`, `heroLeadSymbol`, `heroSymbol`, `summary`, `summaryCard`,
`summaryChip`, and `summaryCardChip`.
Native navigation, system-owned controls, and SF Symbols retain system typography
and behavior. Keep native glyph fallback enabled for scripts outside the bundled
font coverage. **Design default:** Geist has no glyph for the narrow no-break space
(U+202F) and none for the lari sign (₾). A test renders a hero figure and a percent
in Russian and in GEL. It checks that the fallback font supplies both glyphs without
a change of line height or a visible gap.
**Design default:** emphasize a main amount with size and weight,
use aligned digits where figures are compared, and keep currency and period
visible. Use short, useful copy. A lively insight explains something specific;
it does not judge the person's worth or present an estimate as certainty.

**Design default:** a hero figure is the Overview difference or the budget
Remaining. It is also the figure at the top of an account, trip, or net worth page,
or a report total. It
shows its digits in Geist Bold with tabular figures. **Owner decision (2026-10-12):**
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
on a medium or large widget (section 16).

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

The [numerical contracts](docs/numerical-contracts.md) own arithmetic, conversion,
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

Use **SF Symbols** for navigation and actions, including tabs, toolbars, menus,
and native controls. Use **Lucide** for category and context identity, including
expense categories and trips. Keep one icon family within category and context
collections. These content icons do not replace the symbols of native controls.

**Owner decision (2026-10-05):** a category uses a Lucide icon; Veyrandi offers no emoji
category icons. A category color comes from the category identity set of section 9,
and the icon and the name always show with it.

An icon supports a readable name; it does not carry essential meaning through
shape, color, or movement alone. Match optical size, stroke weight, and alignment
to the surrounding content. See [iconography](docs/iconography.md) for asset
preparation, licenses, and native integration requirements.

## 3. Information architecture

| Destination | Primary job | Important content |
| --- | --- | --- |
| Overview / Обзор | Understand the current position and next action | Configurable dashboard, cash flow, accounts, upcoming commitments, contexts, insights |
| Transactions / Операции | Inspect and correct recorded activity | History, search, filters, entry, details, source review |
| Planning / Планирование | Understand future commitments and allocations | Budgets, subscriptions, recurring payments, goals, planned spending |
| Capital / Капитал | Understand assets and liabilities | Accounts, investments, asset values, debts, net worth |
| Analytics / Аналитика | Explain financial patterns | Reports, categories, cash flow, contexts, comparisons, personal facts, optional AI dialogue |

The section names above are semantic labels; localize interface strings.
Actions such as Add, Search, and Ask AI are commands within those destinations.

On iPhone, use five native tabs at compact width. On iOS 27 and later, use the
native sidebar at regular width, including the inner display of iPhone Duo.
Preserve each section's navigation state when the available width changes.
On iPad, use a native sidebar with the same destinations. The current space stays
visible near the navigation title or sidebar header. Settings, appearance,
privacy, and membership controls remain accessible from a consistent account or
space menu.

**Design default:** the iPad sidebar is an inset glass panel with 44 pt capsule rows.
Only the selected item takes the tint (the tab tint decision of section 9); the other
items stay monochrome. When the sidebar is an overlay, as in portrait, a scrim dims
the content behind it, and a tap on the scrim closes the sidebar.

**Owner decision (2026-10-08):** the leading space avatar opens Settings on every
root. While spaces do not persist, the space menu lists the active space with a
checkmark and a Settings command. The app shows no space switching, New space,
Join, or disabled placeholder until a later change makes spaces persist.

**Owner decision (2026-10-16):** place the space-name Menu in a native scroll
header directly below the system large title. List roots use a native section
header; Overview keeps its existing scroll composition. Keep a target of at least
44 by 44 points, the selected current space, and Settings. The collapsed native
navigation bar shows the plain space name only after the Menu leaves the
unobscured content viewport completely. A partially visible Menu keeps the inline
subtitle absent. Returning to the header restores the original Menu without a
duplicate visible space name. Active Transactions Search hides only the Menu;
app-provided content, including the example banner and its exit, stays available.

**Design default:** when spaces persist, a space screen uses the Personal
compositions over the records of that space. It shows only the blocks that its
records can fill, and it never shows Personal data. A record of a shared space names
who added it. Customize applies to Personal until a layout persists per space.

**Design default:** Settings uses one native full-screen cover with its own
navigation stack on iPhone and iPad (owner decision, 2026-10-29). Connection pages stay in that stack; Back
returns to the previous Settings level. Close returns to the invoking root and
control.

**Design default:** expose a labeled Add action in the native toolbar. Contextual
Add actions prefill the current account, event, or space visibly. A shortcut
gesture can supplement the visible action. Reports keep their selected scope
when opening and returning from source records.

### System surfaces

**Owner decision (2026-10-05):** Veyrandi plans these system surfaces. Widgets
appear on the Home Screen and Lock Screen. The app icon offers quick actions and
alternate icons. App Intents serve Shortcuts and Siri. An app lock keeps the
requested destination.
Each surface uses the visual language, privacy rules, and hidden mode of the app.
Section 16 defines the widget set.
The [widgets](docs/features/experience/f-084-home-lock-widgets.md),
[system entry and search](docs/features/experience/f-085-system-entry-search.md),
[shortcut actions](docs/features/records/f-021-shortcuts-entry-actions.md),
[appearance](docs/features/experience/f-080-appearance-options.md), and
[private display](docs/features/experience/f-077-private-display-lock.md) features
own the scope. Each surface needs its own specification before implementation.

**Owner decision (2026-10-05):** the first release has one app icon. It is designed
monochrome-first for the default, dark, clear, and tinted appearances. Alternate
icons follow in a later release. The icon artwork does not use the color tokens of
section 9, and a palette change does not change the icon.

**Owner decision (2026-10-17):** Norn 04, expression A, is the primary iPhone and
iPad app icon. Use the retained layered Icon Composer document with exact source
parts and native appearance variants. Other retained concepts stay in the artwork
comparison and are not application alternates.

## 4. Modular dashboard

The dashboard is a personal arrangement of content blocks. Each block has a
clear question, title, data scope, and route to detail. Content determines its
height and suitable width. Users select blocks and order; the app selects layout.
At larger text sizes, compact blocks can become full-width rows.

**Design default:** the initial arrangement starts with cash flow and the six
compact tiles (Week, Top spending, Net worth, Liabilities, Assets, and the first
goal). Accounts, upcoming payments, category breakdown, an active context, and
personal insights follow in that order. Show a useful empty state where input is
missing. Optional investment,
subscription, and other blocks are available through customization. Their lack of
data must not become a fabricated financial result.

| Block | Main result | Presentation | Follows the period control |
| --- | --- | --- | --- |
| Cash flow | Income, expense, difference for a selected period | Summary sentence and two chart modes | Yes: the selected period |
| Accounts | Named balances with currencies | Compact rows: name, balance, currency | No: balances as of today |
| Upcoming payments | What is due, when, and why | Compact event list | No: its own scope line, for example the next 14 days |
| Categories | Where spending is concentrated | Share strip, ranked rows, and exact values | Yes: the selected period |
| Context | Cost, budget, and progress of a trip or event | Expressive cover and summary | No: the dates of the context |
| Insights | One supported personal observation | Fact, visual explanation, detail action | No: each insight names its own basis |
| Capital | Reviewed assets, liabilities, and net worth | Optional summary and trend | No: as of today |
| Plans | Budget or goal position | Optional progress and next action | No: the period of the budget or goal |
| Week | This week's recorded expense and the change from the same days of last week | Compact tile: daily columns on tracks | Yes: the last week of the selected period |
| Top spending | Where this week's money went | Compact tile: a ring of category segments with the top category's symbol inside and a short legend | Yes: the same week as Week |
| Net worth | This month's change, split into cash flow and valuation | Compact tile: monthly change columns | Yes: the change in the selected month |
| Liabilities | What is owed, its change since the first snapshot, and the next payment | Compact tile: the amount owed, the change in words, and a trend line | No: as of today |
| Assets | The asset mix as shares that add up to 100% | Compact tile: a neutral share strip and rows | No: as of today |
| Goal | The progress of the first goal and its next step | Compact tile: the saved amount of its target, a progress ring with what is left, and the next contribution | No: the goal has its own dates |

**Owner request (2026-10-11):** compact tiles follow Cash flow in the initial
arrangement, two in a row, and each answers its own question (audit 2026-10-11).
Week shows the expense of the week with today and compares it with the same days
of last week. Top spending shows this week's spending as a ring of category
segments; the month's categories stay in the summary sentence and the Categories
block. Net worth shows the change by month and splits this month's change into
cash flow and valuation. Liabilities shows what is owed as a trend line with its
direction in words, under the name that Capital uses. Assets shows a neutral share
strip with its largest parts, and the first goal shows a progress ring. A tile
header with a symbol, the title, and a chevron opens the detail. At larger text
sizes the tiles use one column. Customize treats each tile as a block. The Top
spending ring is an exception to the chart defaults of section 5, and the
accessible label lists every category.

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
- One percent sign rule serves every view. In Russian, a narrow no-break space
  (U+202F) sits between the number and the sign. In English no space does. A
  test records the string that the platform formatter gives for Russian. Where the
  formatter gives another space, one shared function sets U+202F.

**Design default:** the normal, hidden, and empty Overview use one arrangement.
Each block has a version for each mode, or none when the mode has nothing true to
show. Cash flow leads when it is first in the order and is a section otherwise, in
every mode. In hidden mode the tiles keep their column and ring tracks and show no
figure, share, direction, or category name. An empty period keeps the blocks whose
values do not come from its records: Accounts, Upcoming, the context, Net worth,
Assets, the goal, and Liabilities. Week and Top spending show their empty states
when their week has no records, also on a past period.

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
measured 42 pt rows, and the mockup draws that height. The render audit
small-target report on those rows is accepted as native.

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
Rows or a chart follow it. The
[Difference card mockup](docs/design/mockups/difference-card.html) of 2026-10-07
shows the Overview hero and its sentence in every value, period, state, locale,
text size, and surface case. It also adds proposals for sticker styles and kinds,
sentences with several stickers, and card surface styles.
The [card use cases mockup](docs/design/mockups/card-use-cases.html) of 2026-10-07
shows the same card on Planning, Capital, a trip, and an insight. It also shows
stickers outside a sentence, system surfaces, and proposals for count, percent,
days, and pace heroes.

**Design defaults:**

- Use: the card appears on Overview in the Cash flow block only. It appears on
  Planning in the main budget block and on Capital in the net worth block. It also
  appears on a trip or event page and in the detail of an insight. Other blocks on
  the same screen use a figure and a caption. Ledger rows,
  tables, forms, and chart labels stay numeric. On Overview, the Difference hero
  sits above the sentence; the sentence gives Income, Expense, and the largest
  category.
- Content: at most three amounts or counts and one chip. Amounts are exact and use
  tabular digits. A name or a date can also use the label color. The sentence
  states a fact. It does not judge the person, and it needs no greeting.
  Example, where bold marks the label color: "You spent **€372.00** of your
  **€400.00** limit through 24 Sep, with **6 days** left."
  **Owner decision (2026-10-07):** when two categories share the largest amount, the
  sentence names both in the label color and shows no chip.
- Type: Geist SemiBold in the Title 2 text style (22 points at the default size),
  with a line height of 1.2. An amount in a sentence uses the sentence size and
  weight, with its currency at the same size. The hero figure style applies to a
  standalone figure only. All data spans use the label color, income
  included. The chart and the rows below the sentence carry the positive color. A
  chip uses Geist Medium at 0.86 of the sentence size. **Owner decision
  (2026-10-07):** on a card in the page, the sentence uses the Title 3 text style
  (20 points).
- Chip: a capsule around an icon and short text, with its height set by the line.
  The glyph uses the category color for a category (Lucide) or the label color for
  another entity. The fill is the category tile color or a neutral fill. The chip
  text uses the label color. The plain form of the fit rule keeps the glyph with the
  first word. **Owner decision (2026-10-07):** the glyph of an inline chip is a
  custom symbol made from the Lucide icon. It scales and aligns with the text.
- **Owner decision (2026-10-06):** a chip shows its capsule only when the whole chip,
  with the punctuation after it, fits on one line. Then the chip does not break.
  When it does not fit, the chip shows its glyph and words without the capsule. The
  line can then break between the words of the name or before the amount. An amount
  never breaks.
- Surface: a card or a lead block at the top of the screen, on a solid surface. No
  gradient, texture, or glass.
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
  (section 10). Words do not animate. A replaced chip crossfades. A change of state,
  such as Incomplete or Estimate, crossfades the whole sentence. Hiding and showing
  amounts follow Hide or show amounts in section 10. No reveal, typing, or stagger on
  first view.

### Block content

**Owner decision (2026-10-06):** a block answers one question. It shows its title,
its main result, and the rows or the chart that explain the result. The scope shows
once for a screen, and explanations of rules and calculations move to the detail.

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

## 5. Cash flow and chart language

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
because a recorded expense does not identify its source income. Uncategorized is
its own node, small categories group into Other, and a shortfall is its own labeled
node. The Income node and the source nodes use the positive color, and category
nodes use their category colors. The Difference node and a shortfall node are
neutral and keep their words. The Cash flow report uses the same Flow and Over time
control and component as the block. It opens in the mode last used on the block.
In hidden mode, the Difference node and the shortfall node show as one neutral node.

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
label gutter. The columns are capsules. A dot in the positive color
under the baseline marks each day with recorded income. The days after today show a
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
[chart recipes](docs/design/chart-recipes.md#subscription-plan-owner-decision-2026-10-11).

**Owner decision (2026-10-11, subscription review and cost views):** a Subscription
review page and a cost page extend the plan. They add decisions, checks, a renewal
calendar, a charge stream, and a what-if. Their states are words, never colors, and
hidden mode
hides the views and keeps the names. The full recipe is in
[chart recipes](docs/design/chart-recipes.md#subscription-review-and-cost-views-owner-decision-2026-10-11).

**Owner decision (2026-10-14):** the price-change mark in the charge stream is drawn
in chart ink, not in the tint. It shows an arrow symbol (up for an increase, down
for a decrease) and the new price as text. This replaces the tint mark of the
2026-10-11 decision and keeps the chart neutral first.

**Design default (audit 2026-10-11):** the day slider says the day's categories
with their amounts, the split that a selection shows. The axis labels the first
day, each week start of the person's setting, and today.

**Design default:** tap a day to select it. Drag along the plot to scrub day by day.
The native build gates the drag with a touch and hold when it competes with the
scroll view. A pointer that hovers previews a day without a selection, and leaving
the plot restores the previous state. The Selected card then shows the record count
of the day, Show operations, and Clear selection. List rows make the same selection.

**Owner decision (2026-10-05):** charts are neutral first.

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
- A budget bar can show an even-pace marker: a thin tick in the label color at the
  share of the period that has passed.
- A trend line of one measure, such as net worth or a balance, draws the earlier
  periods in the neutral color. It draws the current period in the palette tint, with a
  heavier stroke and an end dot (section 9). These are two solid lines that meet at
  the start of the current period.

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
- The share strip uses the grouping of the rows. The rows are its legend and its
  accessible equivalent. The strip does not show in hidden mode, with an incomplete
  total, or when a category has a negative net amount. A caption gives the reason;
  in hidden mode it says only that amounts are hidden. A selected row keeps its
  segment at full strength, and the other segments become fainter.
- The domain model defines the even-pace basis and which budgets are spread over
  their period. Only a budget spread over its period shows the marker; a budget with
  dated planned payments does not. On pace shows the tick only. "Ahead of even pace"
  with a warning symbol shows when the spent share is above the even-pace share and
  the limit is not reached. An over budget shows "Over" with the negative symbol and
  no tick. Hidden mode hides the tick and the words about pace.
- A progress ring uses the ink, or the category color for a category.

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
- A period comparison shows cumulative expense lines on one day-of-month axis.
  The complete earlier period is a thin, solid, neutral line. The current period is
  a heavier solid line in the palette tint up to today, with an end dot at today. A
  label shows the difference at today. Keep the totals table.
- Analytics reports use a Week, Month, and Year control and a named period stepper
  with an In progress line. A custom range stays in Filters. A year in progress
  shows a partial-year state. Week follows the person's week-start preference. The
  scope caption shows once.
- Every period stepper, including the one in Transactions, stops at the data
  bounds. Previous turns off at the period that contains the earliest record,
  including imported history and opening balances. Next turns off at the current
  period, or at the latest period with a future-dated record. The accessible label
  names the end, and the period menu still reaches any period.
- A ring or a round-capped bar below its target keeps a visible gap. The arc gap is
  at least two stroke widths, so at least one stroke width of track shows between
  the round caps. Only a reached target closes the ring. A part smaller than its cap
  stays hidden. The text and the accessible value stay exact.

### Planning and Capital screens

**Design defaults:**

- The main budget block keeps Remaining (after overspend) as its main figure. It
  shows a compact pace chart with cumulative actual spending, an Even pace line, the
  limit as a rule, and a today marker. The series is a daily step line. The chart
  labels the amount ahead of or behind the even pace at today, and the block states
  the even-pace amount once, outside the sentence. With the forecast on,
  only known planned items after today show, as dashed steps; the chart does not
  extrapolate. The domain model defines the even-pace basis before implementation.
- **Owner decision (2026-10-17):** under the figures, the main budget block shows a 14 pt spent-versus-limit bar: the ink for the spent part on the neutral track, the negative color for the part over the limit, and no even-pace marker, because the chart carries the pace. When a save or a Cover flips the budget from within to over its limit, the over part plays the ink bleed of section 10 once; the envelope rows update at once.
- An envelope bar uses its category color, or the ink for a total budget, on a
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
  the month grid. Selecting a day scrolls the list; list scroll does not change the
  selected day.
- The month grid is one sheet with two views on the same grid. Planned shows
  scheduled items, subscriptions, the weekly plan, and repayments. Recorded shows
  the expenses of the month. The lead sheet holds the title row with the period
  stepper and the Planned / Recorded control. It also holds the hero (the month
  total of the current view), one caption, two figures, and the grid. The
  day-grouped list follows, with the day sum
  in each group header. Weeks follow the person's week-start preference; Monday
  is the mockup default. The grid uses square tiles with
  16 pt corners. A tile with an item takes the tile color of the item and holds
  one round disc with a glass rim. A busy day adds a "+N" count. The day number sits
  small in the bottom-right corner. **Owner decision (2026-10-07):** a subscription
  with a known merchant shows the merchant logo in white on a disc in the brand
  color. Every other item shows the category glyph in the on-identity color on a
  disc in the category color (section 9). The ring of a planned occurrence stays in
  the list rows. Today shows its number in the on-tint color on the tint pill. Days
  outside the month stay muted and empty. The selected day has a keyline in the
  label color. The sheet's one action is a
  glass capsule at the bottom. Each tile is one accessible element with the day,
  the count, and the sum. The [Upcoming calendar mockup](docs/design/mockups/upcoming-calendar.html)
  of 2026-10-07 shows it.
- **Owner decision (2026-10-15):** the Add subscription picker shows a tracked
  service as a tile that reads "Added". A tap opens that subscription. The picker
  offers no tracked service as a new candidate, so it cannot create a duplicate. The
  [upcoming calendar mockup](docs/design/mockups/upcoming-calendar.html) shows it.
- Each occurrence has a menu with actions in a fixed order; swipe gives Postpone
  and Skip. Approve changes the status in place after success, and handled items
  move to a collapsed group. Undo of an approval waits for a domain-model definition.
- **Owner decision (2026-10-05):** a planned occurrence shows its category icon in
  a solid ring of the category color, with no filled tile. This applies in every
  list, including Overview Upcoming and Transactions. The ring remains visible on
  its surface at the graphics floor of 3:1 (section 9). It is never dashed, so it
  does not look like the
  Uncategorized icon; an uncategorized planned occurrence uses a solid neutral ring.
  The row keeps full opacity, and the amount stays in the label color. A
  future-dated actual keeps the filled icon and the label "Dated after today".
- **Owner decision (2026-10-15):** a list of planned payments shows one caption:
  "Planned payments are not paid yet" (RU "Запланированные платежи ещё не
  оплачены"). The caption sits above the list. Each planned row shows the category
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
  three snapshots it shows a line chart with a range control that offers only
  covered ranges and All. A Snapshots list is the list equivalent. An incomplete
  snapshot breaks the line. The line follows the trend-line rule above.
- Debt detail shows a repayment timeline. A planned step never changes the
  remaining amount. The repayment sheet offers the next planned amount, the remaining
  amount, and a custom amount. An amount above the remaining debt previews the
  resulting credit balance and requires explicit confirmation before saving.
  Invalid input requests correction. A failed save preserves the input and the
  saved debt balance, and offers Retry.

## 6. Entry, editing, and review

The default Add flow opens an input-method chooser. Manual, voice, receipt/image,
and supported file routes lead to a clear entry or review surface. Availability
and permissions determine which routes can run. A declined permission leaves
other input routes available.

Settings expose three default entry modes:

| Mode | Opening surface |
| --- | --- |
| Choose method | Input-method chooser |
| Amount first | Focused amount entry with common fields |
| Full form | Complete transaction form |

A visible Choose method action remains available after selecting a different
default. Show current space and account before saving. Use localized exact amount
entry with currency. Category, date, context, and optional details remain editable.
Income, expense, transfer, and planning records retain distinct semantics.

**Design defaults for entry:**

- Add opens a native medium chooser on iPhone and iPad, with native expansion
  and the grabber (owner decision, 2026-10-22). Entry forms use the large detent
  within the same flow; accessibility text sizes open large. This supersedes the
  full-screen candidate from 2026-10-19. Back and dismiss never discard typed
  input without a Keep editing or Discard question. Settings uses the full-screen
  host defined in section 3. Accepted-record Edit keeps its own native sheet
  presentation.
- A sheet with a form has Cancel at the leading edge and its confirm action at the
  trailing edge or in its footer. It has no close button. A read-only sheet has the
  close button. A step of a flow has Back and the close button.
- The command that imports a file from a bank is "Import a bank file" (RU
  "Импортировать файл банка") in every place: the More menu, Settings, the Add
  chooser, and the sheet title.
- The chooser keeps its method rows and adds Repeat recent after Drafts: up to three
  distinct recent operations of the space in Saves to. A tap opens an unsaved draft
  with today's date. Nothing saves before Save, and Repeat recent creates no recurrence.
- Expense and Income forms in Amount first and the full form use one optional
  category chip field. It shows the first six categories of the space and the record
  type in Settings order, then All, which opens the native picker with search. Chips
  wrap to at most two lines. A second tap on the selected chip clears the category.
  A matching payee rule shows its result as selected, with "From rule:" and the
  payee. At AX3 and larger, the form keeps the category row. The data model does not
  yet define a category order; define it before implementation.
- The amount uses a native field with the numbers-and-punctuation keyboard.
  Parsing and locale validation retain the exact entered amount. Group separators
  apply when editing ends. The figure stays on one line and steps down to the body
  size; it never truncates or wraps. Validation shows in the helper line, without a shake.

**Owner decision (2026-10-05):** in Amount first, the Payee field sits directly under
the amount, in caption style. The space and the account stay visible. The full form
keeps its order.

**Design default:** for income, the field reads Payer. The field wraps and never
truncates, and it opens the payee or payer choice.

**Owner decision (2026-10-04):** a confirmed save shows the Saved state in the sheet
with Done and Add another. After Done, the new row enters the list at its place.

**Design defaults for records:** the Transactions list shows one summary row with
Income, Expense, and Difference under the result line. It follows period, filters,
and search, and it uses the labels and inclusion rules of the Cash flow block. A
converted total shows "≈" (Number display, section 2). A total with a missing rate shows
Incomplete in place of a value. Select mode shows the selected total next to the
count with the same rules. The trailing swipe shows Trash outermost and Duplicate
next; a full swipe moves the record to Trash. Change category is in the row menu.
Operation detail edits Category, Trip or event, Note, Tags, Payee (Payer for income),
and Attachment in place; a failure keeps the old value. Amount, Currency, Account,
Type, and Dates stay behind Edit. A read-only space shows no inline controls. After a category change
on a record with a payee, offer a payee rule and a reviewed batch for earlier records.
History changes only after Apply in the batch preview.

**Design default:** a ledger day header names Today or Yesterday before the date,
for example "Today · Thu 24 Sep". Other days show the date, and the year shows
outside the current year. The headers update at midnight and when the time zone
changes. The accessible label keeps the full date.

**Design default:** the record type sets the amount color. An expense uses the label
color with a minus sign. Income uses the positive color with a plus sign. A
transfer, refund, correction, or opening balance uses the label color with its sign.
A difference also uses the label color with its sign. In hidden mode, amounts show
no sign and no color.

**Owner decision (2026-10-05):** search also matches amounts. When the query is a
number in the current locale, the results include records with that amount at the
shown precision. The match covers the original and the reporting currency. A scope
token shows the
match, for example "Amount: 12.70". In hidden mode, amount matching is off, and a
caption says so.

From a report or insight, open related records, edit them, or add a record with
visible prefilled context. Recompute the derived result from saved inputs. A person
changes an amount in a derived chart through its source record or stated calculation
input. Dragging a mark never invents a ledger value.

**Owner decision (2026-10-17):** while Voice listens on the device route, the live
transcript marks candidate amounts and date words as heard. A mark makes no claim;
the review decides. A cloud route shows plain text until the review. The Voice disc
is a stage, and the one Start control is in the dock.

AI or capture output enters a review state. Show extracted fields, source,
uncertainty, missing values, and possible duplicates. The user can correct or
remove draft entries. Save feedback follows actual success. On failure, preserve
the draft and offer a clear retry or correction route.

## 7. Reports, facts, and AI dialogue

Analysis starts with insight cards and detailed reports. Cards show one useful
statement, enough context to interpret it, and an action to open its explanation.
Reports combine summary, varied charts, category/context breakdowns, and source
records. AI dialogue is reachable from a report or card and from Analytics; it
inherits an explicit, editable data scope.

Personal facts use the [existing statistical contracts](docs/insights/README.md)
and [calculation rules](docs/insights/calculation-rules.md). Distinguish income
rank from net-wealth rank, earning time from saving time, and covered adults or
households from the entire world population. Explain period, geography, inputs,
source date, estimate status, and unavailable results in detail. A short card
may disclose those details progressively, but must retain the meaning needed to
read its headline. Describe work or salary equivalents as monetary comparisons.

**Owner decision (2026-10-04):** the work-time fact shows an hours bar against the
paid hours of the selected pay period. Its label gives the share of that pay with
its period and basis, for example "0.5 of a monthly net pay". The fact uses no
clock or hourglass imagery. The qualifier of this decision, "A money comparison, not
time lost", is replaced by the next decision.

**Owner decision (2026-10-15):** the qualifier of the work-time fact reads "Shown in
money terms" (RU "Показано в денежном выражении"). It sits on its own caption line.
The purchase work-hours line uses the same words.

**Owner decision (2026-10-16):** each space has its own entry to the work-time
comparison, in that space's Planning. Personal also shows it as the Laptop plan card
in Analytics. The default cost comes from the plans of the same space: a shared
space defaults to its first purchase plan that has a price, or has no default and
the page asks the person to choose a cost. Outside Personal, the comparison never
uses the Laptop plan fixture or any Personal plan. The comparison always uses the
viewing person's own jobs and pay, and one line on the page and in its inputs says
so ("Uses your own jobs and pay"). A Viewer sees the read-only state of the inputs.

**Owner decision (2026-10-16):** each space has its own Purchase decisions entry in
that space's Planning, with Reviews to answer and Purchase patterns in that space's
Analytics. The entry counts only the plans and records of its own space, and the
wait tiers are editable for each space, as
[product decisions](docs/product-decisions.md) says. Personal data never fills the
Purchase decisions of another space.

The person can configure topics and comparison inputs, correct underlying data,
and control sensitive wording and sharing. Request optional profile fields at
the relevant feature. Ordinary reports and eligible local calculations remain
useful when optional AI or statistical data is unavailable.

Follow the [AI analysis contract](docs/ai/README.md) for authorized scope,
processing choice, consent, source access, and provider failure. This document
selects no production provider. Display evidence-linked results and missing data.
Keep the conversation's processing and progress states visible and cancellable.

**Owner decision (2026-10-04):** Ask AI is a pushed page in the Analytics stack, and
the change preview is a large sheet over it.

**Owner decision (2026-10-17):** the Thinking Orb is the AI mark. One static frame of
the orb at 20 points marks Ask AI in the toolbar and the AI rows in Settings; the
sparkle symbol is not used for AI. A data-path line carries the glyph of its subject:
a lock on the device route, an outward arrow on a cloud route. The Norn companion
stays out of UI surfaces (section 9).

**Owner decision (2026-10-17):** a question can be spoken from the Ask AI composer. A
microphone before the send arrow opens the Voice sheet in a question mode: the title
reads "Ask by voice", the stage, the heard marks, and the transcript are those of Voice,
and the docked action reads "Ask". The sheet saves nothing and shows no draft review.
The spoken question enters the same request path as a typed one, so a cloud route opens
the Review request first and the device route runs on this iPhone.

**Design default:** from a card outside Analytics, Ask AI opens Analytics and pushes
the page there. The preview never opens as a sheet on a sheet.

**Design default:** the answer takes the place of the progress row and appears in
reading order. A streamed answer shows complete sentences in order and marks them as
provisional. An amount shows only after financial validation; if validation fails,
the answer shows the failure state. The AI contract must define amounts as structured
values, so hidden mode can mask them before they show. Cancel states what changed;
for a local route with no applied change, it reads "Canceled. Nothing changed."

### Story pages

**Owner decision (2026-10-06):** story pages enter the product scope. A story page
explains one result as a short story: a month review (F-049), a debt payoff
plan (F-104), and a trip summary (F-052).

**Design defaults:**

- Route: the related report, plan, or trip page opens the story with native
  navigation. A story never opens by itself, never plays automatically, and has no
  timed slides.
- Layout: a cover, then three to five short paragraphs, then the source rows or a
  route to the report. A trip summary uses the context cover in solid palette cover
  colors. A month review or a debt payoff uses a neutral cover with a neutral icon,
  because the palette colors only context covers (section 9). Cover text is
  white and sits only on the deep cover color. No gradient.
- Paragraphs: the summary sentence style of section 4. Data spans use the label
  color, connective words use the secondary label color, and one paragraph can hold
  at most three amounts or counts. A chip follows the chip rules of section 4.
  Every paragraph states a fact from saved inputs. It keeps the word Planned or
  Incomplete where it applies, and "≈" on an estimated figure. A story does not judge
  the person.
- Each value in a story has its exact equivalent in the source rows or the report.
- Hidden mode: the cover stays, and one sentence states that the story shows amounts
  and that amounts are hidden. Paragraphs with amounts, signs, direction words, or
  an entity chosen by rank do not show.
- Partial data: a partial period or missing input gives a qualified paragraph, not a
  fabricated result.
- Motion: native navigation only; no typing, reveal, or stagger. VoiceOver reads the
  title, then the paragraphs in order; the cover artwork is decorative.
- Sharing: no image sharing in the first release (owner decision of 2026-10-05).

### AI change preview

An AI request can prepare additions, edits, or other supported changes. It must
not apply its proposal before confirmation. The preview shows:

1. The affected space and records.
2. Before/after values and newly proposed entries.
3. Any missing fields, conflicts, or permission limits.
4. Controls to edit the proposal and exclude individual changes.
5. A named Apply action for the selected package and a Cancel action.

Validate the proposal against current records and authority before applying it.
If inputs changed during review, explain the conflict and refresh the preview.
Show which entries were actually saved and which remain unresolved. The batch
atomicity policy belongs to its implementation contract; the interface must never
report a complete package as saved after partial failure.

**Design default:** the preview has a pinned footer with Cancel and "Apply N changes".
An excluded change stays visible as excluded by the person. On Apply, the controls
lock, and each row then shows its real result: Saved, Not saved with the reason, or
Not changed. Derived rows show recomputed values only. The preview closes with Done.

## 8. Trips and other contexts

A context such as a trip, move, or renovation has its own page. Show name, dates,
space, budget, actual cost, linked operations, category breakdown, reports, and
supported insights. Show planned or projected costs separately from actual costs.
**Design default:** a clear summary precedes detail; Add and Link existing records
are distinct visible actions. Add sits in the trailing toolbar and opens entry with
a removable context chip. A toolbar menu holds Link existing records and Close trip;
Link existing records also stays as a content button.
A read-only space hides the editing controls and states the reason in one line.

Trips can have a cover and map. They enhance place and memory while text carries
the financial meaning. A missing cover or denied location permission leaves the
page usable. Multiple currencies retain original values and expose conversion
basis when showing a total. Maps have a location/list equivalent.
**Owner decision (2026-10-11):** a place keeps its map position. The location
consent says that the place and its position are saved with the record. Place
search, the current place, and the map use Apple Maps. The Location level says
that Apple Maps receives the search text or the map area. In a shared space, it
also says that members see the place. A record refers to its place, not to a
name, so two places with one name stay apart. A name saved without a search
result is a place without a map position. The Analytics Places report shows the
scoped expense on a map with a list equivalent. A refund lowers the total of its
place, and a record left out of reports counts nowhere.

A context is not a second ledger copy. Access, linking, and moving records across
spaces follow the book and record contracts. A shared trip does not expose a
participant's unrelated personal transactions.

## 9. Visual system

### Palette and appearance

**Owner decision (2026-10-13):** this subsection replaces the palette, tint, and
contrast rules of 2026-10-06 and 2026-10-08. The owner accepted the values below on
2026-10-13. The [token source](docs/design/color-tokens.json) stores them, and
`tools/color_tokens.py` writes every copy from it. This subsection and the token
source state the same values; `tools/tests/test_design_md_colors.py` compares them.
To change a value, change the token source and this subsection together.

Use system semantic backgrounds, foregrounds, separators, and native control
states. System appearance is the default; Settings permits Light or Dark. Each
custom color has four values: light, dark, Increase Contrast light (IC light), and
Increase Contrast dark (IC dark). No surface changes with the palette.

**Color layers.** Four layers supply every color:

| Layer | Tokens | Source | Changes with palette |
| --- | --- | --- | --- |
| System | `--bg`, `--label`, `--label2`, `--label3`, `--cap`, `--sep`, `--fill`, `--fill2`, `--seg-thumb` and `--seg-on` (the selected segment), the glass tokens, the lead surfaces | Apple semantic colors; `--label2` and `--cap` have tuned alphas | No |
| Palette | `--tint`, `--on-tint`, `--ink`, `--neutral`, `--track`, `--cv-deep`, `--cv-mid`, `--cv-pale` | The palette and cover tables | Yes |
| Status | `--pos`, `--warn`, `--neg` | The status table | No |
| Identity | `--c-housing` to `--c-health`, `--c-uncat`, `--on-identity`, `--tile-mix` | The category table | No |

Status and identity colors are the same in every palette, so their meaning stays
stable. The roles are:

| Role | Token | Use |
| --- | --- | --- |
| Label | `--label` | Primary text, financial values, and data spans |
| Secondary label | `--label2` | Connective words, captions, secondary row lines, and placeholders |
| Caption | `--cap` | The currency symbol of a hero figure and other small financial text |
| Tertiary label | `--label3` | Disabled controls and decorative text only |
| Tint | `--tint` | Interactive controls and the current period of a trend line (list below) |
| On-tint | `--on-tint` | Text and symbols on a tint fill |
| Ink | `--ink` | Chart marks without a category, a total budget bar, and progress rings |
| Neutral | `--neutral` | Earlier periods of a trend line and other quiet chart marks |
| Track | `--track` | The empty track of a bar, a ring, or a strip |
| Cover | `--cv-deep`, `--cv-mid`, `--cv-pale` | Context covers and artwork |
| Status | `--pos`, `--warn`, `--neg` | Income, warnings, errors, and Over |
| Identity | `--c-*` | Category glyphs, bars, rings, and strip segments |
| On-identity | `--on-identity` | The glyph on a category disc |

**System label colors.** `--label` is black in light appearance and white in dark
appearance. `--label2`, `--cap`, and `--label3` use the Apple base label color
(`#3C3C43` in light, `#EBEBF5` in dark) at the alphas below. The `--label2` and
`--cap` alphas are the smallest values that meet the text floor. The floor applies
on every surface of the mode and on `--fill` and `--fill2` over that surface. On the
Ink lead,
`--lead-ink2` and `--lead-cap` use the dark column. The track is `--ink` at the
track alpha. A category tile mixes the category color into the actual surface at
the tile mix.

| Alpha | Light | Dark | IC light | IC dark |
| --- | --- | --- | --- | --- |
| `--label2` | 0.77 | 0.65 | 0.98 | 0.98 |
| `--cap` | 0.89 | 0.77 | 1.00 | 1.00 |
| `--label3` | 0.30 | 0.30 | 0.30 | 0.30 |
| `--track` (of `--ink`) | 0.08 | 0.14 | 0.08 | 0.14 |
| `--tile-mix` | 0.14 | 0.22 | 0.14 | 0.22 |

`--label3` is only for disabled controls and decorative text, which the text floor
does not cover. A placeholder uses `--label2`. `--sep`, `--fill`, and `--fill2`
keep the Apple values. The separator is `#3C3C43` at 0.29 in light and `#545458`
at 0.65 in dark. The fill is `#787880` at 0.16 and 0.32. The secondary fill is
`#767680` at 0.12 and 0.22.

**Palettes.** Settings offers four muted palettes from one recipe, with a preview
of each. Slate is the default. The owner's reference palettes of 2026-10-13 set
the direction: low chroma, slate and sage hues, off-black and off-white, and even
tonal scales. Character comes from material and light, not from hue. Slate is a
blue slate, Sage a grey-green, Stone a warm grey, and Graphite a monochrome grey
with no hue. **Owner decision (2026-10-14):** the palette names are product
names and stay in English in every interface language. A palette changes only the
palette layer: the tint, a slight hue in
the ink and the neutral, the track, and the cover colors. Earlier palette names
have no alias; an unknown palette id selects Slate.

| Palette | Role | Light | Dark | IC light | IC dark |
| --- | --- | --- | --- | --- | --- |
| Slate (default) | `--tint` | `#3D5E7A` | `#92B6D5` | `#213E56` | `#D4EBFF` |
|  | `--on-tint` | `#FFFFFF` | `#0A1723` | `#FFFFFF` | `#030E19` |
|  | `--ink` | `#1B2025` | `#E8F0F6` | `#0D1217` | `#F3F9FF` |
|  | `--neutral` | `#7A8187` | `#80878D` | `#636A70` | `#989FA6` |
| Sage | `--tint` | `#3C635E` | `#92BBB5` | `#20433E` | `#CFEEEA` |
|  | `--on-tint` | `#FFFFFF` | `#041A18` | `#FFFFFF` | `#00110F` |
|  | `--ink` | `#192120` | `#E7F1EF` | `#0C1312` | `#F1FBF9` |
|  | `--neutral` | `#798281` | `#7F8887` | `#626B6A` | `#97A19F` |
| Stone | `--tint` | `#675849` | `#BFAE9E` | `#46392D` | `#F3E6DB` |
|  | `--on-tint` | `#FFFFFF` | `#1F1307` | `#FFFFFF` | `#160A02` |
|  | `--ink` | `#221F1C` | `#F2EDE9` | `#14110E` | `#FCF7F3` |
|  | `--neutral` | `#837F7C` | `#898581` | `#6C6864` | `#A29D9A` |
| Graphite | `--tint` | `#4D4D4D` | `#B1B1B1` | `#3B3B3B` | `#E8E8E8` |
|  | `--on-tint` | `#FFFFFF` | `#161616` | `#FFFFFF` | `#0D0D0D` |
|  | `--ink` | `#1F1F1F` | `#EEEEEE` | `#121212` | `#F8F8F8` |
|  | `--neutral` | `#808080` | `#868686` | `#696969` | `#9E9E9E` |

Each palette has one tint per mode, and the tint keeps one hue in both appearances.
The tint meets 4.5:1 as text on every surface and fill of its mode, and 7:1 in IC.
The same token therefore serves as text and as fill. There is no separate text
tint and no darkened tint.
The native tab bar draws a light tint lighter than its token value (Graphite
`#4D4D4D` shows as about `#626264` on the selection lens, iOS 27.0). Measure a new
light tint on the selected tab label in the Simulator; it needs 4.5:1 on the lens.

**On-tint rule.** A fill in the tint uses `--on-tint` for its text and symbols.
On-tint is white in light appearance, at 6.6:1 or more on the tint. In dark
appearance it is a dark ink, because white on the dark-appearance tint is about
2.1:1. Every prominent control sets its on-tint color explicitly; the native color
is `ShellTintInk`. Where a system-drawn control draws white on the tint in dark
appearance or in IC, set the on-tint color explicitly.

**Covers.** A cover is a solid artwork block, like a photo, so it uses the same
values in both appearances and in IC. Text on a cover is white and sits only on the
deep color, at 7:1 or more. The mid and pale colors are artwork only and carry no
text. Financial text sits on a surface with reliable contrast, not on artwork.

| Palette | Deep (`--cv-deep`) | Mid (`--cv-mid`) | Pale (`--cv-pale`) |
| --- | --- | --- | --- |
| Slate | `#173044` | `#537693` | `#C8DAEA` |
| Sage | `#163430` | `#537A75` | `#C8DDD9` |
| Stone | `#362B21` | `#7E6E60` | `#DFD6CD` |
| Graphite | `#2E2E2E` | `#717171` | `#D7D7D7` |

**Ink lead.** The Ink lead is a dark sheet (`#131315`) in light appearance; it
remains a proposal. Inside it, `--tint`, `--on-tint`, the status tokens, the
category tokens, and `--on-identity` use their dark values, and their IC dark
values under Increase Contrast. The token tool writes these overrides. The lead
uses `--tint`; it has no separate lead tint. The lead surface does not change with
the palette. **Owner decision (2026-10-14):** when the Ink lead is on, the toolbar
Add uses the dark-appearance tint and on-tint ink too. It sits over the dark sheet.

**Status colors.**

| Status | Token | Light | Dark | IC light | IC dark |
| --- | --- | --- | --- | --- | --- |
| Positive, income | `--pos` | `#057836` | `#64CF80` | `#035D28` | `#7CE695` |
| Warning | `--warn` | `#8E5300` | `#F59E3B` | `#6F4000` | `#FFBB77` |
| Negative, error, Over | `--neg` | `#B71824` | `#FE9088` | `#940015` | `#FEB5AE` |

Each status value meets 4.5:1 as text on every surface of its mode, including the
Ink lead and `#2C2C2E`, and 7:1 in IC. Status text never sits on `--fill` or
`--fill2`. On a fill, such as a chip, only the status glyph uses the status color,
at 3:1 or more. Positive and negative are close under deuteranopia, so each status
keeps its symbol and word everywhere. An income mark keeps its dot, and an over mark
keeps the Over symbol. The Stone tint is near the warning hue, so a warning
never shows without its symbol. An information status and a reached goal are
neutral and keep their symbol and word.

**Category identity set.** This table is the category color set. A person chooses
a category color from this set only (owner decision of 2026-10-05); Veyrandi
offers no free color picker. Uncategorized uses Apple system greys.

| Category | Token | Light | Dark | IC light | IC dark |
| --- | --- | --- | --- | --- | --- |
| Housing | `--c-housing` | `#86323E` | `#D57981` | `#73202E` | `#F19299` |
| Eating out | `--c-eating` | `#8E7002` | `#F0C543` | `#735A00` | `#FED252` |
| Fees | `--c-fees` | `#5E7F57` | `#B3D6AB` | `#486741` | `#C0E3B8` |
| Groceries | `--c-groceries` | `#07858A` | `#72DEE4` | `#076B6F` | `#80ECF1` |
| Transport | `--c-transport` | `#076E8B` | `#68BEDF` | `#015871` | `#7CD1F3` |
| Travel | `--c-travel` | `#0E519A` | `#5B9AEA` | `#004182` | `#7AB4FE` |
| Subscriptions | `--c-subs` | `#60437E` | `#A788CA` | `#4F326C` | `#C0A1E4` |
| Health | `--c-health` | `#733B68` | `#BF80B1` | `#612B57` | `#D999CA` |
| Uncategorized | `--c-uncat` | `#6C6C70` | `#A1A1A6` | `#48484A` | `#BCBCC0` |
| Glyph on a category disc | `--on-identity` | `#FFFFFF` | `#1C1C1E` | `#FFFFFF` | `#000000` |

A category has two color steps. The identity color serves its glyph, bar, ring, and
strip segment. The tile color mixes the identity color into the actual surface at
the tile mix. Tracks stay neutral. Text never uses a category color;
category text uses the label color. When colors are near, the icon and the name
keep the categories apart.

**Design default:** the set has eight category colors, and people can add more
categories. A new category takes the first color in table order that no category of
the space uses. When all eight are in use, it takes the color that the fewest
categories use, first in table order on a tie. The person can change it to any color
of the set. Two categories can share a color, so no screen depends on a color alone.
The icon and the name always show with it, and the rows of a share strip name every
part.

Every category value meets 3:1 on every surface of its mode, on its own tile, and
on the track of every palette. `--on-identity` meets 3:1 on each category color.
In every mode, each category is at an OKLab distance of 0.07 or more from every
status color. It is 0.04 or more from every chromatic palette tint. Category hues
are 25° or more apart. For every pair, Uncategorized included, the smallest OKLab
distance is 0.035 or more. The distance is taken over normal vision and simulated
protanopia, deuteranopia, and tritanopia (Machado 2009). The set reaches 0.038
(Subscriptions and Health).

**Owner decision (2026-10-13), accepted neighbors:** a category may sit near a
status hue or a tint hue. No hue-distance rule applies between a category and a
status color or a tint; the distance and color-blindness gates above stay. This
replaces the hue reasoning of the Fees decision of 2026-10-12. The owner accepted
these neighbors:

| Category | Near | Hue gap |
| --- | --- | --- |
| Housing | Negative | About 10° |
| Fees | Positive | About 10° |
| Transport and Travel | The Slate tint | About 20° and 10° |

These pairs stay readable for three reasons. A status always shows its symbol and
word. A control always has a non-color cue. A category always shows its icon and
name.
Retune a category color in the token source when the rendered screen makes it look
like a control or a selected element.

**Owner decision (2026-10-05, kept on 2026-10-13):** Veyrandi is neutral first.
Content color marks meaning only: category identity, income, errors, and warnings.
Other content uses the label, secondary label, fill, and separator colors and the
neutral chart ink. The ink is near the label color, with a slight palette hue. The
tint marks only these items:

- the one prominent action, such as Add, on its glass background and not on its symbol
- the selected tab item (owner decision of 2026-10-14, below)
- links
- selection, including the today marker of a calendar
- toggles
- focus
- in-content icon buttons
- the space monogram disc
- the current period of a trend line
- context covers and artwork, through the cover colors

The tint does not color other chart marks, row icons, decorative tiles, or emphasis
text. **Owner decision (2026-10-14, tab tint):** the selected tab item uses the
tint. Unselected tab items and toolbar glyphs stay monochrome on system glass, and
the glass tokens stay neutral. A palette change applies at once to the controls, the
selected tab item, the covers and artwork, and the current period of trend lines.

**Non-color cues.** A muted tint is a weak color cue, so every palette keeps these
cues. Interactive text keeps a chevron, an underline for an inline link, or a
button shape. **Owner decision (2026-10-14):** a standalone text action uses a
capsule button shape in every palette. A standalone text action is a text label with
an optional icon, and no chevron, no underline, and no fill of its own. The capsule
is the neutral `--fill` with the label in `--tint`. Under Increase Contrast the
system fill gets darker, so the capsule has no fill and a tint outline instead.
Under Increase Contrast only the label color sits on a fill. Toolbar and
navigation-bar buttons, menu items, rows with a
chevron, buttons in system dialogs, and buttons that already have their own fill
keep their form. The current period of a trend line keeps a heavier stroke and an end
dot. The tint and the neutral differ in OKLCH lightness by 0.12 or more in
every mode. Graphite has no hue, so it depends fully on these cues. Each colored
element also has a text or symbol equivalent.

**Contrast floors and the gate.** The token source stores the floors.
`tools/color_tokens.py --gate` checks the stored values, and
`.agents/skills/ios-html-mockup/scripts/token-matrix.py --gate` checks the tokens
of a rendered page. Both read the floors from the token source, and a finding
fails the check.

| Pair | Floor | IC floor |
| --- | --- | --- |
| Text: `--label`, `--label2`, `--cap`, the lead inks, and `--tint` on each surface and fill of the mode; status text on each surface; `--on-tint` on `--tint`; white on `--cv-deep` | 4.5:1 | 7:1 |
| Large text: only a system-drawn bold label that the app cannot recolor, white on the light-appearance tint | 3:1 | 3:1 |
| Graphics: `--ink`, `--neutral`, and `--c-*` on each surface; `--c-*` on its tile and on `--track`; `--on-identity` on each `--c-*`; a status glyph on `--fill` and `--fill2` | 3:1 | 3:1 |

The pair white on the light-appearance tint has one floor per drawer. The floor is
4.5:1 where the app draws the label (`--on-tint` on `--tint`), and 3:1 only where
the system draws it. The app sets the on-tint color explicitly wherever it can. An
IC value never has
less contrast than its normal value. `--label3` and the
track against its surface are exempt. The gate checks these surfaces: `#FFFFFF`
and `#F2F2F7` in light appearance; `#000000`, `#1C1C1E`, and `#2C2C2E` in dark
appearance; and the Ink lead `#131315`.

**Owner decision (2026-10-04):** Veyrandi's in-app surfaces use no gradients. They have no gradient
element, gradient zone, gradient block, gradient cover, or animated gradient, and
no chart, ring, or control uses a gradient fill. An expressive block gets its
character from the main figure and its chart. Since 2026-10-05, solid palette
colors appear only on context covers and artwork (neutral first, above). A striped
pattern with hard edges, such as the planned-value stripes, is not a gradient.
System materials such as Liquid Glass remain native. This decision replaces the
earlier animated-gradient decision. **Owner decision (2026-10-12):** an alpha mask
that fades system chrome is not a content gradient. It adds no color. Examples are
the scroll edge band and the bottom fade of a scrolling sheet. **Owner decision (2026-10-17):** a transient monochrome mask that adds no color and leaves with its animation is not a gradient or a texture. Examples are the grain of the frost reveal and the leading edge of the ink bleed (section 10).

### Hierarchy, shape, and artwork

**Owner decision (2026-10-08):** Paper remains the default lead surface (`#F2F2F7`
light, `#1C1C1E` dark).

Restrained stickers are the default decorative treatment for an existing sentence
chip or trip cover. Use a small solid tile, a keyline, and a tilt of 6 degrees. The
shadow is 3 pt offset, 6 pt blur, and 28% black in the UI (prototype values). Keep
the flat treatment available. Adapt the keyline to dark
surfaces. Keep the one-chip sentence limit and current category/account/trip
meanings. This does not accept new chip kinds, multiple chips, or Ink surfaces.
Sticker presentation must not become chart ink, text decoration, or repeated
ornament. SF Symbols still own controls; Lucide still owns category/context glyphs.
Since 2026-10-13, stickers keep this treatment with the ink, cover, and category
values of the palette subsection above.

Custom artwork follows the repository's `ios-app-icons` skill. In-app illustrations
use solid flat shapes, readable silhouettes, and sparse color. Their source art
contains no sticker border, tilt, shadow, gradient, texture, or baked lighting.

**Owner direction (2026-10-16):** the selected Norn companion, design 04,
has a narrow exception to the flat illustration rule. Keep the selected face,
hair, hood, braid with white thread, linen tunic, and dark overdress. Soft matte
volume is allowed inside this character and its props. Remove fine ornament,
engraving, and detailed fabric texture. Keep a transparent background with no
external glow or cast shadow. Use a dedicated compact composition at 64 points
and the regular composition at 96 points or larger; show the meaning in adjacent
text. This exception does not change UI surfaces, control icons, charts, or color
tokens, and does not authorize native app integration.

**Owner direction (2026-10-08):** app-icon exploration starts with application
identity and compares distinct concepts before refinement. Launcher artwork is
a separate scope from the flat in-app surface rules above: concept renders can
use purposeful material, depth, lighting, and texture. Production layers separate
intrinsic artwork detail from native Icon Composer effects and the system mask;
avoid applying the same lighting or shadow twice. Preserve monochrome-first
recognition and inspect the supported appearances. A concept palette is an
exploration, not a change to application color tokens. Linepop for illustrations
and Nimble for app icons are fallback directions when the identity brief does not
suggest a better profile. This does not authorize production artwork integration.

**Design defaults:** use a restrained spacing scale of 4, 8, 12, 16, 24, and 32
points as layout inputs. Let native controls determine their metrics. Use continuous
content corners. Let control shape reflect its function. Precise corner radii are
tuned in the actual adaptive layout.

**Owner decision (2026-10-05):** nested corners are concentric. The inner radius of
a nested custom shape is the outer radius minus the inset, with a minimum of 4
points. For example, an outer radius of 28 points at an inset of 7.5 points gives
20.5 points, and the next level gives 13 points. Veyrandi takes insets from its spacing
scale: a 26-point section at an 8-point inset gives 18 points. A capsule inside a
capsule stays a capsule. Use the native concentric shape where it exists. Native
controls keep their own radii.

The main figure and chart have the strongest hierarchy. Supporting values use
aligned labels and figures. Add whitespace around expressive content and compact
rows where comparison benefits from proximity. Permit wrapping and vertical growth.

Use original, context-relevant artwork. Category identity combines icon, name,
and color. Income/expense direction, due/paid status, warnings, and errors retain
text or symbol equivalents. Artwork and palette never determine access or the
calculation result.

## 10. Motion and feedback

Motion is soft and spring-like. It explains cause, selection, changed data, and
navigation continuity. Conventional interactions use native motion. Custom motion
is local, interruptible, and tied to a state transition. Follow
[Apple Motion guidance](https://developer.apple.com/design/human-interface-guidelines/motion).

**Owner decision (2026-10-04):** "soft and spring-like" means a soft spring with no
overshoot for figures, chart marks, layout, and sheets. Only selection indicators
and the goal-reached moment use a small bounce (SwiftUI bounce 0.1). Inspect new custom
effects when their behavior or timing changes; routine edits need no device tuning.

**Design defaults:** the table applies the owner decision on motion.

| Interaction | Standard motion | Reduce Motion equivalent |
| --- | --- | --- |
| Card to detail | Source-linked expansion or native navigation | Native reduced transition or short fade |
| Dashboard reorder | Native list reorder; menu moves settle without overshoot | Immediate position update with clear target |
| Palette change | Local color transition and updated preview | Immediate palette change |
| Cash flow mode | Summary, scope, and controls stay; the old chart fades out and the new one fades in inside the chart frame; the frame height changes without overshoot; no grow from zero and no stagger, except that the Over time columns rise from the baseline on the stagger token after a switch to Over time or a period step (2026-10-11) | Immediate chart replacement or short fade |
| Period/filter change | Title, scope, and marks change together; marks reshape from old to new values without passing through zero, except the Over time columns, which rise from the baseline after a period step (section 5); slow data shows a neutral loading state; the latest input wins | Immediate values and selection update |
| Category selection | Emphasis of the selected part and linked records | Static selection and text explanation |
| Chart scrub | While the finger is down on the Over time or the net worth chart, a 36 pt lens above the axis magnifies the columns around the selected day by 1.35 with a hairline rim; the marks outside do not move and the readout stays the source of truth; the lens appears and leaves on the fast duration (owner decision 2026-10-17: the one exception to stable chart marks) | No lens; selection emphasis and the readout only |
| Budget over the limit | When a save or a Cover flips the main budget from within to over its limit, the over part of the Planning lead bar grows once from the crossing point over the medium duration with an irregular leading edge (the ink bleed); a first view, a sync, an import, or a rate change shows the static bar; the envelope rows update at once (owner decision 2026-10-17) | Immediate final bar |
| Amount update | Only the changed digits of a headline figure roll to the new value; a change from the person's save plays once when the sheet closes; a sync, import, or rate change animates only a visible figure; a sign, currency, unit, or Incomplete change crossfades the whole figure; progress marks move with their figure; no motion on first view, tab return, space change, or show after hidden mode | Immediate final value |
| Hide or show amounts | Hide replaces values and marks at once; show returns the hero, the sentence values, and the tile figures through the frost reveal (a 6 pt blur under a transient monochrome grain that clears over about 0.2 s) while the chart marks and captions fade in over about 0.2 s (owner decision 2026-10-17); a hide stops a running show | Immediate change in both directions |
| Card height | When hiding or showing amounts shortens or lengthens a card, the card animates to its new height over the medium duration on the settle curve, with no overshoot, and the content below moves with it (owner decision 2026-10-15); catalogs and renders show the final state | Immediate height change |
| Space change | The old content leaves at once; the new content appears as one unit | Immediate replacement |
| App lock | The opaque cover appears at once; after authentication the page returns through the frost reveal over about 0.2 s (owner decision 2026-10-17) | Immediate cover and removal |
| Context opening | Continuity between cover/summary and detail | Static cover and native reduced transition |
| Confirmed save | The Saved state draws its checkmark once after success; optional semantic haptic; the new row enters the list after Done | Clear saved state; optional haptic remains |
| Goal reached | Once, when the person's own confirmed funding reaches the target and the goal is on screen as the save surface closes: the ring fills, a checkmark replaces the percentage, the icon scales once; a rate change, sync, import, or later first view shows the static reached state | Static reached state with its date |
| AI package preview | Local highlighting of changed fields; per-change results after Apply | Before/after text and static emphasis |

### Icon motion and interactive feedback

Use modest icon feedback for a selection, a relevant touch action, or a changed
state. Inspect native feedback first; do not add a second press effect to a control
that already supplies it. Frequent actions need restraint. Provide the same action
and visible state through keyboard, pointer, and assistive input where applicable.

Animate a whole Lucide icon with native SwiftUI scale, rotation, position, or
opacity changes. Motion within the icon requires prepared native shapes or
separate layers, or a custom symbol with the required animation annotations.
An ordinary SVG does not gain SF Symbols effects automatically. Choose richer
sequences for a small set of meaningful events, such as a trip, a saved expense,
or an achieved goal. Do not loop category icons as decoration.

Feedback must follow the actual state: show save success only after the save
succeeds. Handle interruption, rapid repeated actions, cancellation, and task exit
without stale or repeated feedback. An animation never blocks a financial action;
canceling the visual effect does not undo a confirmed operation.

With Reduce Motion, show a static final icon and clear state, or use a small fade
when it helps explain the change. Remove nonessential spatial, spring, path, and
3D movement.
Meaning remains available without movement or haptics. Inspect new custom motion
on a representative affected screen; expand to iPad when its layout or input differs.

Present final calculated values to accessibility and actions immediately. A visual
transition does not determine a financial result or delay saving. Errors and
cancellation have clear states without relying on motion or haptics.

### Haptics

**Design defaults:** a haptic follows the result of an action.

| Result | Haptic |
| --- | --- |
| A durable save succeeds | Success |
| Validation blocks Save; the helper message shows and focus moves to the field | Error |
| The person scrubs a chart | Selection |
| Typing, navigation, Add, chips, toggles, day selection, and native controls | Only the native feedback |

A haptic plays once for each result and stays on with Reduce Motion. Meaning never
depends on a haptic.

**Owner decision (2026-10-05):** Settings has one Haptics switch, on by default. It
controls all haptics that Veyrandi adds and plays a sample when the person turns it on.
Native control feedback follows the system setting.

Use no decorative loops; financial text and chart marks remain stable, except under
a held finger on a chart (the scrub lens above).
A processing indicator may loop only while its owning workflow is active. **Owner decision (2026-10-17):** the indicator follows the input kind. A text or voice run shows the monochrome particle marks (the Thinking Orb). A document run (a receipt, a photo, a bank file) shows the scan sweep instead: one hard-edged band in the label color at 12 % that crosses the document in about 1.2 s and repeats while the run is active, and that stands still at 40 % with Reduce Motion. Both come with a readable, localized status and an optional native
Cancel action. Stop scheduled drawing when inactive, offscreen, or backgrounded;
Reduce Motion uses a static representative frame. The indicator does not measure
progress, own work, or delay outcomes. Difference card loading retains its static
placeholders. Development galleries are available only in DEBUG builds. Respect
Reduce Transparency and Increase Contrast with readable surfaces. Exact spring
tuning and timing require real-screen inspection; this baseline does not claim
measured frame rates. The motion tokens below are review values that the
inspection can tune.

### Motion tokens

**Design defaults:** every custom transition reads these tokens and no other
duration or curve. The root mockup holds the same values as `--mo-*` properties. A
native build names them once and tunes them on the device.

| Token | Value | Use |
| --- | --- | --- |
| Fast | 0.12 s | A readout or a content crossfade |
| Short | 0.2 s | A fade, a menu, a show after hidden mode, the app lock cover |
| Medium | 0.35 s | A travel or a frame change |
| Long | 0.45 s | A sheet |
| Reduced | 0.1 s | The one crossfade left when Reduce Motion is on |
| Stagger | 0.018 s per item | The delay between the Over time columns when they rise (section 5) |
| Settle curve | cubic-bezier(0.22, 0.61, 0.36, 1) | Every move without overshoot |
| Select curve | cubic-bezier(0.3, 1.2, 0.5, 1) | A selection indicator only; a peak overshoot of about 1% of the travel (the small bounce above) |
| Menu start scale | 0.92 | The scale a menu grows from |

## 11. iPhone, iPad, accessibility, and localization

| Surface | iPhone | iPad |
| --- | --- | --- |
| Navigation | Five native tabs at compact width; native sidebar at regular width on iOS 27+ | Sidebar, collapsing with available width |
| Dashboard | Primary blocks full width; compact tiles two in a row | Adaptive columns based on content and window width |
| Records | List and native detail navigation | Related list/detail panes when space permits |
| Entry/review | Native sheet or task destination | Native sheet or contained task surface with keyboard support |
| Reports | Progressive detail with a summary of the main figure and its caption | More simultaneous chart and source context |
| Customization | Visible edit controls and optional drag | Same commands, with pointer and keyboard equivalents |

The iPad is an adaptive workspace, not a fixed enlarged phone canvas. Preserve
selection and drafts on resizing, rotation, keyboard appearance, and sidebar
collapse. Large text can reduce the number of dashboard columns.

iPhone Duo uses the same task owners and destination identities across its
displays. Follow the current size class, safe area, and system bar axis; do not
choose a layout by device name or hinge angle. Native bars can become vertical.
Keep localized action names available when their visible representation becomes
a symbol. Preserve unfinished entry, search, review, and hidden amounts while
opening, closing, rotating, or using another app beside Veyrandi. Standard native
containers handle reserved camera and fold regions before custom displacement.
Active Transactions search at regular width uses a native inline title. This
keeps the title clear of the sidebar control at accessibility text sizes.
Entry Cancel, Choose method, and saved Done supply localized titles and system
symbols so the native bar can keep those commands available on either axis.

**Design defaults for iPad:** the thresholds are prototype values until a Simulator
check confirms them.

- Width classes: a window of about 700 pt or more is regular width, and a narrower
  window uses the iPhone layout. The sidebar is visible from about 1100 pt, an overlay
  between 700 and 1100 pt, and absent in compact width.
- Dashboard columns: no fixed count. The number of columns follows the window width.
  A column is at least 380 pt wide (456 pt at xxL), so a 13-inch iPad in landscape
  shows two columns, like an 11-inch iPad. When a column is so narrow that an amount
  wraps, the layout uses fewer columns.
- Dashboard order and tiles: the six compact tiles form one 3 × 2 strip across the
  page. A tile is at least 180 pt wide. The other blocks flow row by row in the
  Customize order, not down each column. At xxL a tile is at least 440 pt wide.
  Tiles then show two across on a 13-inch iPad and one column on an 11-inch iPad.
  xxL is not an accessibility size. This does not change the rule that accessibility
  text sizes use one column.
- Records: Transactions shows a list and a detail pane in regular width,
  and the detail pane opens on the newest record, not empty. Other root screens keep
  one content column that grows to the readable width. Record panes stay for
  Transactions only. **Owner decision (2026-10-15):** at a window width of about
  1100 pt and wider, the account page shows its records on the left. A trailing
  balance-history column on the right sits under the hero. A narrower window keeps
  one column and omits the balance history. The history chart takes its width from
  its column, like every other chart.
- Readable width: a pushed page is one centred column of 720 pt. The Ask AI page is
  640 pt and a record form is 600 pt. A lead sentence stops at 720 pt.
- Sheets: a small sheet is a popover; entry and review use the large or form sheet size.
- Keyboard: the menu bar offers Actions (Add ⌘N, Search ⌘F, Settings ⌘,, Back ⌘[) and
  Go to (the five destinations, ⌘1 to ⌘5). Every command also has a visible route.
  Holding Command shows an overlay of these commands in the same two groups, and a
  command that cannot run now is dimmed.

Accessibility is part of every screen contract:

- Dynamic Type through accessibility sizes; readable titles, wrapped labels,
  growing controls, reachable primary actions.
  **Design default:** a large title or a sheet title wraps between words and never
  inside a word. One word that does not fit shrinks to 0.7. At accessibility sizes,
  a figure that cannot wrap shrinks to fit its line, down to the body size. Cash
  flow facts and ring tile text then take one line each. The root mockup shows the
  sizes AX3 and AX5 as review states.
  **Design defaults at accessibility sizes:** a row puts its trailing figure and its
  action under the text. A sheet navigation bar keeps Cancel and Done on its first
  row and puts the title on a second row. Toolbar and navigation bar items keep
  their size and use the Large Content Viewer. A segmented control becomes a
  vertical list. A docked primary action stays on one line. Chart value callouts
  are about half the body size; axis ticks and the average capsule are left out.
  **Owner decision (2026-10-19):** in a compact-height Transactions window, a
  record may keep its type, exact amount and complete date on one baseline when
  all intrinsic text fits at the selected Dynamic Type size. Otherwise it uses
  the vertical layout. Regular-height windows keep the vertical layout. Preserve
  all components, notes and reading order; do not truncate or scale the text.
- Logical VoiceOver order: title and scope, result, chart summary, detail, actions.
  Focus enters tasks predictably and returns to the initiating control.
- Accessible chart values and relationships, a list/table equivalent, and a map
  equivalent. Drag, custom gestures, and color have usable alternatives.
- Contrast that meets the floors of section 9 in the affected themes, colors, and materials.
  Respect Reduce Motion, Reduce Transparency,
  Increase Contrast, and differentiation without color.
- Keyboard and pointer operation on iPad, visible focus, and standard editing
  behavior. No essential action depends on a touch-only gesture.
- Touch targets are at least 44 by 44 pt, also when the visible mark is smaller. The
  rows of a native menu are the exception: iOS sets their height (section 4,
  Customize).
- A chart that shows a series offers an Audio Graph and a list or table equivalent.
- Voice Control: every control has a visible label or a name that matches it, so a
  person can say what they see.
- Bold Text and Button Shapes: no text or control loses meaning, size, or contrast
  when either is on. An interactive text keeps a shape or an underline then.
- Dynamic Type limit: the 48 pt hero scales with the Large Title style to the largest
  accessibility size. The shrink floor of Number display (section 2) keeps it on one
  line. A figure that still does not fit moves to its own line.
- Localized dates, number separators, currency, plurals, reading direction, and
  calendar conventions. Preserve ISO currency meaning behind localized display.
  **Design default:** the app language sets the text. The region of the Language and
  region setting sets number formats, dates, and the calendar. The currency comes
  from the amount and never from the locale. Layouts allow Russian text up to 30%
  longer than the English text.

**Owner decision (2026-10-13):** contrast has numeric floors and a failing gate. This
replaces the contrast decision of 2026-10-06. Section 9 (Contrast floors and the
gate) is the one place that lists the floors, the pairs, and the surfaces. An
Increase Contrast value never has less contrast than its normal value, and each
custom color has its own Increase Contrast values. `--label3` is only for disabled or
decorative content and is exempt, as is a chart track against its surface. Both gate
commands of section 9 fail the check on a finding. Check normal and one larger text
size for layout changes. Select VoiceOver, contrast settings, input, and motion
checks when those behaviors change. Use the [accessibility skill](.agents/skills/ios-accessibility/SKILL.md)
for the available checks, without an exhaustive combination matrix.
Menu actions have a reachable visible route; custom actions have meaningful labels.

## 12. Setup, spaces, and privacy

First launch selects the primary currency, creates the first account, and records
its opening balance before showing the dashboard. Validate input. The balance field
label names the date that the balance belongs to, for example "Balance on 24 Sep
2026, EUR"; no help line explains it. **Design default:** start in a personal space.
Shared-space creation and joining are accessible after setup. Each setup step has
a docked primary button with the reason when it is off. The create action turns off
at the first tap, so a second tap cannot create a second account. Completion shows
only after the durable save; a failure shows that setup was not saved.

**Owner decision (2026-10-05):** setup stays short and has no feature tour. A What's
New sheet shows after an update with visible changes, starting with the first update
after the first release. It never shows at first launch, over unsaved entry, or over
the app lock.

**Owner decision (2026-10-04):** the currency step shows a fixed Common currencies
group (EUR, GEL, RUB, USD in code order) above the A to Z list. The group is the
same for everyone, depends on no language, region, or location, and preselects nothing.

**Owner decision (2026-10-04):** Settings groups its rows by scope. The current
space owns categories and tags, payees, templates, Trash, and export. The person on
all spaces owns these rows. They are appearance and palette, entry mode, reporting
currency and rate sources, privacy and lock, language and region, notifications,
backup, sync, and connections. Since 2026-10-05, the person on all spaces also owns
haptics. The
person in one space owns the dashboard layout and the default account.
Entry mode is a person-wide preference. The default account is one explicit account
unit for this person in this space; it includes the currency. Selecting it requires
an active unit and account. If it later becomes unavailable, entry asks for a new
choice. Saving either preference preserves the other scopes.

Space membership follows [shared-book authority](docs/features/experience/f-070-shared-books.md).
Show members and permitted actions. Invite previews identify the exact space and
rights. Read-only or revoked access changes the available controls and explains
unresolved edits. Optional collaboration does not expose unrelated personal data.
Role matrices, invitation transport, ownership transfer, and synchronization
mechanisms remain implementation decisions owned by those contracts.

Normal app opening is the default. Settings offers optional protection and
clearly explains its timing and system-authentication fallback. A visible privacy
action hides amounts and sensitive derived facts across the relevant surfaces.
Apply privacy to accessibility values, detail popovers, app previews, widgets,
notifications, and share previews where implemented. A percentile remains
sensitive even if exact money is hidden.

**Owner decision (2026-10-04):** hidden mode also hides direction words and the
sign of a difference, such as "less" or "more". It also hides a chart part that
shows for only one sign, such as a Difference node that shows only when positive.
Typed digits stay visible only in the active amount field while the person types;
the saved result follows hiding.

**Design default:** Hide changes the hidden state in the model, the app snapshot,
widgets, and previews before the screen changes. The table below is the one list of
what hidden mode does to each component; other sections name a component and agree
with it.

| Component | Outcome in hidden mode |
| --- | --- |
| Hero figure and amount text | The currency symbol stays in locale order next to the hidden value; no sign and no color |
| Summary sentence | The hidden variant names the subject and says that amounts are hidden; no amount, sign, direction word, or entity chosen by rank, so no chip (section 4) |
| Overview tiles | The column and ring tracks stay; no figure, share, direction, or category name (section 4) |
| Charts | The tracks stay and the marks hide; the share strip, the income dots, the pace tick, and the words about pace hide; a part that shows for only one sign hides; the Difference and shortfall nodes of Flow show as one neutral node (section 5) |
| Ledger rows and totals | No amount sign and no color (section 6) |
| Status words that reveal a sign: Deficit, Over, the Deficits line, Cover overspend, Cover with a transfer | Hidden |
| Search | Amount matching is off, and a caption says so (section 6) |
| Story page | The cover stays; one sentence says that amounts are hidden; paragraphs with amounts, signs, direction words, or a ranked entity hide (section 7) |
| Ask AI | Amounts are structured values and are masked before they show (section 7) |
| Amount field | Typed digits show only in the active field while the person types; the saved result follows hiding |
| Accessibility values and detail popovers | They say that amounts are hidden and give no value |
| Widgets, previews, and snapshots | Hidden before the snapshot leaves the app (section 16) |
| Inactive scene | An opaque cover shows the app name only (decision of 2026-10-08, below) |
| Motion | Hide replaces values at once; show fades them in (section 10) |

**Owner decision (2026-10-08):** while amounts are hidden and the scene is not
active, an opaque cover shows the app name only. The hidden flag lives in memory
and resets at relaunch. The cover uses the timing of the App lock row in
section 10: it appears at once and fades out over 0.2 s. The first stage
covers only while amounts are hidden. The lock stage widens the trigger.

Follow [display privacy](docs/features/experience/f-077-private-display-lock.md)
and [fact privacy](docs/features/insights/f-149-fact-privacy-controls.md).
Hidden values do not alter stored inputs. Shares have an explicit preview.
Country/profile disclosure and optional remote processing remain controlled
choices; a provider failure does not authorize another recipient.

**Owner decision (2026-10-05):** the first release does not share a day or a trip
as an image. People share records through export.

## 13. State and recovery design

| State | Required presentation and next action |
| --- | --- |
| No transactions | Explain the selected period and offer Add or supported import |
| Missing comparison inputs | Name the missing basis and open its optional setup |
| Unsupported or stale statistics | Show availability/freshness and retain ordinary reports |
| Chart has too little data | Show exact available values; avoid a fabricated trend |
| Loading | Keep the block frame with static placeholders; no figure and no zero stand in for the value; the latest input wins |
| Load error | Name what did not load, keep the last good values with their time, and offer Retry |
| Partial data | Show the exact available values with the word Incomplete and the reason, for example the count of records without a rate; no fabricated total |
| Stale rates | Show the cached rate with its date, for example "cached rate, offline"; a total that uses it carries "≈" (Number display, section 2) |
| Offline | Distinguish usable local data from queued or unavailable operations |
| Syncing | Show a quiet progress state in the space menu or Settings; content stays usable and does not move |
| Waiting to sync | Say that local changes are saved on this device and wait for a connection; no error color |
| Sync paused | Name the reason, such as low power or a closed lock, and offer the action that resumes it |
| Sync conflict | Name the records in conflict, keep both versions until the person chooses, and never apply one silently |
| Permission denied | Explain the affected route and keep alternatives available |
| Capture uncertain or duplicate | Keep a reviewable draft with source and corrections |
| Save/apply failure | Preserve unsaved work and show actual saved/unresolved results |
| Shared access changed | Explain scope and permissions; retain recoverable pending work |
| Hidden or locked data | Safe placeholders, accessible state, deliberate reveal/unlock |
| Empty context | Name the context and offer Add or Link existing records |
| Canceled task | Return to the prior context without falsely reporting success |

## 14. Implementation acceptance flows

These are acceptance scenarios for implemented features, not test results or a
checklist for every edit. Select scenarios affected by the change. Use synthetic
data and the [testing procedure](docs/testing.md) for local check selection.

1. Complete short setup, reach the initial dashboard, and add the first operation.
2. Add, hide, and reorder blocks; relaunch; verify the selected space's arrangement.
3. Switch cash flow modes and periods; inspect underlying records; keep summary
   and scope consistent, including zero, missing, negative, and multi-currency data.
4. Select a different entry default, use another input method, correct a draft,
   and exercise invalid input, permission refusal, cancellation, and failed save.
5. Inspect a trip/event cost, linked records, currency basis, and missing map data.
6. Read an insight, inspect its basis/source, correct an input, and see a valid
   recalculation or an honest unavailable state.
7. Ask AI for changes, inspect/edit/exclude the proposal, cancel once, confirm
   once, and exercise changed inputs, permissions, and partial application failure.
8. Switch personal/shared spaces and membership states; verify data isolation and
   unresolved offline edits.
9. Change palette and theme; exercise large text, contrast/material settings,
   Reduce Motion, VoiceOver, keyboard, and pointer use.
10. Hide sensitive values and enable optional protection; verify detail, spoken
    values, previews, and implemented external surfaces.

Inspect the changed native screen on a representative Simulator. Add iPad,
rotation, or other input checks when the change affects those layouts or actions.
Compare existing snapshots when affected; new baselines are optional when they
add useful regression coverage. Native material, a screenshot, or a build alone
does not prove an interaction. Full acceptance flows belong to broad app changes
and release validation.

## 15. Remaining implementation decisions

Owner design decisions above and the [product baseline](docs/product-decisions.md)
are settled. Use the [domain](docs/domain-model.md), [data](docs/data-model.md) and
[security](docs/architecture/security-and-recovery.md) contracts for implementation.
Source-specific statistical rights/coverage, provider routes, encrypted sync and
remote role enforcement remain evidence gates. Rendering and external surfaces
need bounded specifications and observed accessible interaction before release.

Screen, flow, and unique-element design starts with reference research on the Mobbin
and 60fps MCP servers. Mobbin serves screens and flows, and 60fps serves motion and
interaction. The [skill guide](docs/skills.md#design-reference-research) gives the
procedure. A reference can propose a change; it does not replace an owner decision.
Proposals from the 2026-10-04 research and the 2026-10-05 and 2026-10-06 reference
studies that this document does not record remain proposals until the owner
accepts them. The owner answered both open questions of 2026-10-06. The Overview
difference stays a hero figure (section 2), and story pages enter the product scope
(section 7).

Open decisions that sections above mention in passing:

| Decision | Section | State |
| --- | --- | --- |
| Even-pace basis of a budget | 5 | The domain model defines it before implementation |
| Undo of an approval | 5 | Waits for a domain-model definition |
| Category order for the form chips | 6 | The data model defines none; define it before implementation |
| Default account for a person in one space | 12 | Product decisions and the data model do not define it |
| Ink lead surface | 9 | Proposal; Paper stays the default |
| Sign of a difference at the currency size | 16 | Proposal; section 2 keeps the sign with the digits |

Mockups show these surfaces, but the owner has not accepted them. Each is a proposal,
and a native build needs an owner decision first. The registry in the
[design documentation index](docs/design/index.html) lists every proposal with its
source.

| Proposal | Shown in |
| --- | --- |
| Trip Live Activity, notifications, and the Siri snippet | The widgets and card use cases mockups |
| Purchase decisions (F-260 to F-269) | The root screens mockup |
| Connections: shortcuts and Siri bindings, delivery, recovery (F-220 to F-237) | The root screens mockup, Settings |
| The size of the state word | The Difference card and card use cases mockups; the shipped styles use the system font, semibold, in the Title style on a lead sheet and Title 2 on a card |

Research reports and source media remain in ignored local output. This design
contains no reference-product names, links, or copied marketing material. No
production financial feature is added by documenting the experience.

## 16. Widgets

A widget keeps one block of the app visible on the Home Screen, the Lock Screen, in
StandBy, and in Control Center. It shows the block name, one figure, one caption, and
one chart or list on the system widget background, neutral first. It is not a second
dashboard. It repeats a block of section 4 or section 5 with the same defined
figure, and it opens that block.
The [widget mockup](docs/design/mockups/widgets.html) of 2026-10-07 shows the set in the full-color, tinted, and clear Home Screen looks. It also shows the Lock Screen, Control Center, hidden mode, a stale snapshot, and a
larger text size. The [widgets feature](docs/features/experience/f-084-home-lock-widgets.md)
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
