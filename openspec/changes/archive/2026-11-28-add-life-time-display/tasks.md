## 1. Decisions and documents

- [x] 1.1 Change the statements that forbid life-time wording in `docs/brand-origin.md`, `docs/brand-research/time-metaphor-and-language.md`, `docs/features/insights/f-144-purchase-wage-equivalents.md`, `docs/features/planned-spending/f-208-plan-comparison.md`, `docs/journeys/insights/j-074-purchase-work-equivalent.md`, and `docs/mascot-concept-research.md`; add the positioning decision to `docs/product-decisions.md` and the voice rule to `DESIGN.md`. Keep the rule that no text says a purchase shortens life. Check: `rg -n -i 'biological life|life lost|lost life'` shows no statement that conflicts with the spec.

## 2. Calculation

- [x] 2.1 Add the money and time rate with its converter. Check: Swift Testing cases for each scenario in "Money and time rate" pass.

- [x] 2.2 Apply the currency and date rules to the rate and to each equivalent. Check: the EUR 100 example gives 6.25 hours, a later quote cannot change it, and a missing quote leaves the amount visible with no complete time total.

- [x] 2.3 Apply the dated job rate to each record and sum the unrounded equivalents. Check: the two purchases give 12 and 6 hours, the report gives 18, a full refund reverses 12 after the raise, and fixed pay without reference hours has no equivalent.

## 3. Interface

- [x] 3.1 Use the pay basis of Personal facts as the default earning basis, and show the life time in the transaction row, the transaction detail, the purchase check lines, and the converter. Check: Swift Testing cases for "Default earning basis"; a UI test for a row with a basis and for the switch with no basis.
- [x] 3.2 Show the life time in each cost row and detail and in each period summary, with the wording of "Life-time wording", in English and Russian. Check: UI tests show time values in rows and in the Overview card, and Hide amounts removes them there; a review of the strings in both languages has no blocking finding.
- [x] 3.3 Show the life time in the purchase check (F-260) with no question. Check: a UI test for "Check a planned cost" passes; continue and cancel need no further step.
- [x] 3.4 Add the money and time rate with its converter to the Personal facts hub, in English and Russian. Check: Core tests for the rate in both directions and for the conversion; the page compiles, and its strings pass the review of task 3.2.
- [x] 3.5 Compare SwiftUI variants with `.agents/skills/ios-ui-prototype/SKILL.md`, on iPhone and iPad, in light and dark: the unit switch control, the ring effect, and the colors of the `life` mood. Check: the selected variant of each is recorded in `design.md` decision 4.
- [x] 3.6 Build the display unit switch: the control on the Overview lead and on each root screen in the life-time unit, the `life` mood of the aurora, the band effect in `VeyrandiEffects.metal`, and the fallbacks. Check: UI tests for the switch, the return, the saved unit after a relaunch, and Hide amounts; `LumenAuroraContrastTests` passes for the new mood; the `life` mood differs from the money moods in a dark capture; a hitch measurement of the unit change on a device.
- [x] 3.7 Add the reflection question to the Overview period total and eligible cost details. Check: tests show the question after the Overview total and in the detail of a cost of more than one day, no question below one day, and no question with amounts hidden on the Overview card.
- [x] 3.8 Update `DESIGN.md` for the owner answers of 2026-11-27: the tone test of section 1, section 10 for a whole-screen effect, the mood table and the "other roots are neutral" rule of the Lumen foundation, with decision-log entries. Check: each changed rule has a decision-log entry.
- [x] 3.9 Check accessibility for the new screens with `.agents/skills/ios-accessibility/SKILL.md`: labels, Dynamic Type, VoiceOver reading of the range. Check: findings recorded and fixed.
- [x] 3.10 Run the design review for the changed screens. Check: `veyrandi-automation:design-reviewer` reports no blocking finding.
- [x] 3.11 Update the Overview Difference card for the summary-card delta. Check the signed and zero hero, summary, category ranking, hidden mask, and VoiceOver on the same records in both display units and both languages.

## 4. Verification

- [x] 4.1 Run the lint and the selected host and iOS tests under `docs/testing.md`. Check: commands, revision, exit codes, and log paths are in `evidence.md`.
- [x] 4.2 Map each spec requirement to its tests in `evidence.md`, and list what has no test. Check: each requirement has a row that names an existing test or says that it has none.
- [x] 4.3 Run `./tools/openspec.sh validate add-life-time-display --strict --no-interactive`. Check: exit code 0.
