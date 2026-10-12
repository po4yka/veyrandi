# Evidence

This change affects DESIGN.md, the ios-html-mockup visual system reference, and the HTML
review artifact. TDD uses the artifact's generated markup and action boundary through
`tools/tests/mockup_runtime.cjs`. No Swift behavior changes; native TDD is not applicable.
The Node harness does not measure layout, color, or focus.

Baseline before the change: `python3 tools/run-python-tests.py` ran 1755 tests in 110
workers with 0 failed workers. `./tools/openspec.sh validate fix-mockup-taste-audit
--strict` passed.

## Task 1: owner decisions

Documentation only; TDD is not applicable. DESIGN.md section 2 records the compact tile
figure style, section 4 the secondary percent rule, and section 9 the chrome mask rule;
the visual system reference records the tile figure row and the mask rule. Checks:
`python3 tools/verify-skills.py` (33 skills verified), `test_design_index*.py` and
`test_skill_integrity.py` passed, `git diff --check` clean.
