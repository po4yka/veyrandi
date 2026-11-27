## 1. Decisions and documents

- [ ] 1.1 Change the statements that forbid life-time wording in `docs/brand-origin.md`, `docs/brand-research/time-metaphor-and-language.md`, `docs/features/insights/f-144-purchase-wage-equivalents.md`, `docs/features/planned-spending/f-208-plan-comparison.md`, `docs/journeys/insights/j-074-purchase-work-equivalent.md`, and `docs/mascot-concept-research.md`; add the positioning decision to `docs/product-decisions.md` and the voice rule to `DESIGN.md`. Keep the rule that no text says a purchase shortens life. Check: `rg -n -i 'biological life|life lost|lost life'` shows no statement that conflicts with the spec.

## 2. Calculation

- [ ] 2.1 Add the money and time rate with its converter. Check: Swift Testing cases for each scenario in "Money and time rate" pass.

- [ ] 2.2 Apply the currency and date rules to the rate and to each equivalent. Check: the EUR 100 example gives 6.25 hours, a later quote cannot change it, and a missing quote leaves the amount visible with no complete time total.

- [ ] 2.3 Apply the dated job rate to each record and sum the unrounded equivalents. Check: the two purchases give 12 and 6 hours, the report gives 18, a full refund reverses 12 after the raise, and fixed pay without reference hours has no equivalent.

## 3. Interface

- [ ] 3.1 Add the default earning basis to Personal facts and to the first-launch offer, and show the life time in the transaction row, the transaction detail, the purchase check lines, and the converter. Check: Swift Testing cases for "Default earning basis"; UI tests for a row with and without a basis; the Mac ledger row shows the same value.
- [ ] 3.2 Show the life time in each cost row and detail and in each period summary, with the wording of "Life-time wording", in English and Russian. Check: UI tests for "Life time in cost views" and "Hide amounts in life-time views" cover visible and spoken values, including planned costs, rates and conversions; `.agents/skills/ux-writing` review of both languages; the screen text test in `DESIGN.md` section 1.
- [ ] 3.3 Show the life time in the purchase check (F-260) with no question. Check: a UI test for "Check a planned cost" passes; continue and cancel need no further step.
- [ ] 3.4 Add the money and time rate with its converter to the Personal facts hub, in English and Russian. Check: the screen text test in `DESIGN.md` section 1; a UI test shows the result with synthetic inputs.
- [ ] 3.5 Compare SwiftUI variants with `.agents/skills/ios-ui-prototype/SKILL.md`, on iPhone and iPad, in light and dark: the unit switch control, the ring effect, and the colors of the `life` mood. Check: the selected variant of each is recorded in `design.md` decision 4.
- [ ] 3.6 Build the display unit switch: the control on the Overview lead and on each root screen in the life-time unit, the `life` mood of the aurora, the ring effect in `VeyrandiEffects.metal`, and the fallbacks. Check: tests for "Display unit switch", "Life time for income and balances", "Money widgets keep the money unit", "Unit switch transition", and "Unit switch fallbacks"; the `life` and `neutral` moods differ at a glance in light and dark; `LumenAuroraContrastTests` passes for the new mood; `.agents/skills/ios-motion-review` reports no blocking finding; frame time measured on a device.
- [ ] 3.7 Add the reflection question to the Overview period total and eligible cost details. Check: UI checks for "Reflection question" compare the hidden layouts, labels and available actions for 6, 24 and 30 hours in each unit. With amounts visible, only the 30-hour detail shows the question.
- [ ] 3.8 Update `DESIGN.md` for the owner answers of 2026-11-27: the tone test of section 1, section 10 for a whole-screen effect, the mood table and the "other roots are neutral" rule of the Lumen foundation, with decision-log entries. Check: each changed rule has a decision-log entry.
- [ ] 3.9 Check accessibility for the new screens with `.agents/skills/ios-accessibility/SKILL.md`: labels, Dynamic Type, VoiceOver reading of the range. Check: findings recorded and fixed.
- [ ] 3.10 Run the design review for the changed screens. Check: `veyrandi-automation:design-reviewer` reports no blocking finding.
- [ ] 3.11 Update the Overview Difference card for the summary-card delta. Check the signed and zero hero, summary, category ranking, hidden mask, and VoiceOver on the same records in both display units and both languages.

## 4. Verification

- [ ] 4.1 Run `./tools/check.sh` and the selected iOS lanes under `docs/testing.md`. Check: commands, revision, exit codes, and log paths are in `evidence.md`.
- [ ] 4.2 Map each spec scenario to a test or a manual check in `evidence.md`. Check: `veyrandi-automation:spec-verifier` reports no missing scenario.
- [ ] 4.3 Run `./tools/openspec.sh validate add-life-time-display --strict --no-interactive`. Check: exit code 0.
