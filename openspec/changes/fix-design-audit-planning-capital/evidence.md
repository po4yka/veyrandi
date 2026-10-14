# Evidence

Production TDD is not applicable to this offline artifact. Node VM tests exercise templates and events. Layout is checked in headless Chrome renders (`.local-output/fix-pc/`, ignored). VoiceOver, native, and real-device checks are unrun.

Declined findings are listed here with the reason.

## PC-01 Record payment date clause

- Red: `test_record_payment_for_an_undated_stage_has_no_date_clause` (`python3 -m unittest discover -s tools/tests -p 'test_root_mockup_audit_oct14_pc.py'`): the sheet for the undated Tbilisi trip stage read "Settles the planned payment: Tbilisi trip, due 0 undefined." (the occurrence key of an undated stage is `open`, and `recDay('open')` has no day).
- Fix: `recPlanLinkMarkup` prints the due clause only for an ISO date. An undated stage uses the new message `recSettlesOpen` ("Settles the planned payment: {name}." and the RU form).
- Green: the same module, 1 test; `test_root_mockup_localization` 13 tests.
