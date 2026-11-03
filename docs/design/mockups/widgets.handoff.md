# Widget handoff

## Artifact and sources

[widgets.html](widgets.html) is an offline design mockup with synthetic data.
This handoff covers the P1 privacy repairs in
[fix-widget-privacy-p1](../../../openspec/changes/fix-widget-privacy-p1/proposal.md).
[DESIGN.md](../../../DESIGN.md) sections 12 and 16,
[F-077](../../features/experience/f-077-private-display-lock.md), and
[F-084](../../features/experience/f-084-home-lock-widgets.md) own the display rules.
The development-workflow specification owns exact examples and honest evidence.

## Components and state

The proposed native components are WidgetKit widget families, system controls,
and SwiftUI views with semantic accessibility values. CSS material and the drawn
device are estimates. The app minimum remains iOS 26; iOS 27 is the design reference.

The review controls select hidden mode and permission to show financial data on
Lock Screen surfaces. Hidden mode overrides that permission. The intended generic
output contains only safe dates, day counts, and occurrence counts. Home Screen
output has its own ordinary visible mode. Changes affect only the mockup in memory.
There is no device authentication, snapshot export, durable save, or provider call.

The original-currency example is GEL 2350.00, with EUR 822.50 at the fixture rate
of EUR 0.35 per GEL. The account type remains visible when its values are hidden.
The fixture date is 24 September 2026, with six days left in September. Safe time
progress is distinct from financial spending progress.

## Decisions and evidence

The existing colors, fonts, icon licenses, and proposed treatments stay as recorded
in the HTML credits and DESIGN.md. No new asset or dependency is added.
[Evidence](../../../openspec/changes/fix-widget-privacy-p1/evidence.md) records each
observed red and green test, integration check, and remaining limitation.

The repaired templates mask account subtitles, omit spending status from generic
Lock Screen content, and apply the same permission decision to day and night
StandBy. The three regressions in
`tools/tests/test_widget_mockup_privacy.py` cover these generated-content boundaries.

The tests execute the artifact's JavaScript and inspect generated content and
accessible labels. This does not measure layout or establish screen-reader output.
Browser file navigation was denied in this chat; no alternate route was used.
Browser rendering, normal and larger text, light and dark appearance, actual
VoiceOver output, and native Lock Screen or StandBy behavior remain unrun.

## Proposed native validation

| Scenario | Native check | Status |
| --- | --- | --- |
| Hide an original and reporting-currency balance | Swift Testing at the widget snapshot boundary; inspect spoken labels | Proposed, unrun |
| Hide financial pace but retain safe dates and counts | Snapshot output test and VoiceOver inspection | Proposed, unrun |
| Deny or revoke Lock Screen permission in day and night StandBy | Snapshot output test and device privacy check | Proposed, unrun |
| Permit amounts, then enable hidden mode | Verify hidden mode wins before an output snapshot leaves the app | Proposed, unrun |
| System privacy settings differ from app permission | Check WidgetKit redaction on supported OS versions and verify the consent text | Proposed, unrun |

The first proposed native TDD slice is the widget snapshot boundary: given the
synthetic original and converted balance with hidden mode enabled, output contains
neither amount nor a financial cue. Test an authorized implementation specification
before adding native behavior. Production TDD is not applicable to this HTML repair;
its generated-content boundary has separate observed regression tests.

## P2 context repair

Small widgets retain Personal and the period or as-of date in normal and larger
text configurations. Stale output adds Updated 08:12 without replacing the period.
The generated-content regression covers visible and hidden states and the shared
medium caption. Generic Lock Screen and StandBy still omit private names.
See [P2 evidence](../../../openspec/changes/fix-mockup-audit-p2/evidence.md).
Normal and larger-text rendering, wrapping, and VoiceOver remain unrun. The next
native check must inspect both space and period with the stale caption visible.

## P2 accessible freshness repair

Each financial widget's accessible label includes Updated 08:12 when its visible
caption shows that timestamp. Hidden labels retain the space and an explicit safe
period, with amounts and financial status omitted. Authorized day and night
StandBy use the same labels; generic StandBy keeps its private output.
The focused regression failed on the missing Cash flow timestamp, then passed
for all 14 widget layouts, fresh and stale states, hidden mode, and StandBy
permission combinations. The context and privacy suites passed all five tests.
These checks inspect generated labels. VoiceOver speech remains unrun.

## P2 list count repair

Upcoming medium starts with 3 of 6 items and keeps the total for all six. Account
and other list captions also state shown and total counts. Category counts refer
to the displayed groups, including Other. Height fitting updates the visible count
and the accessible label. A new fit restores rows before checking their bounds,
so more space restores the count without duplicate or stale announcements.
Hidden labels retain safe counts without amounts or financial status.

Both focused regressions failed before the repair. The context and privacy suites
then passed all seven tests. The fit test supplies controlled CSSOM bounds to
exercise shrinking, zero visible rows, restoration, and repeat fitting. These are
policy checks, not rendered geometry or VoiceOver evidence. The native and browser
checks listed above remain unrun.

## System surfaces (2026-10-07)

Three boards carry the system surfaces of the [card use cases](card-use-cases.html)
catalog with the widget fixture: a trip Live Activity, notifications, and the
Siri and App Intents snippet. The Live Activity shows the mid-trip state (day 3
of 7) of the same trip; its spent figure is the one literal that is not in the
fixture and is named in the script. The compact island content (day count or
spent figure) and the Live Activity itself stay proposals.

| Surface | Native candidate | First check |
| --- | --- | --- |
| Live Activity (trip) | ActivityKit ActivityConfiguration: Lock Screen view and the Dynamic Island regions (minimal; compact leading and trailing; expanded leading, center, trailing, bottom); the cover tile in the palette deep color; the figure masked without the Lock Screen permission and in hidden mode | The banner and the expanded island stay within 160 pt at the default size and drop the track at larger sizes; without the permission the figure is masked and "Day 3 of 7" stays; VoiceOver reads the name, the day count, then the figure or "amounts hidden" |
| Notification | UNNotificationContent with localized title and body; the generic body by default; the amount and the account only with the Settings permission; hidden mode replaces the amount before delivery and drops status words | With the permission off no amount and no name reach the system; in hidden mode the body is "From Everyday. Amounts are hidden."; no app-name line and no custom glyph |
| Siri and App Intents snippet | AppIntents result with a snippet view: one sentence with one decorative chip, or a hero at 34 with a caption; the whole snippet opens the app | Hidden mode shows the masked figure with the one caption "Amounts are hidden"; the count snippet keeps the count; the chip has no route and VoiceOver reads its text |

## Audit fixes (2026-10-11)

The weekly totals of the Cash flow widget were stale against the root ledger. The fixture now holds the sums of the recorded expense of the Monday weeks of September 2026 (the ledger runs through 24 Sep): 1 to 6 Sep 826.65 (was 802.10), 7 to 13 Sep 185.62 (was 231.40), 14 to 20 Sep 227.98 (was 214.62), and 21 to 27 Sep 137.97 so far (was 130.10). The four weeks add up to the 1,378.22 Expense of the caption. Income stays 3,200.00 in the first week and 210.00 in the third.

DESIGN.md section 16 asks for the same defined figure as the app block. The widget still summarizes by week, so its legend reads Weekly expense totals, its accessible label says weekly totals of recorded expense, and the catalog text says that these are not the Over time chart of the app, which draws one column per day. DESIGN.md section 16 still says that Medium adds Income and Expense with Over time. The owner decides whether the widget draws daily columns or the section names weekly totals. Until then this mockup keeps the weekly presentation and labels it.

Checks that ran: the root ledger of 23 records (1 to 24 Sep) was read through the root mockup script and each negative amount was summed per Monday week with decimal arithmetic in Python; the result equals the four values above and the hub GAL_FIXTURE.weeks, which already held them. Category totals (Housing 752.50, Groceries 243.10, Eating out 168.40, Transport 96.22, Health 48.03, Subscriptions 43.47, Fees 26.50), Income 3,410.00, and Expense 1,378.22 also equal the widget fixture. `test_widget_mockup_context.py` now repeats the weekly sums with decimal arithmetic and compares them with the widget fixture, and it checks the legend and the accessible label. Rendered capsule heights and VoiceOver speech remain unrun.

Not changed here: the Budget widget fixture (spent 372.00, Eating out 128.90, Transport 0.00) differs from the root ledger (Budget spent 507.72, Eating out 168.40, Transport 96.22). It needs its own change.

## Generic Live Activity privacy (2026-10-12)

DESIGN.md sections 12 and 16 own the output boundary. The Lock Screen banner and
every Dynamic Island region now use the same permission projection for the trip
name in visible text and accessible labels. Without names-and-amounts permission,
or while amounts are hidden, the title is Trip. Day 3 of 7 stays; amounts and the
spending mark remain concealed. Revoking permission immediately projects generic
content in this session. This does not accept the Live Activity proposal.

The new `test_widget_mockup_live_privacy_f07.py` first failed on the banner name
with permission off, then passed all permission/hidden combinations and a
permit/revoke/permit sequence for the banner and three island regions. Native
ActivityKit cache replacement, app lock, VoiceOver speech and device output remain
unrun. The first native slice should test this projection before Activity content
is submitted, including cached content after permission revocation.

## Tinted income markers (design audit P1, 2026-10-12)

Source: DESIGN.md §16: the tinted look keeps the income marker, and color marks
meaning only.

- `.look-tinted .w .cols .ev` drew every marker slot in white at 70 %, which also
  matched the empty slots (`.ev.none`) at equal specificity. The medium and large
  Cash flow widgets showed an income dot in all five weeks; only weeks 1 and 3
  have income. An explicit `.look-tinted .w .cols .ev.none{background:transparent}`
  now keeps empty slots empty. The Color and Clear looks were already correct.
- The visible markers now match the accessible label ("income in weeks one and
  three").

Evidence: `TintedWidgetIncomeMarkerTests` in
`tools/tests/test_mockup_design_audit_p1.py` (Chrome, all three looks) and
`openspec/changes/fix-mockup-design-audit-p1/evidence/f06.md`. Native WidgetKit
rendering modes (`.accented`, `.vibrant`) are unrun.

## Readable Control Center Add glyph (design audit P1, 2026-10-12)

Source: DESIGN.md §9 (the tint marks interactive controls where it stays
readable; each control needs a readable symbol) and the system Control Center,
whose platter stays dark in both appearances.

- `.ctl .sym` drew the Add glyph in `--tint`. On the light-appearance platter
  (about `rgb(99, 110, 132)`), the light tint of that time measured 1.13:1 (each
  2026-10-13 light tint measures about 1.1:1), so the glyph was
  not visible. Inactive control glyphs now use white in both appearances, as the
  system draws them (5.13:1 on that platter).
- Native: a `ControlWidgetButton` with an SF Symbol; the system owns the platter
  and the tint of an active state.

Evidence: `ControlCenterGlyphTests` in `tools/tests/test_mockup_design_audit_p1.py`
and `openspec/changes/fix-mockup-design-audit-p1/evidence/f07.md`. Native Control
Center rendering is unrun.

## Design audit P2 (2026-10-12)

Source: the 2026-10-12 design audit and `openspec/changes/fix-mockup-design-audit-p2/`.

- T1 Text tokens: `--label2` and `--lead-ink2` use the iOS secondary label
  (`rgba(60,60,67,.60)` light, `rgba(235,235,245,.60)` dark) in every artifact.
  Financial captions and the hero currency use the caption token (`--cap` /
  `--lead-cap`: `rgba(60,60,67,.80)` light, `rgba(235,235,245,.60)` dark).
  Connective words in a summary sentence stay in the secondary label.
  Widgets: adds `--lead-cap` for parity; widget captions already used `--cap`.
  Superseded on 2026-10-13: the alphas are the D2 values of the color system
  rebuild, and the unused lead tokens are removed (see the section of that date).
- T2 Fees color: olive, light `#6A7B27` and dark `#BCD155` (owner decision
  2026-10-12, DESIGN.md §9). The earlier teal was 5 to 7 degrees of hue from the
  default tint of that time. Superseded on 2026-10-13: the category values come
  from `docs/design/color-tokens.json`.
- W1 Tint text (removed on 2026-10-13): the dark palettes had a separate text
  step. The color system rebuild gives each palette one tint per mode that
  passes 4.5:1 as text, so the step is removed. No widget text uses the tint: the
  tint marks only the current period of the trend line and the Add control
  (DESIGN.md §16), and the Control Center glyph is white. Native: one tint color
  asset serves text and fills.
- W2 Row counts at size L: the "N of M" count was a second caption line and took
  the space of one 34 pt row. Upcoming medium showed 2 of 6 items, Accounts medium
  2 of 4 accounts, and Cash flow large dropped Other. The count now closes the
  caption line (`Next 14 days · Personal · 3 of 6 items`) and shows only while
  rows are left out (DESIGN.md §16: a list that does not show every item states
  the count). Large Cash flow uses 2 pt tighter gaps around the figures, chart,
  and strip so that the three categories and Other fit. At size L, light and
  dark: Upcoming medium 3 of 6, Accounts medium 3 of 4, Cash flow large 4 rows.
  The accessible label keeps one count, such as "3 of 6 items shown", also when
  every row shows. A count that appears at xxL can wrap the caption, so the fit
  runs once more. Stale captions are longer: Accounts medium then shows 2 of 4
  and states it.
- W3 Stale small Budget: the stale caption wrapped to three lines and the flexible
  bar shrank to 0 pt (fresh: 8 pt). DESIGN.md §16 drops the small bar only at
  larger text. The bar is now `flex:none`. Small widgets show the stale time as
  the clock symbol with the time (`⟳ 08:12`), as the rectangular Lock Screen
  widget does; the word Updated stays for VoiceOver in a visually hidden span and
  in the widget label. The small Budget caption keeps two lines in the Color,
  Tinted, and Clear looks in both appearances, and the status line stays inside.
  The symbol and its time never break apart. Native: `Text(date, style: .time)`
  with the symbol in one caption string; the accessibility label keeps the word.
- W4 Lock Screen accessories: the inline, circular, and rectangular widgets had
  no role and no label, so VoiceOver would read fragments such as "6d" or "1".
  Each accessory is now one element (`role="img"`) with the full string, and its
  drawn parts are `aria-hidden`. The strings use the same permission projection
  as the drawing. Generic or hidden: "Budget, September, 6 days left",
  "Upcoming, 1 planned this week", "Upcoming: 1 planned this week; next on
  Saturday 26 September". Permitted and visible: "Budget, €28.00 remaining in
  September, 6 days left", "Budget, September: €28.00 left, 6 days left, ahead of
  pace", "Upcoming: Weekly groceries, Saturday 26 September, €45.00; next: Music
  streaming, Monday 28 September". Rectangular strings add "; Updated 08:12" when
  stale. Native: one `accessibilityElement(children: .ignore)` with an
  `accessibilityLabel` per accessory family view.
- W5 Trip figure: the day count used SF 22 semibold in the secondary label
  ("In 9 days"). It is now the hero figure of DESIGN.md §16: Geist Bold with
  tabular digits, 34 on small and 36 on medium, and the unit "days to start" at
  0.58 in the caption color after the digits, as in the card catalog days hero.
  The figure scales as one unit to fit (small 33, medium 32 at size L). The hero
  fit now measures the content width inside the 16 pt margins; before, a small
  widget compared against the full 170 pt and a long figure could pass its
  margin (at xxL the small heroes now scale to 37). The tinted look accents the
  unit like the currency. Hidden mode keeps the day count; it is not an amount.
  Native: the hero text style with a `Text` unit at the caption size, one
  accessibility value "in 9 days".
- W6 English and Russian (owner decision 2026-10-12): the artifact reads the
  shared `lang` key (address, `hashchange`, a Language control in the review
  panel, and `lang` on the app layer); the index passes it. One table `RU`
  (English source text as the key) and whole phrases in `MSG` and `SY` with
  `{placeholders}` hold the Russian copy, so Russian can change the order.
  Every visible string and accessible label of the Home Screen, Lock Screen,
  StandBy, Control Center, states, Live Activity, notification, and Siri boards
  is Russian; review notes and board titles stay English. Money: `1 234,56 €`
  with no-break spaces, the symbol after the digits (also in the hero and in
  hidden mode: `•••• €`). Dates: Intl `ru-RU` (`сб, 26 сент.`, `3–9 окт.`,
  `суббота, 26 сентября`). Plurals: one, few, and many (`день`, `дня`, `дней`;
  "из N" takes the genitive: `3 из 6 платежей`). Captions keep the §16 order:
  period, then space, then the count (`Ближайшие 14 дней · Личное · 3 из 6
  платежей`). Typed names stay as typed (Everyday, Weekly groceries, Rent); the
  default space Personal and the fixture trip follow the root mockup (`Личное`,
  `Поездка в Тбилиси`).
  Fit in Russian: short names where a small widget, the medium Cash flow
  column, or the rectangular Lock Screen title has no room (`Поток денег`,
  `Капитал`, `Платежи`; owner review); small and medium Budget say
  `ещё 6 дн.`; the inline Lock Screen widget says `Бюджет · 28 € · 6 дн.`; the
  empty state says `Планов нет`. Shared layout changes: the small header gap is
  4 pt with the token pushed to the trailing edge, the medium Cash flow chart
  column is 140 pt, a header name ends in an ellipsis at a larger size, the
  status wraps at xxL instead of cutting the amount, and every widget uses the
  compact stale form (`⟳ 08:12`) at xxL. At size L no Russian text is cut in
  any state. At xxL the small Cash flow name and the small trip name end in an
  ellipsis. With a stale snapshot, Russian captions are longer, so Upcoming
  medium and large Cash flow show and state one row less.
  Not changed: at xxL the medium widgets with two columns hide the space in the
  header (`.app.xl .w-m .cols2 .wh small`), in both languages; §16 asks to keep it.

## Five-finding audit repair (2026-10-13)

Sources: DESIGN.md §16 (scope and larger text), the current browser audit, and
`openspec/changes/archive/2026-10-13-fix-five-mockup-audit-findings/`.

- F1: medium Cash flow, Budget, Net worth, and Trip keep the full space name in
  the trailing header at L and xxL. The old xxL rule hid all four. The header gap
  is 4 pt; Net worth uses the existing short title (`Капитал` in Russian) in its
  narrow column. The accessible label retains the full block name and space.
  The small space initial and other medium caption scopes keep their meanings.
- F3: the small Cash flow block name wraps at xxL instead of ending in an
  ellipsis. `Поток денег` stays complete, with the figure, period, and space
  inside the 170 pt family. The rule applies to block headers with a symbol,
  not to the separate trip-name row.
- Observed browser checks: EN/RU, L/light and xxL/dark, shown/fresh and
  hidden/stale. All four medium spaces remain visible; measured block headers
  fit. The small Cash flow name and caption fit. The lower Net worth and Trip
  boards were also inspected. Screenshot and geometry files are in ignored
  `.local-output/mockup-fixes-2026-10-13/`.
- Regression boundary: `WidgetScopeTests` and `WidgetTitleTests` in
  `tools/tests/test_mockup_audit_oct13.py` render the actual artifact. The new
  checks use a separate temporary Chrome profile. The change evidence records
  red, green, and the full validation results.
- Native handoff: retain the full configured space at both text sizes. Use the
  existing short block title when the column needs it; the accessible value
  keeps the full name. First native TDD slice: a medium widget fixture at large
  text must expose the full space in visible content and its accessible label.
  Native WidgetKit layout, Dynamic Type, and VoiceOver speech remain unrun.

This section replaces the larger-text scope gap and Cash flow title limitation
recorded under W6. Other fixture limits and unrun native checks remain in force.

Validation: `./tools/check.sh` passed (2,020 Python tests, 2,150 Swift package
tests, 93.13 percent production line coverage). Strict OpenSpec validation and
`git diff --check` passed. Autoreview reported no actionable findings at its
default P0 scope. Browser evidence covers the final full-space-name layout.

## Device chrome audit: Dynamic Island (2026-10-13)

The Live Activity board drew a 126 pt sensor gap (the iPhone 14 to 17 Pro island),
but the Lock Screen device frame draws a 94.67 x 36.67 pt island. The compact
sensor gap, the compact capsule height, and the minimal circle now use the island
of the device frame. Apple publishes no island size for the iPhone 18 Pro Max, and
the iOS 27.0 Simulator draws this device with the iPhone 17 Pro Max profile. The
size stays an estimate (visual system reference, Devices). Checked:
`test_mockup_device_chrome.IslandTests`. Unrun: the real island on a device and
the native Live Activity regions.

## Device chrome audit: frame and status bar (2026-10-13)

- Camera Control: the Lock Screen frame now draws the flush strip on the right
  side at 623.4 pt from the body top, 103.2 pt high. Checked: `HardwareControlTests`.
- Status bar: the Lock Screen glyphs use the iOS 27 boxes of the app status bar:
  signal 22.33 x 15, Wi-Fi 20.67 x 15.33, and battery 32.33 x 15, from x = 302
  to 394. Checked: `StatusBarTests`.
- Glass tokens: the light rim is 20 % black and the light shadow 5 %, as in the
  app mockups. Checked: `GlassTests`.

## Color system rebuild (2026-10-13)

Sources: `openspec/changes/archive/2026-10-15-rebuild-color-system/` (design D1 to D10, task 8) and `docs/design/color-tokens.json`, the single token source.

- Token source: the hand token block and the five old palettes are removed. `tools/color_tokens.py --write --target docs/design/mockups/widgets.html` writes the color tokens between the `color-tokens:begin css` markers (light, dark, and the Increase Contrast values in `@media (prefers-contrast: more)`) and the `COLOR_TOKENS` object between the `color-tokens:begin js` markers. Do not edit those regions by hand; `--check` reports drift.
- Palettes: Slate (default), Sage, Stone, and Graphite. `PALS` and the review panel come from `COLOR_TOKENS` in the token source order. An unknown or removed `pal` (for example `pal=harbor`) selects Slate and the address is written back as `pal=slate`.
- Removed tokens: `--tint-text`, `--tint-lead`, `--deep` (the trip cover and the Live Activity cover use `--cv-deep` with white text), the unused lead-sheet tokens, and the unreachable `.app.ink` rules (the widgets have no `lead` key). The glass tokens stay in the first `.app` rule for parity with the app mockups.
- Widget surface: `--wbg` stays the system widget background (`#FFFFFF` light, `#1C1C1E` dark). `--wfill` is `--fill2` and `--wtrack` is `--track` (the palette ink at 8 % light and 14 % dark).
- StandBy: the inner layer is a dark app layer (`app dark` with the palette), so StandBy reads the generated dark tokens in both appearances. Night mode keeps its red literals and adds a red `--neutral` and `--tint`.
- Non-color cues (D9, DESIGN.md section 5): the net worth trend draws the earlier periods in `--neutral` at 1.5 pt and the current period in `--tint` at 2.5 pt with the end dot. Before, both were 2.25 pt and the earlier periods used `--label3`. The tinted and clear looks set `--neutral` to their white level.
- Kept literal colors: the tinted Home Screen look (including `--htint:#8FA3FF`, set inline on the app layer; it emulates the person's Home Screen tint, not an app color), the clear look, StandBy night red, the wallpapers and boards, the Lock Screen and Control Center platters and their white content, the Live Activity system materials (`--sy-*`), shadows, the glass tokens, sticker rims, and the review chrome outside the app layer.
- Checked: `test_mockup_design_audit_p2_widgets.py` (14 tests, with the new `ColorTokenSourceTests` and `TrendCueTests`), the `test_widget_mockup_*.py` modules (9 tests), `token-matrix.py --gate` (0 failures), and `color_tokens.py --check` (exit 0). Headless Chrome render: Slate and Graphite, light and dark; Increase Contrast light and dark (the IC media block forced on in a copy); the tinted look; xxL; and the StandBy board in light. Observed: the trend keeps a thin neutral line and a heavier tinted current period with its dot, and StandBy shows the dark values on black in the light appearance.
- Unrun: real `prefers-contrast` emulation in DevTools, Reduce Transparency (no widget glass changed), Safari, and native WidgetKit rendering.

## Design audit of 2026-10-14 (WC-01 to WC-30)

Change: [fix-design-audit-widgets-calendar](../../../openspec/changes/archive/2026-10-15-fix-design-audit-widgets-calendar/proposal.md). Each subsection names its findings. The tests are in `tools/tests/test_widgets_audit_oct14.py`; they read generated content and labels, not layout.

### Budget fixture and gauge (WC-02, WC-06)

The Budget widget now uses the root ledger: Groceries 243.10 of 250.00, Eating out 168.40 of 120.00, and Transport 96.22 of 30.00, the same category values as the Cash flow widget. The main budget is 507.72 of 400.00, so Remaining is -107.72 and every Budget surface shows the over state of DESIGN.md section 16: the negative figure, the negative symbol with "Over" and the amount, a full bar in the negative color, and no even-pace tick. Small and Lock Screen surfaces show whole units (-€108); medium, large, and the spoken labels are exact (over by €107.72). The cumulative series of the pace chart is the running sum of the 14 ledger records through 24 Sep, and the chart domain reaches the overspend.

The circular Lock Screen gauge fills with the share that remains (Remaining divided by the limit), the same quantity as its value. An over budget leaves the ring empty and the value negative. The non-over states (the pace tick, "Ahead of even pace") stay in the code for a budget that is not over; the test sets a 372.00 budget to check the fill rule.

Checks: `test_widgets_audit_oct14.py` (4 tests), the `test_widget_mockup_*.py` modules, and `test_mockup_design_audit_p2_widgets.py`, with their old "€28" and "Ahead of pace" expectations replaced by the independently computed over values. Render: `wc02-after.png` (small, medium, large Budget). The native Lock Screen gauge and VoiceOver remain unrun.

### Rectangular Lock Screen widgets (WC-01, WC-28)

A rectangular widget keeps three lines at most: the title, one bar or fact line, and one status line. On the Upcoming widget with amounts, the title trails the date of the next item, the fact line shows the name in an ellipsis cell and the whole-unit amount in a fixed trailing cell (the amount never truncates), and the status line names the item after it ("Then Music streaming"). The update time of a stale snapshot trails the last line of every rectangular widget, with the clock symbol; it no longer adds a fourth line (Upcoming) or replaces the days left (Budget: "€108 over · 6 days" stays). The generic output keeps its two facts and the same rule. An empty circular gauge draws no arc, because a round cap on a zero dash would paint a dot.

Checks: `test_widgets_audit_oct14.py` (3 tests for these findings: three lines in fresh and stale states, the fixed amount cell, the date in the title, the days in the stale Budget text, the time on the last line). Render: `wc01-after.png`. The text width of the native accessory font remains unmeasured; the native check must inspect the longest Russian item name.

### Hidden mode captions and Budget charts (WC-07, WC-29)

Hidden Budget medium and large draw no pace chart. The even-pace line alone was a stray diagonal and the chart area was a 140 pt empty block. Both keep an empty track, the dots, and the days left ("Sep · Remaining · 6 days left"); the large rows sit at the bottom edge. The visible captions of all widgets keep their facts in hidden mode and no longer print "Amounts hidden" beside the dots; a part that holds an amount (the net worth change, the trip planned amount) is dropped. The spoken label keeps "amounts hidden" (`hiddenLabel`). Notifications, the Live Activity, and the Siri snippet keep their one hidden caption, because it is the only text that says why the figure is masked.

Checks: `test_widgets_audit_oct14.py` (2 tests: no chart and the days left for Budget m and l; no visible "Amounts hidden" and the spoken words kept for 14 layouts). Render: `wc07-after.png`. The empty band of the large Budget in hidden mode remains (about 110 pt); a safe time-progress cue would add content that DESIGN.md section 16 does not define, so it is not added.

### Generic StandBy Cash flow (WC-08)

The generic StandBy Cash flow widget showed a bare date, "Data date", and "Open to view", with no stated period. It now matches the Budget widget: the period "Sep" in the header, "As of 24 Sep" as the date line, and "Open to view" as the caption. The spoken label gives the name, the period, the data date, and "open to view". It still holds no amount, name, or space. Check: `test_widgets_audit_oct14.py` (1 test). Render: `wc08-after.png`.

### Header, caption, break, name, and notification drift (WC-10, WC-11, WC-13 to WC-20)

- Header (WC-14): a medium widget draws its header over the whole widget, so the space sits at the trailing edge and no longer floats at the end of the first column. The columns sit under the header.
- Period (WC-10): the header slot holds the space, never the period. The states board and the generic StandBy widgets keep the period in the caption ("Sep · Open to view").
- Caption (WC-18): Cash flow and Budget large use the same caption as the other sizes ("Sep · Difference", "Sep · Remaining · 6 days left"). "in progress" is dropped from the widgets; the root screens keep it.
- Trip (WC-11, WC-19): before the trip nothing is spent, so the medium widget has no empty spent-of-planned bar; the bar and the spent amount appear when the fixture has spending. The planned amount closes the widget at the bottom edge. The Live Activity and the Dynamic Island use the luggage glyph of the trip cover, as the root context does (they drew a plane).
- Large lists (WC-13): the Upcoming large list ends at the bottom edge. The gap sits between the caption and the list, not under it. Rows stay 34 pt.
- Breaks (WC-15): a number stays with its noun ("6 days" with a no-break space in English too), "since Aug" stays together, and the separator before the update time is its own span that `fitCaptions()` hides when the time wrapped to the next line, so no line starts with a dot.
- Truncation (WC-16): at larger text the over status of an envelope row wraps inside its cell (at most 44 % of the row), so the category name keeps its room («Кафе и рестораны» no longer ends in «рестор…»).
- Russian names (WC-17): one name per block, the names of the root screens: Движение денег, Чистый капитал, Предстоящие платежи. The shortened names (Поток денег, Капитал, Платежи) are removed. A Lock Screen accessory can end the long Upcoming name in an ellipsis; the symbol stays. The native check must inspect the Russian accessory width.
- Notifications (WC-20): the generic body is "Due tomorrow." (it repeated the title). The app icon placeholder is a dashed ring in a tile, because the vault glyph read as a broken image. The stack caption says "one more notification behind this one" and names no content.
- Upcoming rectangle (follows WC-01 and WC-17): the title holds the block name, the date moves to the status line, and the "then" item is dropped from the drawing and from the spoken label, so what is drawn equals what is spoken.

Checks: `test_widgets_audit_oct14.py` (18 tests) and `test_widget*.py` (27 tests). The tests for WC-11 and WC-13 were written after the edit and pass on it; they were not observed red. Render files: `wc14-after.png`, `wc11-after.png`, `wc15-after.png`, `wc16-after2.png` (Russian, xxL, stale), `wc17-lock2.png`, `wc20-after.png`.

### Accounts large widget (WC-27)

DESIGN.md section 16 defines the Accounts large family (the total of the selected accounts, up to six accounts), so the Accounts board now draws it: the space at the trailing edge, the exact total as the figure, the caption "Rates of 24 Sep" with the list count when rows are left out, and the four accounts of the fixture (the list ends at the bottom edge). Hidden mode, the stale state, and larger text (xxL, all four rows fit) use the same rules as the other large widgets. The spoken label names the total, the rates date, and every account.

Declined: the accessibility sizes (AX1 to AX5). Section 16 defines one rule for every larger size ("the figure and the caption stay; a small widget drops its bar, its secondary figures, and its status; a list shortens to the rows that fit") and the mockup draws the xxL step of that rule. DESIGN.md has no separate accessibility-size layout for widgets, so a board for AX sizes would be a proposal. The native check must run the real widget at AX1 and AX5 and inspect the figure, the caption, and the shortened lists.

Check: `test_widgets_audit_oct14.py` (1 test: four rows, the space, the exact total, freshness, hidden labels, and the board call). Render: `wc27-after.png` (xxL).

### Estimates and copy (owner decisions 4 and 7, 2026-10-14)

Every estimated or converted figure carries "≈" (a no-break space follows it). The fixture names the converted inputs in `D.conv`: the Kalia purchase of GEL 150.71 in Groceries makes the Difference, the Expense, the Groceries row, and the main Budget converted; the Lari account and the mixed Cash account make the Accounts total and those two rows converted; Net worth and its change are estimates. Income, Housing, Eating out, Transport, the EUR accounts, the upcoming items, and the trip amounts stay exact. The hero draws "≈" at the size and color of the currency (`.hero .approx`); hidden mode draws no mark; the spoken label says "about" before the value ("plus about €2,031.78", "Lari account about €822.50"). The word "Estimate" stays once, in the Net worth caption; the widgets open the block, whose hero caption and detail carry the reason. Sentences do not repeat "estimated". The Siri groceries sentence shows "≈ €243.10" for the same reason.

Copy (decision 7): the English widget strings have no em dash, no "!", no emoji, and use sentence case; the Russian strings keep their dash. The percent and summary-sentence connector decisions (3 and 5) do not apply to the widgets: they hold no percent and no summary sentence.

Checks: `test_widgets_audit_oct14.py` (2 tests: the mark on every converted figure and none on exact ones, no repeated word, "about" in the labels, no mark in hidden mode; the Siri sentence). Render: `dec4-cash.png`, `dec4-lock.png`. The Lock Screen circular gauge shows "≈ −€108" inside the ring; the native check must inspect the width at the largest Lock Screen text size.

## Design audit repair: partly fixed findings (2026-10-15)

- **Caption separators (AS-19, rest).** The widget captions (`.wc`, built by `sc()`, `wc()`, and `wcl()` through one `dots()` helper) no longer join their parts with an inline " · ". A caption of two or more parts (class `capsep`) draws each part after the first as `<span class="ci"><span class="cs" aria-hidden="true"> · </span>part</span>`, with `<wbr>` between parts, and the separator sits in a clipped margin of 0.8 em to its left (`.w .capsep`, the same rule as the root mockup's `capLine`). A dot therefore shows only between two parts on one line: no line starts or ends with it (DESIGN.md section 4, Localization). A message that holds its own " · " (Remaining · 6 days left) is split into parts, the list count is the last part (`.cnt.ci`, still hidden by `fitRows` when every row shows), and the Net worth small caption has its Estimate as a part of its own. The update-time dot (`.dot`, hidden by `fitCaptions` when the time wraps) is unchanged. The text content of every caption reads as before. Checked in Chrome at L and xxL, EN and RU, with and without the stale time and hidden amounts: no caption line starts or ends with a separator (before: Budget, Net worth, Accounts incomplete). Unrun: native Widget rendering.

## Color follow-up decisions (2026-10-14)

- No change of design: the widgets have no charge stream, no standalone text action, and no toolbar. `color_tokens.py --write` regenerated the token region for the new Increase Contrast `--fill` values. `color_tokens.py --check` exits 0, `token-matrix.py --gate` gives 0 failures, and the `test_widget_mockup_*.py` and `test_mockup_design_audit_p2_widgets.py` modules pass.

## Owner decision 8 of 2026-10-15 (WC-09)

- The decision reads "a widget catalog tile of a service that is already tracked reads Added, and a tap opens that subscription". The artifact checked: `widgets.html` has no service catalog, no picker, and no tile that adds anything, so there is nothing to change here. The finding WC-09 of the audit (prefix WC: the widgets and calendar lane) is the Add subscription picker of `upcoming-calendar.html`, which already shows a tracked service as an "Added" tile that opens the subscription and offers no tracked service as a new candidate (`test_wc09_add_picker_does_not_suggest_tracked_services`). DESIGN.md records the rule in section 5, next to the Upcoming agenda, and not in section 16, because section 16 describes widgets and a widget never adds a subscription.

## Hero tracking (2026-11-03)

- The widget hero (`.w .hero`, 34 pt small and 36 pt medium and large) and the
  system-surface hero (`.sy-sys .hero`) track -0.02 em at every text size, the value
  of the 34 pt hero in DESIGN.md section 2 and of the native `VeyrandiTypography.hero`.
  The currency, the unit, and the sign keep 0. Before, both heroes used the -0.03 em
  of the 48 pt lead hero.
- Check: `test_widgets_audit_oct14.py` pins the value. Not run: a browser render of
  the changed widgets at L and xxL, and a native widget render.
