# Evidence

Production TDD is not applicable: this change repairs offline HTML artifacts.
The template tests read the artifact source and computed geometry in headless
Chrome. They do not prove native Liquid Glass, refraction, or VoiceOver.

## Reference measurements

- Apple specifications: body 163.4 x 78.0 mm and 2868 x 1320 px at 460 ppi give
  471 x 987 pt and 440 x 956 pt. The frame values are correct.
- iOS 27.0 Simulator, iPhone 18 Pro Max: `profile.plist` uses framebuffer mask
  `EB31C0E2-…`, `sensor_bar_class_05`, and chrome `phone12`, the same as the
  iPhone 17 Pro Max. `capabilities.plist` gives a 62 pt corner radius.
- Native probe screenshots (light and dark) in `.local-output/ios27-chrome-probe/shots/`.

## 1. Dynamic Island

- Red: `python3 -m unittest discover -s tools/tests -p 'test_mockup_device_chrome.py'`:
  five failures. Both sensor gaps were 126 x 37 against the 94.67 x 36.67 frame
  island, the notes said 126 pt, and the reference had no estimate mark.
- Green: the same command, 2 tests passed.
- Regression: `test_mockup_design_audit_p2_widgets.py` (10), `..._p2_catalogs.py` (12),
  and `test_*widget*.py` (19) passed. `python3 tools/verify-skills.py` passed after
  the lock refresh.

## 2. Camera Control

- Red: `HardwareControlTests` failed for all three frames; each drew four buttons
  and no Camera Control.
- Green: 3 tests passed. A headless Chrome screenshot of `root-screens.html#frame=1`
  shows the flush strip under the side button.

## 3. Status bar

- Measured in the iOS 27.0 Simulator screenshot (light Settings): time digits
  14.0 pt high and 47.7 pt wide for `09:41`, centered at x = 90.5; Chrome gives
  47.9 x 14.0 pt for SF Semibold 19, so the time is 19 pt.
- Red: `StatusBarTests` failed for the root, calendar, and Lock Screen frames
  (no glyph boxes at the measured positions).
- Green: 5 tests passed. A 3x screenshot of the root frame next to the iOS 27
  screenshot shows the same time and glyph positions.

## 4. Scroll edge

- Measured in the native probe (iOS 27.0, scrolled list): the band is nearly
  opaque to y = 115.67, a hairline at y = 115.67 (gray levels of 255: 226 on 251
  in light, 35 on 10 in dark), and the content starts at y = 116. There is no fade.
- Red: `ScrollEdgeTests` failed: both edges were 150 pt with alpha masks, and the
  iPad had no edge height.
- Green: 7 tests passed. A headless Chrome screenshot of the scrolled root shows
  the hard band and the hairline.

## 5. Glass and tab selection

- Measured (iOS 27.0, Files and the probe): the light rim is a defined 0.67 pt
  line (down to 175 on white); the light shadow is faint (252 to 254 for about
  12 pt). The dark bar is 32 on black with a rim near 90, and the selected lens is
  10, darker than the bar. The audit statement that dark glass must be lighter was
  wrong for the fill: the mockup fill already gives 33.
- Red: `GlassTests` failed: 8 failures (light tokens in five files, the `.glass`
  shadow in two files, and the dark lens).
- Green: 9 tests passed. The card catalogs change only their light glass tokens.
- Regression: `test_root_mockup_more_menu.py` (7) passed. In `test_mockup_design_audit_p2_catalogs.py`,
  one browser test errored in the module run under load and passed alone (14 s).

## 6. Menu and sheet

- Measured (native probe, light): the menu spans x 169.7 to 420.3 and y 61.3 to
  250 over the More button; rows are 42 pt apart; symbols center near 40 pt and
  labels start near 66 pt from its leading edge; there are no row separators; a
  circular fit of the corner gives about 31 to 33 pt. The medium sheet is inset
  about 7.5 to 8 pt with top corners about 36 to 38 pt and bottom corners about
  54 pt. The large sheet starts at y = 62 with 38 pt corners. The backdrop dims
  the page by about 20 % (242 to 194).
- These values confirm the visual system reference (menu radius 31 and rows 42;
  sheet inset 8 and radii 38/54). The mockups were wrong, not the reference.
- Fix 5 raised `--glass-edge`, which the root menu group band and the catalog
  menu separators also used. The root band now has its own `--menu-sep` with the
  earlier values; the catalog menus have no row separators.
- Red: `MenuAndSheetTests` failed: 5 failures (menu 50 pt below its opener,
  radius 22, rows 48, catalog radius 14 with separators, sheet inset 12, radius
  50, backdrop 32 %, and the band token).
- Green: 13 tests passed after the test finished the opening animation (scale
  0.92) before it measured. Screenshots of the open menu and a medium sheet
  match the probe.
- Regression: `test_root_mockup_more_menu.py` (7), `test_mockup_confirmed_defects.py` (12),
  and `test_root_mockup_actions.py` (14) passed.

## Independent review

- A read-only reviewer checked the six commits: no critical or high findings,
  two medium and eight low. Accepted and fixed: row context menus covered their
  row; the menu-top rule differed between design.md, the spec, and the reference;
  the Places edge ended at 118; catalog rows with Lucide icons put the label 4 pt
  off; the iPad Split View took the iPhone iOS 27 status bar; the lower glass
  shadow also changed non-glass shadows; stale comments; dead CSS; a loose test
  helper; and units in the notes. Recorded, not changed: the toolbar buttons sit
  5 pt lower than in the probe.
- `./tools/check.sh` at `d6bc3ca2`: specs, workflow audits, and the secret scan
  passed. The Python stage failed in three tests: `test_root_mockup_signature`
  required the closing backdrop to start above 0.2 (the earlier 32 %); it now
  checks the 20 % open value (commit `eec1f466`). Two `test_root_mockup_p1`
  Node VM timeouts (3 s) passed alone (26 tests); they came from load.
- Red: `ReviewFollowUpTests` failed for the row menu (70 pt overlap), the
  catalog label column ([66, 62, 66, 66]), the Split View status bar (19 px),
  the non-glass shadows (6 and 3 uses), and the Places edge. The first row-menu
  run passed by mistake because it read a detached opener; the test now reads the
  opener again after the render.
- Green: 18 tests passed.

## Completion

- `./tools/check.sh` on the review fixes: exit 0. Strict specs (81 items),
  workflow audits, and the secret scan passed; the Python suite ran 2038 tests in
  128 workers with no failures; Swift package tests passed (1702 + 54 + 92);
  production line coverage 93.13 % meets the 93.08 % floor.
- `./tools/openspec.sh validate fix-mockup-device-chrome-ios27 --strict` and
  `git diff --check` passed.
- Unrun: the real Dynamic Island size on a device, iPadOS 27 chrome, native
  Liquid Glass refraction, the dark glass shadow, and VoiceOver speech.
