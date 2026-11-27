# Tasks

Slice order: the contrast gate and the design system first, then the screens in the owner order. Record each command and its result in `evidence.md`.

## 1. Contrast gate

- [x] 1.1 Extend `LumenAuroraContrastTests` with text on the open page and on a card over each aurora mix at 4.5:1; verify that the new cases run and that a lowered value fails with the pair named
- [x] 1.2 Add the graphic marks (chart ink, neutral, each category color, the track, the category tile mix) on the open page, the card, and the veil at 3:1; give a mark that fails a new color in `docs/design/color-tokens.json`; verify with `python3 tools/color_tokens.py --check --gate` and the test
- [x] 1.3 Add the Increase Contrast cases at 7:1 on each surface and make the aurora strength for Increase Contrast a bounded value; verify that a raised strength fails the test
- [ ] 1.4 Add the contrast case for `.secondary` text on each surface; verify with the test. Owner decision (2026-11-24): slices 3 to 5 replace `.secondary` with `Lumen.secondaryInk` on each screen that they move; remove the known issue from the test when no such use is left

## 2. Design system

- [x] 2.1 Make the light a part of each page, so that it moves with the page in a push and a pop; verify with a Simulator capture during an interactive pop
- [x] 2.2 Add the neutral backdrop for a pushed page and the section veil for a sheet with no backdrop; verify with the Lumen previews and the affected analysis lane
- [x] 2.3 Give the floating glass surface the capsule and the rounded rectangle forms and one glass container for adjacent elements; verify with Simulator captures of an undo banner next to a second floating element
- [x] 2.4 Make a chart gap transparent and calculate the tile mix and the track from the opaque card color; verify with a capture of a split Over time column on the veil
- [x] 2.5 Run the aurora loop on a pushed page under the conditions of a root, stop it while the page presents a sheet, and continue from the same frame; cross-fade the lights with Reduce Motion; verify with a unit test of the loop state and Simulator captures with a sheet open and with Reduce Motion

## 3. Detail pages

- [x] 3.1 Apply the neutral light and the section veil to the transaction, account, budget, and goal detail pages; verify with the affected analysis lane
- [x] 3.2 Capture each page on the Simulator in light and dark appearance, with Reduce Transparency and with Increase Contrast; inspect the recorded snapshot candidates before the comparison

## 4. Analytics reports and Overview details

- [x] 4.1 Apply the neutral light and the veil to the Analytics reports and the Overview detail pages; verify with the affected analysis lane
- [x] 4.2 Capture each page as in 3.2, and check the selected day in the tint and the selected strip segment

## 5. Other pages, sheets, and the Settings cover

- [x] 5.1 Apply the neutral light and the veil to the other pushed pages and to the Settings cover; verify with the affected analysis lane and captures
- [x] 5.2 Apply the section veil to the sheets and forms, and replace each docked save strip that has an opaque background with the one glass action; verify that no sheet has a second glass element
- [x] 5.3 Put whole-screen empty and error states on the open page; verify with captures of an empty root and an empty block

## 6. Edge bars

- [x] 6.1 Move the four edge bars from the system bar material to the floating glass surface, inset from the edges; verify that their text, actions, and identifiers do not change

## 7. iPad

- [x] 7.1 Show one light behind the list column and the detail pane, with no veil on the navigation sidebar rows; verify on the dedicated iPad Simulator at full screen and in a narrow window

## 8. Checks and documents

- [ ] 8.1 Extend the `native_surface_material` lint rule to an opaque fill on a surface and to a glass button style outside the one sheet action; verify that `./tools/lint.sh` reports no finding on the final code
- [ ] 8.2 Remove the "not built" notes of DESIGN.md section 9, section 10, and the Lumen foundation for each slice that is built; verify with `git diff` that no built rule keeps the note
- [ ] 8.3 Run the selected lanes of `docs/testing.md` for the final revision and `./tools/openspec.sh validate extend-surface-layers --strict --no-interactive`
