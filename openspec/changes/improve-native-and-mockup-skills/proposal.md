# Proposal

## Why

A review of the skills for native Swift and mockup work found five gaps:

- `ios-accessibility` lists checks but gives no SwiftUI patterns, and does not
  name the existing automated audit in `UITests/ShellAccessibilityTests.swift`.
- The mockup taste review reports A2, A9, and A10 as "pending render", and the
  skill has no render procedure or measurement aid.
- `root-screens.html` has more than 19,000 lines and lines of up to 96,000
  characters. Agents spend effort to find code in it.
- `ios-mockup-implementation` has no list of native views that already
  implement mockup elements, no preview fixture rules, and no source for the
  mockup side of the same-state comparison.
- No test connects `Colors.xcassets` to the design tokens. Only the shell tint
  pair is checked, by value, in a Swift test.

## What Changes

- Add `ios-accessibility/references/swiftui-patterns.md` with typechecked
  patterns and the rule that new surfaces join the automated audit.
- Add `ios-html-mockup/references/render-check.md`, `scripts/mockup-map.py`
  (a line map of a mockup), and `scripts/render-audit.js` (an in-page audit of
  hit regions, overlaps, overflow, and clipping). Link them from the skill, the
  taste review, `docs/skills.md`, and `docs/design/AGENTS.md`.
- Add `ios-mockup-implementation/references/component-crosswalk.md`, preview and
  fixture rules, and the mockup screenshot step of the comparison.
- Add tests: `test_mockup_review_scripts.py`, `test_component_crosswalk.py`, and
  `test_color_asset_parity.py`.
- Refresh the three lock entries.

## Capabilities

No app or canonical specification behavior changes. Use `skip_specs: true`.

## Impact

Three local skills, two guides, the skill lock, and three Python test modules
with one test helper. No app code or mockup changes.
