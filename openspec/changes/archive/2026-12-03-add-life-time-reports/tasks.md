## 1. Interface

- [x] 1.1 Make the category report follow the display unit and add the life-time paragraph to the month review story. Check: tests for "Life time by category" (5 days and 18 hours across a pay change) and "Life time in the month review" (10 days followed by the reflection question) pass.
- [x] 1.2 Check accessibility for the new screens with `.agents/skills/ios-accessibility/SKILL.md`: labels, Dynamic Type, VoiceOver reading of the range. Check: findings recorded and fixed.
- [x] 1.3 Run the design review for the changed screens. Check: `veyrandi-automation:design-reviewer` reports no blocking finding.

## 2. Verification

- [x] 2.1 Run `./tools/check.sh` and the selected iOS lanes under `docs/testing.md`. Check: commands, revision, exit codes, and log paths are in `evidence.md`.
- [x] 2.2 Map each spec scenario to a test or a manual check in `evidence.md`. Check: `veyrandi-automation:spec-verifier` reports no missing scenario.
- [x] 2.3 Run `./tools/openspec.sh validate add-life-time-reports --strict --no-interactive`. Check: exit code 0.
