# Tasks

Slice: the veil and the floating glass surface in the design system, on the five root screens and the three floating elements. Record each command and its result in `evidence.md`.

## 1. Veil in the design system

- [x] 1.1 Add the `veilAlpha` values to `docs/design/color-tokens.json`, write the `LumenVeil` color set from them in `tools/color_tokens.py`, and expose it in `Lumen.swift`; verify with `python3 tools/color_tokens.py --check --gate` and `python3 -m pytest -q tools/tests`
- [x] 1.2 Extend `LumenAuroraContrastTests` with the veil above each aurora mix for the secondary ink, the palette tint, and the status text colors; verify that the new cases run and that a veil value that breaks the floor makes one case fail
- [x] 1.3 Change `LumenCardModifier` to the veil: the card color at the veil opacity, no shadow, and opacity 1 with Reduce Transparency or Increase Contrast; add the unit test of the resolved opacity; verify with the `VeyrandiShellTests` lane
- [x] 1.4 Add Lumen previews of a veil above the aurora in dark appearance and of a list with a floating element; verify that the preview file compiles in the app build (a preview cannot set Reduce Transparency or Increase Contrast, so task 5.2 covers them)

## 2. Root list sections

- [x] 2.1 Add the design system row background helper for a list section, with the same values as the card; verify with the Simulator captures of the root lists
- [x] 2.2 Apply the helper to the sections of the Transactions, Planning, Capital, and Analytics roots; verify with the affected analysis lane that the targets compile
- [x] 2.3 Capture each of the four roots on the Simulator, with one swiped row and one selected row on iPad; verify that the swipe actions and the selection stay legible

## 3. Liquid Glass on floating elements

- [x] 3.1 Add the design system floating glass surface; verify with the Simulator capture of the undo banner
- [x] 3.2 Use it in `NativeRecordUndoBanner` and `NativeBudgetUndoBanner` in place of the material fill; verify that the existing banner tests pass with unchanged identifiers and announcement
- [x] 3.3 Use it for the place card of `NativePlacesPage`; verify with a Simulator capture of a selected place
- [x] 3.4 Add the `native_surface_material` rule to `.swiftlint.yml` with the design system exclusion and the documented exemption for the map pin capsules, and add its row to `docs/code-quality.md`; verify that `./tools/lint.sh` passes and that a temporary material fill in a feature file makes it fail

## 4. Contracts and documents

- [x] 4.1 Remove the sentence "The code draws opaque slabs until the change that adds the veil" from `docs/design/overview-visual-foundation.md` and record the final veil values there; verify with `git diff --check`
- [x] 4.2 Give the "Tint and glass" requirement in `openspec/changes/add-app-navigation-shell/specs/app-shell/spec.md` the same text as this change; verify with `./tools/openspec.sh validate add-app-navigation-shell --strict --no-interactive`

## 5. Integration checks

- [x] 5.1 Run the snapshot lane; record candidates only for baselines that show a Lumen card, inspect each candidate, and verify that the comparison passes
- [x] 5.2 Capture the five roots on the Simulator in light appearance, dark appearance, Reduce Transparency, and Increase Contrast with the `axe` skill; verify each scenario of the surface-layers spec against the captures
- [x] 5.3 Get the owner's selection of the final veil values from the captures, set them in the token source, and run tasks 1.1 and 1.2 checks again; verify that both pass
- [x] 5.4 Run the `design-review` skill on the changed screens and `./tools/openspec.sh validate add-veil-and-glass-surfaces --strict --no-interactive`; verify no open finding and a valid change

## 6. Owner decisions, second round

- [x] 6.1 Put the Analytics lead on the open page with no row surface; verify with Simulator captures in light and dark appearance that the lead has no surface, that the other sections keep the veil, and that its identifiers are unchanged
- [x] 6.2 Give each section of a root list one veil with the lit edge of a card, drawn in the design system; verify with captures of the Transactions root in light and dark appearance and with Reduce Transparency and Increase Contrast
- [x] 6.3 Give each row of the Transactions list beside the record pane its own rounded veil in the shape of the system selection; verify on the iPad Simulator in light and dark appearance that the open row keeps the system selection highlight and with the iPad workspace tests
- [x] 6.4 Give a swiped record row its own rounded veil while its actions show, with native `swipeActions`; verify with captures on iPhone and iPad and with the UI test that swipes a Transactions row
- [x] 6.5 Run the format check, `./tools/lint.sh`, the contrast unit test, the UI tests, and the change validation on the final source; verify that each passes

## Workflow follow-up

- Archive the change after `evidence.md` maps each scenario to its check.
- Plan the next stage: pushed pages, sheets, the space-name Menu, and the example-data band.
