# 0050. Decisions in Statistics

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiApplication: Money rounding

- The income per person over the area average rounds half to even to one place. (`Sources/VeyrandiApplication/Statistics/NativeIncomePosition.swift`)

### VeyrandiApplication: Statistics

- The income profile is private. It stays on the device, in Settings, Privacy. (`Sources/VeyrandiApplication/Statistics/NativeIncomePosition.swift`)
- Household size uses the modified OECD scale of Eurostat: 1 for the first adult, 0.5 for each other person of 14 and over, and 0.3 for each child under 14. (`Sources/VeyrandiApplication/Statistics/NativeIncomePosition.swift`)
- Eurostat deciles give the band of people with a lower equivalised annual income. Below the first cut-off is 0 to 10 percent, and above the last is 90 to 100. A value on a cut-off is that point. The Geostat average gives a ratio only, and no rank comes from an average. (`Sources/VeyrandiApplication/Statistics/NativeIncomePosition.swift`)
- A statistical source is off until the person accepts its disclosure. A request names a country and a series only, with no private value. Each source needs a rights check before release (owner decision 2026-11-11). (`Sources/VeyrandiApplication/Statistics/NativeStatisticalSource.swift`)
- Eurostat ilc_di01 gives the top cut-off of deciles 1 to 9 of the annual equivalised net income of persons. (`Sources/VeyrandiApplication/Statistics/NativeStatisticalSource.swift`)
- Geostat income.px gives the average monthly total income per person, cash and non-cash. (`Sources/VeyrandiApplication/Statistics/NativeStatisticalSource.swift`)
- The World Bank Poverty and Inequality Platform gives the Russia average, because Rosstat has no channel that the app can read (owner decision 2026-12-21). Its daily mean in 2021 PPP dollars becomes roubles a month with the `ppp` and `cpi` of the same row, times 365 / 12, rounded half to even to 2 places. (`Sources/VeyrandiIntegrations/Statistics/NativeStatisticsOffices.swift`)
- The release identity is the update stamp of the source, or the year and values when it gives none. (`Sources/VeyrandiApplication/Statistics/NativeStatisticalSource.swift`)
- A request to a statistical source carries no private value. (`Sources/VeyrandiApplication/Statistics/NativeStatisticalSource.swift`)
- A source is read at most once a day. The last read counts also when it failed. (`Sources/VeyrandiApplication/Statistics/NativeStatisticsPreferences.swift`)
- A retained fact is a dated snapshot that never changes. A newer release or a source that is off marks it as old. (`Sources/VeyrandiApplication/Statistics/NativeStatisticsPreferences.swift`)
- Personal facts stay on the device. A source request names only its series and area. (`Sources/VeyrandiApplication/Statistics/NativeStatisticsPreferences.swift`)
- Turning a source off drops its table. Saved facts stay and read as old. (`Sources/VeyrandiApplication/Statistics/NativeStatisticsPreferences.swift`)
- No rate converts the income, so a source in another currency has no fact. (`Sources/VeyrandiApplication/Statistics/NativeStatisticsPreferences.swift`)
- The average pay is a bundled table, because a request for one area would send the country of the profile. OECD values are for a year and Geostat values are for a month, so the source sets the period (owner decision 2026-12-25). (`Sources/VeyrandiApplication/Statistics/NativeAveragePay.swift`)

### VeyrandiIntegrations: Exact numbers

- JSONStatNumber keeps a JSON number as exact text, so no binary float rounds it. (`Sources/VeyrandiIntegrations/Statistics/NativeStatisticsOffices.swift`)

### VeyrandiIntegrations: Statistics

- The response limit is 64 KB. The observed responses were about 3.5 KB for Eurostat and 1.2 KB for Geostat. (`Sources/VeyrandiIntegrations/Statistics/NativeStatisticsOffices.swift`)
- The Geostat table path needs the trailing slash. Without it the server answers 404. (`Sources/VeyrandiIntegrations/Statistics/NativeStatisticsOffices.swift`)
- The Geostat query selects per capita, total income, Georgia as a whole, every year. The reader chooses the latest year locally. (`Sources/VeyrandiIntegrations/Statistics/NativeStatisticsOffices.swift`)
- The Geostat table gives no useful update stamp, so the release is the year and the value. The latest year with a value wins. (`Sources/VeyrandiIntegrations/Statistics/NativeStatisticsOffices.swift`)

### VeyrandiIntegrations: Statistics privacy

- NativeStatisticsError carries no URL, header or body. (`Sources/VeyrandiIntegrations/Statistics/NativeStatisticsOffices.swift`)
- Statistics offices are an owner decision of 2026-11-11. One keyless request goes to the office that the person turned on, with no retry. The request names the series and the area only. (`Sources/VeyrandiIntegrations/Statistics/NativeStatisticsOffices.swift`)
