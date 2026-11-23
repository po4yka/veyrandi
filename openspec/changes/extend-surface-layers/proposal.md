# Proposal

## Why

The `surface-layers` contract covers stage 1 only: the five roots, the undo banners, and the Places card. On 2026-11-22 the owner decided the rules for the other screens, for the contrast of the layers, and for the motion of the light ([decision log](../../../docs/design/decision-log.md), 2026-11-22; DESIGN.md sections 9, 10, and 13). The contracts do not state these rules, so stage 2 has no contract to build from.

## What Changes

- The veil and the neutral light extend to pushed pages and to the Settings cover. A sheet shows no light; its form and list sections use the veil; it has at most one glass action.
- The four edge bars and the space name become floating Liquid Glass. A custom glass element has a fixed form.
- The contrast gate covers the Lumen page, the card, and the veil over the aurora: text 4.5:1 and graphic marks 3:1. With Increase Contrast, text keeps 7:1 on each surface, and the aurora weakens as much as needed, down to off.
- An iPad window has one light. The sidebar is system glass with no veil rows. The list column and the detail pane use the veil. A popover stays a system popover.
- Dark appearance has the same three layers.
- An empty state or an error of the whole screen sits on the open page; an empty state of one block stays in its veil.
- A chart stays on the veil with transparent gaps.
- The tint also marks the account monogram and the selected day of Over time.
- Each page has its own light, and the light moves with the page in a transition; with Reduce Motion the lights cross-fade.
- The aurora loop also runs on a pushed page. It stops while a sheet is open above the page (owner decisions 2026-11-23).
- The map pin labels of the Places report enter the glass requirement. They are built, and the contract did not name them.

The built stage 1 behavior does not change.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `surface-layers`: the glass requirement names the pin labels, the edge bars, and the space name; new requirements for pushed pages, sheets, the Settings cover, iPad, dark appearance, whole-screen states, charts, custom glass, and the contrast of the layers.
- `color-system`: the tint roles include the account monogram and the selected day of Over time.
- `motion-system`: new requirements for the light in a page transition and for the aurora loop on a pushed page and under a sheet.

## Impact

- Code: `Sources/VeyrandiUI/DesignSystem` (the light, the veil, the floating glass), about 35 pushed pages, about 105 sheets and forms, the Settings cover, the four edge bars, the space-name Menu, `LumenAuroraContrastTests`, and the `native_surface_material` lint rule.
- Documents: DESIGN.md section 9 (Stage boundary) and the Lumen foundation lose their "not built" notes when each slice lands.
- The `app-shell` requirement "Tint and glass" does not change. The active change `add-app-navigation-shell` also holds that requirement, so this change does not touch it.
- No data, storage, or dependency change.
