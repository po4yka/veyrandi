# Evidence

Commands ran from the repository root on 2026-10-18.

## Slice 1: citation chips and the strip move

Test: `tools/tests/test_root_mockup_ai_citations.py` (7 tests: the card without a strip and the strip in the category Evidence only; the chip classes, number, tone, and accessible name; three rows, Show all, the sheet, focus return, collapse, and the retained result; a budget claim; the reset on a new answer and on Ask again; hidden mode; Russian).

Command: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_ai_citations.py'`

- Red (before the mockup edit): `Ran 7 tests in 1.761s`, `FAILED (failures=7)`. The failures were the missing `aie-cite` action and the strip still in the card.
- Green: `Ran 7 tests in 2.869s`, `OK`.

## Expectations changed on purpose

- `test_root_mockup_audit_oct14_as.py` (AS-27): the citation action is `aie-cite:` (not `aie-evidence:`), the chip prints its number in a sticker chip, and the 44 pt rule replaces the CSS counter rule.
- `test_root_mockup_p1.py`: the tests that opened the Evidence sheet from the citation open the rows first (`aie-cite:<claim>`, then `aie-evidence:<claim>`); the list of citation buttons reads `aie-cite:` with the numbers 1 to 5; a withheld claim has no `aie-cite` button; the hidden answer holds no `.strip` (was one empty track).
- `test_mockup_readiness_ai.py`: opens the rows before the sheet.
- `test_root_mockup_signature.py`: the answer card has no strip (two tests renamed to match: `test_answer_card_leads_with_its_sentence_then_source_without_the_strip`, `test_hidden_answer_has_no_strip_and_no_amounts`).

## Related modules

- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_audit_oct14_as.py'`: `Ran 28 tests in 11.450s`, `OK`.
- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_ai_provenance.py'`: `Ran 3 tests in 1.419s`, `OK`.
- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_ai_phase_line.py'`: `Ran 6 tests in 2.601s`, `OK`.
- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_signature.py'`: `Ran 150 tests in 112.375s`, `OK`.
- `python3 -m unittest discover -s tools/tests -p 'test_mockup_readiness_ai.py'`: `Ran 2 tests in 1.513s`, `OK`.
- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_p1.py' -k AiEvidence -k AiTrust`: `Ran 88 tests in 42.069s`, `OK`.
- `python3 tools/run-python-tests.py` (whole suite, under load from other sessions): `Ran 3027 tests in 190 workers; 2 failed workers; 0 import errors`. The two failed workers hold three failures that are not from this change: two script timeouts of 3000 ms under load (`test_seeded_account_names_follow_the_app_language_everywhere`, `test_category_and_numeric_query_survive_language_switch`), which pass alone (`Ran 1 test ... OK` each), and `test_test_lanes` (two tests, "Use Node 24.22.0: mise exec -- ./tools/check.sh", an environment requirement). `test_root_mockup_p1.py` and the AS-5 copy scan ran in this suite without a failure.

## Gates

- `./tools/openspec.sh validate refine-ask-ai-citations --strict --no-interactive`: valid.
- `git diff --check`: clean (tracked changes). The new files have no trailing whitespace.
- No color token changed; no token gate needed. The chip reuses `chip(id, text)` and the existing tones.

## Browser

Not run. No browser was available in this session, so the chip inside its 44 pt target, the rows on the card fill, wrapping at xxL and in Russian, and light and dark were not rendered. The Node harness checks markup, labels, and events only.

## Native

TDD for native code is not applicable: no Swift source changes. The handoff names the native candidate.

## Dropped task (2026-11-15)

This task did not run: "2.2 Render the answer in a browser (normal and larger text, light and dark) and record the result. Not run in this change: no browser was available." The owner retired the HTML mockups on 2026-11-15 (`retire-html-mockups`) and chose to archive this change first, so the task was removed from `tasks.md` at the archive.
