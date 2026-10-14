# Evidence

Production TDD is not applicable to these offline artifacts. Node VM tests exercise generated content and events through `tools/tests/mockup_runtime.cjs`. Layout is checked with the render harness; render file names are listed per finding. VoiceOver and native widget behavior are unrun.

Render files are in `.local-output/fix-widgets-calendar/` (ignored by git).

## WC-02, WC-06 Budget fixture and gauge

- Red: `python3 -m unittest tools.tests.test_widgets_audit_oct14`: 4 expected failures (envelopes 128.90 and 0.00, budget 372.00, ring fill 93 percent).
- Green: the same module, 4 passed. Independent Decimal check in the test: 243.10 + 168.40 + 96.22 = 507.72; Remaining -107.72; the last cumulative point is 507.72 on day 24; each envelope equals the Cash flow category value.
- Existing expectations of the old fixture ("€28", "Ahead of pace") in `test_widget_mockup_privacy.py` and `test_mockup_design_audit_p2_widgets.py` now check the over state ("€108", "Over budget", "over by €107.72"); no assertion was weakened. `test_widget_mockup_*.py`: 9 passed. `test_mockup_design_audit_p2_widgets.py`: 14 passed.
- Render: `wc02-after.png` (Budget small, medium, large in the over state). Native Lock Screen rendering and VoiceOver are unrun.
