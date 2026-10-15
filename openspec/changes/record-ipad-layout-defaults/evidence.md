# Evidence

TDD is not applicable: this change edits contract text and a catalog. Values are checked against `docs/design/mockups/root-screens.html` at the merge of the iPad lane.

## Source check of the values

- `IPD_COL_MIN = 380`, and 456 at xxL (`Math.round(IPD_COL_MIN * 1.2)`).
- `ipdTileCols`: tiles of 180 pt or more, at most 3 across; at xxL a tile needs 440 pt, with at least 1 column.
- `ipdCap()`: 720 for pushed pages, 640 for Ask AI, 600 for a record page, 0 for the map page.
- `ipdKeyCommands()`: Actions (Add N, Search F, Settings comma, Back left bracket) and Go to (1 to 5); unavailable commands carry `aria-disabled`.
- Sidebar: 8 pt inset, 304 pt wide, radius 28 pt, rows are 44 pt capsules (radius 22 pt); `.ipd-scrim` is 20 percent black (40 percent in dark).

## Judgments and deviations from the hand-off

- Tiles at xxL: two across on a 13-inch iPad and one column on an 11-inch iPad (`ipdTileCols` needs 440 pt per tile). The hand-off said two across on iPad; the contract states the per-size result from the source.
- Newest record: the mockup selects it at every regular width where Transactions shows two panes (`ipdTwoPane`), portrait included, so the contract does not say "landscape".
- Sidebar tint: the contract points to the tab tint decision (2026-10-14) already in section 9, so no owner decision changes.
- AS-21: DESIGN.md had no Settings navigation rule; section 3 gets one sentence beside the Settings owner decision of 2026-10-08.
- Design index: the registered `iPad workspace` entry (line 1050) changed; the §11 summary list item at line 814 stays general.

## Checks

- `python3 -m unittest discover -s tools/tests -p 'test_design_md_colors.py'`: 8 tests OK.
- `python3 -m unittest discover -s tools/tests -p 'test_design_index*.py'`: 79 tests OK.
- `git diff --check`: clean. `./tools/openspec.sh validate record-ipad-layout-defaults --strict`: valid.
- `python3 tools/run-python-tests.py` (twice, under machine load average 60 to 170): 2638 tests; the failures were Chrome 120 s timeouts in `test_root_mockup_signature` (the first run also had one more failed worker, whose name the truncated log did not keep). Rerun alone, `InkLeadRowTests.test_every_text_in_an_ink_lead_holds_4_5_to_1_on_every_root_screen_and_lead_page` and `ReviewFixTests.test_fact_card_action_holds_4_5_to_1_in_every_palette_and_lead` pass (2 tests OK). None of the failures reads a file this change edits.
