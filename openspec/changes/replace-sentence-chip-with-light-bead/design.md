## Context

The sentence chip is drawn by `ChipRenderer`, a `TextRenderer` of `SummarySentence`. The default treatment is the sticker; the gem treatment is a prototype behind an environment value that only the Lumen lab sets. The lab has the selected form as DEBUG code: `LumenLabChipPlan` (geometry), `LumenLabChipPaint` and `LumenLabChipBead` (drawing), and `LumenLabChipMotion` (the cast). The [chip record](../../../docs/design/lumen-elements-chip.md) has the measured values (Parts 5 to 7). The [integration record](../../../docs/design/lumen-elements-integration.md) sets the gates.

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
2. **Three types in `DesignSystem`.** `LumenChipPlan` computes the capsule, the bead, the direction, and the end of the light from the run bounds. `LumenChipCast` holds the role and the progress of a cast and derives the front and the turn. `LumenChipPaint` draws the ground and the bead into a `GraphicsContext`. The first two have no view state and get host tests.
3. **The name at the sentence size.** The chip text uses the font of the sentence, so `summaryChip` and `summaryCardChip` leave `VeyrandiTypography`. The capsule is the cap height and 0.2 em above and below it.
4. **The category chip has no trailing space in its text.** The light has no trailing edge, so a punctuation mark after the name must be flush to the last letter. The renderer extends the light 2.75 units after the name. A label chip keeps the trailing space, because its capsule is closed.
5. **Form selection in `SummarySentence`.** It reads `colorSchemeContrast` and `accessibilityReduceTransparency` and gives the paint one of three forms: glass, flat, flat with a line. No caller sets a treatment.
6. **The cast is a transition of the sentence.** The sentence view gets the chip as its identity. The removed view gets the leaving role and the inserted view gets the arriving role through an animatable modifier that writes a `LumenChipCast` into the environment. The transition has its own animation, `Motion.settle(Motion.long)`, so the cast does not depend on an animation of the caller. The identity of the state and the form is outside it and keeps the opacity transition, so a state change is a crossfade and a first view has no cast. With Reduce Motion the transition is the identity transition.
7. **Two layouts.** The old sentence and the new sentence are both on screen during the cast. Each draws its own chip line by the front. The other runs of the old sentence fade out in the first third of the cast; the other runs of the new sentence show at once. When these runs are equal, nothing moves.
8. **Dark appearance values.** The lab values of the trail (0.60) and the focus spot (0.55) give the white name 2.0:1 on the lightest dark surface. The production values are 0.38 and 0.10, which give 4.6:1. Light appearance keeps 0.71 and 0.85. The values are in the token source and the gate checks them.
9. **The sticker values stay for the trip cover only.** `NativeStickerStyle` moves next to `NativeCoverSticker` with the tilt and the shadow values. The keyline width and the glyph scale of the sentence sticker go.
10. **The lab page.** `LumenLabChipPage` shows the production `SummarySentence` with synthetic chips: the hues, the label tone, the card size, an accessibility text size, a right-to-left sentence, and a control that changes the category.

## Risks / Trade-offs

- The dark light is weaker than the lab picture that the owner accepted. The floor of 4.5:1 is a gate, so the picture changes and the report states it.
- The cast draws two sentences with a blur for each letter in the wave for 0.45 s. No frame measurement exists; gate 7 of the integration record (the owner look on the device) is a separate step.
- A name in another script uses a fallback font with other metrics; only an Arabic name was rendered.
- The transition animation plays for a chip change that the caller did not animate, for example new data after a sync while the sentence is on screen.

## Migration Plan

No stored data changes. The project has no released version, so no compatibility path stays.
