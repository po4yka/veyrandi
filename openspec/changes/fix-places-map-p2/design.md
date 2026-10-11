# Design

## Decisions

- **Detent.** Before the change, the summary card was 133 to 172 pt and a place card was 215 to 381 pt (measured in Chrome across iPhone, compact iPhone, and iPad, at L and xxL, in EN and RU). One fixed detent at the tallest card state would leave about 116 pt for seven pins on a compact phone at xxL. So the detent is the tallest state, capped at a third of the map, and taller content scrolls in the card, as a native sheet at a small detent does.
  - `spmFit` measures each state in a hidden probe after every render.
  - It sets the card height, then measures the pin region between the toolbar and the card with the attribution.
  - The map no longer pans, because no pin can be under the card.
  - Native: an overlay card in `.safeAreaInset(edge: .bottom)`, with the map camera inset by `.safeAreaPadding`. A `.sheet` with detents shows as a centered form sheet on iPad, and it covers the tab bar on iPhone.
- **Header.** The list shows the same inline title and period subtitle as the map. A space switch stays on the Analytics root.
- **Filters.**
  - The period is the Analytics period. The sheet uses the same `segment:Period:*` and `period:*` actions, so Analytics and Places stay in one scope.
  - The account and category filters belong to the Places page. They reset when the page opens.
  - The sheet lists only accounts and categories with expense in the scope.
- **Glyphs.** The mockup has no `mappin.slash` outline, and the symbol tables must not be regenerated. So Not on the map uses `list.bullet` (it opens a list of records), and `location.slash` means only that location access is off. The location button uses a small inline arrow, because the table has no `location` outline.
- **Selection.** The ring uses `--label`, which stays apart from every category fill. The selected amount capsule is filled.

## Public test boundaries

`tools/tests/test_root_mockup_places.py` through `tools/tests/mockup_runtime.cjs`. Geometry (the detent, the pin region, and overlaps) is checked in Chrome, because the harness has no layout.

## Risks

- The summary card has empty space at the bottom when a place card is taller.
- A place card taller than a third of the map scrolls.
