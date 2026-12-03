## 1. Sources and data

- [ ] 1.1 Read the terms and the data shape of each source from the primary source (Eurostat copyright notice and API, ONS dataset page and workbook, NVSR 75-5 and its FTP tables, UN WPP 2024 projection CSV files). Check: `design.md` decision 3 records each quote and read date; `evidence.md` lists what could not be read.
- [ ] 1.2 Extend `tools/life_tables.py`: read the WPP projection files into cohort anchors with the per-table check of decision 2; convert the ONS and NCHS workbooks to the compact document; add a source identifier to each document. Check: tool tests with synthetic inputs for the anchor check, the ONS open class, and the NCHS open class.
- [ ] 1.3 Generate `LifeTables.json` (with cohort anchors), `LifeTablesONS.json`, and `LifeTablesNCHS.json`, and save the Eurostat response as `LifeTablesEurostat.json`. Check: the tool output lists the tables and the left-out tables.

## 2. Core

- [ ] 2.1 Add the source, the basis, and the projection to `LifeTable` and the profile; add `LongevityEngine.table(for:in:)`, `sources`, `choices`, and `bases`; use the calendar year in the survival loop; select the healthy-years life table with the same function. Check: `LongevityEngineTests` for the anchor interpolation (0.02 example), the years outside the projection, cohort not shorter than period, and table selection.

## 3. Application and Integrations

- [ ] 3.1 Load all bundled documents in `NativeLifeTables`; add the Eurostat JSON-stat reader with the checks of decision 3; add the snapshot merge of decision 4. Check: `NativeLifeTablesTests` for each source, the cross-check with the UN life expectancy, a partial response, an invalid response, an older response, and the atomic write.
- [ ] 3.2 Store the source and the basis in the profile record; add the retrieval action to the model and the session with the three results. Check: `NativeLongevityModelTests` for default source and basis, a national source, the ONS choices, and the recount after a retrieved table.
- [ ] 3.3 Add `NativeEurostatLifeTables` in `VeyrandiIntegrations` with the fixed URL through `SecureHTTP`; wire it in `App/NativeLongevityComposition.swift`. Check: a test that the URL holds no profile value; `./tools/lint.sh` network rule.

## 4. Screens

- [ ] 4.1 Add the source and the mortality pickers to the profile fields; add the source, basis, freshness, and check action to the estimate detail; add English and Russian strings. Check: UI test that selects a national source and the cohort basis and opens the detail.

## 5. Privacy and validation

- [ ] 5.1 Privacy review of the Eurostat request (`ios-privacy` skill) and check of `PrivacyInfo.xcprivacy`. Check: result recorded in `evidence.md`.
- [ ] 5.2 Run the targeted tests, the package tests, and `mise exec -- ./tools/check.sh`; map each scenario to its test in `evidence.md` and name the gaps.
