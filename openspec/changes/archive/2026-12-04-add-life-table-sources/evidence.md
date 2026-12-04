# Evidence for add-life-table-sources

State: implemented, not archived. The owner archives the change after the merge.

## Sources and terms (task 1.1)

Each source was read on 2026-12-03. `design.md` decision 3 holds the quotes and the data shape of each source.

| Source | Read | Result |
| --- | --- | --- |
| Eurostat copyright notice, `https://ec.europa.eu/eurostat/help/copyright-notice` | Full page | Reuse, also commercial, is authorised with acknowledgement under Decision 2011/833/EU. Data of countries outside the EU, the EFTA, and the candidate countries is excluded. The request and the bundled file name only the 40 approved codes (`NativeEurostatRelease.countries`) |
| Eurostat `demo_mlifetable` through the dissemination API (JSON-stat 2.0) | Full response, 565 KB, 39 geographies (BA has no data) | `PROBDEATH` ages `Y_LT1` to `Y94`, `DEATHRATE` at `Y_GE95`, `LIFEXP` at `Y_LT1`; year 2024, dataset update 2026-11-26. `EL` is Greece and maps to `GR` |
| ONS "National life tables: life expectancy in the UK", edition 2022 to 2024, workbook published 10 December 2025 | Dataset page and workbook, sheet `2022-2024` | Page footer: Open Government Licence v3.0. Males and females only, ages 0 to 100; no combined table. `mx` at 100 is the open-class rate |
| NCHS, NVSR 75-5 "United States Life Tables, 2024" (August 2026) and its FTP tables | PDF text read in the browser; `www.cdc.gov` refused direct requests with 403; the FTP tables were read directly | "All material appearing in this report is in the public domain". Three tables (total, male, female); the open-class rate is `lx / Lx` of the row "100 and over" |
| UN WPP 2024 medium-variant single-age projection CSV files, 2024 to 2100 | Full files | The CSV files carry no licence notice of their own; the CC BY 3.0 IGO notice of the WPP 2024 Excel files applies (see the archived change `2026-12-02-add-life-time-estimate`) |

## Generated data (tasks 1.2 and 1.3)

Command output (`.local-output/life_tables_gen.log`):

- WPP: "237 countries, 711 tables, 708 projections, 186 model estimates, CC BY 3.0 IGO; open-class probability 0.1948 to 0.7199". Left out by the anchor check of decision 2: LY female, PS male, PS combined (the five anchor years give a different whole-year median than all years).
- ONS: "1 countries, 2 tables, 0 projections, 0 model estimates, Open Government Licence v3.0; open-class probability 0.3449 to 0.3958".
- NCHS: "1 countries, 3 tables, 0 projections, 0 model estimates, Public domain; open-class probability 0.3552 to 0.3898".
- Eurostat: the response is bundled unchanged as `LifeTablesEurostat.json` and goes through the same reader as a retrieved response. A table with a published probability of 0 at an age is left out.

Anchor check: the set 2024, 2035, 2050, 2075, 2100 gives the same whole-year cohort median as all projection years for 8 sample countries; a set of four anchors gave a difference of 1 year.

Tool tests: `python3 -I -m unittest discover -s tools/tests -p 'test_life_tables.py'`, 16 tests, all pass.

## Scenario map

| Requirement | Scenario | Evidence |
| --- | --- | --- |
| Baseline from an approved life table | Supported country | `NativeLifeTablesTests.eachBundledTableHasSingleAgesAUsableOpenClassAndCompleteTerms`, `nationalTablesHaveTheirSourceShapeAndTerms`, `nationalLifeExpectancyIsCloseToTheUnitedNationsTable`; UI `testANationalSourceAndANewerRetrievedTable` (source and year in the detail) |
| | Table that is a model estimate | `NativeLifeTablesTests.modelEstimateMarkFollowsTheSourceMetadata`; national tables are not model estimates (`nationalTablesHaveTheirSourceShapeAndTerms`) |
| | Unsupported country | `NativeLongevityModelTests.unsupportedCountryIsSavedWithAnUnavailableEstimate`; `LongevityCohortTests.profileSelectsTheTableOfItsSourceAndBasis` (no table of the selected source gives `unsupportedCountry`) |
| | No network | The estimate reads the bundled files and the stored snapshot only: `NativeLifeTableRetrievalTests.newerCompleteReleaseIsStoredUsedAndRecounted` (relaunch uses the snapshot), `snapshotThatFailsValidationLeavesTheBundledTables`. Retrieval runs only from the check button. No test turns the network off |
| | Source data with excluded reuse | `NativeEurostatReleaseTests.completeResponseGivesTheApprovedCountries` (US in the response is left out), `requestNamesOnlyTheFixedCountriesAndIndicators`; `NativeLifeTablesTests.nationalTablesHaveTheirSourceShapeAndTerms` (bundled countries are a subset of the approved list) |
| Life-table source and basis | Default source and basis | `NativeLongevityModelTests.minimalProfileIsSavedAndUsesTheBaselineTable` |
| | Select a national source | `NativeLifeTableRetrievalTests.nationalSourceIsSavedAndSelectsItsTable`; UI `testANationalSourceAndANewerRetrievedTable` |
| | Source without a combined table | `NativeLifeTablesTests.eachCountryHasTheThreeChoices` (ONS for GB gives female and male) |
| | Country with one source | `NativeLifeTablesTests.eachCountryHasTheThreeChoices` (JP has only the UN source); the picker shows only when a country has more than one source (`NativeLongevityFields`) |
| Cohort basis | Cohort basis with projected improvement | `LongevityCohortTests.cohortWithImprovementIsNotShorterThanThePeriodTable`; UI `testProjectedMortalityNamesTheProjectionYears` (projection years in the detail) |
| | Cohort probability between anchor years | `LongevityCohortTests.probabilityBetweenAnchorYearsIsLogLinear` (0.04 and 0.01 give 0.02 in 2055) |
| | Cohort years outside the projection | `LongevityCohortTests.yearsOutsideTheProjectionUseTheNearestAnchor` |
| Retrieval of a newer life table | Newer complete release | `NativeLifeTableRetrievalTests.newerCompleteReleaseIsStoredUsedAndRecounted`; UI `testANationalSourceAndANewerRetrievedTable` (freshness line "Retrieved on") |
| | Failed request | `NativeLifeTableRetrievalTests.invalidOrPartialResponseKeepsTheTableInUse`, `failedSnapshotWriteKeepsTheTableInUse`; `NativeEurostatMortalityTests.statusOtherThan200Fails` |
| | Request contents | `NativeEurostatReleaseTests.requestNamesOnlyTheFixedCountriesAndIndicators`; `NativeEurostatMortalityTests.requestUsesOnlyTheFixedURLAndReturnsTheBody` |
| Validation of a retrieved table | Partial release | `NativeLifeTableRetrievalTests.invalidOrPartialResponseKeepsTheTableInUse`; `NativeEurostatReleaseTests.zeroOrMissingProbabilityLeavesOnlyThatTableOut`, `lifeExpectancyThatDiffersFromThePublishedValueLeavesTheTablesOut`, `unusableOpenClassRateLeavesTheTablesOut`, `responseThatIsNotOneYearOfJSONStatIsRejected` |
| | No newer release | `NativeLifeTableRetrievalTests.sameReleaseIsCurrentAndWritesNothing`; `NativeEurostatReleaseTests.mergeReplacesOnlyNewerTablesOfTheSameKind` |

## Privacy review (task 5.1)

Reviewed with the `ios-privacy` skill.

- The request is a fixed URL to `ec.europa.eu` with a fixed list of countries and indicators. It holds no profile input, no identifier, and no cookie. Eurostat sees the IP address and the standard request headers, as with the existing Eurostat statistics reader.
- The request runs only when the person taps "Check for a newer table". There is no background or scheduled request.
- The response goes through `SecureHTTP` (2 MB limit, 30 s timeout) and is validated before it is stored.
- The snapshot `eurostat.json` is written atomically with complete file protection and is excluded from backup, as the profile file. It is not in the App Group container.
- No new collected data type and no required-reason API. `PrivacyInfo.xcprivacy` of the app is unchanged and still correct (it lists `UserDefaults` only).

## Checks (task 5.2)

All logs are in `.local-output/` of the worktree `life-tables-sources-b4b503` on 2026-12-04.

| Check | Revision | Exit | Result | Log |
| --- | --- | --- | --- | --- |
| `swift build -Xswiftc -warnings-as-errors`, then `swift test --filter "Longevity\|LifeTable\|Eurostat\|HealthyYears\|LifeTime"` | `630a922eb` sources | 0 | 84 tests in 11 suites pass | scratchpad summary of the run |
| `mise exec -- ./tools/check.sh` | `630a922eb` | 0 | 1828 package tests in 318 suites pass, lint and project checks pass, production line coverage 95.78% (floor 95.75%) | `.local-output/check3.log` |
| `./tools/test-ios.sh ui` with `testCreateHideRestoreAndDeleteTheProfile`, `testAcceptTheFirstLaunchOffer`, `testTheProfileInRussian`, `testTheAcknowledgementsShowTheLifeTableAttribution` | `13385eae6` with the uncommitted fixes of `630a922eb` | 1 (only the two tests below failed) | 4 tests pass | `.local-output/ui.log`, `tests-ui-20261204T042703Z-6815.xcresult` |
| `./tools/test-ios.sh ui` with `testProjectedMortalityNamesTheProjectionYears`, `testANationalSourceAndANewerRetrievedTable` | `752ce5df7` | 0 | 2 tests pass | `.local-output/ui5.log`, `tests-ui-20261204T075602Z-46995.xcresult` |
| `python3 -I -m unittest discover -s tools/tests -p 'test_life_tables.py'` | `85d90702f` | 0 | 16 tests pass | command output |

The two new UI tests failed first because they read rows of the lazy detail form that were out of view. `752ce5df7` changes only the tests; the app code is the same as in the `check.sh` run. Simulator: "iPhone 17 iOS 27.0 life-table-sources" (`D53067BB-490B-47C2-87BD-1379A368C78E`).

## Gaps

- Retrieval exists only for Eurostat. UN WPP, ONS, and NCHS have no bounded public interface for these tables; they change only with an app update.
- No scheduled or automatic refresh; a check runs only on request.
- No test turns the network off on a device, and no test sends a real request to Eurostat. The UI test uses the launch argument `-native-test-life-retrieval` with the bundled response.
- The WPP projection CSV files carry no licence notice of their own.
- Three WPP projections fail the anchor check and have no cohort table: LY female, PS male, PS combined.
- A Eurostat table with a published probability of 0 at an age is left out, so small countries can lack a sex choice in a release.
- The cohort basis exists only for the UN source. Eurostat, ONS, and NCHS publish period tables in these datasets.
- Open question for the owner: the default stays the UN source and the period basis. A change to cohort as the default is a product decision.
