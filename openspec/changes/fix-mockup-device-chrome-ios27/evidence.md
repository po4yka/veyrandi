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
