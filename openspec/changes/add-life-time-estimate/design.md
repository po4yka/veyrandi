## Context

Veyrandi shows a cost as an earning-time equivalent today. The value types are in `Sources/VeyrandiCore/Domain/Analytics/FinancialEquivalentModels.swift`, and the entry point is Settings › Privacy › Personal facts (`Sources/VeyrandiUI/Preferences/NativePersonalFactsHub.swift`). The project documents state that this is a monetary equivalent and not life that was lost, and `docs/brand-origin.md` states that the app does not measure a remaining lifespan.

The research for this change was done on 2026-11-27. Its reports and notes stay local, as `.gitignore` requires for research reports; this document cites each primary source that a decision uses. Its findings that constrain this design:

- A remaining-life estimate is valid only as a group average. The spread of the age at death is large.
- No causal evidence supports "saving X adds Y days of life".
- Hazard ratios that were read in the primary abstract: smoking (Jha et al., NEJM 2013), body-mass bands (Global BMI Mortality Collaboration, Lancet 2016). Alcohol (Wood et al., Lancet 2018) gives years lost at age 40 for each band, not one hazard ratio for all-cause death.
- Life-table sources with confirmed commercial reuse terms: UN World Population Prospects 2024 (CC BY 3.0 IGO notice read inside a data file on 2026-11-27), Eurostat, ONS, CDC NCHS, HMD-constructed estimates. WHO terms conflict. IHME and MPoRT are non-commercial.
- China publishes no official life table. India publishes only abridged tables with no stated licence. No national table was verified for Russia or the CIS.
- Smoking, alcohol, and body-mass inputs are probably health data under GDPR Article 9 and 152-FZ Article 10. App Store Review Guideline 5.1.3 forbids personal health information in iCloud.

## Goals / Non-Goals

**Goals:**

- Give an opt-in estimate of remaining life time that is honest about its range and its sources.
- Show the work time of a cost as a share of that estimate.
- Keep all health-related inputs on one device.
- Keep each number traceable to a recorded source.

**Non-Goals:**

- A forecast for one person, a date of death, or a timer to the second.
- A claim that a purchase or a saving changes the length of life. Naming the work time of a cost as spent life is a goal, not this claim.
- Inputs without a verified coefficient or with a double-count risk: country of birth, occupation, diet, sleep, chronic conditions.
- Per-unit health effects of purchase categories.
- Free-time denominators and cohort tables with projected mortality.
- Network retrieval of tables and a general statistical source catalog (F-150 to F-153 own that later).

## Decisions

### 1. The share uses work time, not a health effect

The life-time share is `work hours / (remaining years × 8,766)`. The numerator is the F-144 earning-time equivalent, so the statement is "the life you spent to earn this, compared with the life that probably remains". The time was really spent, so the statement is literal. It is not a claim about health.

Alternative: attach a health effect to a purchase category. Rejected, because only tobacco has a usable estimate and its primary figures were not read.

Alternative: use waking or free hours as the denominator. Deferred, because it needs time-use data with unverified terms, and calendar hours need no new input.

### 2. The engine is a pure function in VeyrandiCore

Add `Sources/VeyrandiCore/Domain/Longevity/` with value types for the table, the profile, the coefficient set, and the estimate, and one engine that maps (table, profile, coefficients, current date) to an estimate or an unavailable reason. The folder name is `Longevity` because `Domain/Life` already holds habits, warranties, and work pay. The engine has no storage, network, clock, or UI dependency; the caller passes the date. This is the public test boundary: Swift Testing covers it with synthetic tables.

Calculation:

- Survival from the current age `x`: `S(x+t) = Π (1 - q'_a)` for `a` from `x` to `x+t-1`, with `q'_a = 1 - (1 - q_a)^m`.
- The median and the 10th and 90th percentiles are the first whole `t` where `S` falls to 0.5, 0.9, and 0.1.
- The engine reports whole years. The share uses the 90th and 10th percentile years as its bounds.

Alternative: a Gompertz shortcut ("hazard ratio 2 is about 7.7 years of age"). Rejected, because the table rebuild is exact, small, and does not need a fitted slope for each country.

### 3. Adjust only with a model calibrated to the population table

A published ratio against a reference group cannot directly scale a whole-population hazard. Use a model only when the source supports absolute all-cause risk for the stated combination of factors and the target table population. Record the table version, country, sex choice, ages, factor levels, calibration method, and validation against observed absolute risk in those groups, including the effect of the 0.5 to 5 limits. A combined-sex table needs its own calibration.

For each covered age use the validated group-to-population cumulative hazard ratio. If no model covers the stated combination at an age, use the table probability at that age and identify the baseline ages in the detail. With no calibrated model the median, range, share, and counter all use the population table. No calibration for the proposed country tables has been verified.

### 4. Smoking and body mass are candidate inputs

Smoking and body-mass studies supply candidate factors. The former-smoker and alcohol bands also need verification in the full papers. Offer a level only when its coefficient source and applicable calibration are both available.

The bundled model records the primary publication, study population, reference group, and read date with the calibration record in decision 3.

### 5. Tables are a bundled compact resource with a terms record

Each table file holds `q` by single age for one country, one sex choice, and one reference year, with source name, source URL, terms name, and the date the terms were read. A build-time tool converts the source files to this format; the source files stay out of the repository when their terms forbid redistribution of the original. The first set uses one source for all countries: the United Nations World Population Prospects 2024 single-age life tables, for female, male, and both sexes, with the latest estimate year (2023). The notice inside a WPP 2024 data file reads "made available under a Creative Commons license CC BY 3.0 IGO", read on 2026-11-27 in `WPP2024_GEN_F01_DEMOGRAPHIC_INDICATORS_COMPACT.xlsx`. This licence permits commercial use with attribution. The UN site terms speak of personal, non-commercial use for site content; the notice in the data file is the more specific text, and this design relies on it. Period tables are used. The estimate detail states that a period table does not include future mortality improvement.

One source gives one converter, one file shape, and a combined table for each country. The source files are large (the single-age estimates workbook is about 293 MB), so the build-time tool reads them outside the repository and writes only the compact table.

Alternative: national and regional sources (Eurostat, ONS, CDC NCHS) for the countries that have them. Deferred, because each adds a converter and a file shape. They stay as approved fallback sources with confirmed terms, and the tool test compares the WPP result with them.

### 5a. All countries use the UN table, and the estimate states its quality

The country research covered the EU, the United Kingdom, China, and India.

| Region | National source | Why the UN table is used |
| --- | --- | --- |
| EU-27 | Eurostat `demo_mlifetable`, 2024, commercial reuse authorised | One source for all countries. Eurostat is the cross-check. |
| United Kingdom | ONS 2022-2024, OGL v3.0, male and female only | The UN table has a combined table. ONS is the cross-check. |
| United States | CDC NCHS, public domain | CDC NCHS is the cross-check. |
| India | SRS Abridged Life Tables 2020-24: PDF, five-year groups, no stated licence | No usable national table. |
| China | None: the National Bureau of Statistics states that life tables are not statutory published data | No national table. |
| Russia, Georgia | None verified | No verified national table. |

For China and India the UN table is a model estimate, because death registration is not complete in these countries. The estimate detail states this for each country where the UN marks the mortality data as estimated from incomplete registration or from surveys. The research did not read the WPP data-source notes for each country; task 2.4 reads them.

The WPP single-age table ends with the open class 100+. Bundle its start age and finite positive death rate `M` once. The supported age at entry remains 0 through 110. Continue survival beyond age 110 until each required percentile is known. Use the annual probability `1 - exp(-M)` in the open class and apply the matched age-specific adjustment from decision 3.

Within each tail interval of constant multiplier `m`, survival after `k` years is `S_start × exp(-k × M × m)`. For an unreached survival threshold `p`, the first whole year in the interval that crosses it is `ceil(log(S_start / p) / (M × m))`. If the interval ends earlier, carry survival to the next interval. This also handles a profile that starts inside the open class, with initial survival 1. A source with an invalid open-class rate cannot be bundled.

### 5b. Coefficients are regional

The verified figures show that one coefficient set cannot serve all countries:

- Smoking, current against never: the reported ratios are about 2.8 to 3.0 in the United States (Jha et al., NEJM 2013) and 2.76 in UK women (Pirie et al., Lancet 2013). For ages 60 and over the CHANCES consortium reports about 2. Each target table requires its own calibration evidence.
- Smoking in India: 1.7 for men and 2.0 for women at ages 30 to 69 (Jha et al., NEJM 2008). Smoking in China: 1.65 for urban men and 1.22 for rural men (Chen et al., Lancet 2015).
- Body mass: in Europe the hazard rises above 25 (Global BMI Mortality Collaboration, Lancet 2016). In Indian cohorts underweight carries the excess and a high body mass shows no excess (Pednekar et al., Int J Epidemiol 2008; Zheng et al., NEJM 2011). A rule that raises the hazard above 25 would contradict the Indian data.

Candidate sources for regional calibration follow. Decision 3 governs every enabled model.

- United States, EU-27, United Kingdom: smoking and body-mass rows from Jha 2013, Pirie 2013, and the Global BMI Mortality Collaboration.
- India: smoking rows from Jha et al., NEJM 2008 (ages 30 to 69, by sex) and body-mass rows from Pednekar et al. 2008 (underweight bands; no excess above 25).
- China: no row is enabled yet. Chen et al. 2015 gives smoking figures for urban and rural men only, and the profile has no urban or rural input. Task 2.1 reads the full text for a national figure by sex. Until then a profile in China uses the baseline table.
- Other countries: baseline table only.

The body-mass bands for a country come from the row set of that country, so the band limits can differ.

### 6. The profile is in a device-only store

The profile is not part of the ledger book, so it cannot enter personal sync, shared books, or book exports. It is a small encrypted file in the app's device-only storage area, excluded from device backup in the same way as the other device-only files. The app calculates the estimate on demand. Only the enabled widget snapshot and scheduled reminder hold display values. Profile deletion also revokes those outputs.

State ownership: one main-actor observable model in `VeyrandiApplication` owns the loaded profile and publishes the current estimate. Views read it. The engine call is synchronous and cheap (one pass over the age rows and a closed-form tail), so it needs no task and no cancellation.

Alternative: store the profile in the ledger book and filter it from sync. Rejected, because one missed filter would send health data to iCloud.

### 7. Two entry points

The owner selected both paths. The first-launch flow (`App/NativeFirstLaunchView.swift`, F-067) gets one optional step that offers the minimal profile: country, birth year, life-table choice, with a skip action. It asks for no habit. The full profile, with the optional inputs, the estimate, and its detail, is a new part of Settings › Privacy › Personal facts. The share appears where the earning-time equivalent appears today.

### 8. No schema compatibility work

The profile file and the bundled resources are new. The pre-release policy applies: no migration and no reader for an older format.

### 9. Activity and alcohol are profile inputs

The owner selected physical activity and alcohol in addition to smoking and body mass.

- Physical activity: rows from Arem et al. (JAMA Intern Med 2015; pooled cohorts from the United States and Europe) for the United States, the EU-27, and the United Kingdom. The bands are multiples of the recommended minimum of activity. The figures were read in the abstract; task 2.1 records each band.
- Alcohol: Wood et al. (Lancet 2018) gives years lost at age 40 for each band. Task 2.1 checks the full text. Decision 3 applies even if the paper gives a relative hazard.

Physical activity and body mass can share effects. Use both only where the model validates that combination. Independent published ratios do not establish their joint effect.

### 10. Money and time rate

The owner asked for minutes of life for each unit of money, and the reverse. This is the earning basis of F-144 shown as a rate: minutes for one currency unit, and the amount for one hour, with a two-way converter. It needs no profile and no table. The wording rule of the spec applies: the text names work time.

### 11. Financial independence delay

Use the person's yearly spending `E`, yearly saving `S`, current savings `P`, withdrawal rate `w` and real yearly return `r`. Require finite inputs, nonnegative spending and cost, positive saving and withdrawal rate, and a return above −100%. A one-time cost reduces `P` by its amount. A recurring yearly cost increases `E` and reduces `S` by its amount. Check the inputs again after the cost.

For each scenario set the target to `T = E / w`. If `P ≥ T`, the time to target is zero. Otherwise use end-of-year saving and report fractional years. At zero return use `N = (T - P) / S`. At nonzero return, the target is unreachable if `S + rP ≤ 0`, or if `r < 0` and `T ≥ S / (−r)`. For a reachable target use `N = log1p(r × (T − P) / (S + rP)) / log1p(r)`. Report the difference between the two times (with cost minus without cost). Report an unavailable reason if either scenario is invalid or has no finite time to target.

The app has no hidden default for `w` and `r`. The input screen shows two published reference values for `w`: 4% (Bengen 1994, United States data) and 2.31% (Anarkulova et al. 2025, 38 developed countries, 5% chance of ruin). The result is a scenario and is labelled as one; it reuses the saving inputs of F-145 where they exist.

### 12. Healthy years

Healthy years need a source that gives healthy life years by age, or ill-health prevalence by age for the Sullivan method. Eurostat `hlth_hlye` (2024, EU-27 except Luxembourg) has confirmed reuse terms; the research did not read which ages it gives. WHO healthy life expectancy has conflicting terms and is not used. The first slice therefore shows healthy years only where task 2.7 confirms an approved source and a method, and shows "unavailable" elsewhere. The remaining life time does not depend on it.

### 13. Positioning: fatalism and self-reflection

The owner decided on 2026-11-27 to change the positioning: the app reminds the person that time is finite and asks the person to reflect on a cost. This replaces the earlier rule that a cost is only a monetary equivalent.

- Wording: the work time of a cost is "hours of your life" and "days of your life". One day of life is 24 hours of work time, so 240 work hours read as 10 days. This is the larger and more direct number, and it is literal: the person lived those hours at work.
- The truth boundary stays: the app does not say that a purchase shortens life or moves the time of death. The research found no causal support (Cesarini et al., QJE 2016), so such a text would be false.
- Counter: keep the calculation date, its time zone and the data version in the profile. Set them on the first available estimate, on a change to an estimate input, or when a new applicable table or coefficient version first takes effect. Calculate the median and range at the age on that date, using 1 July of the birth year for the birthday. Round the median years × 365.25 to the nearest day, with halves up. Subtract elapsed Gregorian calendar days in that time zone, with a floor of zero for elapsed days and for the result. A birthday, relaunch or clock change does not reset the calculation date. Show "about" and the range labelled with its calculation date next to the count. The current-age estimate and the cost share continue to use today's age.
- Surfaces: each cost row and detail, each period total, a question in the purchase check (F-260), a widget, and a local reminder. The life time in cost views needs only the earning basis; the counter and the share need the profile.
- The widget and the reminder have separate opt-ins. Each explains that Apple may display the counter and period work-time total on a lock screen or paired device. The app publishes only display values and their dates to each enabled output. A widget marks them privacy sensitive and follows `show-amounts-in-widgets`. The app schedules local reminders for specific dates and refreshes them on relevant input changes. Each total identifies its period and last update.
- Hide amounts applies before visual and spoken presentation. It covers work-time equivalents, cost shares, rates, conversions and financial independence figures on all screens, including period totals and planned costs. Showing amounts again uses the current calculation.
- The purchase check states the life time with no question. The question "was it worth this time?" appears only after the fact: in the period total on Overview, in the month review, and in the detail of a cost of more than one day of life (owner answers of 2026-11-27, decision 15).

Evidence limits, from the research: no study tested a price shown as life time; the effect of mortality reminders on spending did not replicate (Many Labs 4); no study measured distress from a personal remaining-life number. The effect of this positioning on behaviour and on wellbeing is therefore unknown.

### 14. Interface placement

No new root destination. Each value appears in a screen that exists. The placement was planned from the current code on 2026-11-27; the layouts were read by file and by screen text, not in full, and no SwiftUI prototype exists yet.

Default earning basis. Today a work-time comparison takes its own price, net earnings, and paid hours, or one job from Life tools (`NativeOverviewWorkInsightEditor`). A life time at each cost needs one basis for the whole space. The person selects one job or enters one rate; the choice is in Personal facts and in the first-launch offer. Each existing comparison keeps its own inputs.

| Screen | Addition | Existing anchor |
| --- | --- | --- |
| Transactions list | In the life-time unit, the life time in place of the amount of an expense, in the short form "6 h" or "1.5 d" | `NativeTransactionRow`; the row keeps one value |
| Transaction detail | One row with the life time and, from 0.01%, the share; the row opens the calculation | The detail page |
| Overview lead | The period total as an inline chip of the summary sentence | Section 1: at most one summary sentence for each screen, with optional chips |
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
- Hide amounts covers each value, as decision 13 states.

Order of work, so that each stage is usable alone:

1. Default earning basis, and the life-time wording in the rows, the detail, the purchase check, and the converter. This stage needs no profile.
2. The profile, the estimate, the day-count block, and the share.
3. The category report in life time and the month story page.
4. The widget and the reminder.
5. The financial independence delay and healthy years.

Not planned yet: the iPad and Mac layouts of these additions, and the exact visual form of the day-count block and of the row value. Those need a SwiftUI comparison under `.agents/skills/ios-ui-prototype/SKILL.md`.

### 15. The display unit switch

The owner decided on 2026-11-27: the list does not show two values. One switch changes the unit of each cost in the whole app between money and life time. It is in a prominent place on the main screen, it is a unique and visible element with color, Metal animation, and an effect on the whole screen, and one action always returns to money.

The element:

- Place: the Overview lead, next to the period control. It is a floating Liquid Glass control, which section 9 allows for a control. It has two states: the currency sign and an hourglass glyph.
- While the life-time unit is selected, the same control is on each root screen in the same position. This gives the return in one action from each place.
- Without a default earning basis, the control opens the selection of the basis. It has no helper text.

The effect, built on what exists (`VeyrandiEffects.metal`, the aurora of the Lumen foundation):

- The color comes from the light, not from new colored surfaces. The aurora has the moods `surplus`, `deficit`, and `neutral` today. The life-time unit adds one mood, `life`, on each root screen. The rule "neutral first" for content color stays.
- On a change, a ring of light starts at the control and grows to the edges of the screen. Behind the ring the aurora has the new mood. The ring refracts the content a little as it passes, as one layer effect that runs only during the transition.
- Each cost value changes its unit when the ring reaches it, with a numeric content transition. The current on Overview keeps its threads: the proportions are the same in each unit.
- The return runs the same effect back to the control.
- Soft and spring-like, as section 10 requires; about 0.9 seconds; one haptic at the start.

Limits and fallbacks:

- Reduce Motion: a cross-fade of the values and of the light, with no ring.
- Low Power Mode or no shader support: the same cross-fade.
- Reduce Transparency and Increase Contrast: the aurora rule of the Lumen foundation applies (40%, or lower for the contrast floor). The state stays clear by the unit on each value and by the control.
- Hide amounts: the values stay hidden and the aurora stays neutral, as the mood table requires.
- The `life` mood is dusk (owner answer of 2026-11-27): indigo, deep purple, and cool silver. It is close to the `neutral` mood (azure, violet, sky), so the values must make the two moods different at a glance; the SwiftUI comparison of task 5.10 checks this in light and dark. The colors must pass `LumenAuroraContrastTests`; `color-tokens.json` owns the values.

What changes unit (owner answer of 2026-11-27): each amount in the reporting currency. A cost is life that the person spent, an income is time that the person worked, and a balance is time that the person has stored, for example "4 months on the accounts". A negative balance keeps its sign. This is one rule for the whole app: time behaves as one more display currency. An amount in an original currency next to it stays in that currency. Amount entry always uses money. Widgets that show amounts stay in money in each unit; only the day-count widget shows life-time values. The unit is display state on the device; it is not synced and it does not change a record, an export, or an AI request.

Rules of `DESIGN.md` that this decision changes, each with a decision-log entry: the tone test of section 1 for life-time text; "the other four roots show the neutral mood" in the Lumen foundation; the mood table; and section 10 for a whole-screen effect.

## Risks / Trade-offs

- [The number looks more exact than it is] → Show a range first, whole years only, with the "group, not you" statement on the same screen.
- [Distress from a remaining-life counter, a reminder, or life-time wording at each cost] → The profile, the widget, and the reminder are each opt-in; a saved “Show day count in Personal facts” switch controls the in-app count independently of widget and reminder choices; one action deletes the profile. The owner accepts this risk as part of the positioning. The research found no evidence in either direction.
- [A widget or a notification shows a remaining-life number on the lock screen to other people] → Both outputs start off. Hide amounts and the app lock revoke the published values. The app removes its snapshots and notification requests, clears delivered life-time reminders, and requests a widget reload. A previous render can remain until the system refreshes it. The app cannot recall a value that a person has already seen.
- [Life-time wording at each cost becomes noise] → A row shows one value; the unit switch selects it. The question appears only after the fact and only in three places.
- [A whole-screen shader effect costs frames or battery] → It runs only during the transition; the fallback is a cross-fade. Measure it on a device before release.
- [A person forgets that the life-time unit is on and misreads a value] → Each value carries its unit, the light has its own mood on each root screen, and the switch is on each root screen.
- [Health data law can apply even on device] → The owner decided on 2026-11-27 that the app needs no legal review or approval: it is open and gives no medical recommendation. The profile inputs stay on the device. The creation screen explains storage, and each system output explains its display scope at opt-in. The privacy manifest and the App privacy answers are still reviewed, as `AGENTS.md` requires for collected data. The research did not confirm the legal status of on-device-only processing; this risk is accepted.
- [The UN table for China, India, and other countries with incomplete death registration is a model estimate] → The estimate detail states it; the range is shown first.
- [The licence notice was read in one WPP data file, not in the life table file itself] → Task 2.4 reads the notice in the life table file before the table is bundled. CC BY 3.0 IGO requires attribution and a statement that the data were adapted.
- [China: health data is sensitive personal information under PIPL Article 28, with separate consent (Article 29) and a prior impact assessment (Article 55); the App Store in mainland China requires an ICP filing number for some apps] → The risk factors stay off in China until these rules are reviewed; the baseline needs only country, birth year, and life-table choice. Whether a developer is a handler when data stays on the device is not settled by the sources.
- [India: the Digital Personal Data Protection Act 2023 has no health category, and most of its Rules take effect about May 2027; the older rules that treat health information as sensitive stay in force until then] → Review before India support.
- [Reference-group ratios can distort population survival] → Use the population table until the target group has a validated calibration.
- [Coefficients come from US and European cohorts] → The detail shows the study population of each coefficient.
- [A small share such as 0.002% has little meaning for a small purchase] → Period totals give the larger, more useful values. The precision for a very small share is an open question; the spec has no display threshold until the owner decides.
- [Review rejection under guideline 1.4.1] → Sources and method are in the app; no accuracy claim; not-medical-advice statement.

## Open Questions

Resolved by the owner on 2026-11-27:

- Entry point: both, a first-launch offer of the minimal profile and the full profile in Personal facts.
- Denominator of the share: calendar time.
- Small shares: below 0.01% show work time only.
- Limits of `m`: 0.5 to 5.
- Legal review: not required.
- Extra factors: physical activity and alcohol.
- Table type: the period table for 2023.
- Extra methods: the money and time rate, the financial independence delay, and healthy years.
- Countries: the UN table for all countries.
- Positioning: spent-life wording, a day counter from the median, and life time at each cost, in period totals, before a planned cost, in a widget, and in a reminder.

Open:

- Which ages does Eurostat `hlth_hlye` give, and is a healthy-years value possible for other ages? Task 2.7 answers this.

Resolved by the owner on 2026-11-27 (second round):

- Tone: direct challenge. The app addresses the person and can ask whether the time was worth it.
- Purchase check: the life time only, with no question.
- The question appears in the period total on Overview, in the month review, and in the detail of a cost of more than one day of life.
- Counter: "≈".
- List: one display unit switch for the whole app, as decision 15 describes.
- Day-count block: added to Overview when the profile first has an estimate.
- Change structure: split by stage into separate changes. Task 1.5 does the split.
- Scope of the unit: all amounts in the reporting currency.
- The `life` mood: dusk.
- Widgets: money widgets stay in money.
