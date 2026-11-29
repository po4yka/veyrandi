## Why

The inline chip of a summary sentence is a sticker today: a tilted tile with a keyline and a shadow in a capsule with a flat tint. The owner selected a new form in the Lumen lab on 2026-11-29: a round glass bead with a trail of light, and a cast when the category changes ([chip record](../../../docs/design/lumen-elements-chip.md), [integration record](../../../docs/design/lumen-elements-integration.md) sections 4 and 9). The form is DEBUG code in the lab only. This change puts it into each summary sentence of the app.

## What Changes

- The chip of a category shows a round bead of the category color with no tilt and an open trail of light. A chip of an account, a trip, or the Uncategorized category shows a neutral bead on the closed neutral fill.
- The name in the chip uses the size and the weight of the sentence (owner decision 2026-11-29). It replaces Geist Medium at 0.86 of the sentence size.
- **BREAKING** The sticker treatment, the flat treatment, and the gem prototype treatment leave the sentence. `SummaryChipTreatment`, its environment value, `lumenGemBoost`, and the typography styles `summaryChip` and `summaryCardChip` are removed. The trip cover keeps its sticker with the tilt of 6 degrees.
- Increase Contrast and Reduce Transparency get a flat form: a flat disc and an opaque closed capsule.
- In a right-to-left layout the bead is at the right end and the light goes to the left.
- A change of the chip while the sentence stays on screen plays the cast (0.45 s, settle curve). It replaces the crossfade of the whole text.
- When an amount follows a chip, the English strings use a colon, as the Russian strings do (owner decision 2026-11-29, which confirms the rule of 2026-10-14).
- The token source stores the peak values of the chip light, and the token gate checks the contrast of the name on the light.
- The chip variants of the Lumen lab are removed. One lab page stays: the production sentence with synthetic chips and a control that changes the category.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `summary-card`: the form of the inline chip, its accessibility forms, the cast, and the English connector.
- `color-system`: the chip light values in the token source and their contrast check; the category chip scenario.
- `typography`: the chip text uses the face of the sentence.

## Impact

- `Sources/VeyrandiUI/SummaryCard/SummarySentence.swift`, `DifferenceCard+Parts.swift`, `DifferenceSentence+Text.swift`, `DifferenceSentence+String.swift`, `Story/NativeMonthStoryBody.swift`, `Resources/Localizable.xcstrings`.
- New files in `Sources/VeyrandiUI/DesignSystem`: the chip geometry, the chip paint, and the cast. `LumenGemPaint.swift` keeps only the light vector value.
- `Sources/VeyrandiUI/VeyrandiTypography.swift`, `Marks/NativeEntityMark.swift` (the sticker values of the trip cover move to it), `DesignSystem/NativeStickerShadow.swift`.
- `docs/design/color-tokens.json`, `tools/color_tokens.py`, and its tests.
- `docs/design/spec/02`, `04`, `09`, `10`, `docs/design/decision-log.md`.
- The lab files `LumenLabChip*.swift` and the gem rows of `LumenLabGallery.swift`.
- The thirteen `DifferenceCardSnapshotTests` references change, and new cases are added.
- No data, storage, privacy, or dependency change.
