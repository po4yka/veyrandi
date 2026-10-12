# RV4 — Ask AI Cancel focus, dead CSS, and wrapped segment rows (review of R12 and R3)

Review findings: (medium) `orb-cancel` focused `[data-action="orb-start"]`, which R12 moved
out of the app layer, so focus was lost after Cancel; (low) the `orb-start` page CSS was
dead; (low) the ±8 pt segment hit area could overlap the row above when a `.seg` wraps.

Fix: after Cancel, focus moves to the query field or, without it, to Back. The dead
`orb-start` rules are removed. A wrapped `.seg` has a 16 pt row gap, so the hit areas of two
rows do not overlap.

TDD: `AskAiPageTests.test_cancel_of_the_processing_example_keeps_focus_on_the_page`. Red:
focus did not reach the query field or Back (`{'id': '', 'action': 'orb-cancel'}`). Green:
focus on `ai-query` or `ai-back`. `SegmentedControlTests` stays green.

Updated test: `test_root_mockup_p1.FixAiTests.test_the_processing_example_is_offered_only_on_an_empty_conversation_and_the_composer_is_44_pt`
required the `orb-start` page CSS. R12 moved that control to the review panel, so the test
now requires that the app-layer rule is absent.
