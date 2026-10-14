# Evidence

Production TDD is not applicable to this offline artifact. Node VM tests exercise templates and events. Layout is checked in headless Chrome renders (`.local-output/fix-ot/`, ignored). VoiceOver, native, and real-device checks are unrun.

Declined findings are listed here with the reason.

## OT-01 / AS-1 RU category Health

- Red: `python3 -m unittest tools.tests.test_root_mockup_audit_oct14_ot`: `tr('Health')` gave «Состояние работы» in RU.
- Fix: the Workflow profile page labels the run status with the new key "Run status" (RU «Состояние работы»); "Health" keeps «Здоровье».
- Green: the same module, 1 test passed.

## Estimates (owner decision 4; OT-05 mark, critic caption)

- Red: `python3 -m unittest tools.tests.test_root_mockup_audit_oct14_ot`: the Overview hero had no mark, the sentence said "spent an estimated", the readout figures had no mark, and the planned estimated row showed the word Estimated.
- Fix: the Overview hero, sentence, readout, Cash flow detail, Planning and Capital sentences, and planned estimated amounts use "≈" on the figure. The word Estimate stays once in the Overview caption. Its reason is in the Cash flow detail that the sentence opens (DESIGN.md of 2026-10-07 keeps the conversion basis out of an Info button on this card, so no Info button was added).
- Green: the same module, 2 tests. Existing tests that asserted the old wording changed with it (capital, cashflow, p1 occurrence, signature, taste_records); the assertions keep their strength.
- Root suite (all 44 modules that read root-screens.html, 1687 tests): all passed; one Chrome timeout under parallel load (`test_mockup_glass_review`) passed alone, 12 tests.
- Render: `.local-output/fix-ot/est-overview.png` (before: `base-overview.png`).
