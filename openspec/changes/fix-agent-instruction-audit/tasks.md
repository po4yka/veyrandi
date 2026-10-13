# Tasks

## 1. High findings

- [x] 1.1 Remove `allowed-tools: Bash(openspec:*)` from the OpenSpec skills and `/opsx` commands.
- [x] 1.2 Make the archive skill and command use the validation gate and `./tools/openspec.sh archive`.
- [x] 1.3 Disable agent attribution in `.claude/settings.json`.

## 2. Medium findings: instructions

- [x] 2.1 State the iOS 26.0 floor and iOS 27 SDK in `AGENTS.md`; gate iOS 26.4 items in `app-intents`.
- [x] 2.2 Define the full Simulator gate once and use one name.
- [x] 2.3 Remove the expired setup commit authorization.
- [x] 2.4 Complete the finance, CI, and dependency routes in `AGENTS.md`.
- [x] 2.5 Remove duplication from `CLAUDE.md`.

## 3. Medium findings: skills

- [x] 3.1 Add pre-release and storage overrides to `core-data-expert` and `swiftdata-pro`.
- [x] 3.2 Fix HTML routing: router precedence, non-implicit specialists and `design-artifact`.
- [x] 3.3 Remove the public publish and global install flow from `design-artifact`.
- [x] 3.4 Separate `swiftui-pro` (review) from `swiftui-expert-skill` (write); fix the legacy wrapper advice.
- [x] 3.5 Remove the nested `swiftui-pro/skills/swiftui-pro` copy.
- [ ] 3.6 Fix `${SKILL_DIR}` and trace output paths in `swiftui-expert-skill`.
- [ ] 3.7 Fix lanes in `ios-speech` and `ios-visionkit`, and the missing locale parser prerequisite.
- [ ] 3.8 Make the `ios-app-icons` image step client-neutral.
- [ ] 3.9 Fix `fitness-functions` references and commit advice.
- [ ] 3.10 Remove the invented hue numbers from `ios-html-mockup`.
- [ ] 3.11 Fix the `ios-accessibility` skip, chart label, and currency samples.
- [ ] 3.12 State the DESIGN.md section 10 spring rule in the motion skills.
- [ ] 3.13 Complete the commands and lanes in `ios-build-test`.

## 4. Verifier and records

- [ ] 4.1 Lock and verify the `/opsx` commands (red, then green).
- [ ] 4.2 Pass `./tools/verify-skills.py`, `git diff --check`, strict OpenSpec validation, and `./tools/check.sh`; record evidence.
