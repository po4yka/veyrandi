# Evidence

The mockup tests use the pinned browser. The Simulator measurements use a dedicated device created for this change and deleted at the end. TDD does not apply to the Simulator measurement; the token tests and gates cover the generated output.

## Task 1: native tab item (R2S-10)

- Red: `PYTHONPATH=.:tools/tests python3 -m unittest test_mockup_tab_bar test_mockup_design_audit_r2_system.SelectedTabCueTests`: 4 failures (selected label 600, `sf-heavy` class, stroke width differs).
- Green: the same command, then with `test_root_mockup_signature`: 172 tests OK. The Overview lens right edge is now 108.3 pt (native 109.6), so the tab bar test delta is 1.5 pt.
- R2S-10 is decided by the iOS 27 check: the selected item has the lens and the tint only.
