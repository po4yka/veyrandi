# Evidence

TDD is not applicable: this change edits contract text and a catalog. Values are checked against `docs/design/mockups/root-screens.html` at the merge of the iPad lane.

## Source check of the values

- `IPD_COL_MIN = 380`, and 456 at xxL (`Math.round(IPD_COL_MIN * 1.2)`).
- `ipdTileCols`: tiles of 180 pt or more, at most 3 across; at xxL a tile needs 440 pt, with at least 1 column.
- `ipdCap()`: 720 for pushed pages, 640 for Ask AI, 600 for a record page, 0 for the map page.
- `ipdKeyCommands()`: Actions (Add N, Search F, Settings comma, Back left bracket) and Go to (1 to 5); unavailable commands carry `aria-disabled`.
- Sidebar: 8 pt inset, 304 pt wide, radius 28 pt, rows are 44 pt capsules (radius 22 pt); `.ipd-scrim` is 20 percent black (40 percent in dark).
