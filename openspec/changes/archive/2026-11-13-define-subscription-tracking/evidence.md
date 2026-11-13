# Validation evidence

Observed 2026-10-11. Contract change with a mockup reference. Production TDD is not applicable: no Swift model, store, or screen was implemented. The native implementation stays in tasks 3.1 and 3.2.

## Delivered outcome

- Five added planning-model requirements with scenarios: decision points, the charge check, the usage review, the subscription type and overlap, and payment exposure.
- Defaults in `docs/product-decisions.md`; the type, the usage answer, and the account expiry in the domain and data models; scope and acceptance in F-060, F-062, and F-064.
- The DESIGN.md owner decision for the subscription review page and the subscription cost views.
- The root screen mockup aligned: the stored type (seeds, service templates, found candidates, custom subscriptions), the account-expiry decision point, and the scenario numbers of the specification (12.99 to 15.99 EUR from 2026-11-22, a 27.90 EUR charge against 24.90 EUR, two charges on 22 and 23 Sep, 30.00 GEL without a rate, a card that expires on 2026-10-31).

## Observed checks

- `./tools/openspec.sh validate define-subscription-tracking --strict --no-interactive`: valid.
- `./tools/openspec.sh validate --all --strict --no-interactive`: 46 passed, 0 failed.
- `python3 tools/verify-project.py` and `python3 tools/verify-skills.py`: passed.
- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_sub_track.py'`: 12 tests OK; `test_root_mockup_sub_setup.py`, `test_root_mockup_sub_viz.py`, `test_root_mockup_scenarios.py`, `test_design_index*.py`, and the P1 lane, hygiene, and subscription tests: OK.
- `git diff --check`: passed.
- `python3 tools/run-python-tests.py`: 1,638 tests in 103 workers; 4 workers failed with 11 errors, all in `test_root_mockup_signature` headless Chrome probes (Flow geometry, Ink lead rows, and Soft continuity motion), 10 of them `TimeoutExpired`. The machine had a load average near 400 from concurrent test runs of other sessions. A serial rerun of those classes also timed out before it finished. These probes passed in earlier runs today, and this change touches only the subscription lanes of the mockup; the result is unproven, not a pass.
- Not run: `./tools/lint.sh` and `swift test`, because this change has no Swift source.
