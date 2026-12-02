## Why

The research for this change (2026-11-27; the reports stay local, as `.gitignore` requires for research reports) sets the limits of what a remaining-life number can honestly say. A remaining-life estimate is valid as the average of a group of similar people, with a wide range, and not as a forecast for one person. The owner now asks for a personal life-time estimate, so that a purchase can be shown as a share of the life that remains. The project documents state that the app does not measure a remaining lifespan.

This is stage 2 of five. It depends on `add-life-time-display`: the share of a cost uses the default earning basis of that change. This change adds the estimate inside the limits above.

## What Changes

- **Product decision reversed:** the app can estimate remaining life time for a person who opts in. The estimate is a population average with a range. The decision "the app does not estimate remaining life" no longer applies. The app still never states that a purchase shortens life.
- Add an optional, local-only life-time profile: country of residence, birth year, life-table choice, and optional smoking, alcohol, body-mass, and physical activity bands. The first-launch flow offers the minimal profile with a skip action; the full profile is in Personal facts.
- Add a baseline estimate from a bundled life table. Each table has a recorded source, reference year, and approved commercial reuse terms. The first source is the United Nations World Population Prospects 2024 for all countries. A country without an approved table gives an unavailable result.
- Use the population table until a verified model maps the stated factors to absolute risk for that table. Enable an adjustment only for the countries, ages, life-table choices, and factor combinations covered by its calibration.
- Show the estimate as a median with a 10th to 90th percentile range, with its sources and method, and as a day count based on the estimate at profile creation or revision. The count decreases by one each calendar day until zero. A switch in Personal facts hides the day count there and keeps the profile and its estimate. There is no date of death and no timer to the second.
- Extend the earning-time equivalent: show the work time of a purchase or period cost as a share of the estimated remaining life time.
- Show a cost below 0.01% of remaining life as work time only.
- Add the day-count block to the Overview dashboard when the profile first has an estimate, and the period chip to the Overview lead.
- Keep the profile on the device. Exclude profile inputs and estimates from book sync, sharing, exports, AI requests, logs, and diagnostics.
- Update the documents that now forbid a remaining-lifespan estimate.

Acceptance criteria:

- The remaining-life estimate, counter and percentage require a profile.
- A person can create, change, and delete the profile, and deletion clears the local estimate.
- The same profile and table always give the same estimate, and a multiplier of 1 gives the baseline table result.
- A purchase with an available earning basis and an available estimate shows its work time and its share of remaining life as a range.
- No text states or implies that a purchase changes the length of life.

Out of scope for this change:

- Country of birth, occupation, diet, sleep, and chronic conditions as inputs. The research found no verified coefficient or found a double-count risk for each of them.
- Per-unit health effects of a purchase category, for example minutes of life for each cigarette. The primary figures were not read.
- Value-of-life figures and charity comparisons.
- A free-time or waking-time denominator, and cohort tables with projected mortality.
- Network retrieval of life tables.

## Capabilities

### New Capabilities

- `life-time-estimate`: the opt-in life-time profile and its first-launch offer, the life-table baseline, the risk adjustment, the presentation of the estimate, the life-time share of a cost, the counter, the day-count block, and the privacy boundary of this data.

### Modified Capabilities

- `summary-card`: the Overview period chip styles the expense time in the summary. The category chip keeps its entity and action.
- `service-models`: the dashboard block kinds get the kind day count, outside the initial arrangement.

## Impact

- **Dependencies on other changes:** `add-life-time-display` (the default earning basis). `add-life-time-outputs` depends on this change.
- **Documents with a changed contract:** `docs/brand-origin.md` (section "What hours of life means"), `docs/insights/README.md`, `docs/insights/calculation-rules.md`, `docs/architecture/ai-and-insights.md`, `docs/product-decisions.md`, and a new feature note F-270 with its entry in `docs/features/README.md`.
- **Code:** a new pure calculation area in `Sources/VeyrandiCore/Domain`, next to `Analytics/FinancialEquivalentModels.swift`; a device-only profile store; a new part in `Sources/VeyrandiUI/Preferences/NativePersonalFactsHub.swift`; one optional step in `App/NativeFirstLaunchView.swift`; the day-count block on the Overview dashboard.
- **Data:** a bundled compact life table resource from one source for all countries: the United Nations World Population Prospects 2024 single-age life tables, under CC BY 3.0 IGO (notice read inside a WPP 2024 data file). This covers the EU, the United Kingdom, the United States, China, India, Russia, and Georgia. Eurostat, ONS, and CDC NCHS tables are the cross-check.
- **Model estimates:** for China, India, and other countries with incomplete death registration the UN table is a model estimate, and the estimate detail states this.
- **Regional coefficients:** The regional studies supply candidate risk factors. No model calibrated to the bundled tables has been verified. The first release uses the population baseline wherever calibration is missing.
- **Privacy and review:** smoking, alcohol, and body-mass inputs are probably health data under GDPR Article 9 and 152-FZ Article 10, and sensitive personal information under China's PIPL Article 28. App Store Review Guideline 1.4.1 requires disclosed data and method, and 5.1.3 forbids personal health information in iCloud. The privacy manifest and the App privacy answers need review. The owner decided that the app needs no legal review or approval, because it is open and gives no medical recommendation.
- **Dependencies:** none added.
