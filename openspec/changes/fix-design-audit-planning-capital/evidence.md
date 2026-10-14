# Evidence

Production TDD is not applicable to this offline artifact. Node VM tests exercise templates and events. Layout is checked in headless Chrome renders (`.local-output/fix-pc/`, ignored). VoiceOver, native, and real-device checks are unrun.

Declined findings are listed here with the reason.

## PC-01 Record payment date clause

- Red: `test_record_payment_for_an_undated_stage_has_no_date_clause` (`python3 -m unittest discover -s tools/tests -p 'test_root_mockup_audit_oct14_pc.py'`): the sheet for the undated Tbilisi trip stage read "Settles the planned payment: Tbilisi trip, due 0 undefined." (the occurrence key of an undated stage is `open`, and `recDay('open')` has no day).
- Fix: `recPlanLinkMarkup` prints the due clause only for an ISO date. An undated stage uses the new message `recSettlesOpen` ("Settles the planned payment: {name}." and the RU form).
- Green: the same module, 1 test; `test_root_mockup_localization` 13 tests.

## PC-25 and critic: scrolled Capital under the status bar

- Re-check: the audit frame `base-capital-light-mid.png` is a mid-fade frame. `.edge` (the band under the status bar and toolbar) faded in by a 0.2 s timer, so a jump to a far offset showed the section header crisp under the status bar for the first frames. Steady-state renders at scroll 620, 760, and 820 (`.local-output/fix-pc/cap-before*.png`) already show the band.
- Red: `test_the_scroll_edge_is_full_as_soon_as_the_page_has_scrolled_far` (headless Chrome): the computed `.edge` opacity one frame after a jump to 820 pt was 0.
- Fix: the band opacity follows the scroll distance (`--edge-o`, 0 at 8 pt, 1 at 24 pt) and has no timer. Green: the same module, 2 tests; `test_root_mockup_state` 6 tests.

## PC-02 Renewal calendar cents

- Red: `test_the_renewal_calendar_rounds_whole_units_half_even_and_does_not_cut_cents`: the tile for €62.87 showed €62 (a regex removed the cents) and €65.87 showed €65.
- Fix: `svWhole` rounds once to a whole unit, half-even (DESIGN.md section 4: 65.87 shows as 66, a whole-unit figure has no "≈"). The spoken tile label keeps the exact amount. EN and RU.
- Green: the same module, 3 tests; `test_root_mockup_sub_viz` 10 tests.
