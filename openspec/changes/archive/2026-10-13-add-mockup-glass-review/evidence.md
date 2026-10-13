# Evidence

Production TDD is not applicable: this change adds review states and effects to
offline HTML artifacts and a local probe tool. Template tests read source and
computed values in headless Chrome. They do not prove native Liquid Glass.

## 1. Native reference

- Red: `test_native_chrome_probe.py`: 5 tests failed (no script, no probe).
- Green: 5 passed (strict script, usage exit 2 before any Simulator work,
  cleanup trap before `simctl create`, four variants, probe coverage).
- Run: `tools/native-chrome-probe.sh` exit 0 in about 9 minutes; 24 screenshots
  (6 states x light, dark, contrast-light, contrast-dark) in
  `.local-output/native-chrome-probe/20261013-144204/`. Afterwards no
  `native-chrome-probe` Simulator remained.
- Increase Contrast took effect: the system blue went from (0,136,255) to
  (30,110,244). Glass (gray levels of 255): light tab bar unchanged; light menu
  rim 207 to 200. Dark over the same list: bar fill 71 to 45, rim 113 to 89,
  selected lens 45 to 11. The reference value "1-pt outer border" is not what
  iOS 27 draws.

## 2. Glass review states

- Red: `test_mockup_glass_review.py`: 10 failures and 1 error (no key, no
  tokens, no README row, no index entry).
- Green: 4 passed. Each of the four glass mockups applies five states in light
  and dark; an unknown value is regular; reduced is opaque with `blur(0px)`;
  contrast follows the probe directions; the address and the panel carry the key.
- `test_design_index.py` pinned the exact index state; it now includes
  `glass: 'regular'`. All five index modules and the glass tests: 55 passed.

## 3. Press feedback

- Red: `PressFeedbackTests` failed (no press rules in the root or the calendar).
- Green: passed. The new transition keeps the existing `color` and `opacity`
  transitions of the toolbar buttons.

## 4. Glass effects

- Red: `GlassEffectsTests` failed 4 of 5 (no lens class, no light tokens, the
  plain scale menu, no panel control); the off-by-default check passed.
- Green: 5 passed. The root and Node template runtimes have no style API or
  dataset on the root element, so `glassFx()` and the state attribute return
  early there; before that guard, 109 existing root tests failed in Node.
- Browser lab (headless Chrome, `.local-output/glass-review/lab/`): an SVG
  displacement map in `backdrop-filter` works, but a blur after it, in the CSS
  chain or inside the SVG filter, is almost lost; a blur before it frosts fully.
  The first build therefore showed text through the tab bar. The lens now comes
  after a blur at half the regular radius: the tab bar frosts, and its rim bends
  the figure under it. Inspected at 3x with text scrolled under the tab bar.
- The morph uses the root `moMorph` helper (Web Animations), not the View
  Transitions API: it needs no new API and keeps Reduce Motion and the row-menu
  exception.
- `test_mockup_device_chrome.ReviewFollowUpTests.test_only_glass_uses_the_glass_shadow`
  now checks that every rule that uses `--glass-shadow` targets `.glass`, because
  the effects rule is a second glass rule.

## 5. Visual checks

- Headless Chrome, root Overview: the five states in light and dark at 2x
  (`.local-output/glass-review/tabbar-states.png`). Clear shows the content,
  Tinted frosts it more, Reduce Transparency is opaque, and Increase Contrast is
  close to Regular, as the probe measured.
- Regression: `test_root_mockup_signature`, `test_root_mockup_more_menu`,
  `test_mockup_device_chrome`, the design index modules, and the catalog modules
  passed after the guards.

## Independent review

- A read-only reviewer found no critical or high findings: seven medium and ten
  low. Fixed:
  - the Ink lead toolbar ignored Clear and Tinted;
  - `design.md` named the wrong filter order and attribute place, and the
    script set an unused `lens` class (removed);
  - light Increase Contrast darkened the tab bar edge, which the probe did not
    show; only the light menu edge darkens now;
  - every pointer move restyled the whole app; the light now updates once per
    frame on the glass elements only, and Reduce Motion returns it to the top;
  - the menu morph scaled its text; the items now fade, and the glass capsule is
    the morph shape;
  - the shadow test accepted any selector list that contained `.glass`; each
    selector must now end in a `.glass` compound;
  - the probe UI test ignored write errors and a missing `PROBE_OUT`; it now
    fails, waits for each element, and the script stops without XcodeGen and
    removes an empty output folder;
  - the root Ask AI box edit had no effect (a later rule wins), so it is
    reverted; the calendar dark Ask AI box is opaque with Reduce Transparency;
  - the new transition no longer includes `opacity`, so the avatar returns as
    before; the lens size uses the rounded-up box; one rounding for the filter
    id and its map.
- Kept and documented: a grouped capsule scales as one shape when one item is
  pressed; the index sets `glassfx` like `screen`; filters stay cached by size.
- Red: 11 failures and 2 errors in `test_mockup_glass_review.py` and
  `test_native_chrome_probe.py`. Green: 18 passed.
- The worktree now has its own `node_modules` from `npm ci --ignore-scripts`,
  because the main checkout no longer has one.

## Completion

- `./tools/check.sh` on the committed slices (`f0809604`, `721a820d`, `e774f75f`): exit 0.
  Strict specs (82 items), workflow audits, and the secret scan passed; the Python
  suite ran 2056 tests in 129 workers with no failures; the Swift package tests
  passed (1702, 181, 92, 73, 54, 41, 7); production line coverage 93.13 % meets
  the 93.08 % floor.
- An earlier full run failed in `test_design_index_charts.py`, which pinned the
  exact shared review keys; both pinned lists now include `glass`. Three root
  motion tests timed out at a load average near 300 and passed alone.
- The second probe run after the review fixes ended with exit 0 and 24 screenshots.
- Unrun: Safari and Firefox rendering, real device glass, the native press
  animation, and VoiceOver speech.
