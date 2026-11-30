## Why

The audit of the documents of the sentence chip (2026-11-30) found four defects, and the owner asked for their correction on 2026-11-30. Two requirements of `summary-card` did not say what a space change does to the chip. A chip of an account, a trip, or the Uncategorized category kept a translucent fill with Reduce Transparency. The identity of a sentence form used the description of an optional value. No test drew a frame of the cast.

## What Changes

- The requirements "Difference card motion" and "Chip replacement motion" state that the cast is the one animation of the card, and that a space change is a first view: no cast plays. The code has this behavior: the shell gets a new identity for each space.
- With Increase Contrast or Reduce Transparency, a chip of an account, a trip, or the Uncategorized category takes the flat opaque form of a category chip, with the color of the Uncategorized category.
- The identity of the flow sentence form names each side as `none`, `exact`, or `estimate`.
- Two snapshot cases are added: the Reduce Transparency form of a category chip and of an account chip, and the middle frame of the cast.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `summary-card`: the motion of the card on a space change, the cast with a change that has no animation, and the accessibility forms of each chip.

## Impact

- `Sources/VeyrandiUI/DesignSystem/LumenChipPaint.swift`, `Sources/VeyrandiUI/SummaryCard/SummarySentence.swift`, `Sources/VeyrandiUI/SummaryCard/DifferenceCard+Parts.swift`.
- `Tests/VeyrandiMotionTests/LumenChipMathTests.swift`, `Tests/VeyrandiCardTests/DifferenceRegressionTests.swift`, `SnapshotTests/DifferenceCardSnapshotTests.swift`, two new references, `tools/verify_recording.py`, and its test.
- `docs/adr/0019-design-system.md`, `docs/adr/0053-summary-card.md`, `docs/design/spec/04-modular-dashboard.md`, `docs/design/lumen-elements-chip.md`, `docs/testing.md`, `SnapshotTests/README.md`.
- No data, storage, privacy, or dependency change.
