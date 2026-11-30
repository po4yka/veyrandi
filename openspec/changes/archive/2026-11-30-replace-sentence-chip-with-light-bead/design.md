## Context

The sentence chip is drawn by `ChipRenderer`, a `TextRenderer` of `SummarySentence`. The default treatment is the sticker; the gem treatment is a prototype behind an environment value that only the Lumen lab sets. The lab has the selected form as DEBUG code: `LumenLabChipPlan` (geometry), `LumenLabChipPaint` and `LumenLabChipBead` (drawing), and `LumenLabChipMotion` (the cast). The [chip record](../../../../docs/design/lumen-elements-chip.md) has the measured values (Parts 5 to 7). The [integration record](../../../../docs/design/lumen-elements-integration.md) sets the gates.

Owner decisions that bind this change: look J is the direction; the gem is round with no tilt in the chip; the cast takes 0.45 s; only the hero of a root moves in a loop; the name uses the sentence size; the English connector is a colon.

## Goals / Non-Goals

**Goals:**

- One form of the chip in each summary sentence, with no switch between an old form and a new form.
- Geometry and motion math in types with no DEBUG condition and with host tests.
- Flat forms for Increase Contrast and Reduce Transparency.
- The cast between two sentences that can have different layouts.
- The name on the light keeps the text floor, held by the token gate.

**Non-Goals:**

- The entity mark of rows and tiles, the trip cover sticker, the card badge, and the wash of `lumenCard(hue:)` keep their forms. The owner decision keeps the tilt on the trip cover.
- The response to a device tilt. The chip reads the `lumenLight` environment value, which has the rest vector today. The light optics work sets that value later; the chip then follows with no change here.
- The light that fills the capsule while the hero is held (effect 2 of the record). It needs the held state of the hero, which another session changes now.
- Threads during the cast.

## Decisions

1. **Keep the `TextRenderer`.** The chip is a part of one wrapped paragraph and of one localized string. Section 2.4 of the record gives the alternatives and the reasons against them.
2. **Three types in `DesignSystem`.** `LumenChipPlan` computes the capsule, the bead, the direction, and the end of the light from the run bounds. `LumenChipCast` holds the role and the progress of a cast and derives the front and the turn. `LumenChipPaint` draws the ground and the bead into a `GraphicsContext`. The first two have no view state and get host tests. The text renderer is also in `DesignSystem`, because only the design system can set a blur.
3. **The name at the sentence size.** The chip text uses the font of the sentence, so `summaryChip` and `summaryCardChip` leave `VeyrandiTypography`. The capsule is the cap height and 0.2 em above and below it.
4. **The category chip has no trailing space in its text.** The light has no trailing edge, so a punctuation mark after the name must be flush to the last letter. The renderer extends the light 2.75 units after the name. A label chip keeps the trailing space, because its capsule is closed.
5. **Form selection in `SummarySentence`.** It reads `colorSchemeContrast` and `accessibilityReduceTransparency` and gives the paint one of three forms: lit, flat, flat with a line. No caller sets a treatment.
6. **The bead is a solid disc with a rim.** The lab drew a glass bead with seven layers. The owner saw it in the production sentence on 2026-11-29 and found it out of the style of the app. The production bead is the gem of the Lumen grammar: a solid body and a rim on the lit side. The trail of light is its caustic.
7. **The cast is one animatable view with two sentences.** A SwiftUI transition does not work here: a view that SwiftUI removes gets no more updates of its content, so the old sentence stayed complete above the new sentence for the full duration (seen in the frames of a recording). `SummarySentence` keeps the last entry (the chip, the text closure, and the mark after the chip) in a reference that is not observed. When the chip changes, the animatable view draws the old entry with the leaving role and the new entry with the arriving role, and one progress value drives the two on `Motion.settle(Motion.long)`. With Reduce Motion the old entry is not kept. The frame of the change removes an animation of the caller from the pair, so the progress does not move back from 1 to 0 on the curve of the caller. The state that starts the cast is the chip that the view last showed, held in view state; no flag is set in `body`, so a second evaluation of `body` cannot leave the cast at its first frame. A view that gets a new identity, as the Difference text does on a change of state, starts with no old entry, so a change of state stays a crossfade and a first view has no cast.
8. **Two layouts.** Each sentence draws its own chip line by the front. The runs before the chip: the old runs fade out in the first third of the cast and the new runs show at once, so equal words do not move. The lines after the chip line: the old runs fade out first and the new runs fade in after them, so two amounts are not at one place. The old bead fades in the last part of its turn, so it does not stay when the new bead is at another place or when the new sentence has no chip.
9. **Dark appearance value.** The lab value of the trail (0.60) gives the white name 3.3:1 on the lightest dark surface. The production value is 0.44, which gives 4.8:1. Light appearance keeps 0.71. The values are in the token source and the gate checks them; a host test compares the Swift constants with the token source.
10. **The sticker values stay for the trip cover only.** `NativeStickerStyle` moves next to the sticker shadow with the tilt and the shadow values. The keyline width and the glyph scale of the sentence sticker go.
11. **The lab page.** `LumenLabChipPage` shows the production `SummarySentence` with synthetic chips: the hues, the label tone, the card size, an accessibility text size, a right-to-left sentence, and a control that changes the category.

## Risks / Trade-offs

- The dark light is weaker than the lab picture. The floor of 4.5:1 is a gate, so the picture changes and the report states it.
- A second chip change during a cast starts a new cast from the complete chip; the old cast does not continue from its place.
- The cast draws two sentences with a blur for each letter in the wave for 0.45 s. No frame measurement exists; gate 7 of the integration record (the owner look on the device) is a separate step.
- A name in another script uses a fallback font with other metrics; only an Arabic name was rendered.
- In a right-to-left layout SwiftUI moves a text with a renderer to the right by the sum of the horizontal display padding (seen in the snapshot candidates; the sticker had the same offset of 12 pt). The renderer has no horizontal display padding there, so the end of the light can clip at the end of a line in a right-to-left sentence.
- The cast plays for each chip change while the sentence is on screen, also for one that the caller did not animate, for example new data after a sync.

## Migration Plan

No stored data changes. The project has no released version, so no compatibility path stays.
