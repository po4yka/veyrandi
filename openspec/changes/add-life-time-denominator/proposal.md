## Why

The life-time share of a cost divides its work time by all remaining calendar hours (`remaining years × 8,766`). Sleep is about a third of those hours, so the share understates how much of the time a person can use the cost takes. Stage 2 (`add-life-time-estimate`) deferred waking and free hours because time-use data with verified terms was missing. The terms and the data shape are now read from the publishers (Eurostat HETUS, US BLS ATUS, OECD), so the option can be built.

## What Changes

- The life-time profile gets a choice of base for the share: all hours (the current behavior and the default), waking hours, or free hours.
- The waking and free bases use the average hours per day for the person's country, sex, and each later age band from a bundled Eurostat HETUS table (wave 2020 where the country has it, else wave 2010).
- The denominator sums the hours of each remaining year at the age band of that year, so the rise in free time after retirement counts.
- Where the country or sex has no time-use data, the waking and free bases are unavailable and the share keeps all hours, with a note.
- The share text names its base ("of your remaining waking time").
- A tool `tools/time_use.py` converts the Eurostat JSON-stat files to the bundled `TimeUse.json`, as `tools/healthy_years.py` does for healthy years.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `life-time-estimate`: the life-time share requirement takes a selectable base; a new requirement defines the time-use table and its coverage.

## Impact

- **Code:** `Sources/VeyrandiCore/Domain/Longevity/` (a time-use table type and the denominator in the engine), `Sources/VeyrandiApplication/Longevity/` (`NativeLongevityStore.swift` record field, a `NativeTimeUse.swift` loader, `Resources/TimeUse.json`), `Sources/VeyrandiUI/Longevity/` (the base picker and the share text), the String Catalog.
- **Data:** a new bundled file with country × sex × age band hours; source and wave stored with each value; attribution in About (`Sources/VeyrandiUI/Preferences/NativeAbout.swift`).
- **Stored format:** the profile record gets a `base` field. No migration (unreleased app).
- **Privacy:** no new input, no network; the choice stays in the device-only profile.
- **Dependencies:** none added.
