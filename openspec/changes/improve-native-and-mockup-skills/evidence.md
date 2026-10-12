# Evidence

Observed on 2026-10-12.

## Order of work

- The two scripts were written before their tests. To show that the tests
  detect faults, each script was changed on purpose and restored:
  `render-audit.js` with the size check disabled, and `mockup-map.py` with no
  long-line limit. `python3 -m unittest tools/tests/test_mockup_review_scripts.py`
  failed with 2 failures each time, and passed after the restore.
- `test_component_crosswalk.py` failed on its first run: the crosswalk named an
  `AmountsHidden` type, but `Privacy/AmountsHidden.swift` declares the
  environment value `amountsHidden`. The row was fixed; the test passed.
- `test_color_asset_parity.py` passed on its first run, because the two color
  sets equal their Harbor tokens. Its drift case builds a temporary asset folder
  and shows the three failure kinds: a different value, a set with no row, and a
  row with no set.

## Review

An independent review found six defects; all are fixed:

- The audit skipped the controls in a sheet, because a full-frame backdrop with
  `data-action` counted as their outer target, and it reported each menu item
  as an overlap with the full-frame dim. A target that covers at least 90 % of
  the frame is now a scrim: it is counted apart and is not an outer target or an
  overlap partner.
- `page-overflow` could not fire on the root mockup, whose content scrolls in an
  inner `overflow: auto` element. The new `h-scroll` finding reports a scroller
  with wider content.
- `page-overflow` divided layout sizes by the review scale. Layout sizes are now
  reported unscaled.
- The clip scan skipped `aria-hidden` and `pointer-events: none` content. It now
  uses a separate rendered test.
- The map missed the keys of `Object.assign(ACTION_HANDLERS, { ... })` blocks;
  it now lists 766 handlers in `root-screens.html`, against 67 before.
- `swiftui-patterns.md` named a wrong focus type and overstated the Russian
  audit scope.

Five new audit tests failed against the script before the fix (4 failures,
1 error) and passed after it. The map tests add a handler block case.

## Checks

- The SwiftUI snippets in `swiftui-patterns.md` typechecked with
  `xcrun swiftc -typecheck -target arm64-apple-ios26.0-simulator -swift-version 6`
  against the Xcode 27.0 SDK.
- `mockup-map.py` ran on all five mockups. On `root-screens.html` it listed
  the regions, 13 `PAGES` registrations, 766 `ACTION_HANDLERS` registrations,
  and 6 long lines, and printed no long line.
- `./tools/check.sh` passed on an isolated export of `HEAD` plus this change:
  1,800 Python tests, 38 verified skills, and production line coverage 93.13%
  against the floor 93.08%. The shared checkout held unrelated mockup work from
  another session, including an uncommitted edit of `visual-system.md`. The lock
  hash of that file uses its committed version.
- `./tools/openspec.sh validate improve-native-and-mockup-skills --strict --no-interactive`
  passed with `skip_specs: true`. `npm run -s spec:check` passed.
- `git diff --check` passed for the changed paths.

## Not run

- `render-audit.js` did not run in a browser. The Chrome DevTools tool could
  not start, because another session's browser held its profile. The audit has
  stub-layout tests only. The first browser run must compare its findings with a
  screenshot.
- The patterns add no app code, so no Simulator lane ran.

TDD for app behavior is not applicable: skills, guides, and review tooling only.
