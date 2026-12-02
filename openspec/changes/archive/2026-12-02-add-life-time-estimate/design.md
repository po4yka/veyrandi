## Context

This is stage 2 of the life-time work. It adds the opt-in life-time profile, the life-table baseline, the risk adjustment, the group range, the share of a cost, the remaining-time counter, and the day-count block. It depends on `add-life-time-display`: the share uses the default earning basis of that change, and the wording of that change names the work time. The earlier single change was split by stage, as the owner decided on 2026-11-27.

The entry point is Settings › Privacy › Personal facts (`Sources/VeyrandiUI/Preferences/NativePersonalFactsHub.swift`). `docs/brand-origin.md` states today that the app does not measure a remaining lifespan; this change reverses that statement.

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
- A claim that a purchase or a saving changes the length of life. Naming the work time of a cost as spent life is a goal of `add-life-time-display`, not this claim.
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

Implementation record (2026-12-01): the gate was applied to the four studies of task 2.1. None gives the prevalence of a factor level for a named country, sex, and age, and none validates predicted against observed absolute all-cause mortality for a 2023 national population. So no model qualifies. The app bundles no model, the profile offers no risk factor, and each estimate uses the population table. The engine keeps the gate: a model without a calibration record, a model for another country, life-table choice, or table version, and a combination of stated levels without its own model do not change a probability.

### 4. Smoking and body mass are candidate inputs

Smoking and body-mass studies supply candidate factors. The former-smoker and alcohol bands also need verification in the full papers. Offer a level only when its coefficient source and applicable calibration are both available.

Implementation record (2026-12-01), full texts read for task 2.1:

- Jha et al., NEJM 2013: only the abstract was read (the journal site refused the request and the paper is not in PubMed Central). Current against never smokers at ages 25 to 79: hazard ratio 3.0 for women and 2.8 for men. The former-smoker ratios by sex were not read; they are not available.
- Wood et al., Lancet 2018 (full text, PMC5899998): 599,912 current drinkers in 83 studies; never-drinkers are not in the main analysis. The all-cause hazard ratio for each band is only in a figure; the text gives years of life lost at age 40. No ratio for a band was read; the alcohol bands are not available.
- Arem et al., JAMA Intern Med 2015 (full text, PMC4451435): six cohorts from the United States and Europe, reference 0 MET-hours a week. All-cause hazard ratios: 0.80 (0.1 to below 7.5), 0.69 (7.5 to below 15), 0.63 (15 to below 22.5), 0.61 (22.5 to below 40), 0.61 (40 to below 75), 0.68 (75 and more). The rows by sex were not read.
- Chen et al., Lancet 2015 (full text, PMC4691901): ages 40 to 79, smokers against never smokers. Men in the China Kadoorie Biobank: 1.33 (rural 1.22, urban 1.65). Women: 1.51 (rural 1.40, urban 1.72). The cohort covers 10 study areas and gives no national figure by sex.

These are ratios against a reference group. Decision 3 does not let them scale a population table, so no row is enabled.

The bundled model records the primary publication, study population, reference group, and read date with the calibration record in decision 3.

### 5. Tables are a bundled compact resource with a terms record

Each table file holds `q` by single age for one country, one sex choice, and one reference year, with source name, source URL, terms name, and the date the terms were read. A build-time tool converts the source files to this format; the source files stay out of the repository when their terms forbid redistribution of the original. The first set uses one source for all countries: the United Nations World Population Prospects 2024 single-age life tables, for female, male, and both sexes, with the latest estimate year (2023). The notice inside a WPP 2024 data file reads "made available under a Creative Commons license CC BY 3.0 IGO", read on 2026-11-27 in `WPP2024_GEN_F01_DEMOGRAPHIC_INDICATORS_COMPACT.xlsx`. This licence permits commercial use with attribution. The UN site terms speak of personal, non-commercial use for site content; the notice in the data file is the more specific text, and this design relies on it. Period tables are used. The estimate detail states that a period table does not include future mortality improvement.

One source gives one converter, one file shape, and a combined table for each country. The source files are large (the single-age estimates workbook is about 293 MB), so the build-time tool reads them outside the repository and writes only the compact table.

Implementation record (2026-12-01): `tools/life_tables.py` reads the three WPP 2024 workbooks `WPP2024_MORT_F06_1_SINGLE_AGE_LIFE_TABLE_ESTIMATES_BOTH_SEXES.xlsx`, `..._F06_2_..._MALE.xlsx`, and `..._F06_3_..._FEMALE.xlsx`. Each workbook has this notice on its data sheet: "© July 2024 by United Nations, made available under a Creative Commons license CC BY 3.0 IGO: http://creativecommons.org/licenses/by/3.0/igo/". The tool stops when a workbook has no such notice or when the notices differ, and it writes the notice into the bundled file. The bundled file `Sources/VeyrandiApplication/Resources/LifeTables.json` holds 711 tables for 237 countries and areas: the probability of death for ages 0 to 99 as parts per 100 million (the eight decimal places of the source) and the death rate of the open class 100+. The tool leaves out a table when the life expectancy at age 0 from the compact values differs from the source value by more than 0.2 years; no table was left out.

Alternative: national and regional sources (Eurostat, ONS, CDC NCHS) for the countries that have them. Deferred, because each adds a converter and a file shape. They stay as approved fallback sources with confirmed terms, and the tool test compares the WPP result with them.

### 6. All countries use the UN table, and the estimate states its quality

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

Implementation record (2026-12-01): the per-country source is the WPP 2024 metadata workbook, File 0-2 "List of sources of data by demographic components and estimation methods" (`WPP2024_F02_Metadata.xlsx`, sheet `Overall_Mortality`). A country has no model-estimate mark only when a row with the data process VR (vital registration) has registered deaths in use, no row has the age pattern "Model-based", and no row has registered adult deaths adjusted with death distribution methods. A country with no row has the mark. The result: 186 of 237 countries and areas have the mark, and 51 do not. China, India, and Georgia have the mark; Germany, the United Kingdom, the United States, and the Russian Federation do not. The UN column `Age_Specific_Type_of_Pattern` alone gives "Empirical" for China and India, because their sample registration systems count as empirical data; the rule above follows the wording of the spec ("incomplete death registration or surveys"), so it is stricter than that column. Six areas have no row (CF, EH, GM, KM, SO, VA) and have the mark.

The WPP single-age table ends with the open class 100+. Bundle its start age and finite positive death rate `M` once. The supported age at entry remains 0 through 110. Continue survival beyond age 110 until each required percentile is known. Use the annual probability `1 - exp(-M)` in the open class and apply the matched age-specific adjustment from decision 3.

Within each tail interval of constant multiplier `m`, survival after `k` years is `S_start × exp(-k × M × m)`. For an unreached survival threshold `p`, the first whole year in the interval that crosses it is `ceil(log(S_start / p) / (M × m))`. If the interval ends earlier, carry survival to the next interval. This also handles a profile that starts inside the open class, with initial survival 1. A source with an invalid open-class rate cannot be bundled.

### 7. Coefficients are regional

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

### 8. The profile is in a device-only store

The profile is not part of the ledger book, so it cannot enter personal sync, shared books, or book exports. It is a small encrypted file in the app's device-only storage area, excluded from device backup in the same way as the other device-only files. The app calculates the estimate on demand. Only the enabled widget snapshot and scheduled reminder hold display values. Profile deletion also revokes those outputs.

State ownership: one main-actor observable model in `VeyrandiApplication` owns the loaded profile and publishes the current estimate. Views read it. The engine call is synchronous and cheap (one pass over the age rows and a closed-form tail), so it needs no task and no cancellation.

Implementation record (2026-12-01): the module contract does not let `VeyrandiApplication` import Observation. `NativeLongevityModel` in `VeyrandiApplication` is a value type that owns the loaded record and calculates the estimate; the main-actor observable wrapper `NativeLongevitySession` is in `VeyrandiUI`, as `NativeLifeSession` is. The file protection is `completeFileProtection` with the backup exclusion, the same as the other device-only files. The file keeps two flags with no profile: the answered first-launch offer and the day-count block that was added once.

Alternative: store the profile in the ledger book and filter it from sync. Rejected, because one missed filter would send health data to iCloud.

### 9. Two entry points

The owner selected both paths. The first-launch flow (`App/NativeFirstLaunchView.swift`, F-067) gets one optional step that offers the minimal profile: country, birth year, life-table choice, with a skip action. It asks for no habit. The full profile, with the optional inputs, the estimate, and its detail, is a new part of Settings › Privacy › Personal facts. The share appears where the earning-time equivalent appears today.

Implementation record (2026-12-01): the offer is one screen before the first screen, with Skip and Save, on the first launch of the device. The share shows in the record detail, the purchase check, and the converter. A row shows only the selected unit.

### 10. No schema compatibility work

The profile file and the bundled resources are new. The pre-release policy applies: no migration and no reader for an older format.

### 11. Activity and alcohol are profile inputs

The owner selected physical activity and alcohol in addition to smoking and body mass.

- Physical activity: rows from Arem et al. (JAMA Intern Med 2015; pooled cohorts from the United States and Europe) for the United States, the EU-27, and the United Kingdom. The bands are multiples of the recommended minimum of activity. The figures were read in the abstract; task 2.1 records each band.
- Alcohol: Wood et al. (Lancet 2018) gives years lost at age 40 for each band. Task 2.1 checks the full text. Decision 3 applies even if the paper gives a relative hazard.

Physical activity and body mass can share effects. Use both only where the model validates that combination. Independent published ratios do not establish their joint effect.

### 12. Day count and interface placement

Store the calculation date, time zone, and data version with the profile. Use 1 July of the birth year for the birthday. Round the median years × 365.25 to the nearest day, with halves up. Subtract elapsed Gregorian calendar days in the saved zone. Use zero as the lower bound for elapsed days and for the result. Restart the count only when an estimate input or the applicable data version changes. Show "≈" and label the range with its calculation date. Use the current age for the group estimate and the cost share.

Personal facts holds the profile, group estimate and day count. First launch offers the minimal profile. The Overview dashboard holds the day-count block. Compare its SwiftUI variants on iPhone and iPad and record the selected layout here. For the cost share, use the default earning basis from the `life-time-display` capability.

Owner selection (2026-12-01): the Span variant. The block has the full width. It shows the range in years first ("30 to 50 years"), a band from the 10th to the 90th percentile with a mark at the median, the day count with "≈" as the secondary value, and the caption with the calculation date. The block is one button that opens the life-time estimate page. The compared variants were Tile (a small tile in the tile grid) and Line (the count as the large figure); `evidence.md` has the comparison. The stills are in `.local-output/life-time-estimate/day-count/`.

Owner decisions of the same day: the change adds the kind "day count" to the requirement "Dashboard block identity" of `service-models`; the model-estimate mark keeps the rule of decision 6 (186 of 237 countries and areas).

## Risks / Trade-offs

- [The number looks more exact than it is] → Show a range first, whole years only, with the "group, not you" statement on the same screen.
- [Distress from a remaining-life counter, a reminder, or life-time wording at each cost] → The profile, the widget, and the reminder are each opt-in; a saved “Show day count in Personal facts” switch controls the in-app count independently of widget and reminder choices; one action deletes the profile. The owner accepts this risk as part of the positioning. The research found no evidence in either direction.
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
- Countries: the UN table for all countries.

Resolved by the owner on 2026-11-27 (second round):

- Counter: "≈".
- Day-count block: added to Overview when the profile first has an estimate.
- Change structure: split by stage into five changes: `add-life-time-display`, `add-life-time-estimate`, `add-life-time-reports`, `add-life-time-outputs`, and `add-life-time-scenarios`. The split is complete, so the task that asked for it is removed from the task list.

Open: none.
