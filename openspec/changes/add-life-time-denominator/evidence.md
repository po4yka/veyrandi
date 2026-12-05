
## 1.2 Time-use tool

- `python3 -m unittest tools/tests/test_time_use.py`: 7 tests, exit 0 (2026-12-05). The tests cover the wave choice, the 2010 fallback, no entry for incomplete waves, the code `EL → GR`, the excluded UK, the US entry, and the estimate entry (spec scenarios "Wave choice", "Incomplete wave", "United Kingdom", "US sleep for every band", "Estimate entry").

## 1.3 Bundled table

- Downloaded on 2026-12-05: `tus_20age` (updated 2026-07-29) and `tus_00age` (updated 2024-03-22), unit `TIME_SP`, from the Eurostat dissemination API. Command: `tools/time_use.py --tus20 tus_20age.json --tus00 tus_00age.json --atus tools/time_use_atus.json --terms-read 2026-12-05 --output Sources/VeyrandiApplication/Resources/TimeUse.json`.
- Result: 63 entries. Wave 2020 for AT, BG, DE, EE, FI, HR, HU, NL, NO, PL, RS (each sex and combined); wave 2010 for BE, ES, FR, GR, IT, LU, RO, TR; ATUS 2025 for the US; the estimate entry with a count of 11 for each sex.
- Sample values match the API: DE 2020 male 45-54 sleep 496 minutes (8:16); DE 2020 female 25-34 leisure 281 minutes (4:41); DE 2020 male 65-74 leisure 460 minutes (7:40).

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

## 3.3 Reviews

Privacy review (`veyrandi-automation:privacy-reviewer`, 2026-12-05): no blocking finding. Results:

- Request at the point of use, one Health type (`sleepAnalysis`), an empty share set, no write, no Health value in logs, the profile file, sync, exports, or AI requests. `App/PrivacyInfo.xcprivacy` needs no change: the app does not collect Health data (it keeps one mean in memory and sends nothing), and HealthKit is not a required-reason API.
- Should fix, done: a guard test. `tools/tests/test_health_privacy.py` (3 tests, exit 0) checks that only `NativeHealthSleep.swift` uses HealthKit, that it reads `sleepAnalysis` only and shares nothing, and that the project declares read access only, in English and Russian.
- Should fix, covered: denied and revoked access. `NativeTimeUseTests.accessNotAllowedUsesTheSurveyWithoutAnError` covers no samples (denied or revoked), no request, a failed read, and no Health on the device.
- Should fix, owner action: enable HealthKit on the App ID before the next device or TestFlight build. Simulator builds do not check it; signing stays local.
