## 1. Decisions and documents

- [x] 1.1 Record the owner's answers to the open questions in `design.md`. Check: the "Open Questions" section lists each answer of 2026-11-27 that concerns this change.
- [x] 1.2 Add feature note F-270 "Life-time estimate" under `docs/features/insights/` and its row in `docs/features/README.md` and `docs/insights/README.md`. Check: link review and `git diff --check`.
- [x] 1.3 Change the statements that forbid a remaining-lifespan estimate in `docs/brand-origin.md`, `docs/insights/README.md`, `docs/insights/calculation-rules.md`, `docs/architecture/ai-and-insights.md`, and `docs/product-decisions.md`. Keep the rule that no text says a purchase shortens life. Check: `rg -n -i 'remaining lifespan'` shows no statement that conflicts with the spec.
- [x] 1.4 Add the formulas and one synthetic example to `docs/insights/calculation-rules.md`. Check: the example values match the spec scenarios.

## 2. Verified data

- [x] 2.1 Read the full text of Jha et al. (NEJM 2013), Wood et al. (Lancet 2018), Arem et al. (JAMA Intern Med 2015), and Chen et al. (Lancet 2015), and record the former-smoker, alcohol-band, activity-band, and China smoking coefficients by sex, or record that they are not available. Check: each enabled coefficient row has a citation, a study population, a reference group, and a read date.
- [x] 2.2 Check each candidate regional model against decision 3. Bundle only models with primary sources, matching table versions, and validation of absolute risk for the target groups after applying the limits. A test must reject a relative-risk row without calibration, a model for another table, and an unsupported factor combination. With no qualifying model, verify the population median and range and omit the unsupported inputs.
- [x] 2.3 Write the build-time tool that converts the UN WPP 2024 single-age life table files (female, male, both sexes, estimate year 2023) to the compact table format with the terms record and the extension rule of `design.md` decision 6. The tool reads the source files outside the repository. Check: the tool test converts a synthetic source file to the expected output, including the 0.2592 example.
- [x] 2.4 Read the licence notice in the WPP life table file and the WPP data-source notes for each country, then generate the bundled tables with source, reference year, terms, read date, extension age, and the model-estimate mark. Check: a test loads each bundled table and confirms single ages before the open class, probabilities between 0 and 1, a finite positive open-class rate and a complete terms record; a second test confirms that the life expectancy at age 0 from the bundled table is within 0.2 years of the value WPP publishes for China, India, Germany, the United Kingdom, the United States, Russia, and Georgia.
- [x] 2.5 Compare the bundled tables with Eurostat (EU-27), ONS (United Kingdom), and CDC NCHS (United States) for life expectancy at ages 0 and 65, and record the differences. Check: the comparison is in `evidence.md`.
- [x] 2.6 Add the attribution and the adaptation statement that CC BY 3.0 IGO requires to the estimate detail and to the app's acknowledgements. Check: both texts are visible in English and Russian.

## 3. Calculation engine

- [x] 3.1 Add the value types and the engine in `Sources/VeyrandiCore/Domain/Longevity/`. Check: Swift Testing cases for each scenario in "Single-age table coverage", "Verified risk coefficients", "Coefficient applicability", "Risk adjustment calculation", and "Estimate shown as a group range", built on synthetic tables, pass. Include the 109-year-old profile with a 1 to 8 year range and a 3 year median.
- [x] 3.2 Add the life-time share to the earning-equivalent types in `Sources/VeyrandiCore/Domain/Analytics/`. Check: Swift Testing cases for each scenario in "Life-time share of a cost" and "Unavailable life-time share" pass, including the 87,660 example.
- [x] 3.3 Add the unavailable reasons: no profile, unsupported country, age outside the table, earning basis unavailable. Check: one test for each reason.
- [x] 3.4 Add the small-share rule and the limits 0.5 to 5. Check: Swift Testing cases for "Small life-time share" and the two limit scenarios pass.
- [x] 3.5 Add the day counter, its saved calculation date, zone and data version, and the day-of-life unit of 24 work hours. Check the next day, a birthday after relaunch, profile and data revisions, a daylight-saving transition, and zero under "Remaining-time counter". Verify the period total of 10 days.

## 4. Profile and privacy boundary

- [x] 4.1 Add the device-only profile store and the main-actor model that publishes the estimate. Check: tests for create, change, delete, and invalid birth year pass against a fresh test store.
- [x] 4.2 Prove the boundary: the profile and the estimate are absent from personal sync data, book export, AI request scope, logs, and diagnostics. Check: one test for each with a profile present; `veyrandi-automation:privacy-reviewer` reports no finding.
- [x] 4.3 Review the privacy manifest, the App privacy answers, and the text at profile creation that states what is stored. No legal review is required (owner decision of 2026-11-27). Check: the review result is in `evidence.md`.

## 5. Interface

- [x] 5.1 Add the profile form and the estimate with its detail to the Personal facts hub, in English and Russian. Check: the screen text test in `DESIGN.md` section 1; String Catalog entries for both languages; UI tests cover creation, deletion and "Hide and restore the day count", including a relaunch.
- [x] 5.2 Add the optional minimal-profile step to the first-launch flow in `App/NativeFirstLaunchView.swift`. Check: UI tests for "Skip the offer" and "Accept the offer" pass on the dedicated Simulator.
- [x] 5.3 Show the life-time share where the earning-time equivalent appears. Check: a UI test with a synthetic profile shows the range and checks "Hide a share"; with no profile and visible amounts, check the same cost of 120 at 20 per hour in both units. The row shows only the selected unit, the detail shows 120 and 6 hours, and the remaining-life estimate, counter, and percentage are absent.
- [x] 5.4 Add the counter to the Personal facts hub. Check: tests cover "Remaining-time counter" and "Day count in Personal facts", including the accessibility label.
- [x] 5.5 Add the day-count block to the Overview dashboard and the period chip to the Overview lead. Check: the block can be added, hidden, and reordered; with no profile the block is not offered; verify the period chip beside the category chip, a single spoken total, and the hidden state in the summary-card scenarios.
- [x] 5.6 Add tests for "Day-count block on Overview". Check: the tests pass.
- [x] 5.7 Compare SwiftUI variants with `.agents/skills/ios-ui-prototype/SKILL.md`, on iPhone and iPad, in light and dark: the day-count block. Check: the selected variant is recorded in this change’s `design.md` decision 12.
- [x] 5.8 Update `DESIGN.md` section 7 for "≈" on the counter, with a decision-log entry. Check: the changed rule has a decision-log entry.
- [x] 5.9 Check accessibility for the new screens with `.agents/skills/ios-accessibility/SKILL.md`: labels, Dynamic Type, VoiceOver reading of the range. Check: findings recorded and fixed.
- [x] 5.10 Run the design review for the changed screens. Check: `veyrandi-automation:design-reviewer` reports no blocking finding.

## 6. Verification

- [x] 6.1 Run `./tools/check.sh` and the selected iOS lanes under `docs/testing.md`. Check: commands, revision, exit codes, and log paths are in `evidence.md`.
- [x] 6.2 Map each spec scenario to a test or a manual check in `evidence.md`. Check: `veyrandi-automation:spec-verifier` reports no missing scenario.
- [x] 6.3 Run `./tools/openspec.sh validate add-life-time-estimate --strict --no-interactive`. Check: exit code 0.
