# Evidence

TDD applies at the template boundary (Node VM and headless Chrome tests in `tools/tests/test_mockup_design_audit_p2_catalogs.py` and `tools/tests/test_mockup_card_catalogs_audit.py`). Layout-only defects are checked with the render harness; the render file names are in `.local-output/fix-catalogs/` (ignored by git). VoiceOver, native rendering, and device checks are not run.

## 1.3 Estimate marks and the connector (CC-10, owner decisions 4 and 5)

- Red: `EstimateMarkTests` run against the catalogs of e7c1c352 (copied to `.local-output/fix-catalogs/orig/`): 255 failing subtests (no ≈, "estimated" in sentences, no colon).
- Green: `python3 -m unittest discover -s tools/tests -p 'test_mockup_card_catalogs_audit.py' -k EstimateMarkTests`: 4 tests pass. They draw every board of both catalogs in EN and RU in the Node VM and check each figure of the estimated Expense and Difference for ≈, the word Estimate at most once, no "estimated", and the colon connector.
- Regression: `test_mockup_design_audit_p2_catalogs.py` classes CurrentDecisionStateTests, SystemSurfacePrivacyTests, StoryPageClaimTests: 9 tests pass.
- Render: `.local-output/fix-catalogs/dc-a2.png` (RU) shows the colon beside the capsule. The capsule edge is not visible yet (CC-09).

## 1.1 Lead header and root default board (CC-01, CC-04)

- Red: `LeadHeaderTests` on the original files: the header had no stepper or space button; at AX3 no board had a control under the title.
- Green: `-k LeadHeaderTests`: 3 tests pass (34 pt title, Personal or Личное as a 44 pt control, stepper labels, disabled next button, first caption "Difference · 1–24 Sep · in progress · Estimate", control below the title on every AX3 board).
- Render: `dc-b1.png` (light, L) and `dc-b2.png` (dark, xxL and AX3).
- Also green: ColorTokenTests `test_tint_text_keeps_a_non_color_cue`, `test_the_contrast_gate_passes`, `test_the_generated_region_is_current_and_the_removed_tokens_are_gone`.

## Declined findings

None yet.

## Hand-offs

None yet.
