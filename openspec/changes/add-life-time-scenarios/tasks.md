## 1. Verified data

- [ ] 1.1 Read which ages Eurostat `hlth_hlye` gives and select the healthy-years method, or record that healthy years are unavailable. Check: the result and the source record are in `design.md` decision 2.

## 2. Calculation

- [ ] 2.1 Add the financial independence delay engine. Check each delay scenario, including a cost that crosses the target, a reachable negative-return target, an unreachable target, and invalid inputs before or after a recurring cost.
- [ ] 2.2 Add healthy years as task 1.1 decides. Check: a Swift Testing case for "Healthy years" passes.

## 3. Interface

- [ ] 3.1 Add the financial independence delay inputs and result, and healthy years to the Personal facts hub, in English and Russian. Check: the screen text test in `DESIGN.md` section 1; UI tests show each result with synthetic inputs and check "Hide a known delay" on both screens.
- [ ] 3.2 Check accessibility for the new screens with `.agents/skills/ios-accessibility/SKILL.md`: labels, Dynamic Type, VoiceOver reading of the range. Check: findings recorded and fixed.
- [ ] 3.3 Run the design review for the changed screens. Check: `veyrandi-automation:design-reviewer` reports no blocking finding.

## 4. Verification

- [ ] 4.1 Run `./tools/check.sh` and the selected iOS lanes under `docs/testing.md`. Check: commands, revision, exit codes, and log paths are in `evidence.md`.
- [ ] 4.2 Map each spec scenario to a test or a manual check in `evidence.md`. Check: `veyrandi-automation:spec-verifier` reports no missing scenario.
- [ ] 4.3 Run `./tools/openspec.sh validate add-life-time-scenarios --strict --no-interactive`. Check: exit code 0.
