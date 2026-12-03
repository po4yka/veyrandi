## Context

`life-time-estimate` shows the work time of a cost as a share of the estimated remaining life: `work hours / (remaining years × 8,766)`, as a range from the 90th and the 10th percentile of remaining years. Stage 2 decision 1 deferred waking and free hours as the denominator because time-use data with verified terms was missing. On 2026-12-03 the terms and the data shape of five sources were read from the publishers; this design uses those facts.

Source facts (read 2026-12-03 from the publisher pages listed under References):

- Eurostat HETUS. Reuse of statistical data is authorised for commercial or non-commercial purposes when the source is acknowledged (Eurostat copyright notice). Datasets `tus_20age` (wave 2020; BG, DE, EE, HR, HU, NL, AT, PL, FI, NO, RS) and `tus_00age` (waves 2000 and 2010; 2010 has BE, DE, EE, EL, ES, FR, IT, LU, HU, NL, AT, PL, RO, FI, NO, UK, RS, TR). Unit `TIME_SP`, hh:mm per day, the mean over all persons, not only participants; persons aged 10 and over in private households; cells with fewer than 20 observations are missing. Sleep is `AC01` and excludes other personal care (`AC03`). Leisure is `AC4-8_998_X_713` in 2020 (no handicraft) and `AC4-8` in 2010; both include volunteering and exclude travel.
- Non-overlapping age bands: 2020 has 15-24, 25-34, 35-44, 45-54, 55-64, 65-74, 75+; 2010 has 15-19, 20-24, 25-44, 45-64, 65+ (the 65-74 cell is empty for DE and FR).
- US BLS ATUS 2025 is public domain, but its public tables give sleep only by sex, not by age. OECD covers ages 15-64 only. UN SDG 5.4.1 has no sleep or leisure category. ONS publishes ages 18-64 in its bulletin. None of these ships in this change.

## Goals / Non-Goals

**Goals:**

- A profile choice of the base of the life-time share: all hours (default), waking hours, free hours.
- A bundled, reproducible time-use table from Eurostat HETUS with its source and wave.
- A denominator that follows the age band of each remaining year.
- A share text that names its base.

**Non-Goals:**

- US, UK-2020, and non-European time-use data (a later change; ATUS needs sleep by age first).
- A personal sleep or leisure input. The base uses the population average only.
- A change of the remaining-time counter, the day count, or the healthy-years share; they stay in calendar time.
- Network retrieval of the time-use table.
- A claim that a purchase changes how long or how well a person lives.

## Decisions

### 1. Three bases, all hours by default

`LifeTimeBase` has `allHours`, `wakingHours`, `freeHours`. The profile record stores it; the default is `allHours`, so the current behavior does not change until the person picks another base. Waking hours per day = 24:00 − `AC01`. Free hours per day = the HETUS leisure aggregate of the wave.

Alternative: replace calendar hours with waking hours for everyone. Rejected: the current figure is the simplest literal statement and needs no survey data.

### 2. The denominator sums each remaining year at its own age band

For a person of age `x` and a remaining span `R` years, the denominator is `Σ hours_per_day(band(x + t)) × 365.25` over the whole years `t = 0 … ⌊R⌋ − 1`, plus the fraction `R − ⌊R⌋` of the next year. The range uses this sum at the 10th and the 90th percentile of `R`, as the share does today. The top band (75+ in 2020, 65+ in 2010) covers each later age.

Alternative: keep the hours of the current band for all remaining years. Rejected: free time rises after retirement (DE 2020 leisure 25-34 female 4:41, 65-74 male 7:40), so a constant band understates the free hours of a young person and the share would be too high.

### 3. One wave per country and sex

The tool takes, for each country and sex, the 2020 wave when every non-overlapping band has a value for both sleep and leisure; else the 2010 wave when every band has a value (for 2010, 65+ replaces an empty 65-74); else the country and sex has no entry. The file stores the wave and the dataset code with each entry. Mixing waves inside one person's sum is not allowed, because the 2010 and 2020 leisure definitions differ.

### 4. No proxy for missing countries

When the profile country or sex has no entry, or the person is younger than 15, the waking and free bases are unavailable. The share uses all hours and the detail says why. The base picker shows the unavailable bases as disabled with the reason.

Alternative: a cross-country median labelled "estimate". Deferred: it would show a number for a population that the data does not describe; it is an owner question.

### 5. Data pipeline like healthy years

`tools/time_use.py` reads the two JSON-stat files from the Eurostat dissemination API (`tus_20age`, `tus_00age`, unit `TIME_SP`, activities `AC01`, `AC4-8_998_X_713`, `AC4-8`) and writes `Sources/VeyrandiApplication/Resources/TimeUse.json`: `{ source, termsRead, entries: [{ country, sex, wave, dataset, bands: [{ from, sleepMinutes, leisureMinutes }] }] }`. Country codes map `EL → GR` and `UK → GB` as in `tools/healthy_years.py`. A Python test checks the parse with a small JSON-stat fixture; a Swift test checks the loader and that each entry has bands that start at 15 and rise.

### 6. Text names the base

The share text says "of your remaining time", "of your remaining waking time", or "of your remaining free time". The detail adds the source line, for example "Eurostat time-use survey 2020, average for men in Germany". About lists the attribution: "Source: Eurostat (online data codes tus_20age and tus_00age). Values derived by the app."

## Risks / Trade-offs

- [The 2010 wave is about 16 years old] → The detail shows the wave year; the tool prefers 2020.
- [The 2020 wave was collected in 2019 to 2021 and can include pandemic effects; the notes were not read] → Record this under Not verified; read the ESMS country notes before shipping the data.
- [Population averages, not the person] → The text says "average for"; no personal input in this change.
- [Institutional population is excluded, so the oldest bands describe people at home] → Accept; note it in the detail of the source.
- [The free base uses the survey leisure category, which includes volunteering and excludes travel] → Name the category in the detail; do not mix sources.

## Owner questions

1. Is "free time" the survey leisure category (includes volunteering, excludes travel and household work)? Or should free time be 24 h minus sleep, paid work, household work, and personal care?
2. For a country with no time-use data: keep the base unavailable (this design), or show a labelled cross-country estimate?
3. Should the Overview day-count block and the counter stay in calendar time (this design)?
4. Add the US through ATUS in a later change after BLS sends sleep by age, or use sleep by sex for all ages now?

## References

- https://ec.europa.eu/eurostat/web/main/help/copyright-notice
- https://ec.europa.eu/eurostat/api/dissemination/statistics/1.0/data/tus_20age?lang=en&format=JSON
- https://ec.europa.eu/eurostat/api/dissemination/statistics/1.0/data/tus_00age?lang=en&format=JSON
- https://ec.europa.eu/eurostat/cache/metadata/en/tus_20_esms.htm
- https://ec.europa.eu/eurostat/cache/metadata/en/tus_00_esms.htm
- https://www.bls.gov/news.release/atus.t03.htm, https://www.bls.gov/opub/copyright-information.htm
- https://www.oecd.org/en/about/terms-conditions.html

Not verified: the text of Decision 2011/833/EU and any dataset-level notice for `tus_20age` and `tus_00age`; the ESMS notes on diary days, reference periods, and pandemic effects; Eurostat microdata rules; BLS sleep by age; ONS age tables.
