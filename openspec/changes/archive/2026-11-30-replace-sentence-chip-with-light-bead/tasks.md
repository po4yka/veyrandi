## 1. Rule text

- [x] 1.1 Change the chip rules of sections 2, 4, 9, and 10 of the design specification and add the dated entries to the decision log. Verify: `./tools/check-specs.sh` and the link check of `git diff --check`.
  - Evidence (2026-11-29): `./tools/check-specs.sh` exit 0; `git diff --check` exit 0.
- [x] 1.2 Add the chip light values to `docs/design/color-tokens.json` and the contrast check to `tools/color_tokens.py`. Verify: `python3 tools/color_tokens.py --check --gate` and the tool tests of `tools/tests/test_color_tokens.py` pass, with one new test that a too strong dark value fails.
  - Evidence (2026-11-29): gate exit 0; `mise exec -- python3 tools/run-python-tests.py` exit 0, 607 tests, with two new gate tests.

## 2. Chip types

- [x] 2.1 Add `LumenChipPlan` and `LumenChipCast` with no DEBUG condition. Verify: host tests of the geometry (the bead inside the capsule with one unit of space, the mirror in a right-to-left run order, the end of the light) and of the cast (front, turn, first frame equal to rest) pass.
  - Evidence (2026-11-29): `./tools/test-ios.sh unit VeyrandiMotionTests/LumenChipMathTests` exit 0, 11 tests.
- [x] 2.2 Add `LumenChipPaint` with the lit form and the flat forms.
  - Evidence (2026-11-29): Simulator images of the three forms (`sheet-forms.png`, `p3-light-1.png`, `p3-dark-1.png`).

## 3. Sentence

- [x] 3.1 Draw the chip of `SummarySentence` with the new types; select the form from the environment; remove the treatments, `lumenGemBoost`, and the chip typography styles. Verify: the package tests of `VeyrandiCardTests` and `VeyrandiTypographyTests` pass.
  - Evidence (2026-11-29): the unit lane with the Difference card suites, `FontRegistrationTests`, and `trackingScalesWithTheFont()` exit 0.
- [x] 3.2 Add the cast to `SummarySentence` and keep the crossfade of the Difference text for a change of state. Verify: a host test of the kept entry, and a screen recording of the lab page cut into frames.
  - Evidence (2026-11-29): host test `memory`; frames of the plain cast and of the cast in an animation of the caller (`sheet-cast-final.png`).
- [x] 3.3 Change the English strings to the colon. Verify: the sentence tests of `VeyrandiCardTests` pass with the new text.
  - Evidence (2026-11-29): `DifferenceValuesTests`, `DifferenceLargestTests`, `DifferenceRegressionTests`, and `catalogHasBothLanguages()` pass.

## 4. Lab

- [x] 4.1 Remove the chip variants of the Lumen lab and keep one page with the production sentence. Verify: the lab opens each page in a Simulator build.
  - Evidence (2026-11-29): the Simulator build exit 0; the chip page and the pages of the reserve, the spectrum, the fan, the hem, the day line, the goal, the current, and the four loops opened (`sheet-lab-pages.png`, `lab-fan.png`).

## 5. Evidence

- [x] 5.1 Record the Difference card snapshot candidates, inspect each image, add the new cases (Values in dark appearance, a category chip at AX3, a right-to-left sentence, Increase Contrast); Reduce Transparency has no trait for a hosted render, so a host test holds its form selection. Run the class in comparison mode. Verify: `./tools/test-ios.sh snapshot VeyrandiSnapshotTests/DifferenceCardSnapshotTests` exit 0.
  - Evidence (2026-11-30): the candidates were recorded three times and inspected after the first and the last run. The comparison of the final references on the tree with `main` merged: exit 0, 17 of 17 (`tests-snapshot-20261129T200823Z-41894.log`).
- [x] 5.2 Capture the chip on each root that has a sentence in light and dark appearance on a Simulator.
  - Evidence (2026-11-29): `sheet-roots.png`: Overview (with the chip), Planning, and Capital (sentences with no chip).
- [x] 5.3 Run `mise exec -- ./tools/lint.sh` and write `evidence.md`.
  - Evidence (2026-11-29): lint exit 0 (`prod-lint-9.log`).
