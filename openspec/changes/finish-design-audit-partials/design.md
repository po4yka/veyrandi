# Design

## Context

Round 1 archived under `openspec/changes/archive/2026-10-15-fix-design-audit-*` lists these items as not finished in its `evidence.md` files. The mockups are single HTML files; tests run the real artifact script through `tools/tests/mockup_runtime.cjs` or headless Chrome.

## Goals / Non-Goals

Goals: close the seven items with the smallest edit that follows DESIGN.md and native iOS, and test each one at the public boundary of the artifact.

Non-goals: the owner decisions 8 to 13 (another lane), DESIGN.md text, the design index, skills, and native Swift code.

## Decisions

- The budget entry is named by state ("New budget", "Edit budget") so the label says what the tap does. It reuses the existing create and edit sheets.
- Seeded account names are fixtures. They show in the app language through `tr()` at every place that prints them; a typed name is data and shows as typed.
- Drag on the Customize handle uses pointer events on the handle only, so scrolling the page keeps working. The row follows the pointer without a lift or jiggle; neighbors settle with the existing settle motion; `motion=reduced` settles at once. The row menu moves stay as the keyboard and VoiceOver path.
- The Settings sheet keeps its own navigation stack in the mockup: a connection page opens inside the sheet and Back returns to Settings.
- A dotted caption written by hand moves to `capLine` or to the same separator markup. The widgets mockup has its own `.dot` separator and gets the same rule only if a render shows a line that ends or starts with the dot.
- The currency control gets a 44 pt hit region with `::after`, which keeps the visual size.

## Risks / Trade-offs

A pointer drag in the prototype stands for the native drag reorder; real touch behavior and VoiceOver are not checked here.
