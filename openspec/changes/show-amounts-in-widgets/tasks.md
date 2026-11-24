# Tasks

Slice: the disclosure rule, the snapshot content, and the widget views. Record each command and its result in `evidence.md`.

## 1. Preconditions

- [x] 1.1 Archive `fix-native-audit`, or confirm that it is archived; verify that the canonical requirement "Lock Screen and StandBy output permission" has its text
- [x] 1.2 Read the audit finding that made widget content generic, and record if the system mask covers its risk; return to the owner if it does not

## 2. Disclosure and snapshot

- [x] 2.1 Change the disclosure rule so that a widget audience is shown unless the app lock or hidden mode applies, and keep generic content for the trip Live Activity; extend the unit tests of the disclosure for each audience and state
- [x] 2.2 Write the amounts and names of DESIGN.md section 16 into the snapshot, and keep the hidden-mode and app-lock projections; extend the snapshot tests, and verify that hidden mode writes no amount

## 3. Widget views

- [x] 3.1 Show the figure, the caption, and the content of section 16 in each widget, and mark amounts and names privacy sensitive on the Lock Screen and in StandBy; verify with the build of the widget extension in the affected analysis lane, the static review, and the captures of task 4.1 (the project has no widget unit-test target)
- [x] 3.2 Give each widget one accessible string with the exact figure, and no amount in hidden mode; verify with the static review and the build of the widget extension (the project has no widget unit-test target)

## 4. Checks and documents

- [ ] 4.1 Capture a budget accessory on the Simulator Lock Screen, locked and unlocked, and a Home Screen widget with hidden mode on; verify the results against the scenarios
- [x] 4.2 Run the privacy review of the snapshot content and its file protection with the `ios-privacy` skill and record the findings
- [x] 4.3 Remove the "not built" notes of DESIGN.md section 16, `docs/features/experience/f-084-home-lock-widgets.md`, `docs/product-decisions.md`, and `.agents/skills/widget-generator/veyrandi-surfaces.md`, then refresh `skills-lock.json`; verify with `python3 tools/verify-skills.py`
- [x] 4.4 Run `./tools/openspec.sh validate show-amounts-in-widgets --strict --no-interactive`
