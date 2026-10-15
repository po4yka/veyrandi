# Evidence

Production TDD is not applicable to this offline artifact. Node VM tests exercise state functions, templates, and events. Layout is checked in headless Chrome renders (`.local-output/fix-ipad/`, ignored). VoiceOver, native, real-device, and hardware keyboard checks are unrun.

Declined and changed findings are listed here with the reason.

## IP-03 and IP-04 Transactions panes

- Red: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_audit_oct14_ip.py'` against the previous artifact: the band test failed in all eight Chrome cases (`edgeBottom 102` against `toolBottom 127`, 135 at xxL; RU title `sw 84` over `w 56`), and the three default-record tests failed (no `UI.ipdAuto`, "Select a record" shown).
- Fix: `.app.ipd .edge` is 116 pt (124 pt at xxL); `data-lt="off"` hides the inline title of the list toolbar when the list pane is under 400 pt or at xxL; `render()` selects the first record row after a render with none open.
- Green: the same module, 4 tests; `python3 -m unittest tools.tests.test_root_mockup_p1.IpadTests`: 54 tests. Three older tests asserted the empty pane and now assert the newest record (`test_transactions_shows_the_list_and_the_newest_record_in_the_detail_pane_with_regions`, `test_move_to_trash_empties_the_pane_and_the_row_leaves_the_list`, `test_russian_sidebar_toggle_and_region_labels`, which reads the empty pane in Select mode).
- Renders (`.local-output/fix-ipad/`): before `b-tx11l-s.png` (title "Trans...", rows under the band), `b-tx13l.png` (empty pane); after `a-tx11l-s.png`, `a-tx13l-ru-xl.png` (RU, xxL, record open).
- Judgment: the empty pane is replaced by the newest record, not by a month summary, because the list lead already shows the month summary and Mail-style split views select a row.
