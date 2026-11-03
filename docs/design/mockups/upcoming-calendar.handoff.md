# Upcoming calendar handoff

## Artifact and sources

[upcoming-calendar.html](upcoming-calendar.html) demonstrates the month sheet,
Planned and Recorded views, and entry routes. Sources are [DESIGN.md](../../../DESIGN.md),
[Upcoming events](../../features/experience/f-065-upcoming-events.md),
[record dates](../../features/records/f-004-dates-and-planned-records.md), and
[the P2 repair design](../../../openspec/changes/fix-mockup-audit-p2/design.md).
The calendar owns this month composition. The root-screen mockup owns root
navigation; this artifact does not prove that integration.

## Recorded entry

Recorded opens Add a record. Planned retains Add subscription. The record draft
captures the selected calendar date and Personal space. This bounded expense
demo uses Everyday in EUR and Uncategorized; account, type, and category pickers
are not implemented here. The amount and name are editable. Invalid or empty
amounts and empty names cannot save.

Save adds one synthetic row to the in-memory Recorded list before showing Saved.
Done returns to the list with the updated day and month totals. Close on a changed
draft asks for Discard; Keep editing retains the inputs. Reload restores the
original fixture. This is not durable storage or a native financial command.
The subscription save example remains separate from this record repair.

The checked example uses 9 September 2026, Personal, EUR, and an expense of
`12.34`. The independent expected month sum is `1378.22 + 12.34 = 1390.56`.
Planned rows do not change. Existing number-based presentation fixtures are not
evidence of production money arithmetic.

## Components and decisions

The week-start review control offers Monday and Sunday. Monday is the demo
default, not a global product rule; see [product decisions](../../product-decisions.md).
It rotates weekday columns and month placement without changing financial dates,
the selected day, or the datasets. The `weekStart` hash field keeps this review
choice. Native settings remain owned by the calendar preference contract.

Native implementation should use one sheet with a navigation title, a decimal
amount field, a name field, scoped date/account/category rows, a save action, and
a discard confirmation. Use native SwiftUI controls on the project deployment
target; no new API availability requirement is introduced. Existing SF Symbols,
Geist, and Lucide notices remain in the HTML. This repair adds no assets.

## Subscription draft

The subscription sheet keeps one draft across repeat selection, trial toggles,
service selection, appearance changes, and discard/keep
editing. Amount, custom service name, and Note inputs update that draft. Selecting
a different service changes its identity; unrelated amount, cycle, trial, and
note stay. A candidate supplies amount and category only for the first selection
of a new draft. An explicit review preset or a new draft loads its example.
The drawn decimal pad is a visual reference; direct text input is functional.
The date, account, currency, and reminder pickers remain visual examples; the search works since 2026-10-11 (see below).
The Saved subscription state shows the retained draft but does not create durable
subscriptions. This bounded repair does not implement subscription scheduling.

## Evidence and limits

`python3 -m unittest tools.tests.test_upcoming_mockup_audit_p2 -v` observed two
expected failures: Add subscription opened where Add a record was required.
After the repair, both generated-content and event tests passed. A further
boundary test observed a missing future-date label, then passed after the row
label and displayed date range were corrected. The three record tests pass. They cover
selected date and space, invalid input, save/list totals, unchanged planned data,
the separate subscription route, discard/keep editing, and a record on 30 September
that says Dated after today and extends the displayed range to that date.

Two subscription tests first failed because repeat/back reset the trial and lost
the typed custom name. Both pass after the repair. A further regression observed
that a clean form's Close action discarded newly typed input. An action-time dirty
check now protects Close and the backdrop; explicit Discard and Saved Done remain
direct. All six tests pass.
The week-start regression then observed a missing preference control. After the
repair, all seven tests pass. The added check covers Monday/Sunday order, the
placement of 1 September, unchanged selected-day labels and financial data, hash
round-trip, and rejection of an unsupported preference value.
They cover repeat/back/save, service replacement, appearance changes, invalid
amount recovery, and discard/keep editing. Test-local CSSOM values let the font-fit
pass run in the existing VM; they do not establish actual size or layout.

The tests use the existing Node VM runtime. Browser navigation was denied with
a no-workaround rule. No browser render, clipping check, VoiceOver speech,
keyboard layout, iPad layout, or native persistence check was run. The month
stepper remains a static example. Full financial entry and subscription behavior
require their own native implementation and acceptance.

## Native validation plan

The first proposed native TDD slice is the public expense-save boundary: a valid
EUR `12.34` record reaches the selected day and space once; a failed save keeps
the draft and adds no record. Use Swift Testing for the exact command result and
XCTest for input, discard, and return navigation. Add a relaunch check for durable
storage, then inspect normal and larger text on iPhone and iPad. All native checks
are proposed and unrun. This mockup repair does not authorize native integration.

The picker-preset regression observed `12.99` instead of the first Electricity
candidate amount `50.50`. Picker presets now start without a selected service.
The first candidate applies its amount and category; a later candidate keeps the
edited amount, category, note, cycle, and trial. Review-panel and hash entry are
covered. The current focused suite has 9 passing tests.

## Subscription setup and costs (2026-10-11)

### Sources

The owner request asked for subscription setup screens and a subscription cost visualization from reference screenshots of a subscription tracker: an add sheet with import tiles and a popular-services grid, a found-subscriptions review sheet with a check per row, a subscription detail card, a searchable list with status chips, and a yearly cost chart. The mockup adapts their structure to [DESIGN.md](../../../DESIGN.md) §5 (neutral-first charts, ink on neutral tracks, planned stripes, a neutral selection band) and §6 (one sheet with a navigation stack, a count on the confirm button, nothing preselected). It keeps none of their gradient glows, tinted cards, or brand-colored charts. Import tiles and the status list are not drawn; the picker search and the found review cover discovery.

### States

- **Subscription detail.** A `renews` row in Planned, a `subs` record in Recorded that matches a subscription, or a cost-card row opens one sheet: the mark disc, the name, Monthly, a neutral Active status chip; Amount, Next charge (for example "Thu 22 Oct · in 28 days", counted from Thursday 24 September), Paid this year, Remind me; then Category, Saves to, Pays from. Saves to comes before Pays from, as in the form, because the accounts depend on the space. Edit and each editable row open the existing form prefilled with that subscription; the title and the dialog name change to Edit subscription, and Saved offers Done only. Paid this year is a figure, not an action. Close and the backdrop close the sheet. Day tiles still only select the day. The review panel opens Netflix (merchant) and Internet (no merchant); the detail has no address key, as pushed sheets have none.
- **Found review (`add=found`).** The picker's Found in your records group ends with Review all (N). The review lists each candidate with a `role="checkbox"` row (nothing preselected), the mark, the name, the amount or the range of a variable price, "N similar charges · last D Sep", and a Monthly chip. The dock names the count: "Add 1 subscription", "Add 2 subscriptions", and a disabled "Add subscriptions" at 0. Not a subscription hides a series for the session (also in the picker); "1 dismissed · Show" restores all hidden series. Add shows the plural Saved ("2 subscriptions saved") with each October next charge. Added series leave the candidate lists for the session.
- **Picker search.** The Service or merchant field filters the popular services and the candidates by case-insensitive substring. Input patches only `#pick-results`, so the field keeps focus and caret. With a query, Review all hides. No match shows "No match." and "Add “query” as a custom subscription", which opens the custom form with the typed name.
- **Cost card (Planned only).** "Subscriptions in September" after the lead sheet and before the day list: the month total, the yearly rate, a share strip of one ink segment per subscription (alternate opacities, 2 pt gaps, on the neutral track), ranked rows (mark, name, "Monthly · on the Nth", an ink share track with the percent, the amount), and a 12-month forecast, October 2026 to September 2027. Each column is a button labeled like "October 2026, planned 82.85 euros" and draws hard-edged 135 degree stripes on its track because the values are planned. A selection shows a neutral band and the readout (month, amount, charge count); a second tap clears it. The readout at rest shows the 12-month sum and 84 charges. Selection patches only the chart, so the list keeps its scroll position.

### Expected data (independently checked)

- Month total of the September renewals: 24.90 + 12.00 + 12.99 + 6.99 + 2.99 + 12.99 + 9.99 = **82.85**. Yearly rate: 82.85 × 12 = **994.20**. All fixture subscriptions are monthly, so each forecast month is 82.85; equal columns are the honest result. The scale is zero-based with €100 at the top of the track.
- Rank and shares (of 82.85, rounded): Internet 30%, YouTube Premium 16%, Netflix 16% (ties by charge day), Mobile plan 14%, Spotify 12%, Duolingo 8%, iCloud+ 4%.
- Paid this year = charges × amount, one monthly charge from the start month through September when the charge day is on or before 24 September, else through August: Internet 9 × 24.90 = 224.10, Mobile plan 9 × 12.00 = 108.00, YouTube Premium 7 × 12.99 = 90.93 (from March), Duolingo 4 × 6.99 = 27.96 (from June), iCloud+ 9 × 2.99 = 26.91, Netflix 9 × 12.99 = 116.91, Spotify 7 × 9.99 = 69.93 (from February, the 28th). The fixture stores them as exact decimal strings; the cost card sums integer cents.
- Candidates: the last charge of each series is the September record (Internet 24.90 on 2 Sep, Mobile plan 12.00 on 7 Sep, Electricity 50.50 on 14 Sep). The earlier charges (2, 3, and 4) are synthetic history before September and are not in the fixture. Electricity keeps the €38–55 range.

### Simulated outcomes and known limits

- The found save and the edit save are simulated. `PLANNED` is the September fixture and does not change; the October renewals appear only in the Saved copy. Dismissed and added series, and the forecast selection, reset on reload.
- Fixture conflict, not resolved here: Internet and Mobile plan are both planned renewals in `PLANNED` and found candidates in `CANDIDATES`. A native discovery must exclude series that are already subscriptions; the mockup keeps both to show three candidates.
- The share strip uses ink at alternate opacities, not the category share strip of DESIGN.md §5, because all seven series are in one category (Subscriptions) and brand colors would break the neutral-first chart rule.
- The Active status is a static chip; pause and cancel are not designed. The forecast does not model yearly or quarterly cycles, price changes, trials, or cancellations.

### Evidence

- TDD: `python3 -m unittest tools.tests.test_upcoming_mockup_subscriptions` first observed 6 expected failures of 7 (no detail, no cost card, no `SUBS`, no found step, no search region); the exact-total check passed. After the implementation, `python3 -m unittest tools.tests.test_upcoming_mockup_subscriptions tools.tests.test_upcoming_mockup_audit_p2 -v` passes 16 of 16.
- Browser (desktop pane, `file:` URL, light and dark, L and xxL): the cost card, the forecast selection with the striped columns, the detail sheet, the found review, and the no-match search render with no console errors, no missing symbols, and no horizontal overflow in the 440 pt screen; the search field kept focus and caret after input.

### Unrun checks

VoiceOver speech and focus order, keyboard-only use, iPad layout, Reduce Motion, and any native SwiftUI or persistence check were not run. The template tests check generated markup and events, not layout. A native build needs its own Swift Testing slice for the cents totals and the next-charge phrase, and XCTest for the review selection and the edit flow.

## Cost card chart audit (2026-10-11)

Owner request: audit the share strip and the 12-month forecast and improve their colors and look. Findings and changes:

- Share strip: the segments alternated ink and grey with no legend, which read as two groups that do not exist. Each segment now takes the color of its row mark (the merchant disc of the owner decision 2026-10-07, else the category color), in rank order with 2 pt gaps and rounded ends, so the rows are its legend (DESIGN.md §5). The per-row share tracks repeated the strip; the rows now carry the share as text (`Monthly · on the 2nd · 30%`). Extending the merchant color from the disc to the strip needs owner acceptance.
- Forecast: the 12-month total showed twice, `Striped: planned` was jargon, the 3-of-6 black stripes vibrated, single-letter months repeated (J J, M M, A A), and the plot had no scale. The header now holds the title and the total once; the caption says `Oct 2026 to Sep 2027 · planned · 84 charges`; the readout says `The same every month: €82.85` at rest and the month, amount, and planned charge count on selection. Columns are 16 pt on full-height neutral tracks with a faint ink base, thin 135 degree ink stripes, and a 2 pt solid ink cap at the value. Dashed gridlines with €100, €50, and €0 labels give the scale. Month labels have three letters, and January shows 2027. The selection stays a neutral band.
- Checked: `python3 -m unittest tools.tests.test_upcoming_mockup_subscriptions tools.tests.test_upcoming_mockup_audit_p2`; browser renders in light and dark at L with a selected month. Unrun: xxL render of the new gridline labels, VoiceOver.

## Radial subscription plan (2026-10-11)

Owner request: replace the plan chart with radial charts like the reference (a radar of months with a glass card that names the month, the total, and a merchant), and show the spending by month and by type of subscription. DESIGN.md §5 records the owner decision.

- Fixture: two yearly renewals outside September (Antivirus €39.99 on 3 Dec 2026, Domain name €14.00 on 18 Feb 2027) are in `YEARLY`. They have no September occurrence, so the rows, the strip, and the September total do not change. The plan is €1,048.19 (€994.20 + €39.99 + €14.00), 86 charges, 9 subscriptions; the average month is €87.35 (rounded from €87.349...).
- By month: 12 spokes from October at 12 o'clock, a smooth closed Catmull-Rom curve, rings at €50, €100, and €150. December (€122.84) and February (€96.85) push out of the €82.85 run rate. The readout says `Average a month`, €87.35, `Next 12 months`, and `Largest in December: €122.84`.
- By subscription: one spoke per subscription with a neutral mark as the label (the merchant logo in the label color, else the first letter), largest first, straight edges, rings at €100, €200, and €300. The readout names the largest (`Largest`, €298.80, `Internet · Monthly · 12 charges`, `29% of the 12-month total`). All fixture subscriptions share one category, so "type" here is the subscription itself; a category spoke set would have one spoke.
- Selection: a spoke label is a button with `aria-pressed` and a full label (`December 2026, planned 122.84 euros, 8 charges`). It draws a thin ink guide, enlarges its point, and dims the other points. The readout above the plot (`aria-live="polite"`) switches to `Planned amount`, €122.84, `December 2026 · 8 charges`, and `Largest charge: Antivirus, €39.99`. A second tap or a view change clears it. The view control and the selection patch only the chart.
- Native mapping: Swift Charts has no polar mark; draw the plot with `Canvas` or `Path` in a square frame, with the spoke labels as `Button`s in an overlay and `.accessibilityChartDescriptor` for the series. The readout reuses the Over time header view.
- Checked: `python3 -m unittest discover -s tools/tests -p 'test_upcoming*.py'`; browser renders in light and dark at L with December, February, and YouTube Premium selected. Owner feedback: the purple discs and the floating glass card stood out from the other mockups, so the plot now uses neutral marks, ink selection, and the Over time readout; rechecked in light at L with Netflix selected. Unrun: xxL render of the labels and the card, VoiceOver order around the ring, touch hit areas on a device.

## Subscription review and cost views (2026-10-11)

Sources: the owner request to implement the calendar mockup, following the root review page, the cost views, DESIGN.md (owner decision 2026-10-11, subscription review and cost views), and the OpenSpec change `define-subscription-tracking`.

- Entry: two rows under the radial plan in the cost card: `Subscription review · 5 to review` and `Cost views`. Each opens a sheet (`data-rv-open`); Close or Escape returns focus to the row. The review panel has a `Subscription review` control (Closed, Review, Cost views).
- Fixture: Netflix announces 13.99 from 22 Nov 2026 (`RISES`), and Antivirus renews on 3 Nov instead of 3 Dec, so both fall inside the 60-day window. `priceOn` prices each monthly charge by its month. Each subscription stores `kind` and `used` (the last confirmed use). The plan is now €1,059.19 (994.20 + 39.99 + 14.00 + 11 x 1.00); November is the largest month, €123.84. September (the cards, the strip, the rows) does not change.
- Review sheet: €206.69 for 15 charges in the next 60 days; Needs a decision (Antivirus renewal, decide by 2 Nov; Netflix price rise of 8%, decide by 21 Nov); Checked against records (all six September slots up to today have possible matching records; this does not confirm payment); Still using these? (Netflix and Duolingo have no answer); Could save after `Not really`; Overlaps (YouTube Premium and Netflix are both video); Charges in the next 60 days; Paid from (Everyday, 9 subscriptions, €87.35 a month at current prices).
- Cost views sheet: the renewal calendar, the charge stream (a tint triangle at the Netflix price change), months by type in ink strengths with the rows as legend, October 2026 to September 2027 planned (€1,059.19) against the incomplete October 2025 to September 2026 recorded subtotal (€664.74; three months unavailable and September in progress), the share of September spending (€88.27 of €1,378.22, 6%), a month or 12-month switch for the rows, and a what-if with switches that writes nothing.
- The detail sheet shows the stored Type.
- Simulated: the usage answers, the what-if, and the switch are session state and reset on reload.
- Checked: `python3 -m unittest discover -s tools/tests -p 'test_upcoming*.py'` (the new `test_upcoming_mockup_tracking.py`, 7 tests, and the cost card test with the new plan numbers). Browser (DOM checks, hidden pane) at L and xxL in both sheets: no horizontal overflow and no console errors; dark appearance resolves the cards to #2C2C2E and the ink to the dark ink. Unrun: screenshots, VoiceOver order, and Russian (this artifact is English only).

## Candidate check repair (2026-10-12)

The check now follows the subscription tracking rule in product-decisions.md.
Recorded fixture rows explicitly carry identity, acceptance, space, currency and
expense kind. Active links to any plan are supplied in `RV_LINKS`; this companion
has no link-writing UI. The check excludes linked, unaccepted, foreign-currency,
other-space and nonexpense records, matches counterparty or payee within 3 days,
and uses a candidate at most once. New session records carry the same fields.

The UI says Matching record found or lists possible records and dates. It never
says Paid or Charged from a match. The footer makes the unconfirmed state explicit.
The six cross-artifact F04 regressions first failed and now pass; the calendar
suites pass all 23 tests. Fixtures remain separate from the root ledger. Native
actual-link review, VoiceOver speech and durable saves remain unrun.

## Twelve-month comparison repair (2026-10-12)

The cost comparison follows the subscription forecast contract. Both horizons
contain twelve consecutive months: October 2026 through September 2027 planned,
and October 2025 through September 2026 recorded. Historical monthly expense
snapshots are separate from current subscription terms. September reads accepted
subscription expenses through 24 September. October to December 2025 have no
fixture history and remain unavailable, not zero.

The visible legend and chart label state both date ranges, the €1,059.19 plan,
the €664.74 recorded subtotal, missing coverage, and the partial current month.
The chart leaves gaps for unavailable months. It shows no difference or percentage
while history is incomplete. The new three-test regression first failed and now
passes, including changed current terms, new records, and unavailable versus zero
history. All 26 calendar tests pass. Browser geometry at L and xxL in light and
dark confirms the comparison has no horizontal overflow or script errors. The
separate F10 caption spacing defect remains for its own repair.

These are synthetic historical snapshots. Native query coverage, screen-reader
speech, and device chart rendering remain unrun.

## Cost-caption spacing repair (2026-10-12)

The cost cards use a scoped caption rule so the general sheet footer margin
cannot pull chart captions over the preceding content. Renewal calendar, charge
stream, and historical comparison captions now have an 8 pt gap, no extra inline
padding, and the card's 12 pt bottom inset. The general form footer is unchanged.

A Chrome geometry regression first observed a −14 pt gap in all four L/xxL and
light/dark cases, then passed for all three captions in each case. All 27 calendar
tests pass. The L light and xxL dark comparison screenshots were inspected: the
legend and caption wrap without overlap or clipping. These screenshots are local
review evidence under `.local-output/f10/`. Native Dynamic Type and VoiceOver
remain unrun.

## Design audit P2 (2026-10-12)

Source: the 2026-10-12 design audit and `openspec/changes/fix-mockup-design-audit-p2/`.

- T1 Text tokens: `--label2` and `--lead-ink2` use the iOS secondary label
  (`rgba(60,60,67,.60)` light, `rgba(235,235,245,.60)` dark) in every artifact.
  Financial captions and the hero currency use the caption token (`--cap` /
  `--lead-cap`: `rgba(60,60,67,.80)` light, `rgba(235,235,245,.60)` dark).
  Connective words in a summary sentence stay in the secondary label.
  Calendar: the lead caption and hero currency used the secondary label (3.30:1).
  Superseded on 2026-10-13: the alphas are now the D2 values of the color system
  rebuild (see the section of that date).
- T2 Fees color: olive, light `#6A7B27` and dark `#BCD155` (owner decision
  2026-10-12, DESIGN.md §9). The earlier teal was 5 to 7 degrees of hue from the
  default tint of that time. Superseded on 2026-10-13: the category values come
  from `docs/design/color-tokens.json`.
- C1 Tint text (2026-10-12, removed on 2026-10-13): the dark palettes had a
  separate lighter text step for tint-colored text. The color system rebuild
  removes it: each palette has one tint per mode that passes 4.5:1 as text, and
  tint-colored text reads `var(--tint)`. Native: one tint color asset serves text
  and fills.
- C2 Planned ring (2026-10-12): a planned row draws the root `.g.ring`: a 40 pt
  circle with a solid 1.5 pt ring of the category color and a 22 pt glyph in the
  40 pt mark column. A merchant logo (22 pt, label color) sits in the same ring,
  so logo rows align with the other rows (text at 54 pt). A neutral item (the
  repayment) uses `--neutral`, not the label color. Before, the ring was 30 pt
  with an 18 pt glyph, and logo rows started 10 pt to the left.
- C3 Recorded tile (2026-10-12): a recorded row draws the root `.g.tile`: 40 pt,
  radius 13, the identity color mixed into the page surface (14 % light, 22 %
  dark) behind a 22 pt glyph in the identity color. A merchant record shows its
  logo on the category tile. A neutral record (Uncategorized) uses the label color
  on the fill. Before, the row showed a bare 22 pt glyph on no tile.
- C4 Month grid (2026-10-12): the grid follows the root `.cal` and the root note
  "Calendar tiles". Tiles are 56 pt (68 at xxL), the disc is 30 pt (34 at xxL)
  in the item color through `--cc` (a merchant keeps its brand color), and the
  weekday header uses `--label2`. In Planned, a day before today with no item is
  a dimmed, disabled tile with the spoken state "past day". A tile is a toggle
  button: the selected day has `aria-pressed="true"`, not `aria-selected`, which
  a button does not support. Native: use a toggle trait (`.isSelected`) on the
  day button.
- C5 Targets and motion (2026-10-12): segmented buttons, links, and the small
  content buttons get a 44 pt hit area from a transparent centered box (at least
  44 x 44); the visible metrics follow visual-system.md: segmented track 32 pt
  with radius 16 (the Planned / Recorded control was 36 / 18), content button
  34.33 pt with radius 17.17. The found-review rows add 2 pt below Not a
  subscription so its hit area stays inside the group. Transitions read the root
  `--mo-*` tokens on `:root` (press `--mo-dur-fast`, fades and the toggle
  `--mo-dur-short`, `--mo-ease`), and Reduce Motion removes transition durations.
  Native: standard controls give the hit area; keep the 32 pt track.
- C6 English and Russian (owner decision 2026-10-12): the calendar reads the
  shared `lang` key (`en`, `ru`) in `readHash`, `writeHash`, and the `hashchange`
  listener, and the review panel has a Language control. English source text is
  the key: `tr()` reads `RU`, `msg()` reads `[en, ru]` templates, and `count()`
  uses `Intl.PluralRules('ru-RU')` (one, few, many) with a no-break space after
  the number. Month and weekday names come from `Intl` ru-RU (`сентябрь`,
  `сент.`, `чт, 24 сент.`, `четверг, 24 сентября`, weekday headers `пн`…`вс`).
  Money in Russian is `1 249,85 €` (ru-RU separators, no-break space, currency
  after the digits; the hero puts the currency after the digits). Percentages
  are `30 %`. Names that the person typed, merchant names, and account names stay
  as typed. The week-start key works in both languages. The `.app` element
  carries `lang`. A long Russian title at xxL moves the period stepper to its own
  line. The index passes `lang` to the calendar, and the key table lists it.
  Native: use the String Catalog with plural variations and locale formatters.

## 2026-10-12 taste audit, Overview and shared rows

Source: the taste review of 2026-10-12 (MA-3 and MA-18) and the change
`fix-mockup-taste-audit` (task 2).

- A planned row uses the secondary line of the root mockup: "{Category} · Planned,
  not paid", or "{Category} · Renews" for a renewal, and "{Category} · Handled"
  before today. The lowercase kind words are removed. The ring marks a planned
  item, so the line has no symbol.
  Superseded on 2026-10-15 (owner decision 13): see the section "2026-10-15 planned
  rows".
- The command is "Add a record" in the add bar, the sheet title, and the sheet
  name, as in the root mockup and the difference card.

Unrun checks: browser rendering of the changed rows and the sheet title.

## 2026-10-12 taste audit, Planning sheet shell

Source: the taste review of 2026-10-12 (MA-17). A sheet starts at y = 62, the
large sheet of the visual system, with 38 pt top corners and the grouped
background: `--lead` here and `--sheet` in the root mockup have the same Paper
values; they differ only under the Ink lead proposal, which the owner did not
accept. The root mockup opens its month grid with the same shell. Unrun:
a browser render of the calendar sheets after the move from 54 to 62.

## Device chrome audit (2026-10-13)

Sources: Apple iPhone 18 Pro Max technical specifications, the iOS 27.0 Simulator,
a native SwiftUI probe in the ignored `.local-output/ios27-chrome-probe/`, and
`openspec/changes/fix-mockup-device-chrome-ios27/`. The body (471 x 987 pt), the
screen (440 x 956 pt), and the 62 pt screen corners were correct and did not change.

- Camera Control: the frame now draws the flush strip on the right side at
  623.4 pt from the body top, 103.2 pt high, as the visual system lists it.
  Checked: `HardwareControlTests`. Unrun: a comparison with a device photo.
- Status bar: the time is SF 19 Semibold (was 17) centered at x = 90.5 with its
  baseline at 39.3. The signal (22.33 x 15), Wi-Fi (20.67 x 15.33), and battery
  (32.33 x 15) glyphs run from x = 302 to 394 with 8 pt gaps (were 19 x 12,
  17 x 12, and 27 x 13, ending at x = 402). Source: an iOS 27.0 Simulator
  screenshot of Settings. Checked: `StatusBarTests` in headless Chrome.
- Scroll edge: the band behind the toolbar now ends hard at y = 116 with a
  0.33 pt hairline at 10 % ink (`--edge-line`), and it has no fade. It was a
  150 pt band with a soft alpha fade (the iOS 26 style). Source: the iOS 27.0
  native probe (a SwiftUI `List` under a large title, scrolled). The band keeps
  the page or lead color of the mockup. Checked: `ScrollEdgeTests` and a
  headless Chrome screenshot of the scrolled Overview.
- Glass: the light rim is 20 % black (was 10 %) and the light shadow is
  `0 4px 14px` at 5 % (was `0 8px 24px` at 8 %). The dark fill and rim already
  matched the probe (gray levels of 255: the bar is 32 on black and the rim about 90) and did not change.
  Source: the iOS 27.0 native probe and the Files tab bar. Checked: `GlassTests`.
- Review follow-up: the tint buttons keep their earlier shadow through
  `--lift-shadow`; only `.glass` uses the iOS 27 shadow.

## Liquid Glass review (2026-10-13)

Sources: the visual system reference (glass states, effects, native reference), the native
probe (`tools/native-chrome-probe.sh`, iOS 27.0 Simulator, iPhone 18 Pro Max), and
`openspec/changes/add-mockup-glass-review/`.

- Glass states: the shared key `glass` (`regular`, `clear`, `tinted`, `reduced`,
  `contrast`) and the Glass control in the review panel change only the glass tokens.
  `reduced` is Reduce Transparency (opaque, no blur). `contrast` is Increase Contrast for the
  glass only, from the probe; it does not show the text and control color changes. Clear
  and Tinted are estimates. Native: system glass follows the device settings; no app code
  selects a state.
- Press feedback: a pressed glass control scales to 0.96 and brightens; with Reduce Motion
  it only brightens. Native: the system button styles give this.
- Checked: `test_mockup_glass_review.py` and the press rules. Unrun: Safari and Firefox
  rendering and real device glass.

## Color system rebuild (2026-10-13)

Sources: `openspec/changes/archive/2026-10-15-rebuild-color-system/` (design D1 to D10, task 8) and `docs/design/color-tokens.json`, the single token source.

- Token source: the hand token block and the five old palettes (Harbor, Lagoon, Verdant, Twilight, Copper) are removed. `tools/color_tokens.py --write --target docs/design/mockups/upcoming-calendar.html` writes the color tokens between the `color-tokens:begin css` markers (light, dark, and the Increase Contrast values in `@media (prefers-contrast: more)`) and the `COLOR_TOKENS` object between the `color-tokens:begin js` markers. Do not edit those regions by hand; `--check` reports drift.
- Palettes: Slate (default), Sage, Stone, and Graphite. `PALS` and the review panel come from `COLOR_TOKENS` in the token source order. An unknown or removed `pal` (for example `pal=harbor`) selects Slate and the address is written back as `pal=slate`.
- Removed tokens: `--tint-text`, `--tint-lead` (use `--tint`), `--deep` (the subscription cover uses `--cv-deep` with white text), the hand `--lead-pos`, `--lead-warn`, `--lead-neg`, and `--lead-mix` (use `--pos`, `--warn`, and `--tile-mix`), and `--tile-ink` (the day number uses `--label2`: 4.71:1 on the light tile and 5.99:1 on the dark tile; it was 2.78:1 in light).
- Ink lead: the calendar has no `lead` key, so the `.app.ink` rules were not reachable. They are removed, and the generated block has no Ink-lead rules. The lead sheet keeps `--lead` (`#F2F2F7` light, `#1C1C1E` dark); `--lead-ink`, `--lead-ink2`, `--lead-ink3`, `--lead-cap`, `--lead-fill`, and `--lead-track` are aliases of `--label`, `--label2`, `--label3`, `--cap`, `--fill`, and `--track`.
- Identity glyphs: a category glyph on its disc (month tiles, candidate marks, sticker chips) uses `--on-identity`: white in light, `#1C1C1E` in dark, black in Increase Contrast dark. A merchant logo keeps its white mark on the brand color.
- Non-color cues (D9): a text-only link (Not a subscription, Show) has an underline. Review all keeps its chevron; the other tint-colored text sits in a button shape. The forecast line already keeps the heavier dashed stroke and the end dot.
- Kept literal colors: merchant brand colors (`BRANDS`), shadows, the glass emulation tokens and their glass states, the edge line, `--lead` surfaces, the grouped cell surfaces (`#FFF` and `#2C2C2E`), the month tile (`#E4E4E9` and `#2A2A2D`) and the disc rim, the system keyboard, the toggle knob and the selected segment, the sticker rims, the Dynamic Island, and the review chrome outside the app layer.
- Checked: `test_mockup_design_audit_p2_calendar.py` (15 tests, with the new `ColorTokenSourceTests`, `TintTests`, and `NonColorCueTests`), the `test_upcoming_*.py` modules (27 tests), `token-matrix.py --gate` (0 failures), and `color_tokens.py --check` (exit 0). Headless Chrome render: the Planned view in Slate and Graphite, light and dark; Increase Contrast light and dark (the IC media block forced on in a copy); Add subscription found (underlined links) and pick in dark Graphite; Recorded at xxL. Observed: category glyphs are dark on the dark-appearance discs, logos stay white, and the Today pill uses the tint with its on-tint ink.
- Unrun: real `prefers-contrast` emulation in DevTools, Reduce Transparency with the new tokens (the glass tokens did not change), the tinted month tiles (26 % of the item color) against `--label2`, Safari, and native rendering.

## Design audit of 2026-10-14 (WC-03 to WC-30)

Change: [fix-design-audit-widgets-calendar](../../../openspec/changes/archive/2026-10-15-fix-design-audit-widgets-calendar/proposal.md). Each subsection names its findings. The tests are in `tools/tests/test_calendar_audit_oct14.py`; they read generated content and labels, not layout.

### Charge stream marks (WC-03)

The charge stream drew each charge as an SVG circle inside a `preserveAspectRatio="none"` box, so the dot stretched into a flat ellipse. The span bars and the month lines stay in the stretched box (lines and rectangles only). The charge dots (5 pt; 7 pt for a yearly charge) and the price-change triangle are plain boxes at a percent position, so they keep their shape at any width. Check: `test_calendar_audit_oct14.py` (1 test: no circle or path in a stretched svg; one dot per charge, 12 for a monthly subscription and one for a yearly one; one triangle). Render: `wc03-after.png`. The root mockup has the same defect in its copy (PC-13); that file belongs to another lane.

### Twelve-month comparison (WC-04)

The "Compared with the last 12 months" section drew the full planned line above a partial recorded line, so the gap read as a saving, and its axis said "Month 1" and "Month 12". While the recorded history is incomplete (the fixture holds eight months and a partial September), the section now shows the incomplete status line and two figures with their date ranges: "Planned €1,059.19, Oct 2026 to Sep 2027" and "Recorded subtotal €664.74, Oct 2025 to Sep 2026", with the note that missing history is not zero. The two lines draw only when all 12 months are recorded (the section is then a line chart with the legend ranges and no month numbers). This replaces the chart of the 2026-10-12 repair for the incomplete state; its coverage and unavailable-month rules stay. The spoken label of the figure group carries the same text.

Checks: `test_upcoming_comparison_f08.py` (4 tests: the incomplete state has no chart and both figures with ranges, a complete history draws both lines with 11 segments each, the recorded subtotal rules) and `test_upcoming_mockup_tracking.py` (7 tests). Render: `wc04-after.png`.

### Planned view order (WC-05)

The cost card put the share strip, seven ranked rows, the 12-month heading, and the radial plan (about 1,500 pt) between the grid and the day list. The card is now a summary: "Subscriptions in September" with the month total, "7 subscriptions · all monthly", and the two link rows (Subscription review, Cost views). The radial plan ("Planned cost", with its By month and By subscription tabs and the readout) and the September share strip with its ranked rows ("Subscriptions in September", with the month total) moved into the Cost views sheet, after the 12-month hero. The ranked rows there are plain rows; a subscription still opens its detail from its renewal row in the day list. The page now reaches the day list after one short card. Moved tests: the card test asserts the summary and the two links; the radial and ranked-row assertions run on the sheet (`test_upcoming_mockup_subscriptions.py`), the 44 pt probe visits the radial tabs in the sheet, and the Russian plural test opens the sheet for the one-charge readout.

Checks: `test_upcoming_*.py` (28 tests), `test_mockup_design_audit_p2_calendar.py` (the two moved checks, run alone: passed). Render: `wc05-after.png` (the Planned page scrolled to the card: the card is about 220 pt and the first day group follows) and `wc05-sheet.png` (the plan at the top of the sheet).

### Day counts and the Today pill (WC-12)

The "+1" count sat at the bottom left of a day tile, beside the day number, and the Today pill (the number on the tint) covered it; the count was 10 pt. The count is now a small badge on the upper right of the disc (11 pt, 13 pt at larger text) on an opaque surface, so the day number and the pill at the bottom never touch it. The Today pill is more compact (4 pt of horizontal padding, 3 pt from the corner). The count stays in the accessible label of the tile. Check: `test_calendar_audit_oct14.py` (1 test for the sizes; layout is not measured by the template harness). Render: `wc12-after.png` (Recorded, xxL, light) and `wc12-dark.png` (dark): no count touches a number or the pill.

### Recorded list position (WC-30)

The Recorded view opened its list at "Tue 1 Sep" while 24 Sep was the selected day. The list now scrolls to the selected day group when the Recorded view renders (the same offset as a tap on a grid day), and the first group and the Planned page open on their own top. The selection rule is unchanged: a grid day selects it and scrolls the list; list scroll does not change the selection. Check: `test_calendar_audit_oct14.py` (1 test with a stubbed scroll: the scroll target for day 24, none for day 1, none for Planned). The template tests of the other calendar modules stub `scrollTo`; no position is asserted there. The native check must confirm that the toolbar title appears when the lead has scrolled away.

### Percents (owner decision 3), radial plot, and By type (WC-23, WC-24)

- Percents (owner decision 2026-10-14): every share is computed with the largest remainder, so the shown values add up. The calendar has full views only (the cost sheets), so shares show two decimals and add up to 100.00: the September ranked rows (30.05%, 15.68%, 15.68%, 14.48%, 12.06%, 8.44%, 3.61%), the By type legend, and the radial readout ("28.21% of the 12-month total"). Single ratios show two decimals too: the share of the month (6.40%, with the exact "€88.27 of €1,378.22" under it) and a price rise (7.70%). The spoken label of the share strip carries the same values. A compact surface would pass `places = 0` to `shares()`; the page card no longer holds a percent (WC-05). Russian shows "6,40 %" with a no-break space; the platform formatter and a U+202F test belong to the native check (DM-13).
- Radial plot (WC-23): the spoke labels are 44 by 44 pt targets (they were 32 pt) and the tick text is 11 pt, 14 pt at larger text. The claim that "Largest in November" picks one of 11 equal months is declined: November (123.84) is the unique maximum (February is 97.85, the other months 82.85 to 83.85). The readout would need a tie rule only if two months were equal.
- By type (WC-24): the chart and its legend show the four largest types and Other (it was eight ink levels). Other holds Learning, Cloud storage, Software, and the Other type (173.75).

Checks: `test_calendar_audit_oct14.py` (4 tests: two-decimal shares equal to an independent Decimal largest remainder and adding up to 100.00, the spoken strip label, the share of the month and its exact detail, the radial readout, the Russian format, the 44 pt and 11 pt CSS, five legend rows and at most five ink levels). The expectations of `test_upcoming_mockup_subscriptions.py`, `test_upcoming_mockup_tracking.py`, and `test_upcoming_comparison_f08.py` moved to the new values. Renders: `wc24-after.png`, `wc23-after.png`.

### Add subscription, record entry, and review (WC-09, WC-21, WC-22, WC-25)

- Suggestions (WC-09): the picker suggested services that the space already tracks (Spotify, Netflix, YouTube, Duolingo, iCloud as tiles; Mobile plan and Internet as "Found in your records"). A tile of a tracked service now says "Added" and opens that subscription instead of a new draft. The candidates are services that are not tracked: Cloud backup (4.99, the 7th), Parking (24.90, the 2nd), and Electricity (variable price). The found-review and saved steps use them. A candidate name stays as typed in Russian.
- Entry shape (WC-21): the record sheet now has the shape of the subscription form (Amount first, DESIGN.md section 6): the amount at the top with the currency as a control, the name in caption style under it, then the grouped rows Date, Saves to, Pays from, and Category. The "Amount · EUR" and "Name" rows are gone. The labels and events stay (`Amount in EUR`, `Record name`, `data-record-field`).
- Titles (WC-22): a pushed page of the Add stack has its own title: "Repeats" and "Found in your records". The sheet root, the form, and the saved step keep "Add subscription" (or "Edit subscription"). The "Repeats" group no longer repeats its title as a header.
- Review (WC-25): the "Checked against records" section states "Matching records found" once and lists a subscription only when it has no match (waiting, several, different amount, missing). The "What if" empty text reads "Choose subscriptions to leave out and see the plan without them." The remaining repeats of a subscription in the review are by purpose (decision, usage question, overlap, and one row per planned charge); Netflix is one row fewer than before.

Checks: `test_calendar_audit_oct14.py` (4 tests for these findings). Moved expectations: `test_upcoming_mockup_audit_p2.py` and `test_upcoming_mockup_subscriptions.py` start their flows from candidates and Custom instead of a tracked brand; `test_upcoming_mockup_tracking.py` expects no match rows; the record tests use the form-fit stub (`fitAmount` runs on the amount field now). Renders: `wc09-after.png`, `wc21-after.png`, `wc22-after.png`. Open for the owner: whether a tracked tile should open its subscription (drawn) or be inert.

### Hidden mode (WC-26)

DESIGN.md section 12 hides amounts and the facts derived from them on every surface that shows them, so the calendar has a hidden mode now. The address key is `hidden=1` (the review panel has a Privacy control; the widgets mockup uses the same key). In hidden mode:

- Every amount is "€••••" ("•••• €" in Russian), the symbol stays beside the dots, and the hero and the spoken values say "Amounts are hidden". This covers the lead, the day groups, the tiles' labels, the cost card, both sheets, the detail, the candidates, and the Save labels.
- Shares are "••%" (a share is a derived fact). Counts, dates, names, and the day grid stay.
- Marks that encode a magnitude are not drawn: the share strip, the radial plan and its readout (the tabs and the section names stay, with one line "Amounts are hidden"), the By type columns, the comparison lines, the what-if bars, the bold month tile, and the large charge dots. The charge stream shows dates only and stays.
- Typed digits stay visible in the active amount field; a prefilled amount in the subscription form shows as dots; the saved result follows hiding.

Checks: `test_calendar_audit_oct14.py` (1 test: the key round-trips; no money text and no spoken amount or percent in the Planned and Recorded pages, the cost sheet, the review, the detail, the picker, and the found review; the cost sheet says "Amounts are hidden" and has no readout). The scan was checked against the shown state, where it finds amounts. Renders: `wc26-planned.png`, `wc26-costs.png`. Hand-off: `docs/design/README.md` and `docs/design/mockups/README.md` should list `hidden` as an own key of the calendar. The cover that DESIGN.md section 12 asks for while the scene is inactive is a system behavior and is not drawn.

### Estimates and copy (owner decisions 4 and 7, 2026-10-14)

- Estimates (decision 4): the yearly cost of a charge ("≈ €155.88 a year" in the form help and on the saved step) and the monthly average of a what-if saving ("Save €465.68 in 12 months, ≈ €38.81 a month") carry "≈", and no sentence says "about" or "estimated". Planned amounts are exact figures of the plan, not estimates. Hidden mode shows no mark. The calendar holds no converted amount and no summary sentence, so the word "Estimate" and decision 5 do not apply.
- Copy (decision 7): the English strings have no em dash, no "!", and no emoji (the render audit reports none on the states drawn in this change); the Russian strings keep their dash. Names that a person typed stay as typed.
- Open (not in the audit findings): the currency control of the amount block (`.cur`) is smaller than 44 pt in the subscription form and in the record sheet; the shared block needs a hit area that the clipped field cannot give with a pseudo element. The name field is 44 pt high now.

Checks: `test_calendar_audit_oct14.py` (1 test for the sign, the missing word, and hidden mode). Render: `wc21-after.png`.

## Design audit repair: partly fixed findings (2026-10-15)

- **Currency control of the amount block.** The control (`.amt-entry .field .cur`, 34 x 36 pt) has a 44 pt hit region: an `::after` that reaches 10.5 pt to the left and 6 pt above and 2 pt below, so it overlaps neither the amount input nor the service link. The visual size is unchanged (no fill, no border). The field no longer clips (`overflow: hidden` was removed; the input clips its own text), because a clipped field could not hold the region. The root mockup's record sheet control (`.rec-cur`, 56 x 52 pt) was already above 44 pt. The Chrome render audit no longer reports `small-target` for the control in the form (EN, RU xxL, dark). Unrun: a real finger, native `Menu`.

## Color follow-up decisions (2026-10-14)

Sources: `openspec/changes/archive/2026-10-15-rebuild-color-system/design.md` D11 and task 10.2.

- Price change (D11.1): the charge stream of Cost views draws the Netflix price change in the chart ink (`--ink`), not the tint. The mark is an `arrow.up` symbol (`arrow.down` for a decrease) and the new price as text (€13.99 from 22 Nov), on a second line of the row under the bar. The row label adds "price changes to €13.99 on 22 Nov"; the key reads "an arrow is a price change, with the new price".
- Standalone text actions (D11.2): none in this artifact, so it has no `.act-shape` rule. The links Not a subscription and Show are underlined, Review all has a chevron, Add "q" is the only row in its own rounded container, Yes, I use it, Not really, and Add another have a `--fill2` capsule, Retry and Keep editing are in an alert dialog, and the Add bar is glass. `.spacebtn`, `.btn-mini`, `.tb.add`, and `.btnf` rules have no emitter.
- Toolbar Add on the Ink lead (D11.3): not applicable; the calendar has no Ink lead.
- Token regeneration: the Increase Contrast `--fill` values changed in the generator on 2026-10-14; `color_tokens.py --write` updated the generated region.
- Checks: `test_mockup_color_followups.py` (`CalendarPriceChangeTests` red, then green; the calendar guard in `StandaloneTextActionTests` finds no unshaped text action in 9 states), the `test_upcoming_*.py` modules and `test_mockup_design_audit_p2_calendar.py`, `color_tokens.py --check` (exit 0), and `token-matrix.py --gate` (0 failures). Headless Chrome screenshots of Cost views, light and dark, Slate and Graphite.
- Unrun: real `prefers-contrast` emulation, Safari, and native rendering.

## Design audit round 2: hidden mode (R2S-04, R2S-05, 2026-10-15)

Sources: `plans/design-audit-2026-10-15.md` (report R2S), DESIGN.md section 12.

- **Spoken values (R2S-04).** A day tile with items speaks "Amounts are hidden" in place of the day total ("Tuesday 1 September, 1 planned, Amounts are hidden"; RU «Суммы скрыты»). Every masked amount drawn as text (a day total, a row amount, the Handled and Still to come figures, the Recorded largest-day figure when shown) is a `role="img"` span named "Amounts are hidden" (`m()`), so VoiceOver reads one phrase, not the dots. The accessible name of a planned row uses the same phrase in place of its amount. Native: `.accessibilityLabel` on the masked `Text`, with the shared hidden phrase.
- **Largest day (R2S-05).** Recorded in hidden mode does not show the Largest day fact: it names the day with the biggest total, a rank derived from amounts, and section 12 hides facts derived from amounts. The fact "Days with records 20 of 24" stays (a count). With amounts shown, the fact is unchanged.
- Checks: `CalendarHiddenModeTests` in `tools/tests/test_mockup_design_audit_r2_system.py` (red, then green): tile and row labels in Planned and Recorded, EN and RU, with no dots in a label and no masked text without the phrase; the Recorded lead in hidden mode. Unrun: VoiceOver, and the sheets in hidden mode (the 2026-10-14 section covers them).

## 2026-10-15 planned rows

Source: the owner decision 13 of 2026-10-15 (DESIGN.md section 5), which replaces the
row line of the taste decision of 2026-10-12.

- The day list of the Planned view has one caption above it, "Planned payments are
  not paid yet" (RU "Запланированные платежи ещё не оплачены"), below the cost card
  and above the first day group. The Recorded view has no caption.
- A planned row shows the category only. A renewal keeps "{Category} · Renews", and
  a row before today keeps "{Category} · Handled". The accessible name of a planned
  row (`aria-label`) is "{name}, {category}, planned, not paid, {amount}", and in RU
  "{name}, {category}, запланировано, не оплачено, {amount}".

Unrun checks: browser rendering of the caption and VoiceOver.

## Shared motion tokens — 2026-10-18

The calendar mirrors the complete root motion-token set. It now includes the scan cycle and linear curve tokens added for document processing in the root mockup. The calendar does not use these two values; its transitions, content and commands stay unchanged. The existing token-equality regression verifies the shared values. The token-equality test passed. Normal and xxL before/after PNG files are identical, with no script errors or render-audit findings; both after images were inspected. The isolated correction source passed the full repository check: 3131 Python tests, 2760 Swift tests and 94.05 percent production coverage against the 94.02 floor.

## Simplicity standard caption sweep (2026-11-03)

Source: the simplicity standard of DESIGN.md section 1 and the section 5 direct-label rule (owner decisions, 2026-11-03). The subscription review sheet matches the root mockup: the renewal calendar, the charge stream, the comparison, and the share of the month have no key sentence; the comparison keeps its series labels with their values and its partial-history caption. The Could save, Overlaps, and Paid from footers and the Possible matches rule are removed; the Could save header keeps the yearly amount. The what-if headline is empty until a subscription is left out. The Russian copy goes with them. Unrun: native rendering and VoiceOver output.

## Cost sheet after the calibrated design review (2026-11-03)

Source: the `design-reviewer` calibration run of 2026-11-03 and `docs/design/chart-recipes.md`. The cost sheet matches the root mockup: "Leave out of the plan" is the visible toggle header and the reassurance footer is removed; the readout at rest has no second "Next 12 months" line and the Planned cost caption keeps only the counts; the month tiles round to whole euros half-even, the same value that the bold rule reads; the toggle header is a section header with a heading role; the planned comparison series uses chart ink; a large charge is EUR 20.00 or more and a bold month is above the average at whole-euro precision. Unrun: native rendering and VoiceOver output.
