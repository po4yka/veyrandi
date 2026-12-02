# Evidence for add-life-time-estimate

State: implemented. Tested revision `153b924b1` (code and tests; later commits change only this change's documents).

## Verified data

### Studies (task 2.1, read on 2026-12-01)

| Study | Text that was read | Result |
| --- | --- | --- |
| Jha et al., N Engl J Med 2013;368:341-50 | Abstract only, through the Europe PMC record of DOI 10.1056/NEJMsa1211128. The journal site refused each request, and the paper is not in PubMed Central | Current against never smokers, ages 25 to 79, NHIS 1997-2004: hazard ratio 3.0 for women (99% CI 2.7 to 3.3) and 2.8 for men (2.4 to 3.1). Former-smoker ratios by sex: not read, not available |
| Wood et al., Lancet 2018;391:1513-23 | Full text, PMC5899998 | 599,912 current drinkers, 83 studies, reference band above 0 to 25 g a week. The all-cause hazard ratio of each band is only in Figure 1; no number was read. The text gives years of life lost at age 40. Alcohol bands: not available |
| Arem et al., JAMA Intern Med 2015;175:959-67 | Full text, PMC4451435 | Six cohorts, United States and Europe, 661,137 people, reference 0 MET-hours a week. Hazard ratios 0.80, 0.69, 0.63, 0.61, 0.61, 0.68 for the bands 0.1 to below 7.5, 7.5 to below 15, 15 to below 22.5, 22.5 to below 40, 40 to below 75, and 75 or more. The rows by sex were not read |
| Chen et al., Lancet 2015;386:1447-56 | Full text, PMC4691901 | Ages 40 to 79, smokers against never smokers. Men (China Kadoorie Biobank): 1.33; rural 1.22, urban 1.65. Women: 1.51; rural 1.40, urban 1.72. Ten study areas; no national figure by sex |

No appendix was read.

### Calibration gate (task 2.2)

No study gives the prevalence of a factor level for a named country, sex, and age, and no study validates predicted against observed absolute all-cause mortality for a 2023 national population. No model qualifies. The app bundles no model, the profile offers no risk factor, and the estimate uses the population table. Tests: `LongevityEngineTests.relativeRiskWithoutCalibrationIsRejected`, `modelForAnotherTableIsRejected`, `unvalidatedCombinationUsesThePopulationProbability`, `factorWithoutAVerifiedCoefficientIsNotOffered`.

### Life tables (tasks 2.3 and 2.4)

Source files, read on 2026-12-01 from `https://population.un.org/wpp/assets/Excel%20Files/`, kept outside the repository:

| File | SHA-256 |
| --- | --- |
| `WPP2024_MORT_F06_1_SINGLE_AGE_LIFE_TABLE_ESTIMATES_BOTH_SEXES.xlsx` | `8cccce36d62201ad1fd10a6ac4b7e96b6a3eddc5cadd7317596d40d516d825e6` |
| `WPP2024_MORT_F06_2_SINGLE_AGE_LIFE_TABLE_ESTIMATES_MALE.xlsx` | `90916fa8f0181f21697cf625091032dcdd2090e5a30c598fa8980a0014c54f9e` |
| `WPP2024_MORT_F06_3_SINGLE_AGE_LIFE_TABLE_ESTIMATES_FEMALE.xlsx` | `3e9f2fa2b012c60f412063bbaa97979b3741fe7f9bb556b061f7c5c49b88247a` |
| `WPP2024_F02_Metadata.xlsx` | `db2651dc8c911b2194ac5470acb9ba2690bd724569bcc2ca8cf015356e2c606f` |

Licence notice in each of the three life table workbooks (sheet "Estimates 2016-2023", cell E13): "© July 2024 by United Nations, made available under a Creative Commons license CC BY 3.0 IGO: http://creativecommons.org/licenses/by/3.0/igo/". The tool stops with no notice.

Command: `python3 -I tools/life_tables.py --female … --male … --combined … --metadata … --terms-read 2026-12-01 --output Sources/VeyrandiApplication/Resources/LifeTables.json`. Output: "237 countries, 711 tables, 186 model estimates, CC BY 3.0 IGO; open-class probability 0.1948 to 0.7199", no table left out. Bundled file SHA-256: `4ae4d0cc3d6a262dd738306094f6ed3c72252d456e4bc8c236fbc096de9b14dd`.

Data-source notes: the per-country source is the metadata workbook (sheet `Overall_Mortality`). The free-text notes of the WPP 2024 Data Sources document were read for China, India, Germany, the United Kingdom, the United States, the Russian Federation, and Georgia only. `design.md` decision 6 states the rule of the model-estimate mark.

Life expectancy at age 0, both sexes, 2023: published WPP value (column e(x) of the source workbook) and the value from the bundled table.

| Country | Published | From the bundled table |
| --- | --- | --- |
| China | 77.9529 | 77.95 |
| India | 72.0026 | 72.01 |
| Germany | 81.3777 | 81.38 |
| United Kingdom | 81.3015 | 81.30 |
| United States | 79.3043 | 79.31 |
| Russian Federation | 73.1541 | 73.16 |
| Georgia | 74.4965 | 74.50 |

### Comparison with national sources (task 2.5)

Life expectancy in years. WPP values come from the bundled 2023 tables. Read on 2026-12-01.

| Population | Sex | Age | WPP 2024, year 2023 | National source | Difference |
| --- | --- | --- | --- | --- | --- |
| United States | Total | 0 | 79.31 | 78.4 (CDC NCHS, NVSR 74-6, data year 2023) | +0.9 |
| United States | Male | 0 | 76.87 | 75.8 | +1.1 |
| United States | Female | 0 | 81.85 | 81.1 | +0.8 |
| United States | Total | 65 | 20.00 | 19.5 | +0.5 |
| United States | Male | 65 | 18.67 | 18.2 | +0.5 |
| United States | Female | 65 | 21.22 | 20.7 | +0.5 |
| United Kingdom | Male | 0 | 79.36 | 79.1 (ONS, National life tables UK, 2022 to 2024) | +0.3 |
| United Kingdom | Female | 0 | 83.21 | 83.0 | +0.2 |
| United Kingdom | Male | 65 | 18.95 | 18.7 | +0.3 |
| United Kingdom | Female | 65 | 21.34 | 21.2 | +0.1 |
| Germany | Total | 0 | 81.38 | 80.9 (Eurostat `demo_mlexpec`, 2023) | +0.5 |
| Germany | Total | 65 | 19.82 | 19.4 | +0.4 |
| France | Total | 0 | 83.33 | 82.9 | +0.4 |
| France | Total | 65 | 22.03 | 21.8 | +0.2 |
| Italy | Total | 0 | 83.72 | 83.3 | +0.4 |
| Italy | Total | 65 | 21.31 | 21.0 | +0.3 |
| Spain | Total | 0 | 83.67 | 83.8 | -0.1 |
| Spain | Total | 65 | 21.54 | 21.7 | -0.2 |
| Poland | Total | 0 | 78.63 | 78.2 | +0.4 |
| Poland | Total | 65 | 18.70 | 18.4 | +0.3 |

WPP has no EU-27 table. Eurostat gives 81.2 at age 0 and 20.0 at age 65 for the EU-27 total in 2023; the five largest member states stand for the EU in this comparison. The WPP 2024 values for 2023 were published in July 2024, before the final national data; they are higher than the national values by up to 1.1 years (United States, men). ONS gives no combined table in the bulletin; this was not confirmed in the data tables. The UK period differs (2022 to 2024 against 2023).

## Privacy review (task 4.3)

- Storage: the profile is one JSON file, `Application Support/Longevity/profile.json`, written with `completeFileProtection` and excluded from device backup. It holds the country, the birth year, the life-table choice, the saved day count with its date, zone, data version and range, and three flags.
- Privacy manifest: no change. The feature uses no required-reason API: it writes a file and sets `isExcludedFromBackup`; it reads no file timestamp, no disk space, and no `UserDefaults` value. `plutil -lint` of the four manifests is part of `./tools/check.sh`.
- Collected data: none added. The profile does not leave the device, so the collected data types of the manifest and the App privacy answers do not change. The repository has no document with the App privacy answers; the row "Life-time profile" in `docs/architecture/execution-and-privacy.md` records the control.
- Permissions: none. The profile reads no location, Health, or contacts data. The country field starts from the region of the device language settings and the person can change it.
- Text at profile creation: "The profile stays on this device. Sync, sharing, exports, and AI requests do not contain it." (English and Russian), on the Personal facts page and on the first-launch offer.
- Legal review: not required (owner decision of 2026-11-27).

## Privacy boundary (task 4.2)

| Boundary | Test with a profile present | What it proves |
| --- | --- | --- |
| Personal book sync | `VeyrandiIntegrationsTests/NativeLongevityBoundaryTests.personalBookSyncCarriesNoProfileAndNoEstimate` | Two devices sync a book through the real engine. The sealed envelopes and each file of both devices outside the profile folder hold no profile key. The second device has no profile file and no estimate |
| Book export | `…bookExportCarriesNoProfileAndNoEstimate` | The JSON export, the record CSV, and the opened protected backup hold no profile key. The archive is built from the ledger, so this test cannot fail without a code change that reads the profile; the source scan is the guard |
| AI request scope | `NativeConversationDomainTests.lifeTimeProfileAndEstimateStayOutOfTheRequest` | The prompt and the instructions with each domain on hold no profile key and no life-time text |
| Logs | `NativeLongevityBoundaryTests.failureLogCarriesNoProfileValue` | A failed load and a failed save reach the failure log with the stage, the error domain, and the code only |
| Diagnostics | `NativeLongevityBoundaryTests.diagnosticsStoreKeepsOnlyItsPayloadWithAProfilePresent` | The diagnostics store keeps only the MetricKit payload and the profile is in another folder. MetricKit builds the payload; the app adds nothing to it |
| Each boundary, static | `NativeLongevityBoundaryTests.codeThatSendsOrPublishesDataNeverNamesTheProfile` | No Swift file under the sync, export, analysis, AI, automation, diagnostics, widget, share extension, Mac, and system surface folders names a life-time profile type |
| Device backup | `NativeLongevityModelTests.profileFileStaysOutOfDeviceBackup` | The profile folder has the backup exclusion and holds only the profile file |

`veyrandi-automation:privacy-reviewer` (2026-12-01, static review, no build): no blocking finding. Its notes and their state: the source scan now includes `Widgets`, `Mac`, and `App/SystemSurfaces`; the backup exclusion is set on the profile folder before the write, so a failure cannot leave a written file with a failed save; the export and diagnostics tests are named and described for what they prove; the file stays after deletion with the two flags and no profile data. Not checked by the review: a running device, the real MetricKit path, and iCloud device backup behavior. The file protection class has no assertion: the host file system does not report it.

## Day-count block variants (task 5.7)

Question: how does the day-count block show an estimate that is a range, between the money blocks of Overview? Fixed: the "≈" on the count, the range with its calculation date, no date of death, no timer, no clock or hourglass imagery, one block that the person can hide and move.

| Variant | Axis | What it gives | Cost |
| --- | --- | --- | --- |
| Tile | Density | A small tile in the tile grid, beside Week and Net worth: the range, "≈ 14,610", "days" | The calculation date is only in the spoken label and in Personal facts; the count has the weight of a money tile |
| Line | Hierarchy: the count first | A full-width block: the count as the large figure, the range with its date as the caption | The single number looks more exact than it is; the block is the second largest figure on the page |
| Span | Hierarchy: the range first | A full-width block: "30 to 50 years" first, a band from the 10th to the 90th percentile with the median mark, the count as the secondary value | One more chart mark on the page; the count is small |

Each variant is one button with the spoken label "Life time. About 14,610 days. Range 30 to 50 years, calculated 1 Jul 2026" and opens the life-time estimate page. Synthetic values. Prototype: `Sources/VeyrandiUI/DesignSystem/LumenLabDayCountPage.swift` (DEBUG, design lab case `dayCount`). Stills on the iPhone 17 and the iPad Air 11-inch Simulators, iOS 27.0, light and dark: `.local-output/life-time-estimate/day-count/` (12 stills and 4 sheets).

References (Appllama, 2 screens examined; local stills only): a quit-smoking dashboard uses one large time figure as the hero of the page with one line below it; a heart-rate dashboard uses a titled card with a stepped mark. 60fps did not run (the server needs authorization). Mobbin was not used.

Not verified: VoiceOver speech, the largest text size, Reduce Transparency, and Increase Contrast for the variants; the variants were inspected as stills only.

Selection (owner, 2026-12-01): Span. `design.md` decision 12 records it.

## Scenarios and their tests

Core tests are in `Tests/VeyrandiCoreTests/Longevity` and `Analytics/LifeTimeShareTests.swift`; Application tests are in `Tests/VeyrandiApplicationTests/Longevity`; UI tests are in `UITests/NativeLongevityTests.swift`; the tool tests are in `tools/tests/test_life_tables.py`.

| Requirement | Scenario | Test or check |
| --- | --- | --- |
| Opt-in life-time profile | No profile | UI `testACostOf120ShowsOneUnitInTheRowAndBothInTheDetailWithNoProfile`, `testNoProfileShowsTheWorkTimeWithNoShare`; `NativeLongevityModelTests.noProfileGivesNoEstimateAndNoCount`. The earning-time code of stage 1 has no change; its tests `LifeTimeTests` and `NativeLifeTimeTests` pass in `./tools/check.sh` |
| | Create a minimal profile | `NativeLongevityModelTests.minimalProfileIsSavedAndUsesTheBaselineTable`; UI `testCreateHideRestoreAndDeleteTheProfile` |
| | Country without a combined table | `NativeLongevityModelTests.countryWithoutACombinedTableOffersFemaleAndMale`; `LongevityEngineTests.choicesAreTheTablesOfTheCountry`. No screen test: each bundled country has the three tables (`NativeLifeTablesTests.eachCountryHasTheThreeChoices`) |
| | Invalid birth year | `NativeLongevityModelTests.invalidBirthYearIsNotSaved`, `invalidBirthYearKeepsTheEarlierProfile`; UI `testAFutureBirthYearIsNotSaved` |
| | Delete the profile | `NativeLongevityModelTests.deletedProfileRemovesTheEstimateAndTheCount`; UI `testCreateHideRestoreAndDeleteTheProfile` |
| Optional profile inputs | Leave an optional input empty | The profile offers no optional input, because no model passes the calibration gate; the saved levels are empty (`minimalProfileIsSavedAndUsesTheBaselineTable`). No permission API is in the code (privacy review). The "not stated" value has no control to test |
| First-launch offer | Skip the offer | UI `testSkipTheFirstLaunchOffer`; `NativeLongevityModelTests.skippedOfferIsRememberedWithNoProfile` |
| | Accept the offer | UI `testAcceptTheFirstLaunchOffer` |
| Device-only profile and restricted display values | Sync with a profile | `VeyrandiIntegrationsTests/NativeLongevityBoundaryTests.personalBookSyncCarriesNoProfileAndNoEstimate` |
| | AI request from a cost card | `NativeConversationDomainTests.lifeTimeProfileAndEstimateStayOutOfTheRequest`. Ask AI from a card passes only a start date or a question (`ShellState.askAbout`); the source scan covers the analysis code |
| Baseline from an approved life table | Supported country | `NativeLifeTablesTests.eachBundledTableHasSingleAgesAUsableOpenClassAndCompleteTerms`; UI `testCreateHideRestoreAndDeleteTheProfile` (source and licence in the detail) |
| | Table that is a model estimate | `NativeLifeTablesTests.modelEstimateMarkFollowsTheSourceMetadata`; tool test `test_only_complete_death_registration_has_no_model_estimate_mark`. The detail line has no screen test |
| | Unsupported country | `LongevityEngineTests.countryWithoutATableGivesNoEstimate`; `NativeLongevityModelTests.unsupportedCountryIsSavedWithAnUnavailableEstimate`. The reason text has no screen test |
| | No network | The estimate reads only the bundled file; the source rule `network-outside-integrations` in `./tools/lint.sh` keeps network code out of the module. No test turns the network off |
| Single-age table coverage | Open top age class | `LongevityEngineTests.openClassUsesTheSourceDeathRateAtEachLaterAge`; tool test `test_open_class_rate_gives_the_extension_probability`. The detail line "Ages from 100 use an extension" has no screen test |
| | Profile near the maximum entry age | `LongevityEngineTests.profileNearTheMaximumEntryAgeContinuesBeyondIt` |
| | Open class without a usable death rate | `LongevityEngineTests.openClassWithoutAUsableDeathRateGivesNoTable`; `NativeLifeTablesTests.tableWithoutAUsableOpenClassRateIsNotLoaded`; tool test `test_unusable_open_class_rate_leaves_the_table_out` |
| | Source without single ages | Tool test `test_five_year_groups_leave_the_table_out` |
| Verified risk coefficients | Coefficient without a verified source | `LongevityEngineTests.factorWithoutAVerifiedCoefficientIsNotOffered` |
| | Relative risk without calibration | `LongevityEngineTests.relativeRiskWithoutCalibrationIsRejected` |
| | Unvalidated combination | `LongevityEngineTests.unvalidatedCombinationUsesThePopulationProbability` |
| | Coefficient record without a citation | `LongevityEngineTests.coefficientRecordWithoutACitationIsNotLoaded` |
| Coefficient applicability | Factor with no coefficient for the country | `LongevityEngineTests.factorWithNoCoefficientForTheCountryIsNotOffered` |
| | Age outside the coefficient range | `LongevityEngineTests.multiplierIsOneOutsideTheCoefficientAges` |
| Risk adjustment calculation | No stated factor | `LongevityEngineTests.noStatedFactorGivesTheBaselineTable` |
| | One stated factor | `LongevityEngineTests.oneStatedFactorAdjustsTheProbability` |
| | Multiplier above the limit | `LongevityEngineTests.multiplierAboveTheLimitUsesFive`. The detail line has no screen test: no model is bundled |
| | Multiplier below the limit | `LongevityEngineTests.multiplierBelowTheLimitUsesOneHalf` |
| Estimate shown as a group range | Show the estimate | `LongevityEngineTests.estimateIsAMedianWithAGroupRange`; UI `testCreateHideRestoreAndDeleteTheProfile` (median, range, group statement) |
| | Open the estimate detail | UI `testCreateHideRestoreAndDeleteTheProfile`, `testTheProfileInRussian`. The detail has no date field; no test searches the page for a date of death |
| Life-time share of a cost | Share of a large cost | `LifeTimeShareTests.largeCostIsARangeOfTheRemainingLifeTime`; UI `testALargeCostShowsItsShareAndHiddenAmountsHideIt` |
| | Hide a share | UI `testHiddenAmountsHideTheWorkTimeAndTheShare`. VoiceOver speech was not recorded; the hidden screen has no share element |
| | Linked refund | `LifeTimeShareTests.netCostAfterALinkedRefundSetsTheShare`: the share uses the hours of the net cost. The net cost of a linked refund is stage 1 code (`NativeLifeTimeRecordTests`) |
| Small life-time share | Small cost | `LifeTimeShareTests.smallCostShowsWorkTimeWithNoPercent`; UI `testASmallCostShowsItsWorkTimeWithNoPercent` |
| Unavailable life-time share | Earning basis unavailable | `LifeTimeShareTests.earningBasisWithoutPositivePayGivesNoShare`, `missingEarningBasisGivesNoShare`, `incompatibleEarningBasisGivesNoShare` |
| | Estimate unavailable | `LifeTimeShareTests.unavailableEstimateKeepsTheWorkTimeAndGivesNoShare`; UI `testNoProfileShowsTheWorkTimeWithNoShare` |
| Remaining-time counter | Count of days | `LongevityDayCountTests.countStartsFromTheMedian`; `NativeLongevityModelTests.countStartsFromTheMedianWithItsRangeAndDate` |
| | Next day | `LongevityDayCountTests.countDecreasesByOneEachCalendarDay`; `NativeLongevityModelTests.daylightSavingTransitionCountsOneCalendarDay` |
| | Birthday after a restart | `NativeLongevityModelTests.countContinuesAcrossABirthdayAfterARelaunch` |
| | Revised estimate | `NativeLongevityModelTests.profileRevisionRestartsTheCount`, `dataRevisionRestartsTheCount`, `sameInputsSavedAgainKeepTheCount` |
| | Initial day count exhausted | `LongevityDayCountTests.exhaustedCountStaysAtZero`; `NativeLongevityModelTests.exhaustedCountStaysAtZeroAndTheEstimateStays` |
| Day count in Personal facts | Hide and restore the day count | UI `testCreateHideRestoreAndDeleteTheProfile` (relaunch on the same day); `NativeLongevityModelTests.hiddenCountKeepsTheProfileAndContinuesFromTheOriginalDate` (the next day) |
| Day-count block on Overview | First estimate | UI `testTheDayCountBlockIsAddedOnceAndCanBeHiddenAndMoved`; `NativeLongevityOverviewTests.firstEstimateAddsTheBlockAfterTheLeadAndItsTiles` |
| | Hidden block | UI `testTheDayCountBlockIsAddedOnceAndCanBeHiddenAndMoved` (hidden after a relaunch); `NativeLongevityOverviewTests.hiddenBlockStaysHiddenWhenTheProfileChanges`, `blockIsNotAddedAgainAfterItWasOffered` |
| Inline chip fit rule (`summary-card`) | Period chip beside a category | `DifferenceLifeTimeTests.periodChip`; UI `testTheLeadSummaryStylesTheExpenseTimeAndSpeaksItOnce` with its still. The other scenarios of this requirement have no change; `VeyrandiCardTests` cover them |
| Dashboard block identity (`service-models`) | Day count kind | `NativeLongevityOverviewTests.dayCountIsNotInTheInitialArrangement`; `ExperienceRecordsTests.dashboardKinds`; UI `testWithNoProfileTheDayCountBlockIsNotOffered` |

## Design review (task 5.10)

`veyrandi-automation:design-reviewer` (2026-12-01, stills and source; it did not operate the Simulator): no blocking finding. Fixed after the review: the life-time page shows the range once (the Range row shows only when the count is hidden); the first-launch offer shows "The profile was not saved." after a failed save; the period capsule and the range band use one neutral fill (`Color.lumenNeutralFill`, secondary label at 0.18); the band labels use Caption; the block and the page have one name, "Life-time estimate"; the switch reads "Show day count in Personal facts", as `design.md` names it, because the Overview block is hidden with Customize Overview.

Not changed: the band labels repeat the range ends (the owner selected these stills); the range uses the Geist card figure as the main result of the block. Pre-existing, outside this change: the lead sentence says "spent an estimated 3 days", where section 2 asks for "≈"; this needs a separate change of the stage 1 strings. Owner question left open: the Russian name "Таблица смертности" for the life-table choice.

Not checked by the review: dark appearance, Increase Contrast, and Reduce Transparency renders of the period chip, the page, and the offer; a VoiceOver pass.

## Accessibility (task 5.9)

`UITests/NativeLongevityTests.testTheLifeTimeScreensPassTheAudit` runs `performAccessibilityAudit` with the enforced types of `ShellAccessibilityTests` (element detection, hit region, element description, trait) on Overview with the day-count block, the life-time page, and the sources page. `testTheOfferAndTheRussianProfilePassTheAuditAtTheLargestTextSize` runs it on the first-launch offer and on the Russian life-time page at the largest text size. The block and the counter are each one element with a combined label that says "about" for "≈" and names the range and its date. Findings: none from the audit; the review findings above were fixed. Not checked: a VoiceOver speech recording of the range.

## Checks (task 6.1)

| Check | Command | Exit | Log |
| --- | --- | --- | --- |
| Repository check: lint, specs, Python tool tests (547), project, screen text, color tokens, privacy manifests, and the whole package tests (Core 1925, Application 1773, Integrations 716, and the other targets) | `mise exec -- ./tools/check.sh` at `153b924b1` | 0 | `.local-output/life-time-estimate/check.log` |
| Card, Overview session, and sync and export boundary tests on the iPhone 17 iOS 27.0 Simulator `BA908F84` | `./tools/test-ios.sh unit VeyrandiCardTests/DifferenceLifeTimeTests VeyrandiShellTests/NativeOverviewContentSessionTests` (21 tests) and `./tools/test-ios.sh unit VeyrandiIntegrationsTests/NativeLongevityBoundaryTests` (2) | 0 | `.local-output/tests-unit-20261201T161752Z-41803.log`, `.local-output/tests-unit-20261201T041245Z-51583.log` |
| UI tests: `NativeLongevityTests` (18, including the first-launch offer and the two accessibility audits), `NativePersonalFactsTests` (2), `NativeLifeTimeUnitTests` (5) | `./tools/test-ios.sh ui VeyrandiUITests/NativeLongevityTests VeyrandiUITests/NativePersonalFactsTests VeyrandiUITests/NativeLifeTimeUnitTests` | 65: 23 passed, 2 failed | `.local-output/tests-ui-20261201T163137Z-65884.log` |
| The two failed UI tests after the fix of the test only (a second tap when the Move block menu does not open; the stage 1 test failed once and passed with no change) | `./tools/test-ios.sh ui VeyrandiUITests/NativeLongevityTests/testTheDayCountBlockIsAddedOnceAndCanBeHiddenAndMoved VeyrandiUITests/NativeLifeTimeUnitTests/testTheSwitchWithoutAnEarningBasisOpensItsSelectionAndKeepsMoney` | 0 | `.local-output/tests-ui-20261201T170233Z-42854.log` |
| Life table tool tests (10) | `python3 -m unittest test_life_tables` in `tools/tests`, also in `check.sh` | 0 | terminal output |
| Documents of section 1 | `git diff --check`; `rg -n -i 'remaining lifespan' docs README.md DESIGN.md` (one hit, the new product decision that replaces the old rule) | 0 | terminal output |
| Strict validation | `./tools/openspec.sh validate add-life-time-estimate --strict --no-interactive` | 0 | terminal output |

The UI lanes ran on one iPhone Simulator only. Not run: the complete `ui` lane, the iPad and large-text lanes, the snapshot lane, a physical device, and the Mac scheme (the change has no Mac code).

`veyrandi-automation:spec-verifier` (task 6.2, static): no missing scenario; all 50 scenarios of the three delta specs are mapped and each named test exists. Its notes are the gaps that the table above already states.

## Not verified

- Jha et al. 2013 was read as an abstract only; the Wood band ratios and the Arem rows by sex were not read. No risk factor ships, so no shipped number depends on them.
- The WPP Data Sources notes were read for seven countries only; the mark of each other country comes from the metadata rule.
- ONS publishes no combined-sex UK table: consistent with the bulletin, not confirmed in its data tables.
- Dark appearance, Increase Contrast, and Reduce Transparency renders of the period chip, the life-time page, and the offer; a VoiceOver speech recording of the range and of a hidden share.
- The file protection class of the profile file (the host does not report it); iCloud device backup behavior.
- The pre-existing wording "spent an estimated" in the lead sentence of stage 1 (section 2 asks for "≈").
