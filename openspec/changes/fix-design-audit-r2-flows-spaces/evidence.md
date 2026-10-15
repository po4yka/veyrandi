# Evidence

Production TDD is not applicable to this offline artifact. Node VM tests in `tools/tests/test_root_mockup_audit_oct15_r2f.py` exercise templates and events. Layout is checked with renders from the harness under `motion=reduced`; native checks are unrun.

## R2F-01, R2F-07 (read-only spaces)

- Red then green: `python3 -m unittest tools.tests.test_root_mockup_audit_oct15_r2f` (`test_read_only_planning_has_no_cover_action`, `test_read_only_root_screens_state_the_reason`): 2 passed.
- Renders `.local-output/fix-r2f/ro-ov.png` (EN) and `ro-pl-ru-xxl.png` (RU, xxL): one status line under the space label, no render-audit findings.

## R2F-04 (trip members)

- `test_trip_member_repayment_reads_paid_back`: the owner row keeps "paid €48.03"; Anna reads "paid back €10.00 · share €24.02" (EN) and "возвращено" (RU). Red before the edit (no "paid back" text), green after.
