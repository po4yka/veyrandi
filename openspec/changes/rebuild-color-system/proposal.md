# Proposal

## Why

The current color system grew one decision at a time. It has five saturated palettes, a category set that is defined only in CSS, no Increase Contrast values, and an advisory-only contrast policy. Its tokens are copied by hand into six HTML files, and the copies already disagree (for example, the Copper tint is `#97553E` in three files and `#A45C43` in the others). The owner selected a new direction on 2026-10-13: muted slate and sage tones, off-black and off-white values, tonal scales, and native glass, as in the owner's reference palettes. The redesign also applies the Apple HIG and WCAG 2.2 rules from `docs/color-palette-research.md`.

## What Changes

- **BREAKING** Replace the palettes Harbor, Lagoon, Verdant, Twilight, and Copper with one recipe-built family of four muted palettes: Slate (default), Sage, Stone, and Graphite. The `pal` review key changes to `slate|sage|stone|graphite`.
- Define four color layers: system surfaces and labels; palette roles (tint, on-tint, ink, neutral, track, cover deep/mid/pale); status colors (positive, warning, negative); and the category identity set. A palette change affects only the palette layer.
- Rebuild the status colors and the eight category identity colors from scratch in OKLCH. Give every custom color four values: light, dark, Increase Contrast light, and Increase Contrast dark.
- Choose category lightness levels for color-vision-deficiency separation, and record the category set in DESIGN.md (it now exists only in CSS).
- **BREAKING** Replace the advisory contrast policy (owner decision 2026-10-06) with a failing WCAG 2.2 AA gate: 4.5:1 for text, 3:1 for large text and graphics, and 7:1 for Increase Contrast text.
- Add one machine-readable token source and a generator tool. The tool derives the values, enforces the gates, and writes every token copy: the five mockups, the design index, and the native shell tint colorsets. A check mode finds drift.
- Remove the tokens that the new values make unnecessary: `--tint-text`, `--deep`, and the `color-mix(var(--tint) 86%,#000)` darkening.
- Rewrite the DESIGN.md color sections, the mockup tokens and handoffs, the affected skills and references, and the tests that pin the old values.

## Capabilities

### New Capabilities

- `color-system`: color layers and roles, the palette family, appearance and Increase Contrast values, contrast floors, category separation, and the single token source.

### Modified Capabilities

- `test-validation`: the token contrast report becomes a failing gate, and the scoped accessibility review uses that gate in place of optional token metrics.

## Impact

- **Docs:** DESIGN.md sections 1, 2, 5, 9, 11, and 16; `docs/design/{index.html,README.md,AGENTS.md}`; `docs/design/mockups/*.html`, `*.handoff.md`, and `README.md`; `docs/features/experience/f-080-appearance-options.md`.
- **Skills:** `ios-html-mockup` (SKILL.md, `references/visual-system.md`, `scripts/token-matrix.py`), `ios-accessibility`, `ios-charts`, `ios-mockup-implementation`, and the `ios-app-icons` references.
- **Tooling:** a new `tools/color_tokens.py` and `docs/design/color-tokens.json`, plus about 25 files in `tools/tests/`.
- **Native (required by the color parity test):** the `ShellTint` and `ShellTintInk` colorsets, `ShellTintTests`, `ShellAddInkTests`, and two source comments. No other Swift UI work is in scope.
- **In-flight changes:** the open Harbor tasks of `add-app-navigation-shell` (17.2, 17.3, 18.4, 18.13) must take the new tint values. The staged `complete-plan-workflows` edits to `root-screens.html` and `index.html` must land first.
- **Not affected:** dependencies, persistence, data, and privacy. Under the pre-release policy, there is no compatibility path for the old palette ids.
