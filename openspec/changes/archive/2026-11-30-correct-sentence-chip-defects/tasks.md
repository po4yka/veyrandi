## 1. Requirements

- [x] 1.1 State in the two motion requirements of `summary-card` that a space change is a first view and that the cast is the one animation of the card. Verify: `./tools/openspec.sh validate correct-sentence-chip-defects --strict --no-interactive` and `./tools/check-specs.sh`.
  - Evidence (2026-11-30): `validate --strict` valid; `./tools/check-specs.sh` exit 0.

## 2. Code

- [x] 2.1 Select the fill of a chip from the form and the tone in `LumenChipPaint`, so that a neutral chip takes the flat form with Reduce Transparency and Increase Contrast. Verify: the host test `fillSelection` of `LumenChipMathTests`, and `python3 tools/color_tokens.py --check --gate`.
  - Evidence (2026-11-30): `./tools/test-ios.sh unit VeyrandiMotionTests/LumenChipMathTests VeyrandiCardTests/DifferenceRegressionTests` exit 0, 19 of 19; token gate exit 0.
- [x] 2.2 Make the form identity of the flow sentence from the values of its sides. Verify: the host test `flowForm` of `DifferenceRegressionTests`.
  - Evidence (2026-11-30): the same unit run, test `flowForm`.

## 3. Snapshot references

- [x] 3.1 Add the cases `testSentenceReduceTransparency` and `testSentenceCastMiddle` to `DifferenceCardSnapshotTests` and to `CARD_CASES`. Verify: record the candidates, inspect each new image, and run the comparison lane for the class.
  - Evidence (2026-11-30): `./tools/record-snapshots.sh` exit 0 with 73 candidates, two new files inspected; `./tools/test-ios.sh snapshot VeyrandiSnapshotTests/DifferenceCardSnapshotTests` exit 0, 19 of 19.

## 4. Documents

- [x] 4.1 Bring the ADR entries, section 4, the chip record, `docs/testing.md`, and `SnapshotTests/README.md` level with the correction. Verify: `mise exec -- ./tools/lint.sh` and `python3 -m unittest tools.tests.test_repository_rules`.
  - Evidence (2026-11-30): `mise exec -- ./tools/lint.sh` exit 0; `python3 -m unittest tools.tests.test_repository_rules` exit 0.
