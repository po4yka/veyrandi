# Design

## Context

Stage 1 is built and archived (`openspec/changes/archive/2026-11-22-add-veil-and-glass-surfaces`). The design system draws the light and the veil: `LumenBackdrop`, `LumenRootBackdrop`, `lumenCard`, `lumenListRows`, `lumenListRow`, `lumenOpenRows`, and `lumenFloating`. Only `Sources/VeyrandiUI/DesignSystem` draws these layers; the `native_surface_material` lint rule enforces this.

These parts keep a system surface today: about 35 pushed pages, about 105 sheets and forms, the Settings cover, the space-name Menu, and four edge bars that use the system bar material (the footer of the AI change preview, the Ask AI composer, and two sharing banners). The code fixes the aurora to the screen. `LumenAuroraContrastTests` checks text on the veil only. No view uses a glass container.

DESIGN.md section 9 holds each rule of this change, and section 15 lists the questions that stay open.

## Goals / Non-Goals

**Goals:**

- State the owner decisions of 2026-11-22 as contracts, so that each stage 2 slice has a requirement and a check.
- Keep every surface value in the design system. A screen adopts a modifier; it sets no opacity, material, or gradient.

**Non-Goals:**

- No change to the built stage 1 behavior, to text, to actions, or to identifiers.
- No new aurora mood, palette, or motion token.
- Widgets: the system widget background stays (DESIGN.md section 16).
- The aurora loop on a pushed page, the light of a page under an open sheet, and the Reduce Motion form of the light in a transition. The owner has not decided these (section 15). This change adds no requirement for them.

## Decisions

- **Slices follow the owner order.** The detail pages (transaction, account, budget, goal) come first, then the Analytics reports and the Overview details, then the other pages, the sheets, and the Settings cover. Each slice is one task group with its own captures. One change holds the contract; a slice can be split into its own change if the group grows, and the requirement text stays here.
- **One modifier for each case.** A pushed page uses the neutral backdrop of the design system and the existing section veil. A sheet uses the section veil with no backdrop. Alternative rejected: a backdrop parameter on each screen, because it moves surface decisions into screen code.
- **Edge bars use the floating glass surface.** The four bars adopt `lumenFloating`, inset from the edges. In a sheet, the bar is the docked primary action with the system glass button style. Alternative rejected: keep `.bar`, because two banner styles then show at one edge.
- **The contrast gate is a calculation, not a pixel test.** `LumenAuroraContrastTests` gets the open page, the card, the graphic marks at 3:1, and the Increase Contrast cases at 7:1. The aurora strength for Increase Contrast becomes a value that the test bounds; it can go to zero.
- **The light moves with the page.** The backdrop becomes part of each page and not of the screen. This is a design system change; the test boundary is a Simulator capture during an interactive pop.
- **`app-shell` is not touched.** The requirement "Tint and glass" also lives in the active change `add-app-navigation-shell`. Two active deltas of one requirement would overwrite each other at archive.

## Risks / Trade-offs

- A hosted snapshot draws no glass, so glass needs Simulator captures, also with Reduce Transparency and with Increase Contrast.
- Glass on many map pins and on each edge bar has a rendering cost that is not measured. Measure before the slice is closed.
- A category color can fail 3:1 on the veil over the strongest aurora mix. The requirement gives it a new color, which changes `docs/design/color-tokens.json` and the generated color sets.
- The snapshot baselines predate the veil on pushed pages. Each slice inspects its recorded candidates before a comparison.
- The light that moves with the page can show a seam between two auroras during a transition. If the seam is visible, return to the owner; do not fix the light to the screen.

## Open Questions

These are owner decisions (DESIGN.md section 15). They do not block the first slice.

- Does the aurora loop run on a pushed page?
- What does the light of a page do while a sheet is open above it?
- What is the Reduce Motion form of the light in a transition?
