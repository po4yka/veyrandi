## Context

Stage 2 bundles one document, `LifeTables.json`, with the UN WPP 2024 period tables for 2023 (711 tables, 237 countries and areas). `LongevityEngine` selects the table by country and sex choice, and `HealthyYearsEngine` selects it the same way. The archived design (decision 5) keeps Eurostat, ONS, and CDC NCHS as approved fallback sources and defers them, because each adds a converter and a file shape. F-151 (`docs/features/insights/f-151-statistical-data-retrieval.md`) gives the rules for retrieval: validate before publication, keep the last valid snapshot for offline use, never claim a refresh that did not complete.

## Goals / Non-Goals

**Goals:** a cohort basis with projected mortality; Eurostat, ONS, and NCHS tables as alternatives; retrieval of a newer Eurostat table that cannot replace a valid table with incomplete data.

**Non-Goals:** scheduled or background refresh; retrieval of the UN, ONS, or NCHS tables (decision 5); cohort tables for national sources; risk-factor models (stage 2 decision 3 still applies; no model is bundled).

## Decisions

### 1. A table has a source and a basis

`LifeTable` gains `source` (`un`, `eurostat`, `ons`, `nchs`) and an optional projection. A table without a projection has the period basis; a table with one has the cohort basis. The profile stores the source and the basis with the country and the sex choice, and one function, `LongevityEngine.table(for:in:)`, selects the table for both engines. The version string identifies the source, the release, and the basis (`WPP2024-2023`, `WPP2024-2023-cohort`, `Eurostat-2024-…`), so a changed table changes the version and the stored counter is calculated again (the existing version check in `NativeLongevityModel`).

Defaults: the UN source and the period basis, so that a profile from the first-launch offer gives the stage 2 result. The person changes them in the profile.

Alternative: replace the period table with the cohort table. Rejected for now: it changes every stage 2 number with no owner decision on the default; the spec permits either ("in place of, or selectable beside").

### 2. The cohort table uses the UN medium-variant projection at five anchor years

Source: `WPP2024_Life_Table_Complete_Medium_{Both,Female,Male}_2024-2100.csv.gz` (UN WPP 2024 CSV files, about 200 MB each, outside the repository). A cohort estimate for a person of age `a` in calendar year `Y` uses, at each later age `a + k`, the probability of the year `Y + k`. Before 2024 the year is held at 2024 and after 2100 at 2100.

The bundle keeps the probabilities and the open-class rate at the anchor years 2024, 2035, 2050, 2075, and 2100. Between two anchors the app interpolates the logarithm of the probability and of the rate linearly in the year. A check before the decision (2026-12-03) compared the whole-year median from the anchors with the median from all 77 projected years for DE, IN, CN, NG, US, BR, RU, and JP at ages 0, 20, 40, 60, and 80 from 2026: no difference. The anchor set 2024, 2040, 2060, 2100 gave a difference of 1 year. The tool repeats the check for each table and percentile and leaves out a cohort table that differs by more than 1 year.

The survival loop of a cohort table continues past the open age until the last anchor year, so the open-class rate also follows the projection; after that the closed form of stage 2 applies with the rate of the last anchor.

Alternative: store all 77 years. Rejected: about 15 times the size for no change in the whole-year result.

The CSV files have no licence notice inside. They are part of the same release as the WPP 2024 workbooks, whose notice is CC BY 3.0 IGO (stage 2 decision 5). The tool requires that notice from the period workbooks and records it for the whole document.

### 3. National sources are period tables in the same document shape

Each source is one bundled document with the shape of `LifeTables.json` plus a source identifier. Data and terms, read 2026-12-03:

| Source | Data | Shape | Terms |
| --- | --- | --- | --- |
| Eurostat `demo_mlifetable` (DOI 10.2908/DEMO_MLIFETABLE) | 2024, dataset update 2026-11-26 | `qx` ages 0-94 with five decimal places; open class 95+ with the death rate `Mx`; female, male, total | Eurostat copyright notice: reuse for commercial purposes "is authorised provided the source is acknowledged" (Commission Decision 2011/833/EU). The notice excludes commercial reuse of data for countries outside the EU, EFTA, and candidate countries. |
| ONS National Life Tables, United Kingdom (`nltuk198020223.xlsx`, published 2025-12-10) | 2022-2024 | `qx` and `mx` ages 0-100, males and females in two blocks; no persons table | ONS site: "All content is available under the Open Government Licence v3.0, except where otherwise stated". The workbook states no other terms. |
| CDC NCHS, United States Life Tables, 2024 (NVSR vol. 75 no. 5, August 2026; FTP tables 1-3) | 2024 | `qx` ages 0-99; open class "100 and over" with `lx` and `Lx` | NVSR 75-5: "All material appearing in this report is in the public domain and may be reproduced or copied without permission". |

Conversion rules:

- Eurostat: the request names only the EU-27, EFTA (IS, LI, NO, CH), and candidate countries (AL, BA, GE, MD, ME, MK, RS, TR, UA), so the bundle holds no excluded data. The Eurostat code `EL` is the ISO code `GR`. The open-class rate is `Mx` of `Y_GE95`. A table with a missing probability or a published probability of 0 (the five decimal places round small values to 0) is left out, because a table needs each probability between 0 and 1. The bundle is the JSON-stat response itself; the app reads it with the same reader that reads a retrieved response (decision 4), so one parser serves both.
- ONS: ages 0-99 are the closed ages; the row of age 100 gives the open-class rate `mx`. Female and male only; the profile offers no combined choice for this source (existing rule of stage 2).
- NCHS: ages 0-99 are the closed ages; the open-class rate is `lx / Lx` of the row "100 and over" (the inverse of the life expectancy in the open class).
- Each table must give a life expectancy at age 0 within 0.2 years of the published value, as in stage 2.

These tables carry no model-estimate mark: each source is a national or EU statistical office that uses registered deaths.

Alternative sources researched in stage 2 (India SRS, China) remain without a usable table.

### 4. Retrieval: Eurostat only, on request, validated before activation

Eurostat is the only source with a bounded public JSON interface without authentication. The UN data portal needs a token, ONS and NCHS publish workbooks that the app cannot read without a new dependency, and the NCHS and ONS hosts refuse requests that do not come from a browser. Those sources stay bundled; a later release of the app updates them.

Flow (F-151):

1. The person selects "Check for a newer table" in the estimate detail of a Eurostat table. There is no background or scheduled request.
2. `NativeEurostatLifeTables` in `VeyrandiIntegrations` sends one GET request through `SecureHTTP` to the fixed URL of decision 3 (`lastTimePeriod=1`, the approved country list, three sexes, three indicators). The URL holds no profile value, so the request does not disclose the country of the person. Timeout and cancellation come from `SecureHTTP`; there is no automatic retry.
3. The Application reader validates the response: JSON-stat 2.0 with the expected dimensions, one year, each table complete and valid by decision 3 and the life-expectancy check. Each valid table must have a reference year not earlier than the active table of the same country and sex.
4. Merge per table: a valid retrieved table replaces the active table of the same country and sex; an active table without a valid replacement stays. So a partial response cannot remove a table.
5. The merged snapshot is the response with its retrieval date, written atomically next to the profile file (`Longevity/eurostat.json`, excluded from backup, complete file protection). Only after the write does the model use the new tables; a failed write leaves the previous tables in use.
6. The result is one of: updated (with the count of changed tables), no newer data, or failed. A failure keeps the previous table and says so.

At launch the app reads the bundled document and then the snapshot, if any; the snapshot replaces only tables it holds and that pass validation. With no network, the bundled or the last valid snapshot table gives the estimate; the detail states "Bundled with the app" or "Retrieved" with the date.

The stored counter follows the version of the table (decision 1), so a new table changes the version and the next refresh calculates the counter again.

### 5. The profile selects the source and the basis

The profile form shows a "Source" picker only when the country has more than one source, and a "Mortality" picker (current or projected) only when the selected source has a cohort table. A change of country resets the source to the UN when the new country has no table from the selected source; a change of source keeps the sex choice when the source has it, else selects one it has. The estimate detail names the source, the year or projection years, the basis, and the freshness.

## Risks / Trade-offs

- Bundle size: `LifeTables.json` grows from 0.56 MB to about 3 MB with the cohort anchors; the Eurostat response adds about 0.57 MB. Accepted for offline use.
- Log-linear interpolation between anchors is an approximation; the tool check (decision 2) bounds it per table.
- Eurostat five-decimal values are coarse at young ages; the life-expectancy check bounds the effect. Tables with a published 0 are not offered.
- A retrieved response could contain values that pass the checks but are wrong; the source is the official API over HTTPS and the life-expectancy check compares with Eurostat's own published value.
- The development profile file of stage 2 does not decode (no migration, as `AGENTS.md` requires); the model then starts with no profile.

## Open Questions

- Should the cohort basis become the default? This change keeps the period basis until the owner decides.
