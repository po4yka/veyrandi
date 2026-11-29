# Tasks

## 1. Unit switch in the large title row

- [ ] 1.1 `NativeUnitSwitch` gets a compact form: a 40 pt capsule, 44 by 44 pt units
- [ ] 1.2 `RootChrome` shows the title and the compact switch in the large title area when the root shows the switch and the text size is below the accessibility sizes
- [ ] 1.3 `NativeRootHeader` draws the switch row only at an accessibility text size

## 2. Example notice in the tab container accessory

- [ ] 2.1 `AppShell` shows the app-provided notice in the bottom accessory of the tab container; `NativeRootHeader` draws no notice
- [ ] 2.2 The notice has an accessory form: one line, and one menu at an accessibility text size; the identifiers stay

## 3. Tests

- [ ] 3.1 Update the UI test support for the notice in the accessory and for the title row
- [ ] 3.2 The targeted UI test classes of the example header, the unit switch, and the root header pass on the Simulator

## 4. Checks

- [ ] 4.1 Capture Overview on the Simulator: light and dark appearance, an accessibility text size, the life-time unit on a second root, and an iPad with the sidebar
- [ ] 4.2 Lint, the screen text check, and the project check pass

## 5. Documents

- [ ] 5.1 Section 3 of DESIGN.md, the decision log, and each document that names the place of the switch or of the example notice state the new places
