## 1. Rule text

- [ ] 1.1 Change the chip rules of sections 2, 4, 9, and 10 of the design specification and add the dated entries to the decision log. Verify: `./tools/check-specs.sh` and the link check of `git diff --check`.
- [ ] 1.2 Add the chip light values to `docs/design/color-tokens.json` and the contrast check to `tools/color_tokens.py`. Verify: `python3 tools/color_tokens.py --check --gate` and the tool tests of `tools/tests/test_color_tokens.py` pass, with one new test that a too strong dark value fails.

## 2. Chip types

- [ ] 2.1 Add `LumenChipPlan` and `LumenChipCast` with no DEBUG condition. Verify: host tests of the geometry (the bead inside the capsule with one unit of space, the mirror in a right-to-left run order, the end of the light) and of the cast (front, turn, first frame equal to rest) pass.
- [ ] 2.2 Add `LumenChipPaint` with the glass form and the flat forms.

## 3. Sentence

- [ ] 3.1 Draw the chip of `SummarySentence` with the new types; select the form from the environment; remove the treatments, `lumenGemBoost`, and the chip typography styles. Verify: the package tests of `VeyrandiCardTests` and `VeyrandiTypographyTests` pass.
- [ ] 3.2 Add the cast to `SummarySentence` and keep the crossfade of the Difference text for a change of state. Verify: a host test of the kept entry, and a screen recording of the lab page cut into frames.
- [ ] 3.3 Change the English strings to the colon. Verify: the sentence tests of `VeyrandiCardTests` pass with the new text.

## 4. Lab

- [ ] 4.1 Remove the chip variants of the Lumen lab and keep one page with the production sentence. Verify: the lab opens each page in a Simulator build.

## 5. Evidence

- [ ] 5.1 Record the Difference card snapshot candidates, inspect each image, add the new cases (Values in dark appearance, a category chip at AX3, a right-to-left sentence, Increase Contrast); Reduce Transparency has no trait for a hosted render, so a host test holds its form selection, and run the class in comparison mode. Verify: `./tools/test-ios.sh snapshot VeyrandiSnapshotTests/DifferenceCardSnapshotTests` exit 0.
- [ ] 5.2 Capture the chip on each root that has a sentence in light and dark appearance on a Simulator.
- [ ] 5.3 Run `mise exec -- ./tools/lint.sh` and write `evidence.md`.
