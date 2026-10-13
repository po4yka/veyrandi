# Evidence

Production TDD is not applicable: this change corrects an offline HTML artifact
and its native reference. Template tests read rendered geometry in headless
Chrome; they do not prove native rendering.

## Audit measurements (first probe run, 3x, light)

- Native bar y 872.7 to 935.3; mockup 869 to 935.3 (66 high).
- Native lens capsule x 25 to 109, y 877 to 930; mockup lens 77 x 65 with radius 27.
- Native unselected label widths match SF 10 Medium within 0.1 pt (Analytics 44.3,
  Planning 40.7, Capital 33.0); the selected Overview matches Semibold (46.0).
- Native symbol ink about 7 % taller than the 22 pt mockup symbols; label ink
  y 914 to 922 against 909 to 917.

## 2. Tab bar

- Red: `test_mockup_tab_bar.py` failed 5 of 5 (bar 66, the lens on the tab button,
  Semibold labels, no press rule, a travel lens of the tab size).
- Green: 5 passed after the change; the vertical placement check, added after the
  change, passes against the native ink (symbol 885 to 906, label line 911 to 923).
- `test_mockup_device_chrome.GlassTests` reads the lens from `::before` now, with
  the neutral light value.
- Rim and fill red: `GlassRimTests` failed 12 subtests; green after the change. A
  first try with a .67 pt ring drew about 1 pt of gray on every side; hairline rims
  (.33 pt) match the native top and side edges in a zoomed comparison.

## 1. Native reference

- Probe contract: red (no Veyrandi tab set), then green. The probe ran with exit 0
  in `.local-output/native-chrome-probe/20261013-171350/`.
- Veyrandi tab set, light, 3x: bar y 872.7 to 935.3; symbol ink 886.3 to 907.3 and
  label ink 914.0 to 922.0 (same as the first run); label widths 46.0, 62.3, 40.7,
  33.0, 44.3; content centers 71.3, 153.5, 233.7, 299.8, 368.5 (equal gaps of about
  29 pt, so the tabs are not equal slots); Overview lens x 25 to 109.6. Every symbol
  is the filled variant.

## Layout follow-up

- Red: the content centers were up to 12.7 pt off with equal slots, and the travel
  lens kept the earlier 4 pt widening. Green after the content-based layout: 8 tests
  passed (two Chrome timeouts at a load average near 850 passed alone).
- Red: the filled-symbol check failed (outline symbols on unselected tabs); green
  after `tabbar()` uses the filled variant for every tab.
- A 3x screenshot next to the native Veyrandi bar shows the same tab positions,
  lens, weights, and symbols.

## Completion

- `./tools/check.sh` (one full run): strict specs (39 and 83 items), workflow
  audits, and the secret scan passed; the Python suite ran 2094 tests in 131
  workers at a load average near 900, with three failures in
  `test_root_mockup_signature.SoftContinuityMotionTests`:
  - the lens radius rule (27 = the 31 pt bar corner minus the 4 pt inset); the
    capsule now uses 27, which is the radius of a 54 pt capsule;
  - an opacity transition on the new selected capsule counted as a crossfade
    after the lens travel; only the press scale transitions now;
  - the landing pill count read the tab background; it now reads the capsule.
- After the fixes: `test_root_mockup_signature.SoftContinuityMotionTests` and
  `test_mockup_tab_bar.py`: 41 passed. Per the focused-check practice, the full
  gate did not run a second time; the fixes touch only the lens radius, its
  transition, and that query.
- Unrun: the native press animation, Safari and Firefox rendering, and the
  Capital tab symbol (`building.classical.columns` needs iOS 27).
