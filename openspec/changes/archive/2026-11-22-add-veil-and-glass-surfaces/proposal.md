# Proposal

## Why

On 2026-11-22 the owner asked for a light, translucent, and uncluttered app with more Liquid Glass. DESIGN.md section 9 (Surfaces, glass, and light) now records three surface layers, but the app draws opaque cards and material fills, and the app-shell contract still limits glass to system navigation and controls.

## What Changes

This change is the first stage. It covers the design system, the five root screens, and the floating elements that exist today.

- The Lumen card becomes the veil: a translucent content surface through which the aurora shows. It has no shadow.
- The list sections of the Transactions, Planning, Capital, and Analytics roots use the veil in place of the opaque system row background.
- The veil is opaque with Reduce Transparency or Increase Contrast.
- A contrast test checks the text colors on the veil over each aurora mix, in light and dark appearance.
- The record undo banner, the budget undo banner, and the floating card of the Places report use Liquid Glass in place of a system material fill.
- One design system source draws the veil and the floating glass surface. A lint rule finds a material fill or a glass effect in other view code.
- **BREAKING** (contract): the app-shell requirement "Tint and glass" permits Liquid Glass on floating elements and the aurora behind a root. It replaces "glass only on system navigation and controls" and "the shell uses no gradient".

Acceptance: each scenario of the two delta specs has an observed check, and the owner accepts Simulator captures of the five roots in light appearance, dark appearance, Reduce Transparency, and Increase Contrast.

Not in this change: pushed pages, sheets, the space-name Menu, the example-data band, map pin capsules, and widgets. Later changes move them, one screen group at a time.

## Capabilities

### New Capabilities

- `surface-layers`: the three surface layers of a screen (light, veil, Liquid Glass), where each one appears, its contrast floor, and its behavior with the system accessibility settings.

### Modified Capabilities

- `app-shell`: the requirement "Tint and glass" changes where Liquid Glass can appear and names the aurora as the one gradient of the shell.

## Impact

- Code: `Sources/VeyrandiUI/DesignSystem` (`LumenSurface.swift`, `Lumen.swift`, one new floating surface), the four root list files in `Sources/VeyrandiUI/Destinations` and their section views, `NativeRecordUndoBanner.swift`, `NativeBudgetUndoBanner.swift`, `NativePlacesPage.swift`.
- Tokens: the `veilAlpha` values in `docs/design/color-tokens.json`, and the `LumenVeil` color set that `tools/color_tokens.py` writes.
- Tests: `Tests/VeyrandiShellTests/LumenAuroraContrastTests.swift` gets the veil cases. Snapshot baselines that show a Lumen card can change.
- Lint: one new native design rule in `.swiftlint.yml` and its row in `docs/code-quality.md`.
- Contracts: `openspec/specs/app-shell/spec.md`, and the same requirement in the delta of the active change `add-app-navigation-shell`.
- No new dependency, data access, permission, or stored format.
