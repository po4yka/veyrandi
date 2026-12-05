# Evidence: add-life-time-denominator

## 1.1 Publisher notes and terms (read 2026-12-05)

Result: no term blocks the change. Three facts change the plan of the design; the tool and the text follow them.

### Eurostat

- Copyright notice (https://ec.europa.eu/eurostat/web/main/help/copyright-notice): reuse of statistical data is authorised for commercial or non-commercial purposes when the source is acknowledged. When a reuse modifies the data, the modification must be stated, with a disclaimer that Eurostat is not responsible for it. A customised dataset cites the dataset code and the access date. Data of countries that are not EU, EFTA, or official candidate countries must not be reused commercially. Consequence: the tool drops the United Kingdom (`UK`, wave 2010), and About says that the values are derived by the app and that Eurostat is not responsible for them. Norway (EFTA), Serbia, and Turkey (candidates) stay.
- `tus_20_esms` (https://ec.europa.eu/eurostat/cache/metadata/en/tus_20_esms.htm, metadata updated 2026-08-10): fieldwork from 2019 (EE) to 2025 (HU); DE 2022. Two diary days per person (one weekday, one weekend day) over a 365-day period; NL used 7 days. Some countries collected data during the COVID-19 pandemic, which can affect the results; the notes give no more detail. Cells from fewer than 20 observations are missing (`:`) and values from fewer than 50 observations carry the flag `u`. Time spent is the mean over all persons. Persons aged 10 and over in private households. No dataset-level reuse notice.
- `tus_00_esms` (https://ec.europa.eu/eurostat/cache/metadata/en/tus_00_esms.htm, updated 2024-04-24): wave 2000 (1998 to 2006) and wave 2010 (2008 to 2015). Two diary days per person. Cells from fewer than 25 observations are `:u`. `tus_00age` covers ages 15 and over. No pandemic note. No dataset-level reuse notice.
- The tool keeps a value with the flag `u` (decision 3 counts a band with a value as complete) and drops a missing cell. The detail names the survey and the wave, so the person can find the flag in the source.

### US BLS ATUS 2025

- Copyright (https://www.bls.gov/opub/copyright-information.htm): public domain; BLS asks to be cited as the source.
- Table 3 (https://www.bls.gov/news.release/atus.t03.htm) has no sleep column; its nearest column is personal care. It has a leisure and sports column for each age band, for both sexes together and for men and for women in each age band (15-19, 20-24, 25-34, 35-44, 45-54, 55-64, 65-74, 75 and over). Consequence: leisure comes from table 3 by sex and age; the fallback of decision 8 (both sexes use the band value) is not necessary.
- Table 11 (https://www.bls.gov/news.release/atus.t11.htm) is not a leisure table: it gives waking hours alone or with others for 2019 and 2020. The current release has tables 11A and 11B for leisure by selected characteristics. The change does not use table 11.
- Table 1 (https://www.bls.gov/news.release/atus.t01.htm) gives sleeping by sex for all persons 15 and over: total 9.03, men 8.93, women 9.13 hours per day (includes naps and spells of sleeplessness). Consequence: the US sleep comes from table 1, not table 3.
- Technical note (https://www.bls.gov/news.release/atus.tn.htm): averages per day include all respondents; activity totals include related travel. ATUS leisure therefore includes leisure travel, but HETUS leisure excludes it. The detail names the source of each entry.

Values used for the US entry (hours per day, 2025 annual averages):

| Band | Leisure, total | Leisure, men | Leisure, women |
| --- | --- | --- | --- |
| 15-19 | 5.66 | 6.83 | 4.43 |
| 20-24 | 4.67 | 4.78 | 4.56 |
| 25-34 | 4.50 | 5.01 | 3.99 |
| 35-44 | 3.89 | 4.09 | 3.70 |
| 45-54 | 4.30 | 4.67 | 3.93 |
| 55-64 | 5.21 | 5.58 | 4.86 |
| 65-74 | 6.90 | 7.42 | 6.43 |
| 75+ | 7.39 | 8.09 | 6.85 |

Sleep: total 9.03, men 8.93, women 9.13, the same for each band.

## 1.2 Time-use tool

- `python3 -m unittest tools/tests/test_time_use.py`: 7 tests, exit 0 (2026-12-05). The tests cover the wave choice, the 2010 fallback, no entry for incomplete waves, the code `EL → GR`, the excluded UK, the US entry, and the estimate entry (spec scenarios "Wave choice", "Incomplete wave", "United Kingdom", "US sleep for every band", "Estimate entry").

## 1.3 Bundled table

- Downloaded on 2026-12-05: `tus_20age` (updated 2026-07-29) and `tus_00age` (updated 2024-03-22), unit `TIME_SP`, from the Eurostat dissemination API. Command: `tools/time_use.py --tus20 tus_20age.json --tus00 tus_00age.json --atus tools/time_use_atus.json --terms-read 2026-12-05 --output Sources/VeyrandiApplication/Resources/TimeUse.json`.
- Result: 63 entries. Wave 2020 for AT, BG, DE, EE, FI, HR, HU, NL, NO, PL, RS (each sex and combined); wave 2010 for BE, ES, FR, GR, IT, LU, RO, TR; ATUS 2025 for the US; the estimate entry with a count of 11 for each sex.
- Sample values match the API: DE 2020 male 45-54 sleep 496 minutes (8:16); DE 2020 female 25-34 leisure 281 minutes (4:41); DE 2020 male 65-74 leisure 460 minutes (7:40).

## 2.1 to 2.3 Engine, loader, sleep reader

- 2.1: `Tests/VeyrandiCoreTests/Longevity/TimeUseTests.swift` covers the band sum, the part year, the top band, the estimate fallback, the gap under 15, the default base, and the personal sleep mean. 2.2: `Tests/VeyrandiApplicationTests/Longevity/NativeTimeUseTests.swift` covers the bundled table (DE 2020, FR 2010, US, no GB), the saved base, and the sleep reader with a fake source (allowed, not asked, failed read, no Health). Results: 4.1, package tests.
- 2.3: `project.yml` declares `INFOPLIST_KEY_NSHealthShareUsageDescription`; `App/InfoPlist.xcstrings` has the English and Russian text; `App/Veyrandi.entitlements` has the HealthKit capability with no clinical access. `tools/tests/test_health_privacy.py` (3 tests, exit 0) checks that only `NativeHealthSleep.swift` uses HealthKit, that it reads sleep analysis only and shares nothing, and that the project declares read access only. `config/module-imports.json` lets `VeyrandiIntegrations` import HealthKit. `verify-project.py --write`: see 4.1.

## 3.1 and 3.2 Screens

- 3.1: `UITests/NativeLifeTimeBaseTests.swift` covers the default base, the waking share label and survey line, the estimate for a country with no data (JP), the reason under 15, and hidden amounts with Apple Health sleep. Screen text test of `DESIGN.md` section 1: each row states one fact (the base, the hours a day, the source); the design review in 3.3 found no blocking item.
- 3.2: `testAboutCreditsTheTimeUseSources` checks the dataset codes, the BLS credit, and the Eurostat disclaimer. Result: 4.1, UI after the design fixes.

## Scenario map

| Scenario | Evidence |
| --- | --- |
| Share of a large cost | `LifeTimeShareTests.largeCostIsARangeOfTheRemainingLifeTime`; `TimeUseTests.allHoursKeepTheCalendarYear` |
| Share in waking hours | `TimeUseTests.shareInWakingHours`; UI `NativeLifeTimeBaseTests.testAWakingShareNamesItsBaseAndItsSurvey` |
| Hide a share | UI `NativeLongevityTests.testHiddenAmountsHideTheWorkTimeAndTheShare` |
| Linked refund | `LifeTimeShareTests.netCostAfterALinkedRefundSetsTheShare` |
| Default base | `TimeUseTests.defaultBaseIsAllHours`; `NativeTimeUseTests.baseIsSavedAndDefaultsToAllHours`; UI `NativeLifeTimeBaseTests.testTheDefaultBaseIsAllHours` |
| Country without time-use data | `TimeUseTests.countryWithoutDataUsesTheEstimateOfTheSex`; `NativeTimeUseTests.countryWithoutTimeUseDataUsesTheEstimate`; UI `NativeLifeTimeBaseTests.testACountryWithoutDataUsesTheEstimate` |
| Younger than 15 | `TimeUseTests.youngerThanFifteenHasNoTimeUseBase`; `NativeTimeUseTests.youngerThanFifteenHasNoTimeUseBase`; UI `NativeLifeTimeBaseTests.testAPersonYoungerThanFifteenSeesWhyTheBaseIsUnavailable` |
| Hide the base source | UI `NativeLifeTimeBaseTests.testHiddenAmountsHideThePersonalSleep` (the base picker stays, the hours line is absent) |
| Free hours across two bands | `TimeUseTests.freeHoursAcrossTwoBands`; part year: `TimeUseTests.partYearUsesTheBandOfThatYear` |
| Top band | `TimeUseTests.topBandCoversEachLaterAge` |
| Wave choice | `test_time_use.TimeUseTests.test_complete_2020_bands_use_wave_2020`; `NativeTimeUseTests.bundledTableHasOneEntryForEachCountryAndSex` |
| Incomplete wave | `test_time_use.TimeUseTests.test_empty_2020_band_uses_wave_2010` |
| United Kingdom | `test_time_use.TimeUseTests.test_country_codes_and_excluded_countries`; `NativeTimeUseTests.bundledTableHasOneEntryForEachCountryAndSex` |
| US sleep for every band | `test_time_use.TimeUseTests.test_us_entry_uses_sleep_of_the_sex_for_every_band`; `TimeUseTests.usSleepAppliesToEveryBand` |
| Estimate entry | `test_time_use.TimeUseTests.test_estimate_entry_is_the_median_of_the_2020_entries` |
| Sleep from Apple Health | `TimeUseTests.sleepFromAppleHealthIsTheMeanOfNightsWithSamples`, `TimeUseTests.personalSleepReplacesTheBandSleepOfTheWakingBaseOnly`, `NativeTimeUseTests.sleepFromAppleHealth`; UI `NativeLifeTimeBaseTests.testHiddenAmountsHideThePersonalSleep` (detail names Apple Health and the 30 nights) |
| Too few nights | `TimeUseTests.tooFewNightsGiveNoPersonalSleep`; `NativeTimeUseTests.tooFewNightsUseTheSurvey` |
| Access not allowed | `NativeTimeUseTests.accessNotAllowedUsesTheSurveyWithoutAnError` |
| Hide the personal sleep | UI `NativeLifeTimeBaseTests.testHiddenAmountsHideThePersonalSleep` |

Requirement "Apple Health access": the request runs only from the button `native.longevity.base.health`, which the page shows only for the waking base (`NativeLifeTimeBaseSection`); `NativeLongevitySession.requestSleep` returns for any other base. `NativeHealthSleep` requests read access to `HKCategoryType(.sleepAnalysis)` only, with an empty share set, and its query filters `HKCategoryValueSleepAnalysis.allAsleepValues`. The session keeps the mean in memory (`personalSleepMinutes`); the profile record has no sleep field. Manual check by code reading; the privacy review is recorded under 3.3.

## 4.2 Spec verification

`veyrandi-automation:spec-verifier` mapped every scenario of the delta to a test. Partial coverage, recorded as checks by code reading:

- Younger than 15, "the share uses all hours": `LifeTimeShare(hours:estimate:denominator:)` gets `NativeLongevitySession.shareBase`, which returns `LifeTimeDenominator.allHours` for each failure of `denominator(on:)`.
- United Kingdom, "a GB profile uses the estimate": the table has no GB entry (`NativeTimeUseTests.bundledTableHasOneEntryForEachCountryAndSex`), and `LifeTimeDenominator.resolve` uses the estimate for each country with no entry (`TimeUseTests.countryWithoutDataUsesTheEstimateOfTheSex`).
- Too few nights, "the detail names the survey": `NativeLifeTimeBaseSection.source` writes the Apple Health line only when `personalSleepMinutes` is set; with a nil mean it writes the survey line.
- Access not allowed, "no error": `NativePersonalSleep.meanMinutes` returns nil for a source that was not asked or that fails; the page has no error text for sleep.
- Hide the personal sleep, VoiceOver: the hours row is not in the view tree when amounts are hidden, so VoiceOver has no sleep value to read.

Files outside the Impact list of the proposal: `config/module-imports.json` (the import allow-list must name HealthKit for `VeyrandiIntegrations`), `.codex/rules/veyrandi.rules` (the harness consistency test of `check.sh` requires each Python tool in both agent rule sets), `tools/time_use_atus.json` (the ATUS input of the tool, values from task 1.1), and one line of `UITests/NativeLifeTimeScenarioTests.swift` (the share row is one combined accessibility element after the design review, so the test finds it by identifier).

## 3.3 Reviews

Privacy review (`veyrandi-automation:privacy-reviewer`, 2026-12-05): no blocking finding. Results:

- Request at the point of use, one Health type (`sleepAnalysis`), an empty share set, no write, no Health value in logs, the profile file, sync, exports, or AI requests. `App/PrivacyInfo.xcprivacy` needs no change: the app does not collect Health data (it keeps one mean in memory and sends nothing), and HealthKit is not a required-reason API.
- Should fix, done: a guard test. `tools/tests/test_health_privacy.py` (3 tests, exit 0) checks that only `NativeHealthSleep.swift` uses HealthKit, that it reads `sleepAnalysis` only and shares nothing, and that the project declares read access only, in English and Russian.
- Should fix, covered: denied and revoked access. `NativeTimeUseTests.accessNotAllowedUsesTheSurveyWithoutAnError` covers no samples (denied or revoked), no request, a failed read, and no Health on the device.
- Should fix, owner action: enable HealthKit on the App ID before the next device or TestFlight build. Simulator builds do not check it; signing stays local.

Design and accessibility review (`veyrandi-automation:design-reviewer` with the ios-accessibility checks, 2026-12-05, renders from `.local-output/tests-ui-20261205T095707Z-92971.xcresult`): no blocking finding. Fixed in `758511a5e`:

- The Apple Health line stayed after a decline or with too few nights. It now shows only until the first request (`NativeLongevitySession.sleepRequested`).
- Russian picker options were in the case of the label. They are now nominative ("Все часы", "Часы бодрствования", "Свободные часы") under the label "База доли"; the source lines say "в стране «X»".
- Under 15, the waking and free options are disabled and the reason uses the secondary ink.
- The share rows were two accessibility elements. Each row is now one element, so VoiceOver reads the base with the share; the UI test checks the label of `native.lifeShare` again.

Not changed: the composition loads the sleep mean at launch as well as on the page, because a purchase check can show the waking share before the page opens. No Russian, xxL, or dark render of the base section; the Russian large-text audit test of the profile passed (below).

## 4.1 Checks

Revision `758511a5e` unless named. Logs are in `.local-output/` of the worktree.

| Check | Command | Exit | Log |
| --- | --- | --- | --- |
| Lint | `mise exec -- ./tools/lint.sh` | 0 | `.local-output/ltd/lint8.log` |
| Python tools | `python3 -m unittest tools/tests/test_time_use.py tools/tests/test_health_privacy.py tools/tests/test_harness_consistency.py` | 0 | `.local-output/ltd/py.log` |
| Package tests (Core, Application) | `build-gate -- swift test --jobs 4 --filter 'TimeUse|Longevity|HealthyYears|LifeTimeShare|NativeLifeTable'` | 0 (Core 69, Application 65 tests) | `.local-output/ltd/pkg4.log` |
| Package lane with warnings as errors | `mise exec -- ./tools/check.sh` after the merge of main and the session tests | 0, coverage 95.81% (91018 of 94997 lines) | `.local-output/ltd/check4.log` |
| Project | `mise exec -- python3 tools/verify-project.py --write` | 0 | `.local-output/ltd/verify2.log` |
| UI, targeted | `./tools/test-ios.sh ui VeyrandiUITests/NativeLifeTimeBaseTests VeyrandiUITests/NativeLongevityTests` on `22d0373e2` plus the type fix | NativeLongevityTests 18 passed; one assertion in NativeLifeTimeBaseTests fixed and rerun alone: passed | `.local-output/tests-ui-20261205T095707Z-92971.log`, `.local-output/tests-ui-20261205T104020Z-74342.log` |
| UI, after the design fixes | `./tools/test-ios.sh ui VeyrandiUITests/NativeLifeTimeBaseTests VeyrandiUITests/NativeLifeTimeScenarioTests` and three NativeLongevityTests methods (share, audit, Russian largest text) | 19 passed, 1 failed (see below) | `.local-output/tests-ui-*` of 2026-12-05 11:0x |
| UI, the 30 nights detail | `./tools/test-ios.sh ui VeyrandiUITests/NativeLifeTimeBaseTests/testHiddenAmountsHideThePersonalSleep` | 0, 1 passed | `.local-output/tests-ui-20261205T112426Z-87902.log` |

`check.sh` result: the first run on `c7bcc6055` failed the coverage gate (95.70% against 95.75%) because `NativeLongevitySession.swift` (88 lines) and `NativeHealthSleep.swift` (31 lines) had no package test. Fix: `Tests/VeyrandiShellTests/NativeLongevitySessionTests.swift` (5 tests: the waking share, the base under 15, no day, sleep only for the waking base, a refused request) and `NativeHealthSleep.swift` in the excluded files of `config/coverage-floor.json`, like the other system framework adapters (StoreKit, UserNotifications, CloudKit).

The Simulator was a dedicated "iPhone 17 iOS 27.0 life-time" (3BDF7D35-7F5E-4CFF-9293-436DFE56BFFB), because other sessions use the shared one.

Failed UI test: `NativeLifeTimeScenarioTests/testThePurchaseCheckOpensTheScenarioWhenNoneIsSet` fails twice (alone too, `.local-output/ltd/ui5.log`): the button `native.purchases.check.setScenario` does not appear. The test runs with no life-time profile, and this change does not touch the purchase check lines or the independence check. Not run on `main`, so it is not proven to be older than this change.

## 4.3 Validation

- `./tools/openspec.sh validate add-life-time-denominator --strict --no-interactive`: exit 0, "Change 'add-life-time-denominator' is valid".
