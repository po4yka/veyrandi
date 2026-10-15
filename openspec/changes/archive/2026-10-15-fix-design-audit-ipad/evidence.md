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

## IP-01, IP-06, IP-07 Lead chart, sentence measure, and Analytics rows

- Red: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_audit_oct14_ip.py' -k LeadMeasure` on the previous artifact: the Capital chart was 720 pt in leads of 794 to 1,016 pt (`chart: [720, 200, 720]`); lead sentences were 850 and 1,016 pt wide; on Analytics the strip was 850 and 1,016 pt over rows of 720 pt.
- Fix: `netWorthChart` uses `ipdChartW()` and `H = max(200 | 230, ceil(W / 4))`; `.app.ipd .lead .sent, .lead > p` get `max-width:720px`; `[id^="category-chart-"]` joins the 720 pt rule of the lead rows.
- Green: the same module (`LeadMeasureTests`, 3 tests, four profiles, both text sizes, EN and RU labels). Two older assertions of the 720 cap changed: `test_the_lead_line_charts_take_the_lead_width_at_a_regular_width_and_keep_400_on_an_iphone` (`IpadTests`, 54 pass) and `test_ipad_profiles` of `test_mockup_design_audit_p2.py` (R13 of the 2026-10-12 audit, which capped the chart at 720 pt and 4:1; the new audit asks for the lead to be filled, and the 4:1 limit stays). `NetWorthChartLabelTests` (R14) pass.
- Renders: before `b-cap13l.png`, `b-an13l.png`, `b-an13l-s.png`; after `a-cap13l.png`, `a-an13l.png`, `a-cap13p-ru-xl-dark.png` (13 inch portrait, RU, xxL, dark).
- Judgment (IP-01): the audit offered a lower aspect or the sentence in a leading column; the lower aspect keeps the lead one column like the Overview chart, which already fills the lead. Judgment (IP-07): the strip joins the rows at 720 pt rather than the rows growing to 1,016 pt, because a 1,000 pt gap between a category name and its amount is the IP-12 defect again.

## IP-09 and OT-27 (iPad part) Add and Ask AI labels

- Red: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_audit_oct14_ip.py' -k ToolbarLabel` on the previous artifact: 48 of 48 xxL combinations had `add: False` (the label hidden, with 590 pt of title or a free list pane); the L combinations and the Ask AI label passed.
- Fix: the iPad xxL selector pair `.device[data-profile^="ipad"] .app.xl .toolbar .tb.add` (padding and span) is removed.
- Green: the same module (`ToolbarLabelTests`, 48 combinations: no overlap, nothing outside the bar, Add and Ask AI labels visible). Two older tests asserted the rule and now assert its absence: `test_root_mockup_settings.py` (92 pass) and `test_the_iphone_add_control_keeps_its_label_at_compact_width_and_larger_text` in `test_root_mockup_audit_oct14_ot.py`.
- Renders: after `a-tx11l-ru-xl.png` (RU, xxL, the 340 pt list pane: "+ Добавить" beside the toggle and the group), `a-an11p-ru-xl.png` (RU, xxL, Ask AI and Add both labeled); before `a-tx13l-ru-xl.png` of the previous commit showed the "+" only.
- Checked, not changed: the Ask AI label at xxL on iPad (the hand-off asked for the check); it fits on every profile in EN and RU.

## IP-10 and IP-11 Sidebar material, selection, and scrim

- Red: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_audit_oct14_ip.py' -k SidebarTests` on the previous artifact: `blur False`, `alpha 1` (an opaque panel), radius 0, `left 0, top 0, bottom 0`, selection radius 14 pt on a 44 pt row; the overlay scrim alpha was 0 on 11 inch and 13 inch portrait, light and dark.
- Fix: `.ipd-sidebar` is an inset glass panel on the glass tokens; `.ipd-link` and `.ipd-space` are capsules; `.ipd-scrim` is 20 percent black (40 percent in dark).
- Green: the same module (`SidebarTests`, 3 tests: panel material, inset, radius, capsule, 44 pt, in light and dark on 11 and 13 inch; only the selected item takes the tint; the scrim covers the window at alpha 0.2 or more in both modes). `IpadTests` (54) and the R13 `test_ipad_profiles` pass. `python3 tools/color_tokens.py --check --gate` exits 0; the token matrix gate ends `Gate: 0 failure(s), 0 warning(s).`
- Renders: before `b-cap13l.png` (opaque panel, 14 pt selection); after `a-sb13l.png` (13 inch landscape, light), `a-sb13p-dark.png` (13 inch portrait overlay, dark, scrim over the content), `a-sb11p-ru-xl.png` (11 inch portrait overlay, RU, xxL).
- Judgment (IP-10): the "about 400 pt of the panel is empty" part is not changed. A full-height sidebar with its destinations at the top and Settings at the foot is the iPadOS shell (DESIGN.md section 3: a native sidebar with the same destinations), and filling the space would invent content. Real Liquid Glass lensing, content refracted under the panel, and the sidebar morph are native behavior and stay unrun.

## IP-15 Glass states over the trip card

- Check first (the audit asks to check the states over the trip card): renders `g-regular.png` to `g-contrast.png` (11 inch landscape, Overview scrolled until the trip cover is under the toolbar, one render per glass state). Pixel difference of the pill region between the five states: at most 26 of 765 summed channel levels, and Regular equals Increase Contrast in light. The finding holds: the band was a 96 percent fill, so the card never showed under the glass.
- Red: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_audit_oct14_ip.py' -k GlassOver` against the previous artifact: `band 0.96` in all five states.
- Fix: `.app.ipd .edge::before{opacity:.8}`; the band keeps its height (IP-03) and its blur.
- Green: the same test (5 states: the cover is under the pill row, the band opacity is at most 0.85 and the height at least 116 pt, and the `--glass-fill` token has four distinct values over the five states). Renders after: `h-regular.png`, `h-clear.png`, `h-tinted.png`, `h-reduced.png`, `h-contrast.png`, `h-dark.png`; pixel difference between Clear and Reduce Transparency 81, between Regular and Clear 42. `IpadTests` (54) pass.
- Judgment: the finding is an improvement, so the change is small (one opacity, iPad only). A softer scroll-edge gradient would let rows show under the title again, which IP-03 forbids. Native Liquid Glass stays unrun.

## IP-16 Keyboard shortcut overlay

- Red: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_audit_oct14_ip.py' -k ShortcutOverlay` on the previous artifact: 4 of 5 tests failed (no overlay, no `ipdShowKeys`, no `IPD.holding`, no review panel row). The fifth test, which presses each listed key, passed: the shortcuts were wired already (`ipdKey`); only the state that shows them was missing.
- Fix: `ipdKeyCommands`, `ipdKeysOverlay`, `ipdShowKeys`, `ipdHold` in the iPad lane; the overlay is part of the regular-width shell (`ipdShellExtras`); RU strings 'Keyboard shortcuts', 'Actions', 'Go to'; a Keyboard shortcuts row in the review panel.
- Green: the same module (`ShortcutOverlayTests`, 5 tests: nine commands with their shortcuts and RU names, each shortcut runs its command, dimmed states, no overlay on iPhone and Split View, hold and release, and a Chrome geometry check of the panel inside the window with no clipped name on three profiles in EN and RU at both text sizes). `IpadTests` (54, with the Russian copy check), `test_root_mockup_audit_oct14_as.py` (28, the prototype-word scan), the color token gate, and the token matrix gate pass.
- Renders: `k-11l.png` (11 inch landscape, Transactions, EN), `k-13p-ru-xl.png` (13 inch portrait, Planning, RU, xxL, dark).
- Judgment: the brief allows a review-layer state, a menu overlay, or the hold-Command state. The hold-Command overlay is what iPadOS shows for a hardware keyboard, so it is the state that follows native iPadOS; the native menu bar (swipe down) is system chrome and is not drawn. Open for DESIGN.md: it lists the commands but not the order or grouping of the menu bar.

## Closing checks

- Full suite: `python3 tools/run-python-tests.py` ran 2,638 tests in 165 workers and reported 2 failures, both in `test_mockup_device_chrome.py`, both caused by this change: `test_ipad_edge_ends_at_its_toolbar_row` asserted the 86 pt edge that IP-03 replaced (now 116 pt, with the reason in the test), and `test_only_glass_uses_the_glass_shadow` found that the new sidebar and overlay panel used `--glass-shadow` without the `.glass` class. Fix: the sidebar nav and the shortcut panel carry the `.glass` class, their duplicate glass CSS is gone, and `.app .ipd-sidebar.glass:active` cancels the press scale; `test_the_markup_order_is_sidebar_toolbar_list_detail` follows the class name. Rerun after the fix: `python3 -m unittest discover -s tools/tests -p 'test_mockup_device_chrome.py'`: 18 tests OK; `IpadTests`: 54 OK; `test_root_mockup_audit_oct14_ip.py`: 22 OK.
- `python3 tools/color_tokens.py --check --gate` exits 0; `token-matrix.py docs/design/mockups/root-screens.html --gate --fail-only` ends `Gate: 0 failure(s), 0 warning(s).`
- The whitespace check of the commits (`diff --check` from the base commit to the last commit) is clean; `./tools/openspec.sh validate fix-design-audit-ipad --strict` is valid.
- Render matrix (`.local-output/fix-ipad/m-*.png`, `.json`): 5 screens x iPad 11 inch portrait and 13 inch landscape x (EN, L, light) and (RU, xxL, dark): no render audit finding.
- Unrun: native Simulator checks, VoiceOver, hardware keyboard and the native menu bar, real Liquid Glass, pointer hover, and Dynamic Type sizes above xxL.
- Declined findings: none. Changed or partly answered: IP-02 (one readable column, no second pane), IP-10 (the empty space of a full-height sidebar stays), IP-16 (the hold-Command overlay, not the native menu bar).

## Hand-offs to other lanes

- `DESIGN.md` sections 4 and 11: at xxL a dashboard tile needs 440 pt, so a 13 inch window shows two tiles across and an 11 inch window one column; the text says one column at the larger text sizes. Decide whether a tile strip may have two columns on iPad at xxL.
- `DESIGN.md` section 11: the readable widths (720 pt for a pushed page, 640 pt for Ask AI, 600 pt for a record form), the dashboard column minimum (380 pt, 456 pt at xxL), the 3 x 2 tile strip, and the row-by-row block order are prototype values that the section does not state. Also open: whether an account page may have a trailing column with a balance history (IP-02), and the grouping and order of the menu bar commands (IP-16).
- `DESIGN.md` section 3 or 9: the iPad sidebar as an inset glass panel with capsule rows, and the scrim behind the overlay sidebar.
- `docs/design/mockups/README.md`: the root-screens catalog row can name the shortcut overlay and its review panel row (Keyboard shortcuts), and the sidebar and Add label changes.
- `docs/design/index.html`: the registered iPad workspace proposal still describes dashboard columns and two panes only; add the new defaults above when `DESIGN.md` takes them.
