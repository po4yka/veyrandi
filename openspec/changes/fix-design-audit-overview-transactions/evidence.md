# Evidence

Production TDD is not applicable to this offline artifact. Node VM tests exercise templates and events. Layout is checked in headless Chrome renders (`.local-output/fix-ot/`, ignored). VoiceOver, native, and real-device checks are unrun.

Declined findings are listed here with the reason.

## OT-01 / AS-1 RU category Health

- Red: `python3 -m unittest tools.tests.test_root_mockup_audit_oct14_ot`: `tr('Health')` gave «Состояние работы» in RU.
- Fix: the Workflow profile page labels the run status with the new key "Run status" (RU «Состояние работы»); "Health" keeps «Здоровье».
- Green: the same module, 1 test passed.
