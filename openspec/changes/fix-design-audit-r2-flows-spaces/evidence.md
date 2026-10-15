# Evidence

Production TDD is not applicable to this offline artifact. Node VM tests in `tools/tests/test_root_mockup_audit_oct15_r2f.py` exercise templates and events. Layout is checked with renders from the harness under `motion=reduced`; native checks are unrun.

## R2F-01, R2F-07 (read-only spaces)

- Red then green: `python3 -m unittest tools.tests.test_root_mockup_audit_oct15_r2f` (`test_read_only_planning_has_no_cover_action`, `test_read_only_root_screens_state_the_reason`): 2 passed.
- Renders `.local-output/fix-r2f/ro-ov.png` (EN) and `ro-pl-ru-xxl.png` (RU, xxL): one status line under the space label, no render-audit findings.

## R2F-04 (trip members)

- `test_trip_member_repayment_reads_paid_back`: the owner row keeps "paid €48.03"; Anna reads "paid back €10.00 · share €24.02" (EN) and "возвращено" (RU). Red before the edit (no "paid back" text), green after.

## R2F-20, R2F-21, R2F-26 (join, members, sync conflict)

- `test_join_preview_leads_with_the_card_and_clears_the_field`, `test_viewer_members_page_hides_invitations_and_repeated_rights`, `test_sync_conflict_rows_show_the_earlier_value_and_time`: 3 passed (new). The old join test assertion on "veyrandi://join · ends studio" in `test_root_mockup_settings.py` now checks the role sentence, because the token read-out is removed by R2F-20.
- `python3 -m unittest tools.tests.test_root_mockup_settings`: 92 passed.
- Renders `.local-output/fix-r2f/join-prev.png`, `join-prev-ru-xxl.png`, `viewer-members.png`, `sync-conflict.png`: no render-audit findings.
- The empty read-only space text no longer repeats the status line (R2F-07): it says "Ask the owner for edit access."
- No shared-space fixture with records was added: none of the owned findings needs it (the Viewer members page renders on the Home space with a role change in the test).
