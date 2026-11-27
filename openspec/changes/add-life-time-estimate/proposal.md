## Why

The owner's original product idea is to show how spending relates to the length of a person's life. Today the app shows a purchase only as an earning-time equivalent (F-144), and the project documents state that the app does not measure a remaining lifespan. The owner now asks for a personal life-time estimate, so that a purchase can be shown as a share of the life that remains.

The research for this change (2026-11-27; the reports stay local, as `.gitignore` requires for research reports) sets the limits of what such a number can honestly say. A remaining-life estimate is valid as the average of a group of similar people, with a wide range, and not as a forecast for one person. A claim that a purchase shortens life, or that saving extends it, has no support (Cesarini et al., QJE 2016). This change adds the estimate inside those limits.

## What Changes

- **Product decision reversed:** the app can estimate remaining life time for a person who opts in. The estimate is a population average with a range. The rule that a cost is not named as life changes: the app names the work time of a cost as life that the person spent. The app still never states that a purchase shortens life.
- Add an optional, local-only life-time profile: country of residence, birth year, life-table choice, and optional smoking, alcohol, body-mass, and physical activity bands. The first-launch flow offers the minimal profile with a skip action; the full profile is in Personal facts.
- Add a baseline estimate from a bundled life table. Each table has a recorded source, reference year, and approved commercial reuse terms. The first source is the United Nations World Population Prospects 2024 for all countries. A country without an approved table gives an unavailable result.
- Use the population table until a verified model maps the stated factors to absolute risk for that table. Enable an adjustment only for the countries, ages, life-table choices, and factor combinations covered by its calibration.
- Show the estimate as a median with a 10th to 90th percentile range, with its sources and method, and as a day count based on the estimate at profile creation or revision. The count decreases by one each calendar day until zero. A switch in Personal facts hides the day count there and keeps the profile and its estimate. There is no date of death and no timer to the second.
- Extend the earning-time equivalent: show the work time of a purchase or period cost as a share of the estimated remaining life time.
- Show a cost below 0.01% of remaining life as work time only.
- Add the rate between money and work time in both directions, with a converter.
- Add the delay of financial independence for a cost, with each assumption shown.
- Add remaining healthy years where an approved source exists.
- **Positioning changed by the owner:** the app speaks about spent life, for fatalism and self-reflection. The work time of a cost is named "hours of your life". It appears in each cost row, in each period total, and as a question before a planned cost.
- Offer the counter and the period work-time total in a widget and a locally scheduled reminder. Each opt-in explains that the system can show those values on a lock screen or a paired device.
- Keep the profile on the device. Exclude profile inputs and estimates from book sync, sharing, exports, AI requests, logs, and diagnostics.
- Update the documents that now forbid a remaining-lifespan estimate.

Acceptance criteria:

- With no profile, earning-time and saving-time calculations keep their values. When amounts are visible and the earning basis is available, costs show the work-time equivalent. The remaining-life estimate, counter and percentage require a profile.
- A person can create, change, and delete the profile, and deletion clears the local estimate and revokes both system outputs.
- The same profile and table always give the same estimate, and a multiplier of 1 gives the baseline table result.
- A purchase with an available earning basis and an available estimate shows its work time and its share of remaining life as a range.
- No text states or implies that a purchase changes the length of life.
- With amounts visible, a cost of 120 at 20 for each hour reads as 6 hours of the person's life. Hide amounts also hides financial equivalents from the screen and VoiceOver.

Out of scope for this change:

- Country of birth, occupation, diet, sleep, and chronic conditions as inputs. The research found no verified coefficient or found a double-count risk for each of them.
- Per-unit health effects of a purchase category, for example minutes of life for each cigarette. The primary figures were not read.
- Value-of-life figures and charity comparisons.
- A free-time or waking-time denominator, and cohort tables with projected mortality.
- Network retrieval of life tables.

## Capabilities

### New Capabilities

- `life-time-estimate`: the opt-in life-time profile and its first-launch offer, the life-table baseline, the risk adjustment, the presentation of the estimate, the life-time share of a cost, the wording and the reflection question, the counter, the widget and the reminder, the money and time rate, the financial independence delay, healthy years, and the privacy boundary of this data.

### Modified Capabilities

None. No requirement in `openspec/specs/` forbids the estimate today. The current restriction is in the documents listed under Impact.

## Impact

- Update the generic notification rule in `docs/design/spec/12-setup-spaces-and-privacy.md` for this opt-in reminder and the widget privacy rules in section 16.

- **Documents with a changed contract:** `docs/brand-origin.md` (section "What hours of life means"), `docs/brand-research/time-metaphor-and-language.md`, `DESIGN.md` (voice of screen text), `docs/insights/README.md`, `docs/insights/calculation-rules.md`, `docs/architecture/ai-and-insights.md`, `docs/features/insights/f-144-purchase-wage-equivalents.md`, `docs/features/planned-spending/f-208-plan-comparison.md`, `docs/journeys/insights/j-074-purchase-work-equivalent.md`, `docs/product-decisions.md`, and a new feature note F-270 with its entry in `docs/features/README.md`.
- **Code:** a new pure calculation area in `Sources/VeyrandiCore/Domain`, next to `Analytics/FinancialEquivalentModels.swift`; a device-only profile store; a new part in `Sources/VeyrandiUI/Preferences/NativePersonalFactsHub.swift`; one optional step in `App/NativeFirstLaunchView.swift`; cost rows, period summaries, and the purchase check (F-260); the widget and the notification services; the earning-equivalent presentation.
- **Data:** a bundled compact life table resource from one source for all countries: the United Nations World Population Prospects 2024 single-age life tables, under CC BY 3.0 IGO (notice read inside a WPP 2024 data file). This covers the EU, the United Kingdom, the United States, China, India, Russia, and Georgia. Eurostat, ONS, and CDC NCHS tables are the cross-check.
- **Model estimates:** for China, India, and other countries with incomplete death registration the UN table is a model estimate, and the estimate detail states this.
- **Regional coefficients:** The regional studies supply candidate risk factors. No model calibrated to the bundled tables has been verified. The first release uses the population baseline wherever calibration is missing.
- **Privacy and review:** smoking, alcohol, and body-mass inputs are probably health data under GDPR Article 9 and 152-FZ Article 10, and sensitive personal information under China's PIPL Article 28. App Store Review Guideline 1.4.1 requires disclosed data and method, and 5.1.3 forbids personal health information in iCloud. The privacy manifest and the App privacy answers need review. The owner decided that the app needs no legal review or approval, because it is open and gives no medical recommendation.
- **Dependencies:** none added.
