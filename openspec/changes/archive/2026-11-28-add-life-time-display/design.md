## Context

This is stage 1 of the life-time work, and the foundation stage. It changes how the app speaks about the work time of a cost and lets the person switch the whole app between money and life time. It needs no life-time profile. It depends on no other change; the four other life-time changes depend on it. The earlier single change was split by stage, as the owner decided on 2026-11-27.

Veyrandi shows a cost as an earning-time equivalent today (F-144). The value types are in `Sources/VeyrandiCore/Domain/Analytics/FinancialEquivalentModels.swift`. The project documents state that this is a monetary equivalent and not life that was lost. The decisions in this document replace that rule with the positioning of decision 2.

The research for the full life-time work was done on 2026-11-27. Its reports and notes stay local, as `.gitignore` requires for research reports. The finding that constrains this stage: no causal evidence supports "buying X shortens life" or "saving X adds Y days of life" (Cesarini et al., QJE 2016).

## Goals / Non-Goals

**Goals:**

- Name the work time of a cost as spent life, in a direct tone, with no claim about health.
- Give one default earning basis for the whole space, so that each cost can show its life time.
- Let one switch change the unit of each amount in the whole app between money and life time, and return in one action.
- Show the rate between money and work time in both directions.
- Hide amounts also hides each financial equivalent.

**Non-Goals:**

- A remaining-life estimate, a day count, or a share of remaining life (`add-life-time-estimate`).
- A claim that a purchase or a saving changes the length of life.
- The category report and the month review page (`add-life-time-reports`), the widget and the reminder (`add-life-time-outputs`), the financial independence delay and healthy years (`add-life-time-scenarios`).

## Decisions

### 1. Money and time rate

The owner asked for minutes of life for each unit of money, and the reverse. This is the earning basis of F-144 shown as a rate: minutes for one currency unit, and the amount for one hour, with a two-way converter. It needs no profile and no table. The wording rule of the spec applies: the text names work time.

Store the currency with the hourly rate. Use the same accepted and dated exchange basis as the monetary read. When currencies differ, convert the rate into the currency of the amount before division. A missing quote makes the time equivalent unavailable. Keep each available monetary figure and its existing completeness status.

### 2. Positioning: fatalism and self-reflection

The owner decided on 2026-11-27 to change the positioning: the app reminds the person that time is finite and asks the person to reflect on a cost. This replaces the earlier rule that a cost is only a monetary equivalent.

- Wording: the work time of a cost is "hours of your life" and "days of your life". One day of life is 24 hours of work time, so 240 work hours read as 10 days. This is the larger and more direct number, and it is literal: the person lived those hours at work.
- The truth boundary stays: the app does not say that a purchase shortens life or moves the time of death. The research found no causal support (Cesarini et al., QJE 2016), so such a text would be false.
- Counter: keep the calculation date, its time zone and the data version in the profile. Set them on the first available estimate, on a change to an estimate input, or when a new applicable table or coefficient version first takes effect. Calculate the median and range at the age on that date, using 1 July of the birth year for the birthday. Round the median years × 365.25 to the nearest day, with halves up. Subtract elapsed Gregorian calendar days in that time zone, with a floor of zero for elapsed days and for the result. A birthday, relaunch or clock change does not reset the calculation date. Show "about" and the range labelled with its calculation date next to the count. The current-age estimate and the cost share continue to use today's age.
- Surfaces: each cost row and detail, each period total, the work-time equivalent in the purchase check (F-260), a widget, and a local reminder. The life time in cost views needs only the earning basis; the counter and the share need the profile.
- The widget and the reminder have separate opt-ins. Each explains that Apple may display the counter and period work-time total on a lock screen or paired device. The app publishes only display values and their dates to each enabled output. A widget marks them privacy sensitive and follows `show-amounts-in-widgets`. The app schedules local reminders for specific dates and refreshes them on relevant input changes. Each total identifies its period and last update.
- Hide amounts applies before visual and spoken presentation. It covers work-time equivalents, cost shares, rates, conversions and financial independence figures on all screens, including period totals and planned costs. It also removes the reflection question and its space before layout and VoiceOver. Showing amounts again uses the current calculation.
- The purchase check states the life time with no question. The question "was it worth this time?" appears only after the fact: in the period total on Overview, in the month review, and in the detail of a cost of more than one day of life (owner answers of 2026-11-27, decision 4).

Evidence limits, from the research: no study tested a price shown as life time; the effect of mortality reminders on spending did not replicate (Many Labs 4); no study measured distress from a personal remaining-life number. The effect of this positioning on behaviour and on wellbeing is therefore unknown.

### 3. Interface placement

No new root destination. Each value appears in a screen that exists. The placement was planned from the current code on 2026-11-27; the layouts were read by file and by screen text, not in full, and no SwiftUI prototype exists yet.

Default earning basis. Today a work-time comparison takes its own price, net earnings, and paid hours, or one job from Life tools (`NativeOverviewWorkInsightEditor`). A life time at each cost needs one basis for the whole space. The person selects one job or enters one rate; the choice is in Personal facts, and the unit switch opens it when no basis is selected. Each existing comparison keeps its own inputs.

For a selected job, use the effective terms and net hourly rate rules of `NativeWorkRecords.purchaseHours`, including reference hours for fixed and piece pay. Use the financial date of the row, the valuation date of a balance, or the calculation date of a planned cost or converter. A later pay change applies from its effective date. A correction to historical terms recalculates the affected rows. An entered rate applies directly to all dates while selected.

A cost or income total adds the exact time equivalents of its included records. Keep the monetary report's scope, signs and dates. A linked refund offsets the covered purchase amount at the purchase's original basis. Convert a balance as one stock at its as-of date.

| Screen | Addition | Existing anchor |
| --- | --- | --- |
| Transactions list | In the life-time unit, the life time in place of the amount of an expense, in the short form "6 h" or "2.5 d" | `NativeTransactionRow`; the row keeps one value |
| Transaction detail | One row with the life time and, from 0.01%, the share; the row opens the calculation | The detail page |
| Overview lead | The signed Difference in the hero and the expense time in the summary sentence. Stage 2 styles that expense value as the period chip. The category chip still names its entity | Section 1: at most one summary sentence for each screen, with optional chips |
| Overview dashboard | One block with the day count, the range, and the status word Estimate | The modular dashboard: add, hide, reorder |
| Overview work comparison | The existing block with the life-time wording; its hours bar shows the share | `NativeOverviewInsightSection`, `NativeOverviewHoursBar` |
| Analytics | The category report follows the display unit | `NativeAnalyticsCategoriesPage` |
| Month review story | One page with the life time of the month | Story pages (F-049), section 7 |
| Purchase check | The hours line becomes the life-time line, with no question; the financial independence delay is one more line | "Before you buy" in `NativePurchaseCheckLines` has lines for hours, months of saving, and a goal delay |
| Converter | Time as one more unit: money to time and time to money | `NativeConverterSheet` |
| Settings › Privacy › Personal facts | The default earning basis, the profile, the estimate detail with sources, the financial independence inputs, and the output switches | `NativePersonalFactsHub` |
| First launch | One optional step: country, birth year, life-table choice, earning basis | After "Start with my data" in `NativeFirstLaunchView` |
| Widget | The day count, in the small family and in the Lock Screen families | `DESIGN.md` section 16 |
| Notifications | One reminder type with the day count and the period total | `NativeNotificationSettings` |

Rules from `DESIGN.md` that shape these additions:

- No explaining caption. The block shows the status word Estimate; "a group, not a forecast" is in the detail. Section 1 keeps a status word and moves rule notes to the detail.
- An estimated figure carries "≈" (section 7). The counter uses "≈", spoken as "about".
- One question for each block and one scope for each screen (section 1). The day-count block answers only "how much time probably remains".
- Hide amounts covers each value, as decision 2 states.

Order of work, so that each stage is usable alone:

1. Default earning basis, and the life-time wording in the rows, the detail, the purchase check, and the converter. This stage needs no profile.
2. The profile, the estimate, the day-count block, and the share.
3. The category report in life time and the month story page.
4. The widget and the reminder.
5. The financial independence delay and healthy years.

Not planned yet: the iPad and Mac layouts of these additions, and the exact visual form of the day-count block and of the row value. Those need a SwiftUI comparison under `.agents/skills/ios-ui-prototype/SKILL.md`.

The five stages are the five changes `add-life-time-display`, `add-life-time-estimate`, `add-life-time-reports`, `add-life-time-outputs`, and `add-life-time-scenarios`, in this order.

### 4. The display unit switch

The owner decided on 2026-11-27: the list does not show two values. One switch changes the unit of each cost in the whole app between money and life time. It is in a prominent place on the main screen, it is a unique and visible element with color, Metal animation, and an effect on the whole screen, and one action always returns to money.

The element:

- Place: the Overview lead, next to the period control. It is a floating Liquid Glass control, which section 9 allows for a control. It has two states: the currency sign and an hourglass glyph.
- While the life-time unit is selected, the same control is on each root screen in the same position. This gives the return in one action from each place.
- Without a default earning basis, the control opens the selection of the basis. It has no helper text.

The effect, built on what exists (`VeyrandiEffects.metal`, the aurora of the Lumen foundation):

- The color comes from the light, not from new colored surfaces. The aurora has the moods `surplus`, `deficit`, and `neutral` today. The life-time unit adds one mood, `life`, on each root screen. The rule "neutral first" for content color stays.
- On a change, a ring of light starts at the control and grows to the edges of the screen. Behind the ring the aurora has the new mood. The ring refracts the content a little as it passes, as one layer effect that runs only during the transition.
- Each cost value changes its unit when the ring reaches it, with a numeric content transition. The Overview current keeps its threads. Their proportions, the signed Difference, and the largest category use totals in the selected unit. Historical rates can change the proportions and the top category when the unit changes.
- The return runs the same effect back to the control.
- Soft and spring-like, as section 10 requires; about 0.9 seconds; one haptic at the start.

Limits and fallbacks:

- Reduce Motion: a cross-fade of the values and of the light, with no ring.
- Low Power Mode or no shader support: the same cross-fade.
- Reduce Transparency and Increase Contrast: the aurora rule of the Lumen foundation applies (40%, or lower for the contrast floor). The state stays clear by the unit on each value and by the control.
- Hide amounts: the values stay hidden and the aurora stays neutral, as the mood table requires.
- The `life` mood is dusk (owner answer of 2026-11-27): indigo, deep purple, and cool silver. It is close to the `neutral` mood (azure, violet, sky), so the values must make the two moods different at a glance; the SwiftUI comparison of task 3.5 checks this in light and dark. The colors must pass `LumenAuroraContrastTests`; `color-tokens.json` owns the values.

What changes unit (owner answer of 2026-11-27): each amount in the reporting currency. A cost is life that the person spent, income is an equivalent at the selected earning rate, and a balance is time that the person has stored, for example "4 months on the accounts". A negative balance keeps its sign. This is one rule for the whole app: time behaves as one more display currency. An amount in an original currency next to it stays in that currency. Amount entry always uses money. Widgets that show amounts stay in money in each unit; only the day-count widget shows life-time values. The unit is display state on the device; it is not synced and it does not change a record, an export, or an AI request.

Selection of task 3.5 (owner answer of 2026-11-27, after the SwiftUI comparison in `NativeLifeTimeUnitVariants+Previews.swift`):

- Control: two glyphs in one glass capsule, the currency sign and the hourglass, with a thumb on the selected unit. It shows both units, so the state is clear with no color. Not selected: one glyph that changes, and one glyph with a colored fill.
- Ring: a band of light in the first color of the `life` mood, with no refraction of the content. A SwiftUI layer effect does not draw a `ScrollView` or a `List`, so a refraction ring cannot cover a root screen that has a list. Not selected: the refraction ring, and a soft front with no ring.
- Colors of the `life` mood: Plum. Light: `#B48CFF`, `#E08CE6`, `#C9CCD8`. Dark: `#6A35C8`, `#A03A9E`, `#9097AD`. The Increase Contrast values and the strength limits are set in task 3.6 against `LumenAuroraContrastTests`. Not selected: Indigo and Steel.
- Known limit: with the text contrast floor of 4.5:1, the `life` mood in light appearance is a pale lavender-grey. It differs from `neutral` (azure), but it is weak. The unit on each value and the control carry the state.
- Evidence: static renders on iPhone 18 Pro in light and dark and one render on iPad Air 11-inch, in `.local-output/life-time/shots/`. The motion was not observed before the selection.

Scope and display rule (owner answers of 2026-11-27, third round):

- Scope of this stage: the transaction rows and detail, the Overview Difference card and period summaries, account balances, the purchase check, and the converter. The Mac app stays in money (owner answer of 2026-11-28): it has no purchase settings, rates, or unit switch, and a later change adds them. The app formats amounts at about 300 call sites in 136 files and has no shared change point, so budgets, goals, debts, investments, charts, planning, and AI answers stay in money. A later change gives them the life-time unit.
- Unit of a value: whole minutes below 1 hour, hours below 48 hours, and days from 48 hours; hours and days have at most one fraction digit. So 30 hours read as "30 h" and 240 hours as "10 d".
- The default earning basis is the pay basis that exists in the purchase settings (`NativePurchaseSettings.payJob` and `payPerHour`, on the page "Earning and saving equivalents" of Personal facts). A selected job has priority over an entered rate, as in the purchase check. This change adds no storage.

Acceptance scope (owner answer of 2026-11-28): the owner made the task checks and the evidence narrower. The checks of tasks 3.1, 3.2, 3.4, 3.6, 3.7, 4.1 and 4.2 no longer need a UI test for the page "Money and time", UI tests of hidden amounts in the record detail, the purchase check and the converter, tests for Reduce Motion and for widgets, a motion review, a comparison of hidden layouts at 6, 24 and 30 hours, `./tools/check.sh`, or a scenario-by-scenario map. `evidence.md` names what has no test.

Implementation notes (2026-11-28):

- First launch has no separate step for the earning basis (owner answer of 2026-11-28). First launch has only the example banner and the first-account setup; the first use of the switch opens the selection of a job or a rate.
- The comparison files and the refraction shader were removed after the selection (owner answer of 2026-11-28). The stills stay in `.local-output/life-time/shots/`.
- The switch is above the period row of each root, at the trailing edge. The period row of Overview is a full-width month strip, so the switch cannot sit in the same line.
- A value is rounded first, and then the unit is selected. So 47.96 hours read as "2 d" and 59.6 minutes as "1 h".
- An income or interest row reads "equivalent of +12 h". An account balance reads "20 d stored". VoiceOver reads the full words ("12 hours", "20 days").
- The switch has two segments, and each segment selects its unit. With no basis, the hourglass segment opens the sheet "Earning basis" (a job picker and a rate field in the reporting currency); a saved basis selects the life-time unit.
- The record detail shows one row for the unit that the header does not show: "Amount" in the life-time unit and "Time" in the money unit.
- In the life-time unit the Transactions summary and each day header show one time total for all currencies, because time has no currency. When a part has no equivalent, they show money.
- The largest category reads "Most of the time went to Housing: 4 hours."
- A time figure reads Hide amounts itself, so it leaves the screen at once and does not stay through a transition.
- The row label is "Time" ("Время"); the value has "of your life". The Russian "Время жизни" means the length of life and is not used.
- The question is "Was it worth the time?" ("Это стоило потраченного времени?").
- Each block of values changes its unit when the band reaches it (owner answer of 2026-11-28): the Overview card, each transaction row, each day header, the Transactions summary, and each account row wait for the time that the settle curve needs to reach their distance from the switch. On the return the far blocks change first. A block is one unit of change; the values inside one block change together. Other values in scope (the record detail, the purchase check, the converter) change at once.
- The aurora changes mood with a cross-fade under the band; it has no reveal edge.
- The band does not refract the content.

Rules of `DESIGN.md` that this decision changes, each with a decision-log entry: the tone test of section 1 for life-time text; "the other four roots show the neutral mood" in the Lumen foundation; the mood table; and section 10 for a whole-screen effect.

## Risks / Trade-offs

- [Life-time wording at each cost becomes noise] → A row shows one value; the unit switch selects it. The question appears only after the fact and only in three places.
- [A whole-screen shader effect costs frames or battery] → It runs only during the transition; the fallback is a cross-fade. Measure it on a device before release.
- [A person forgets that the life-time unit is on and misreads a value] → Each value carries its unit, the light has its own mood on each root screen, and the switch is on each root screen.

## Open Questions

Resolved by the owner on 2026-11-27:

- Extra methods: the money and time rate.
- Positioning: spent-life wording, a day counter from the median, and life time at each cost, in period totals, before a planned cost, in a widget, and in a reminder.

Resolved by the owner on 2026-11-27 (second round):

- Tone: direct challenge. The app addresses the person and can ask whether the time was worth it.
- Purchase check: the life time only, with no question.
- The question appears in the period total on Overview, in the month review, and in the detail of a cost of more than one day of life.
- List: one display unit switch for the whole app, as decision 4 describes.
- Scope of the unit: all amounts in the reporting currency.
- The `life` mood: dusk.
- Widgets: money widgets stay in money.

Open: none.
