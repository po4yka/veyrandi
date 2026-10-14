# Proposal

## Why

A review of the commercial "App Designer Pro" skill (no license file; no text or code is copied) found design practices that the Veyrandi skills do not have:

- The taste review does not name several default-looking patterns: a greeting header, the dashboard skeleton, an icon chip on every row, even rhythm, and elements that a stranger cannot explain.
- The copy checks name marketing words only. They do not name AI sentence shapes, emoji or exclamation marks in system text, or word budgets for short surfaces.
- `render-audit.js` measures hit regions and overflow. It does not report small text, overlapping text, marketing phrases, emoji, or exclamation marks.
- Mockup and native reviews are done by the agent that made the screen. There is no independent critic, rubric, round limit, or stop rule.
- The skills have no route for onboarding, purchase screens, or App Store screenshots, and no storyboard format for a signature moment.

## What Changes

- `ios-html-mockup`: new taste review checks (A11 to A15, C5 to C8), quick tests, an Overhaul keep list, more section D rows; content before layout and recorded direction choices in the procedure; new references `critique.md` (independent critic) and `selling-screens.md` (onboarding, purchase screens, store assets, loaded on request); five new render audit checks.
- `ios-mockup-implementation`: the critic on native renders, and more native quality checks.
- `ios-motion-design`: the signature moment storyboard and frozen frames in a mockup.
- `docs/skills.md` provenance and the three lock entries.
- Tests for the new render audit checks.

Not adopted, with reasons in taste review section D: gradients and "aura" cards, serif display type, directions that vary the ground, type, and hue, Android and cross-platform targets, a cross-app history file, and recorded reels of mockups. Settled on 2026-10-14 in favor of the skill: English sentence case and no English em dash (DESIGN.md section 2, render audit `em-dash`), native motion recordings with `simctl`, and contrast as a gate (owned by `rebuild-color-system`).

## Capabilities

No app or canonical specification behavior changes. Use `skip_specs: true`.

## Impact

Three local skills, one guide, the skill lock, one test module, and its stub layout. DESIGN.md section 2 copy rules. No app code or mockup changes.
