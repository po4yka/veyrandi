# Evidence

Commands ran from the repository root on 2026-10-18.

## Slice 1: the summary sentence and the quote fill

Test: `tools/tests/test_root_mockup_review_summary.py` (15 tests).

- Red (before the edit): `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_review_summary.py'` ran 14 tests with 11 failures. The summary read "Found 2 items in your text" and "Found 3 items in your text", it had no chip and no figure spans, and the `.rec-span` rule still used `var(--fill)`. The tests for the legend, the cards without animation, and the quote text passed because that behavior already existed.
- Green: the same command: `Ran 15 tests in 71.707s, OK` (15 tests after the no-drafts-left test was added; the 14-test run was `OK` before it).
- Contrast of the quote fill (label color over `color-mix(in srgb, var(--tint) 14%, transparent)`, every palette in `color-tokens.json`, every listed surface): worst 15.2:1 light, 10.5:1 dark, 14.8:1 Increase Contrast light, 8.2:1 Increase Contrast dark. Floors are 4.5:1 and 7:1. No token changed.

## Expectations changed on purpose (`test_root_mockup_records.py`)

- `test_review_lists_a_card_per_item_with_marks_and_saves_the_selected_ones_together`: the summary is "Three items: coffee €4.50, taxi €12.00, and salary €2,400.00." instead of "Found 3 items in your text".
- `test_not_understood_spans_can_be_added_manually_or_ignored`: "Two expenses: coffee €4.50 and taxi €12.00. 1 not understood." instead of "2 items found, 1 not understood"; "Two expenses: coffee €4.50 and taxi €12.00." and "Two expenses: coffee €4.50 and Bank €9.50." instead of "Found 2 items in your text"; the order check compares the Not understood group with the first card, because the sentence now names coffee before the group.
- `test_russian_messages_never_show_a_double_period_after_an_abbreviated_month`: the ellipsis check reads `recFoundSome`, because `recFound` is removed with the header.

## Other modules

- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_records.py'` (full, background): `Ran 454 tests in 1324.633s, OK`.
- `-p 'test_root_mockup_voice_stage.py'`: `Ran 2 tests, OK`.
- `-p 'test_root_mockup_voice_transcript.py'`: `Ran 8 tests, OK`.
- `-p 'test_root_mockup_taste_records.py'`: `Ran 11 tests, OK`.
- `-p 'test_root_mockup_audit_oct14_as.py'`: `Ran 28 tests`. Two full runs under load showed 1 and 3 failures, each with `Script execution timed out after 3000ms` on analytics tests (a different set each time). The failing tests pass alone (`-k` on the four names: `Ran 4 tests, OK`), and the module passed its first run with the personal-facts test alone on the unmodified HEAD file. Not related to the review; the machine was shared with other sessions.
- `-p 'test_root_mockup_signature.py'`: `Ran 150 tests`, one failure: `SoftContinuityMotionTests.test_no_literal_curve_or_time_is_left_in_any_motion_of_the_file`, caused by the uncommitted scan-band code of another session, as known before this change.

## Gates

- `./tools/openspec.sh validate sentence-review-drafts-summary --strict --no-interactive`: valid.
- `git diff --check`: clean.

## Browser

Not run. No browser was available in this session. The sentence at 22 pt in the sheet width with the sticker chip and its hanging period, wrapping of long names and of the Russian sentence, the quote fill on each palette, dark, xxL, and AX sizes are not observed. Only rendered markup, events, and stylesheet text through the Node harness were checked.

## Native

TDD for native code is not applicable: no Swift source changes. The native candidate is in the root handoff section "Review drafts: the summary sentence (2026-10-18)".

## Dropped task (2026-11-15)

This task did not run: "2.2 Render the review in a browser (EN and RU, light and dark, xxL) and record it. Not run: no browser was available in the session that made this change." The owner retired the HTML mockups on 2026-11-15 (`retire-html-mockups`) and chose to archive this change first, so the task was removed from `tasks.md` at the archive.
