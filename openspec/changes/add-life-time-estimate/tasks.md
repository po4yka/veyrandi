## 1. Decisions and documents

- [x] 1.1 Record the owner's answers to the open questions in `design.md`. Check: the "Open Questions" section lists each answer of 2026-11-27.
- [ ] 1.2 Add feature note F-270 "Life-time estimate" under `docs/features/insights/` and its row in `docs/features/README.md` and `docs/insights/README.md`. Check: link review and `git diff --check`.
- [ ] 1.3 Change the statements that forbid a remaining-lifespan estimate and that forbid life-time wording in `docs/brand-origin.md`, `docs/brand-research/time-metaphor-and-language.md`, `docs/insights/README.md`, `docs/insights/calculation-rules.md`, `docs/architecture/ai-and-insights.md`, `docs/features/insights/f-144-purchase-wage-equivalents.md`, `docs/features/planned-spending/f-208-plan-comparison.md`, `docs/journeys/insights/j-074-purchase-work-equivalent.md`, and `docs/mascot-concept-research.md`; add the positioning decision to `docs/product-decisions.md` and the voice rule to `DESIGN.md`. Keep the rule that no text says a purchase shortens life. Check: `rg -n -i 'remaining lifespan|biological life|life lost|lost life'` shows no statement that conflicts with the spec.
- [ ] 1.4 Add the formulas and one synthetic example to `docs/insights/calculation-rules.md`. Check: the example values match the spec scenarios.

- [ ] 1.5 Split this change by stage into separate changes, as the owner decided: (1) default earning basis, wording, and the display unit switch; (2) profile, estimate, counter, and share; (3) category report and month review page; (4) widget and reminder; (5) financial independence delay and healthy years. Check: each new change passes strict validation, and each requirement of this change is in one of them.

## 2. Verified data

- [ ] 2.1 Read the full text of Jha et al. (NEJM 2013), Wood et al. (Lancet 2018), Arem et al. (JAMA Intern Med 2015), and Chen et al. (Lancet 2015), and record the former-smoker, alcohol-band, activity-band, and China smoking coefficients by sex, or record that they are not available. Check: each enabled coefficient row has a citation, a study population, a reference group, and a read date.
- [ ] 2.2 Check each candidate regional model against decision 3. Bundle only models with primary sources, matching table versions, and validation of absolute risk for the target groups after applying the limits. A test must reject a relative-risk row without calibration, a model for another table, and an unsupported factor combination. With no qualifying model, verify the population median and range and omit the unsupported inputs.
- [ ] 2.3 Write the build-time tool that converts the UN WPP 2024 single-age life table files (female, male, both sexes, estimate year 2023) to the compact table format with the terms record and the extension rule of `design.md` decision 5a. The tool reads the source files outside the repository. Check: the tool test converts a synthetic source file to the expected output, including the 0.2592 example.
- [ ] 2.4 Read the licence notice in the WPP life table file and the WPP data-source notes for each country, then generate the bundled tables with source, reference year, terms, read date, extension age, and the model-estimate mark. Check: a test loads each bundled table and confirms single ages before the open class, probabilities between 0 and 1, a finite positive open-class rate and a complete terms record; a second test confirms that the life expectancy at age 0 from the bundled table is within 0.2 years of the value WPP publishes for China, India, Germany, the United Kingdom, the United States, Russia, and Georgia.
- [ ] 2.5 Compare the bundled tables with Eurostat (EU-27), ONS (United Kingdom), and CDC NCHS (United States) for life expectancy at ages 0 and 65, and record the differences. Check: the comparison is in `evidence.md`.
- [ ] 2.6 Add the attribution and the adaptation statement that CC BY 3.0 IGO requires to the estimate detail and to the app's acknowledgements. Check: both texts are visible in English and Russian.

- [ ] 2.7 Read which ages Eurostat `hlth_hlye` gives and select the healthy-years method, or record that healthy years are unavailable. Check: the result and the source record are in `design.md` decision 12.

## 3. Calculation engine

- [ ] 3.1 Add the value types and the engine in `Sources/VeyrandiCore/Domain/Longevity/`. Check: Swift Testing cases for each scenario in "Single-age table coverage", "Verified risk coefficients", "Coefficient applicability", "Risk adjustment calculation", and "Estimate shown as a group range", built on synthetic tables, pass. Include the 109-year-old profile with a 1 to 8 year range and a 3 year median.
- [ ] 3.2 Add the life-time share to the earning-equivalent types in `Sources/VeyrandiCore/Domain/Analytics/`. Check: Swift Testing cases for each scenario in "Life-time share of a cost" and "Unavailable life-time share" pass, including the 87,660 example.
- [ ] 3.3 Add the unavailable reasons: no profile, unsupported country, age outside the table, earning basis unavailable. Check: one test for each reason.

- [ ] 3.4 Add the small-share rule and the limits 0.5 to 5. Check: Swift Testing cases for "Small life-time share" and the two limit scenarios pass.
- [ ] 3.5 Add the money and time rate with its converter. Check: Swift Testing cases for each scenario in "Money and time rate" pass.
- [ ] 3.6 Add the financial independence delay engine. Check each delay scenario, including a cost that crosses the target, a reachable negative-return target, an unreachable target, and invalid inputs before or after a recurring cost.
- [ ] 3.7 Add healthy years as task 2.7 decides. Check: a Swift Testing case for "Healthy years" passes.

- [ ] 3.8 Add the day counter, its saved calculation date, zone and data version, and the day-of-life unit of 24 work hours. Check the next day, a birthday after relaunch, profile and data revisions, a daylight-saving transition, and zero under "Remaining-time counter". Verify the period total of 10 days.

## 4. Profile and privacy boundary

- [ ] 4.1 Add the device-only profile store and the main-actor model that publishes the estimate. Check: tests for create, change, delete, and invalid birth year pass against a fresh test store.
- [ ] 4.2 Prove the boundary: the profile and the estimate are absent from personal sync data, book export, AI request scope, logs, and diagnostics, and profile inputs never enter system outputs. Inspect the actual widget snapshot and notification content with each output off and on. Check: one test for each output with a profile present; `veyrandi-automation:privacy-reviewer` reports no finding.
- [ ] 4.3 Review the privacy manifest, the App privacy answers, and the text at profile creation that states what is stored. No legal review is required (owner decision of 2026-11-27). Check: the review result is in `evidence.md`.

## 5. Interface

- [ ] 5.1 Add the profile form and the estimate with its detail to the Personal facts hub, in English and Russian. Check: the screen text test in `DESIGN.md` section 1; String Catalog entries for both languages; UI tests cover creation, deletion and "Hide and restore the day count", including a relaunch and independent widget and reminder settings.
- [ ] 5.1a Add the optional minimal-profile step to the first-launch flow in `App/NativeFirstLaunchView.swift`. Check: UI tests for "Skip the offer" and "Accept the offer" pass on the dedicated Simulator.
- [ ] 5.1b Add the money and time rate, the financial independence delay inputs and result, and healthy years to the Personal facts hub, in English and Russian. Check: the screen text test in `DESIGN.md` section 1; a UI test shows each result with synthetic inputs.
- [ ] 5.2 Show the life-time share where the earning-time equivalent appears. Check: a UI test with a synthetic profile shows the range; with no profile and visible amounts, a cost of 120 at 20 per eligible hour shows 6 hours of life and no remaining-life estimate, counter, or percentage.
- [ ] 5.3 Check accessibility for the new screens with `.agents/skills/ios-accessibility/SKILL.md`: labels, Dynamic Type, VoiceOver reading of the range. Check: findings recorded and fixed.
- [ ] 5.4 Run the design review for the changed screens. Check: `veyrandi-automation:design-reviewer` reports no blocking finding.

- [ ] 5.5 Show the life time in each cost row and detail and in each period summary, with the wording of "Life-time wording", in English and Russian. Check: UI tests for "Life time in cost views" and "Hide amounts in life-time views" cover visible and spoken values, including planned costs, rates and delay results; `.agents/skills/ux-writing` review of both languages; the screen text test in `DESIGN.md` section 1.
- [ ] 5.6 Show the life time in the purchase check (F-260) with no question. Check: a UI test for "Check a planned cost" passes; continue and cancel need no further step.
- [ ] 5.7 Add the counter to the Personal facts hub and the opt-in widget. Check: tests cover each switch independently, the opt-in disclosure, protected rendering, the accessibility label, snapshot removal and a timeline reload.
- [ ] 5.8 Add the opt-in local reminder. Update the design rules for this reminder and widget. Check: inspect two weekly delivery dates, refresh after a change, and removal of owned pending and delivered notifications on opt-out, Hide amounts, app lock and profile deletion.

- [ ] 5.9 Update `DESIGN.md` for the owner answers of 2026-11-27: the tone test of section 1, section 7 for "≈" on the counter, section 10 for a whole-screen effect, section 16 for the widget, the mood table and the "other roots are neutral" rule of the Lumen foundation, with decision-log entries. Check: each changed rule has a decision-log entry.
- [ ] 5.10 Compare SwiftUI variants with `.agents/skills/ios-ui-prototype/SKILL.md`, on iPhone and iPad, in light and dark: the unit switch control, the ring effect, the colors of the `life` mood, and the day-count block. Check: the selected variant of each is recorded in `design.md` decision 15.
- [ ] 5.11 Stage 1: add the default earning basis to Personal facts and to the first-launch offer, and show the life time in the transaction row, the transaction detail, the purchase check lines, and the converter. Check: Swift Testing cases for "Default earning basis"; UI tests for a row with and without a basis; the Mac ledger row shows the same value.
- [ ] 5.12 Stage 2: add the day-count block to the Overview dashboard and the period chip to the Overview lead. Check: the block can be added, hidden, and reordered; with no profile the block is not offered; a UI test shows the chip for a period with costs.
- [ ] 5.13 Stage 3: make the category report follow the display unit and add the life-time page to the month review story. Check: tests for "Life time by category" (5 days) and "Life time in the month review" (10 days) pass.

- [ ] 5.14 Build the display unit switch: the control on the Overview lead and on each root screen in the life-time unit, the `life` mood of the aurora, the ring effect in `VeyrandiEffects.metal`, and the fallbacks. Check: tests for "Display unit switch", "Life time for income and balances", "Money widgets keep the money unit", "Unit switch transition", and "Unit switch fallbacks"; the `life` and `neutral` moods differ at a glance in light and dark; `LumenAuroraContrastTests` passes for the new mood; `.agents/skills/ios-motion-review` reports no blocking finding; frame time measured on a device.
- [ ] 5.15 Add the reflection question in its three places and the day-count block on Overview. Check: tests for "Reflection question" (30 hours with the question, 6 hours without) and "Day-count block on Overview".

## 6. Verification

- [ ] 6.1 Run `./tools/check.sh` and the selected iOS lanes under `docs/testing.md`. Check: commands, revision, exit codes, and log paths are in `evidence.md`.
- [ ] 6.2 Map each spec scenario to a test or a manual check in `evidence.md`. Check: `veyrandi-automation:spec-verifier` reports no missing scenario.
- [ ] 6.3 Run `./tools/openspec.sh validate add-life-time-estimate --strict --no-interactive`. Check: exit code 0.
