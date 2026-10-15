# Evidence

Production TDD is not applicable to this offline artifact. Node VM tests exercise templates and events, and independent Decimal calculations check source amounts. Browser layout renders use the audit harness. Native acceptance is not claimed.

## Seeded record kind (coordinator item)

- Red: `python3 -m unittest discover -s tools/tests -p test_root_mockup_audit_r3_purchase.py`: `SeededRecordKindTests` failed (kind undefined).
- Fix: `deriveFixture` sets `kind` on every seeded record. Green: the same command, 2 tests OK.
