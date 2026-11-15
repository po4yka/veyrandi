# Proposal

## Why

The owner decided on 2026-11-15 to design Veyrandi in SwiftUI only. The HTML
mockups under `docs/design/mockups/` and `docs/design/index.html` are a second
design source. They need their own browser, about 80 tests, token copies, and a
CI step, and native work must keep them in step. Research and the owner
decisions are in `plans/retire-web-design-2026-11-15.md`.

## What Changes

- Add one workflow requirement: SwiftUI code is the only design source; no
  HTML, CSS, or JavaScript screen mockups stay in the repository.
- Remove 77 requirements that apply only to the HTML mockups or their test
  tools. Their domain rules stay in the Core and native requirements of each
  capability. The requirements of the open native gaps are kept in
  `openspec/changes/complete-native-ui-inventory/open-gap-requirements.md`.
- Change 6 requirements that are native but name a mockup in their text or a
  scenario (color system, financial examples, connection privacy).
- Remove the mockups, the design index, the HTML-only tools and tests, the
  mockup-browser CI step, the `ios-html-mockup` and `ios-mockup-implementation`
  skills, and the vendored `html*` and `design-artifact` skills. Move the visual tells to the SwiftLint native design rules.
  Drop the motion tokens and the DTCG export.
- Keep `docs/design/color-tokens.json` and `tools/color_tokens.py` (they write
  the native color sets), Node (OpenSpec and the LSP server), the String
  Catalog lint, and the artwork review pages.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: add "SwiftUI is the only design source"; remove the
  mockup, handoff, HTML routing, and token-matrix requirements; reword the
  financial example requirement for previews and fixtures.
- `color-system`: the token source feeds the native color sets only; palette and
  contrast scenarios use the app, not a mockup.
- `test-validation`: remove the mockup fixture, VM, snapshot target, and
  HTML contrast report requirements.
- `capital-life-models`: remove the mockup journey requirements.
- `planning-models`: remove the budget, plan, and purchase mockup requirements.
- `service-models`: remove the AI, automation, connection, provider, sync,
  backup, entitlement, and statistics mockup requirements; drop the mockup
  sentence from connection privacy.

## Impact

- Files removed: `docs/design/mockups/`, `docs/design/index.html`,
  `docs/design/vendor/`, `docs/design/motion-tokens.json`,
  `docs/design/tokens.dtcg.json`, about 15 tools and 80 Python tests, two
  project skills, five vendored skills, `UITests/ParityTreeExport.swift`.
- Files changed: `DESIGN.md`, `AGENTS.md`, `README.md`, the guides under
  `docs/`, the design reviewer agents, `tools/check.sh`, `ci.yml`,
  `tools/color_tokens.py`, `tools/screen_text_lint.py`, `tools/agent-hooks.py`,
  about 25 Swift doc comments.
- No app behavior changes. No production dependency changes.
