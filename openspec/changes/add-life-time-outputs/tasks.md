## 1. Privacy boundary

- [ ] 1.1 Prove that profile inputs never enter system outputs. Inspect the actual widget snapshot and notification content with each output off and on. Check: one test for each output with a profile present; `veyrandi-automation:privacy-reviewer` reports no finding.

## 2. Interface

- [ ] 2.1 Add the opt-in widget. Check: tests cover each switch independently, hiding the day count in Personal facts across a relaunch, the opt-in disclosure, protected rendering, the accessibility label, snapshot removal and a timeline reload.
- [ ] 2.2 Add the opt-in local reminder. Update the design rules for this reminder and widget. Check: inspect two weekly delivery dates, refresh after a change, and removal of owned pending and delivered notifications on opt-out, Hide amounts, app lock and profile deletion.
- [ ] 2.3 Update `DESIGN.md` section 16 for the widget, with a decision-log entry. Check: the changed rule has a decision-log entry.
- [ ] 2.4 Check accessibility for the new screens with `.agents/skills/ios-accessibility/SKILL.md`: labels, Dynamic Type, VoiceOver reading of the range. Check: findings recorded and fixed.
- [ ] 2.5 Run the design review for the changed screens. Check: `veyrandi-automation:design-reviewer` reports no blocking finding.

## 3. Verification

- [ ] 3.1 Run `./tools/check.sh` and the selected iOS lanes under `docs/testing.md`. Check: commands, revision, exit codes, and log paths are in `evidence.md`.
- [ ] 3.2 Map each spec scenario to a test or a manual check in `evidence.md`. Check: `veyrandi-automation:spec-verifier` reports no missing scenario.
- [ ] 3.3 Run `./tools/openspec.sh validate add-life-time-outputs --strict --no-interactive`. Check: exit code 0.
