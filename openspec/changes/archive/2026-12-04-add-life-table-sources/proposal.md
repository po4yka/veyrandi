## Why

Stage 2 of the life-time estimate (`add-life-time-estimate`, archived 2026-12-02) uses one source: the UN World Population Prospects 2024 period table for 2023. A period table holds the mortality of one year, so it does not include later improvement and gives a shorter remaining life than the projected mortality of a person's cohort. Stage 2 deferred three items: cohort tables with projected mortality, national and regional sources (Eurostat, ONS, CDC NCHS) as approved alternatives, and network retrieval of newer tables. The owner now asks for these three items.

## What Changes

- Add cohort tables. For each UN table the bundle also holds the UN WPP 2024 medium-variant projection of single-age mortality at the anchor years 2024, 2035, 2050, 2075, and 2100. The cohort estimate uses, for each later age, the projected probability of the calendar year when the person reaches that age. The person selects the period or the cohort basis in the profile; the period basis stays the default.
- Add national and regional period tables as alternative sources for the countries that have them: Eurostat `demo_mlifetable` 2024 for EU, EFTA, and candidate countries; ONS National Life Tables 2022-2024 for the United Kingdom (female and male only); CDC NCHS United States Life Tables 2024. The person selects the source in the profile when the country has more than one; the UN table stays the default.
- Add manual retrieval of the Eurostat table. A person can check for a newer Eurostat release from the estimate detail. The request carries no profile data. The app activates a retrieved table only after validation, keeps the bundled or the last valid table on any failure, and shows whether the table is bundled or retrieved and when.
- **BREAKING** (unreleased store): the stored life-time profile adds the source and the basis. No migration; an old development profile file does not load.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `life-time-estimate`: the baseline requirement allows several approved sources for a country and a cohort basis; a new requirement covers the profile choice of source and basis; a new requirement covers the retrieval of a newer table.

## Impact

- Core: `LifeTable` (source, basis, projection), `LongevityProfile`, `LongevityEngine`, `HealthyYearsEngine` table selection.
- Application: `NativeLifeTables` (several bundled documents, Eurostat JSON-stat reader, retrieved snapshot), `NativeLongevityModel`, `NativeLongevityStore`.
- Integrations: a Eurostat request through `SecureHTTP`.
- UI: profile fields, estimate detail, strings in English and Russian.
- Resources: `LifeTables.json` grows with the cohort anchors; new `LifeTablesEurostat.json`, `LifeTablesONS.json`, `LifeTablesNCHS.json`.
- Tool: `tools/life_tables.py` reads the WPP projection files and the ONS and NCHS workbooks.
- No new dependency. Network access to `ec.europa.eu` on a person's request; privacy review in `evidence.md`.
