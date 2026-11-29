# Tasks

## 1. Unit switch in the period row

- [x] 1.1 `NativeRootHeader` puts the switch at the trailing edge of the period row; a root with no visible period row and each accessibility text size keep the switch row

## 2. Example notice in the tab container accessory

- [x] 2.1 `AppShell` shows the app-provided notice in the bottom accessory of the tab container; `NativeRootHeader` draws no notice
- [x] 2.2 The notice has an accessory form: one line, and one menu at an accessibility text size; the identifiers stay

## 3. Tests

- [x] 3.1 Update the UI test support for the notice in the accessory
- [ ] 3.2 The targeted UI test classes of the example header and of the unit switch pass on the Simulator

## 4. Checks

- [ ] 4.1 Capture Overview on the Simulator: light and dark appearance, an accessibility text size, the life-time unit on a second root, and an iPad
- [x] 4.2 Lint, the screen text check, and the project check pass

## 5. Documents

- [x] 5.1 Section 3 of DESIGN.md and the decision log state the new places of the switch and of the example notice
