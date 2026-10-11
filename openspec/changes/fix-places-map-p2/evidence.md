# Evidence

TDD applicability: this change is a design artifact with no production behavior. The template tests still ran red before green.

## Tests

- The new and changed Places tests ran against the P1 mockup (commit 837c0dc5). Result: red, with 8 failures:
  - a list row still opened the records sheet;
  - the list had a space menu and no filters existed;
  - the category was not named "Mostly Groceries";
  - the address shared a line with the category;
  - the Russian month was "сен";
  - the scope status said "partial fixture";
  - there was no location button and no split of Not on the map.
- After the change, `python3 -m unittest tools.tests.test_root_mockup_places tools.tests.test_root_mockup_records.RecordsAttachmentLocationTests tools.tests.test_root_mockup_records.RecordsS7RussianTests` passed: 37 tests.

## Browser

- Before the change, Chrome measured the summary card at 133 to 172 pt and a place card at 215 to 381 pt. That is why the detent is capped at a third of the map.
- First sweep after the change: 576 states, with 88 problems.
  - At compact xxL, the Riverside Kitchen and Central Market pins overlapped.
  - With location allowed, the location button covered Old Town Bistro.
  - Fixes: Riverside Kitchen moved from y 30 to y 24 in the synthetic fixture, and the button moved into the attribution row inside the measured safe area.
- Second sweep: 576 states (6 profiles, 2 text sizes, 2 languages, 3 location states, the summary and 7 places), 0 problems.
  - No pin and no person's position under the toolbar or the card with the attribution row.
  - No two pins overlap.
  - One card height for each configuration.
  - The detent is at most a third of the map.
  - The pin region is 200 to 672 pt.
- iPad 11 portrait: the focused place name has `outline-style: none` with `:focus-visible`.
- The filter chip remove button had no style outside the Categories sheet. The `.an-fx` rule now also applies in `.spm-chips`.
- `token-matrix.py --fail-only`: 15 advisory warnings, the same set as before this change.
- Not checked: VoiceOver output, dark mode renders of the new controls, Reduce Motion on the card crossfade.

## Integration

- `./tools/openspec.sh validate fix-places-map-p2 --strict --no-interactive`: valid (skip_specs).
- `./tools/check.sh`: passed. The Python suite ran 1584 tests, OK. The Swift package tests passed (1702 VeyrandiCoreTests in 280 suites). Production line coverage was 93.12%, above the 92.77% floor. Lint and the project, skills, and privacy manifest checks passed.
- `git diff --check`: clean.
