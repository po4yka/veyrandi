## Why

The life-time share of a cost divides its work time by all remaining calendar hours (`remaining years × 8,766`). Sleep is about a third of those hours, so the share understates how much of the time a person can use the cost takes. Stage 2 (`add-life-time-estimate`) deferred waking and free hours because time-use data with verified terms was missing. The terms and the data shape are now read from the publishers (Eurostat HETUS, US BLS ATUS, OECD), so the option can be built.

## What Changes

- The life-time profile gets a choice of base for the share: all hours (the current behavior and the default), waking hours, or free hours.
- The waking and free bases use the average hours per day for the person's country, sex, and each later age band from a bundled time-use table: Eurostat HETUS (wave 2020 where the country has it, else wave 2010) and, for the US, BLS ATUS (sleep by sex from table 1, leisure by sex and age from table 3).
- The denominator sums the hours of each remaining year at the age band of that year, so the rise in free time after retirement counts.
- Where the country has no time-use data, the bases use a cross-country estimate (the median of the 2020 European entries), labelled "Estimate". Under age 15 the bases are unavailable and the share keeps all hours, with a note.
- When the person allows it, the waking base uses their own sleep from Apple Health (the mean of the last 30 nights, at least 14 nights with data); else the survey sleep.
- The share text names its base ("of your remaining waking time").
- A tool `tools/time_use.py` converts the Eurostat JSON-stat files and the ATUS tables to the bundled `TimeUse.json` with the estimate entry, as `tools/healthy_years.py` does for healthy years.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `life-time-estimate`: the life-time share requirement takes a selectable base; a new requirement defines the time-use table and its coverage.

## Impact

- **Code:** `Sources/VeyrandiCore/Domain/Longevity/` (a time-use table type and the denominator in the engine), `Sources/VeyrandiApplication/Longevity/` (`NativeLongevityStore.swift` record field, a `NativeTimeUse.swift` loader, `Resources/TimeUse.json`), `Sources/VeyrandiIntegrations/` (a HealthKit sleep reader behind a protocol), `Sources/VeyrandiUI/Longevity/` (the base picker, the Health line, and the share text), the String Catalog, `project.yml` (HealthKit capability).
- **Data:** a new bundled file with country × sex × age band hours; source and wave stored with each value; attribution in About (`Sources/VeyrandiUI/Preferences/NativeAbout.swift`).
- **Stored format:** the profile record gets a `base` field. No migration (unreleased app).
- **Privacy:** a new read of Apple Health sleep analysis, asked only when the person selects the waking base; a HealthKit entitlement, `NSHealthShareUsageDescription`, and a privacy manifest review. No Health value is stored or sent; no network; the choice stays in the device-only profile.
- **Dependencies:** none added.
