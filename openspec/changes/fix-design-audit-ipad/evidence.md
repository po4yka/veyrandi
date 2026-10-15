# Evidence

Production TDD is not applicable to this offline artifact. Node VM tests exercise state functions, templates, and events. Layout is checked in headless Chrome renders (`.local-output/fix-ipad/`, ignored). VoiceOver, native, real-device, and hardware keyboard checks are unrun.

Declined and changed findings are listed here with the reason.

## IP-03 and IP-04 Transactions panes

- Red: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_audit_oct14_ip.py'` against the previous artifact: the band test failed in all eight Chrome cases (`edgeBottom 102` against `toolBottom 127`, 135 at xxL; RU title `sw 84` over `w 56`), and the three default-record tests failed (no `UI.ipdAuto`, "Select a record" shown).
- Fix: `.app.ipd .edge` is 116 pt (124 pt at xxL); `data-lt="off"` hides the inline title of the list toolbar when the list pane is under 400 pt or at xxL; `render()` selects the first record row after a render with none open.
- Green: the same module, 4 tests; `python3 -m unittest tools.tests.test_root_mockup_p1.IpadTests`: 54 tests. Three older tests asserted the empty pane and now assert the newest record (`test_transactions_shows_the_list_and_the_newest_record_in_the_detail_pane_with_regions`, `test_move_to_trash_empties_the_pane_and_the_row_leaves_the_list`, `test_russian_sidebar_toggle_and_region_labels`, which reads the empty pane in Select mode).
- Renders (`.local-output/fix-ipad/`): before `b-tx11l-s.png` (title "Trans...", rows under the band), `b-tx13l.png` (empty pane); after `a-tx11l-s.png`, `a-tx13l-ru-xl.png` (RU, xxL, record open).
- Judgment: the empty pane is replaced by the newest record, not by a month summary, because the list lead already shows the month summary and Mail-style split views select a row.

## IP-05 and IP-08 Dashboard columns and reading order

- Red: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_audit_oct14_ip.py' -k DashboardFlow` on the previous artifact: 13-inch profiles had `data-cols` 3 (the tiles sat in one column of 322 pt), the strip was 385 pt wide on 11 inch portrait, and Upcoming sat above Accounts (`['Upcoming', 812, 798]` before `['Accounts', 403, 1596]`).
- Fix: `IPD_COL_MIN` 330 to 380 (456 at xxL, replacing the rule "one column fewer at xxL"); the `.page` of a multi-column screen is a CSS grid; `.tiles` spans the page with `--ipd-tcols` columns (`ipdTileCols`).
- Green: the same module (`DashboardFlowTests`, 2 tests, four profiles at L and at xxL: two columns on every profile, 3 x 2 tiles of 180 pt or more spanning the page, each block below or right of the previous, Accounts and Upcoming in one row; xxL: two tile columns of 440 pt or more on 13 inch, one column on 11 inch). `test_root_mockup_tiles.py` (30), `test_mockup_readiness_layout.py` (1), and `test_mockup_design_audit_p2.py` (32) still pass.
- Renders: before `b-ov13l.png`, `b-ov13l-s1.png`, `b-ov13l-s2.png` (three columns, tiles in one column, 700 pt of difference in column height), `b-ov11l-s1.png`; after `a-ov13l-s1.png`, `a-ov13l-s2.png`, `a-ov13l-xl-ru.png` (RU, xxL), `a-pl13l.png` (Planning uses the same grid).
- Judgment (IP-05): the audit offered two columns up to 1,376 pt or a 3 x 2 strip; both are done. The strip answers "fewer tiles per row on the larger screen"; the two columns answer the amount wrap. Judgment (IP-08): row-major order follows Customize and the DOM order; the cost is white space under the shorter block of a row.

## IP-02, IP-12, IP-14 Pushed pages and the record form

- Red: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_audit_oct14_ip.py' -k PushedPage` on the previous artifact: the account and subscription pages had `data-cols` 2, no cap; the subscription chart scale was 1.18 (11 inch) and 1.52 (13 inch), 2.46 at xxL; the record form group was 628 pt (13 inch portrait pane), 644 pt (13 inch landscape pane), and 680 pt (pushed page).
- Fix: `ipdCap()` returns 720 for every pushed page except Ask AI (640), the record page (600), and the map page (0); `.ipd-dscroll` takes the 600 pt padding; `ipdChartWOr(phone, inset)` feeds `swPriceChart` and `svCompare`.
- Green: the same module (`PushedPageTests`, 3 tests: four profiles for the account page, two for the subscription page, both text sizes for the charts, record form in the pane and as a page). Older tests that asserted the previous layout now assert the new one, all in `test_root_mockup_p1.IpadTests` (54 tests pass): the cap of a pushed record page (720 to 600), the columns per profile (13 inch 3 to 2), the chart widths per column (314 to 484, 322 to 496), `IPD_COL_MIN`, the review panel columns, and the CSS test (multi-columns to grid; these changed with IP-05).
- Renders: before `b-acct13l.png`, `b-sub13l.png`, `b-tx13l-rec.png`; after `a-acct13l.png`, `a-sub13l.png`, `a-tx13l-rec.png`, `a-trip13l.png`, `a-story13l.png` (other pushed pages in one column).
- Judgment (IP-02): the audit offered a two-pane or a trailing column with the balance history. DESIGN.md section 11 allows list and detail panes for Transactions only and keeps one readable column on the other screens, and no balance history exists in the fixtures, so the page is one 720 pt column. The record list stays the content. Hand-off: if a balance-history chart is wanted, DESIGN.md has to say that an account page may have a trailing column.
- Judgment (IP-14): the "10.5 pt chart text" came from scaling a 320 pt viewBox into a column of about 305 pt. The viewBox now equals the drawn width, so the scale is 1 (a test asserts 0.95 to 1.06 at both text sizes).
