# Evidence

Production TDD is not applicable to these offline HTML artifacts. Node VM tests and headless Chrome tests exercise the artifacts; each finding records its red and green runs below. Native checks, real touch behavior, and VoiceOver are not run.

## PC-26 Planning Add has no budget route

- Red: `test_planning_add_has_a_budget_route_named_by_state` (`tools/tests/test_root_mockup_finish_partials.py`): the Add chooser of Planning had no budget entry in Plan ahead.
- Fix: one `P1_PLAN_AHEAD` entry, `stCell(budMenuLabel(), { icon: 'pencil', action: 'bud-open' })`. The label is named by state with the strings that the More menu and the sheet title already use: "Edit budget" (a budget exists) and "Set a budget" (RU «Задать бюджет»; none). It opens the existing edit or create sheet. It is absent on Overview Add (second test) and, by the `isReadOnly()` guard, in a read-only space.
- Green: the module (2 tests); `test_root_mockup_audit_oct14_pc`, `test_root_mockup_budget`, `test_plan_workflows`, `test_budget_workflows`, `test_root_mockup_actions`, `test_root_mockup_localization` (123 tests together); the three chooser tests of `test_root_mockup_p1`. Render: `.local-output/fix-partials/pc26b.png` (`motion=reduced`, the render audit reports no finding).
