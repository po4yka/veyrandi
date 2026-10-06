# Add root-screen mockups

## Why

DESIGN.md defines the five destinations, the modular dashboard, the visual system, and the
screen states in text. Reviewers need one artifact that shows these decisions as the app
will look: on current iPhone and iPad hardware, in the iOS 27 design language, with the
approved palettes, typeface, and icon families. A first grayscale wireframe did not apply
the confirmed design system, so a project skill must also keep later screen work on it.

## What Changes

- Add `docs/design/mockups/root-screens.html`, one self-contained high-fidelity HTML mockup.
  It shows Overview, Transactions, Planning, Capital, and Analytics on iPhone 18 Pro Max and
  iPad Pro 13-inch, the global chrome, and the surfaces one tap away: dashboard customization,
  operation detail, account detail, fact detail, AI dialogue, first launch, Add, the trip page,
  and Settings.
- Use iOS 27 Liquid Glass chrome, iOS system colors in both appearances, the four Veyrandi palettes
  (Lagoon by default), embedded Geist, SF Symbols outlines exported from the owner's SF Symbols
  app for navigation and commands, and pinned Lucide icons for categories and contexts.
- Show two or three structurally different layout directions where DESIGN.md leaves the
  structure open, every data state from DESIGN.md §13, hidden amounts, app lock, Dynamic Type
  up to AX5, Increase Contrast, Reduce Transparency, Reduce Motion, and English and Russian.
- Add the project skill `ios-html-mockup` with a visual-system reference and SF Symbols export
  scripts, route HTML screen design to it from `ios-ui-prototype` and `docs/skills.md`, and
  record it in `skills-lock.json`. The vendored HTML skills stay unchanged.
- Add one link from DESIGN.md to the mockup.
- Require reference research with the Mobbin and 60fps MCP servers before the design of a
  screen, a flow, or a unique UI or UX element. Add the procedure as a reference of
  `ios-html-mockup`, route `ios-ui-prototype` and `ios-motion-design` to it, and record the rule
  in `docs/skills.md` and DESIGN.md. Run this research on the root-screen mockup and give the
  owner ranked improvement proposals; reports with product names and links stay in ignored
  local output.
- Apply the tier 1 proposals that the owner accepted to the mockup. Record the owner's answers
  to the nine research questions and the tier 1 rules in DESIGN.md.
- Study one open-source iOS expense tracker for interface, color, and Apple-style ideas (ideas
  only, because its code is GPL-3.0). Record the accepted principles (neutral-first color,
  concentric corners, the chart language, system surfaces), twelve owner answers, and the tier
  1 rules in DESIGN.md and the affected feature documents, add a token check script to the
  skill, and apply them to the mockup.

## Capabilities

### New Capabilities

None. The mockup and the skill are design and agent aids. They implement no application
behavior. `.openspec.yaml` uses `skip_specs: true` for this documentation scope.

### Modified Capabilities

None. DESIGN.md records the owner's design decisions; it is a design baseline, not an
OpenSpec capability. The feature catalog and the domain contracts keep ownership of behavior
and calculations. This change edits feature documents only to record the owner's
presentation answers (categories, import mapping, search, budget cycles, appearance,
accessibility, and the coverage map); it changes no calculation or domain contract. The mockup decides nothing.

## Impact

Documentation and agent guidance only: the HTML file, DESIGN.md updates, the new skill and
its scripts, skill-routing edits, the skill lock, short feature-document notes, and this
change. No Swift source, Xcode graph, dependency, data schema, or privacy surface changes.

Acceptance: the file opens offline with no external resource; each root screen and surface
renders in every direction, state, layout, language, and hidden mode without errors; figures
reconcile with the synthetic data; no page-level horizontal overflow at desktop and phone
widths; asset notices are present; the token check passes; skill integrity checks and the
repository gate pass.
Production TDD does not apply because the change adds no production behavior.
