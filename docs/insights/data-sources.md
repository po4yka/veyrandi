# Public statistical data sources

The [product baseline](../product-decisions.md) selects the languages of F-083, EU/US/Russia/Georgia
as target markets, protected local fact/profile snapshots and direct bounded
retrieval without an application backend. The target markets do not prove source
coverage. Source-specific terms, transformations, cadence and retention require
approval before enabling a production series. The [domain model](../domain-model.md)
owns shared exact arithmetic and date defaults.

Status: the three first-release sources are in the app; the other routes are candidates. Source review date: 2026-10-03.

This document defines candidate data routes for personal financial facts. It does not enable a provider or approve every series from an institution. [F-150](../features/insights/f-150-statistical-source-contracts.md) requires an explicit contract for each accepted metric. [F-151](../features/insights/f-151-statistical-data-retrieval.md) controls retrieval; [F-152](../features/insights/f-152-statistical-comparability.md) controls transformations; [F-153](../features/insights/f-153-statistical-provenance-and-availability.md) controls evidence and suppression.

## First-release sources (owner decision 2026-11-11)

The owner selected three offices. Each one is off until the person turns it on in
Settings › Privacy › Personal facts › Sources and accepts its disclosure. Each one
turns off by itself, and turning it off drops its table. The rights findings are in
[data feed rights](../research/data-feed-rights.md); the owner decides each feed
before release.

| Source | Series and request | Contract | Limits |
| --- | --- | --- | --- |
| Eurostat | `ilc_di01`, GET with `geo`, `statinfo=TC`, `unit=EUR`, `quant_inc=D1`…`D9`, `lastTimePeriod=1` | Top cut-offs of deciles 1–9 of annual equivalised net income of persons (modified OECD scale), EUR, latest year. The `updated` stamp is the release. A value between two cut-offs gives a 10-point band; below D1 is 0–10 %, above D9 is 90–100 %. | 64 KB response, 25 s timeout, no retry, at most one read a day. About 3.5 KB observed on 2026-11-11 (Germany, 2025). |
| Geostat | PX-Web `income.px`, POST, Target = per capita, Source = total income, Area = Georgia, `json-stat` | Average monthly total income per person, GEL. The latest year with a value. The table has no useful update stamp, so the release is the year and the value. An average gives a ratio only, never a rank. | 64 KB response, 25 s timeout, no retry, at most one read a day. About 1.2 KB observed on 2026-11-11 (2025: 630.7). The table path needs a trailing slash. |
| World Bank (Russia) | Poverty and Inequality Platform, GET `api.worldbank.org/pip/v1/pip` with `country=RUS`, `year=MRV`, `reporting_level=national`, `format=json` | Average monthly income per person, RUB, from the latest national income survey row that is not interpolated. The response gives `mean` in 2021 PPP dollars a day; the app multiplies it by `ppp` and `cpi` of the same row to get roubles a day in survey-year prices, then by 365 / 12, and rounds half-even to 2 places. The response has no update stamp, so the release is the year and the value. An average gives a ratio only, never a rank. The survey average is lower than the Rosstat macroeconomic average. | 64 KB response, 25 s timeout, no retry, at most one read a day. About 0.9 KB observed on 2026-12-21 (2023, Rosstat VNDN survey: 41.1127 × 25.7555 × 1.2042 gives 38784.32). Rosstat itself has no channel: `rosstat.gov.ru` fails the default certificate check (owner decision 2026-12-21). |

A request names the series and the area only. The income profile (monthly
household income, its currency, people of 14 and over, children under 14) stays on
the device and is compared only with a source in the same currency. A saved fact
keeps its source, area, year and release; a newer release, another area or a source
that is off marks it as old. Eurostat and World Bank results say that Veyrandi
computed them and that the publisher is not responsible for them.

## Average earnings by country

Owner decision 2026-12-25: the app uses the OECD series for 41 countries and the
Geostat series for Georgia. Each other row is a candidate. Read date of each source
in this section: 2026-12-25.

### Country selection

The app has two selections, and they do not know each other.

- **Country of residence** in the life-time profile: the first setup,
  Settings › Privacy › Personal facts › Life-time estimate, and the Mac app. It
  changes the life table with its sources and choices, the healthy years
  (28 countries), the hours table (21 countries), and the scene.
- **Area** of the Eurostat source in Personal facts › Sources. It changes the
  decile table only. The areas of Geostat (Georgia) and the World Bank (Russia)
  are fixed.

Income comparison has no country. It accepts EUR, GEL, and RUB, so it has no
result for the United States or the United Kingdom. It can read the profile
country on the device. But the Eurostat request names one area, so a prefilled
area sends a profile input to a server. The profile rules do not permit that. A
bundled table, or one request for all countries, keeps the country on the device.

### Sources compared

Coverage is the count of the 237 entries that have a life table.

| Source and series | Measure | Coverage and latest year | Access without an account | Rights |
| --- | --- | --- | --- | --- |
| OECD [`AV_AN_WAGE`](https://sdmx.oecd.org/public/rest/dataflow/OECD.ELS.SAE/DSD_EARNINGS@AV_AN_WAGE/1.0) | Mean [gross](https://www.oecd.org/en/publications/oecd-employment-outlook-2025_194a947b-en/full-report/component-10.html) wage a year for each full-time equivalent employee; national accounts; national currency | 41 (17 %): 33 for 2025, 6 for 2024, 2 for 2023. US, UK, 25 EU members. Not Cyprus, Malta, Georgia, Russia | One GET for all, 11 KB | [OECD terms](https://www.oecd.org/en/about/terms-conditions.html): any use, also commercial, with the citation; some datasets have third-party limits |
| ILOSTAT [`EAR_EMTM_SEX_NB_A`](https://rplumber.ilo.org/data/indicator/?id=EAR_EMTM_SEX_NB_A&sex=SEX_T&latestyear=TRUE&format=.csv) | Median earnings a month, main job, from household surveys; the label says gross | 151 (64 %): 91 for 2023 or later, 40 for years before 2021. US, UK, all EU, Georgia (2023). Not Russia, China, Japan, Ukraine | One GET for all, 11 KB, or 44 KB with currency labels | [CC BY 4.0](https://www.ilo.org/rights-and-permissions) for data from 2023-05-03; credit the ILO |
| Eurostat `nama_10_fte`; `ilc_di03` | Mean full-time salary a year; median equivalised net household income | 26; 34. Both 2025 | GET, 4 KB; 6 KB | CC BY 4.0, [rights](../research/data-feed-rights.md) |
| World Bank PIP | Income or consumption of a person a day, 2021 PPP dollars; not earnings | 171, but 103 of 174 rows are consumption | One GET for all, 157 KB | CC BY 4.0, see below |
| US BLS `LEU0252881500` | Median usual weekly earnings, full-time: USD 1,204 (2025) | 1 | API v1, 2 KB, [25 queries a day](https://www.bls.gov/developers/api_faqs.htm) | [Public domain](https://www.bls.gov/bls/linksite.htm); cite BLS |
| UK ONS [ASHE](https://www.ons.gov.uk/employmentandlabourmarket/peopleinwork/earningsandworkinghours/bulletins/annualsurveyofhoursandearnings/2025) | Median gross pay a year, full-time: GBP 39,039 (April 2025; a 2026 release exists) | 1 | Bulletin page; no small series tested | OGL v3.0; name the ONS |
| Geostat `Wages_Nace2.px` | Mean nominal earnings of employees a month: GEL 2,165.2 (2025) | 1 | PX-Web POST, 1 KB | As for `income.px`, [rights](../research/data-feed-rights.md) |

### Findings that decide the selection

- The ILOSTAT label "gross" is not reliable for each country, and the response has
  no tax flag. Its mean for 2025 is 0.79 to 0.87 of the OECD mean in the US, the UK,
  Canada, and Switzerland, but 0.61 in France and 0.59 in Portugal. The French
  survey has a [net wage variable](https://www.insee.fr/fr/statistiques/fichier/2415221/contenu_eec12_eei12_1.pdf)
  (dictionary of 2012).
  The tax basis in Portugal is not confirmed.
- For Georgia in 2023, the ILOSTAT mean is GEL 867 and the Geostat mean is
  GEL 1,767. A person in Georgia would see a value that is half of the known one.
- The ILOSTAT "local currency" is EUR for Poland, Czechia, Sweden, and other
  countries that do not use the euro.
- Russia has no current earnings series here. PIP gives income for each person,
  which is a different measure.

### Selected sources

The OECD series gives 41 countries and the Geostat series gives Georgia:
42 entries (18 %). The OECD values have one definition, one tax basis, and recent
years. The Geostat value has a different basis, so its row names its own measure.
ILOSTAT stays the candidate for wide coverage. If the owner selects it later, the
text must say that the value can be before or after tax. Do not use ILOSTAT to fill
the gaps of the OECD table: 155 entries would then have two measures below one name.

The [life-time estimate specification](../specs/life-time-estimate.md) owns the
behavior: a section below the country card on the Life-time estimate page.

| State | Text |
| --- | --- |
| Data | "Average pay a year", £46,511. Below: "OECD, 2025. Full-time work, before tax." |
| Georgia | "Average pay a month", GEL 2,165. Below: "Geostat, 2025. All employees." |
| Old data: the year is more than three years before the current year | The same row, and "This data is more than three years old." above the source. No entry has this state today. Chile and Costa Rica (2023) get it in 2027 if no newer value comes |
| No data | "Not available: No approved data covers this country" |

The app shows the published period and currency. It does not convert a currency,
a month to a year, or a price level. It shows no rank, no comparison of two
countries, and no ratio to the income of the person.

**First version:** `AveragePay.json` holds 42 rows (3 KB). `tools/average_pay.py`
makes it from the two downloaded responses and rounds each value half-even to a
whole unit. The section is on iPhone and iPad, and the About page has the
attribution. The app sends no request, so it needs no switch and no disclosure. A
new app version brings new values, one time a year.

**Open before release:** the OECD terms and definition pages refused an automated
read. Their text here comes from search extracts, the API metadata, and
[Rights and attribution](#rights-and-attribution). The owner must read the terms.
The tax basis of the Geostat series is not confirmed, so its row does not state one.

## Candidate sources and access

| Institution and channel | Candidate use | Important boundary |
| --- | --- | --- |
| World Bank Poverty and Inequality Platform: [API guide](https://blogs.worldbank.org/en/opendata/how-use-pips-api), [current resources](https://pip.worldbank.org/use-pip) | Survey welfare, poverty, inequality, and supported distribution statistics | Welfare can be income **or consumption**. Keep survey year, reporting year, national or subnational coverage, estimation type, PPP version, and release together. A main statistics response is not a complete percentile grid. |
| World Inequality Database: [selected/bulk downloads](https://wid.world/data/), [methodology and software access](https://wid.world/methodology/), [codes dictionary](https://wid.world/codes-dictionary/) | Documented income and net-wealth distributions and associated population/conversion series | Preserve variable, percentile, population, age, price basis, and country-specific metadata. A share, group mean, and threshold have different meanings. Bulk availability is not a stable API or a blanket reuse license. |
| World Bank Indicators API v2: [access documentation](https://datahelpdesk.worldbank.org/knowledgebase/articles/889392), [query structure](https://datahelpdesk.worldbank.org/knowledgebase/articles/898581), [indicator metadata](https://datahelpdesk.worldbank.org/knowledgebase/articles/898599-indicator-api-queries) | Population, CPI, annual official exchange rates, and purpose-specific PPP factors | Public API access needs no key. An aggregate indicator cannot provide a median, percentile distribution, adult count, or household count unless it explicitly measures that quantity. |
| ILOSTAT: [data access](https://ilostat.ilo.org/data/), [bulk download specification](https://webapps.ilo.org/ilostat-files/Documents/ILOSTAT_BulkDownload_Guidelines.pdf), [wages and hours definitions](https://ilostat.ilo.org/methods/concepts-and-definitions/description-wages-and-working-time-statistics/) | Eligible earnings and working-time statistics | Retain gross/net definition, mean/median, employee population, industry, sex, age, frequency, and paid/actual-hours basis. Code labels alone do not contain full methodology. A reported average does not estimate a specific person's pay. |
| OECD Data Explorer: [SDMX API guide](https://www.oecd.org/en/data/insights/data-explainers/2024/09/api.html), [average annual wages series](https://data-explorer.oecd.org/vis?df%5Bag%5D=OECD.ELS.SAE&df%5Bid%5D=DSD_EARNINGS%40AV_AN_WAGE) | Optional wage and compatible economic-context series | Retrieve the structure and selected dimensions with data. Annual full-time-equivalent earnings are not a measured hourly wage. Access is free, subject to terms and rate limiting; coverage and release timing vary. |

Eurostat or national statistical offices can be later candidates when the selected country or cohort lacks a suitable series. This plan does not add every portal, a paid dataset, survey microdata, retail price scraping, or a live currency-quote service.

## Availability and selection matrix

All rows remain candidates for implementation. Country, year, cohort, and metric availability must be checked separately; a working channel does not approve every requested fact.

| Metric family | Access checked | Selection and missing-data state |
| --- | --- | --- |
| Income or consumption distribution | PIP selected statistics request succeeded; WID selected/bulk routes documented | Distinguish welfare type. Require the needed threshold grid and compatible unit before ranking; no grid was retrieved in this audit. |
| Net wealth distribution | WID metadata and methodology reviewed; bulk transfer not tested | Exact country/cohort/release and observed or imputed status required; reuse clearance remains unresolved. |
| Wage or earnings | ILOSTAT, OECD, BLS, and Geostat samples read on 2026-12-25; see [the selected sources](#average-earnings-by-country) | Select mean/median, gross/net, employee population and hours basis; missing eligible cohorts remain unavailable. |
| CPI | WDI selected observation retrieved | Require matching index definition, country, reference period and base. A general index cannot supply an item's price movement. |
| Population | WDI total population retrieved | Use only a compatible denominator. No adult or household count is inferred from the total. |
| Currency and PPP context | WDI GDP PPP and annual official exchange rate retrieved | Reject incompatible purposes. [Household/NPISH final-consumption PPP](https://data.worldbank.org/indicator/PA.NUS.PRVT.PP) is a separate candidate with reviewed label and CC BY 4.0 metadata, not a tested value or an automatic substitute for source-specific welfare PPP. |

Select the newest compatible, nonmissing observation within the approved release and alignment policy. A newer incompatible year or definition cannot silently displace an older compatible basis. Show the chosen year, age, and policy; suppress the result when no permitted selection remains. Offer manual refresh and optional scheduled refresh under iOS background limits, source cadence, access limits, and cache rules.

## Rights and attribution

World Bank [dataset terms](https://www.worldbank.org/ext/en/legal/terms-conditions/datasets) specify default CC BY 4.0, attribution to the dataset and providers, and exceptions in third-party metadata. Dataset terms take precedence over conflicting general website terms. Record the exact dataset license and required citation before redistribution; do not imply institutional endorsement. Public API access alone does not clear a metric's rights.

ILOSTAT [rights policy](https://www.ilo.org/rights-and-permissions) applies CC BY 4.0 to datasets and accompanying metadata published from 2023-05-03, subject to exceptions. Older material is not automatically covered; restricted partner microdata is excluded. OECD [data terms](https://www.oecd.org/en/about/terms-conditions.html) permit attributed data use, including commercial use, unless specific or third-party restrictions apply. Preserve the series citation and access date. A publication license is not sufficient evidence for every underlying dataset.

The checked WID access and methodology pages did not establish a blanket data reuse license. WID remains a candidate with exact reuse, redistribution, and commercial-use terms unresolved. Do not copy a logo's license or a statistical software package's license onto its data.

## Minimum metric contract

Each accepted source record needs the publisher, dataset and metric identifiers, official data and methodology URLs, rights evidence, attribution, access route, release or revision identity, and known update policy. Each observation needs geography, reference period, unit, numeric value or explicit missing status, and source flags. Add cohort, statistical unit, tax basis, equivalization, estimation type, percentile meaning, and price/conversion basis when they apply. An unavailable field remains unknown; it is not guessed from a name.

The [WID comparator methodology](https://wid.world/fr/income-comparator-methodology/) uses a broad pre-tax national-income concept and an adult allocation rule. It defines household net wealth as assets minus debts. These are not automatically equivalent to ledger salary or one person's account balance. Other datasets may use disposable household income, per-capita consumption, different age ranges, or equivalized units. Accept a comparison only when its declared profile and statistical contract align.

## Bounded retrieval observed

Two public GET requests were made on 2026-10-03, with a 25-second timeout and a 120,000-byte response bound per request. Both returned HTTP 200 in about one second. These observations establish small-response access, not production reliability, complete coverage, or provider approval.

- [PIP: Georgia, 2022, 2021 PPP, selected poverty line](https://api.worldbank.org/pip/v1/pip?country=GEO&year=2022&povline=3&fill_gaps=false&ppp_version=2021&format=json) returned an array with one object, 897 bytes. It identified national consumption, survey/reporting year 2022, mean, median, decile shares, population, and survey estimation status. The body did not identify a release vintage. The selected poverty line is a retrieval parameter, not a product rule. No complete percentile thresholds were inferred.
- [Indicators: Georgia, 2022, four selected series](https://api.worldbank.org/v2/country/GEO/indicator/SP.POP.TOTL;FP.CPI.TOTL;PA.NUS.PPP;PA.NUS.FCRF?source=2&date=2022&format=json&per_page=10) returned 974 bytes: pagination/update metadata followed by four observations. `lastupdated` was 2026-07-13; observation `date` was 2022. The series identified total population, CPI with a 2010 base, **GDP** PPP, and an annual official exchange-rate average. Empty observation `unit` fields require indicator metadata. The GDP PPP example is not approved as a household-welfare conversion factor.

PIP supplied `Cache-Control: no-store, must-revalidate, no-cache` and no ETag or Last-Modified in this response. Indicators supplied `max-age=86400`, Last-Modified, and no ETag. Its transport date is not a statistical release date. No conditional request, revision comparison, WID bulk transfer, ILOSTAT transfer, or OECD data request was tested.

The sample PIP welfare PPP factor was 1.0735; the WDI GDP PPP factor was approximately 0.873888 for the same country and requested year. Their difference is a comparability warning, not a choice of the more convenient number. [GDP PPP metadata](https://databank.worldbank.org/metadataglossary/world-development-indicators/series/PA.NUS.PPP) identifies its GDP purpose, annual frequency, and unit. Resolve each selected metric's official definition; an empty API unit string is insufficient.

[Population metadata](https://databank.worldbank.org/metadataglossary/world-development-indicators/series/SP.POP.TOTL) defines annual midyear estimates of all residents, not an adult cohort. [Exchange-rate metadata](https://databank.worldbank.org/metadataglossary/world-development-indicators/series/PA.NUS.FCRF) defines an annual official period average in local units per US dollar, with IMF source attribution. Both currently identify CC BY 4.0. Their historical reference periods and publication/update dates still need separate handling; an annual observation does not promise one scheduled release per year.

[CPI metadata](https://databank.worldbank.org/metadataglossary/world-development-indicators/series/FP.CPI.TOTL) identifies an annual consumption-price index with a 2010 base, IMF source, and CC BY 4.0. Basket and geographic coverage can differ by country. This series supplies index context, not a comparable retail price basket or personal inflation measurement.

## Retrieval and update policy to define

Use the selected release or version parameter when supported; an unversioned default needs explicit revision handling. Request only the required country, metric, period, and cohort. Check pagination, content type, errors, required metadata, and completeness before accepting a response. Apply an update atomically to compatible values and dependencies. Respect provider request limits and cache directives; use conditional HTTP only when supported. A no-store route needs a separately permitted offline snapshot channel or an unavailable state.

Record reference year, survey year where different, publication date if known, dataset update, retrieval time, and validation time separately. Survey and annual statistical data can lag and be revised. Latest available means the latest accepted release for the requested scope, not real-time measurement. A local content checksum supports detection and reproducibility; it does not authenticate the publisher. Check published signatures or checksums only when the channel actually supplies them.

## Comparability and missing-data rules

Keep PPP, market exchange rates, CPI, and national-income deflators separate. Use the conversion factor whose purpose and reference basis match the statistic. Do not assume one historical PPP base from a website footer applies to every current series. [World Bank's PPP update explanation](https://www.worldbank.org/en/news/factsheet/2025/06/05/june-2025-update-to-global-poverty-lines) distinguishes current 2021-PPP reporting from still available 2017-PPP estimates.

Never derive median income from GDP per capita, adult reach from total population, a percentile threshold from a group mean, or precise tails from a coarse grid. The [PIP binned-distribution catalog](https://datacatalog.worldbank.org/search/dataset/0064304/1000-binned-global-distribution) warns that bin means lose within-bin inequality and do not replace survey-based statistics. Its observation/lineup basis and release must remain visible. Missing source coverage, a mismatched cohort or year, unclear rights, or an unsupported transformation suppresses the affected result with a reason. Do not invent a confidence interval or country fallback.

## Open implementation decisions

Select exact series and regions, acceptable reference-year alignment, source precedence, redistribution scope, attribution display, update cadence, retry limits, storage location, permitted snapshot retention, and source withdrawal behavior. Define user-profile mapping, annualization, interpolation and rounding before calculation. No dependency, server, credential, source subscription, background service, schema migration, or runtime provider is added by this document.
