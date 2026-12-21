# Lumen elements: the sentence chip (2026-11-28)

Status: a dated design record. It is not a rule. Parts 1 to 7 are the history of the audit and of six rounds in the Lumen lab (2026-11-28 and 2026-11-29); each "today" and each plan in them describes the code before the build. [Part 8](#part-8-the-chip-in-the-app-2026-11-29) states what the app has. [DESIGN.md](../../DESIGN.md) section 4 (Chip) and section 10 (Chip change) own the rules, and the `summary-card`, `color-system`, and `typography` specifications own the requirements. The [Lumen elements plan](lumen-elements-plan.md) owns the grammar.

## State (2026-11-30)

- **In the app:** the round bead in a neutral capsule (the open trail of light went on 2026-12-21, [section 4](spec/04-modular-dashboard.md#summary-sentence-card)), the flat forms for Increase Contrast and Reduce Transparency, the mirror for a right-to-left layout, the cast on a chip change, the name at the sentence size, and the colon before an amount in English. [Part 8](#part-8-the-chip-in-the-app-2026-11-29) has each point.
- **Open, owner:** the owner rejected the glass bead of [7.2](#72-the-glass-bead) and has not yet said if the solid disc that replaced it agrees with the style of the app. The owner has not seen the chip on a device in motion.
- **Open, not built:** the light that fills the capsule while the hero is held, the continue rule of an interrupted cast, and a response to the device tilt (the chip reads the `lumenLight` environment value, and nothing sets it).
- **Removed from the code:** `SummaryChipTreatment` and its environment value, `lumenGemBoost`, the gem paint functions of `LumenGemPaint` (the file keeps only `lumenLight`), the typography styles `summaryChip` and `summaryCardChip`, and the lab files `LumenLabChip.swift`, `LumenLabChipSentence.swift`, `LumenLabChipGlass.swift`, and `LumenLabChipMotion.swift`. The parts below name them as they were.
- **Code:** `Sources/VeyrandiUI/DesignSystem/SummarySentence.swift` (the view and the cast) and `Sources/VeyrandiUI/DesignSystem/LumenChipPlan.swift`, `LumenChipPaint.swift`, and `LumenChipRenderer.swift`. The reasons of the code decisions are in [ADR 0053](../adr/0053-summary-card.md) and [ADR 0019](../adr/0019-design-system.md). The lab page `gem` (`-lumen-lab gem`) shows the production sentence with synthetic chips and two controls that change the category.

## Question

Why does the gem prototype of the sentence chip not read as a better element than the sticker of today, and how must the chip be built from zero so that it agrees with the light optics grammar and has a good finish?

## Method and limits

- Read: `Sources/VeyrandiUI/DesignSystem/SummarySentence.swift`, `SummaryChip.swift`, `DifferenceSentence+Text.swift`, `Localizer.swift`, `Sources/VeyrandiUI/DesignSystem/LumenGemPaint.swift`, `LumenSurface.swift` (`LumenBadge`, `lumenCard(hue:)`), `Sources/VeyrandiUI/Marks/NativeEntityMark.swift`, the gem page of `LumenLabGallery.swift`, each call site of `SummarySentence`, the sticker paragraph of section 9, the Summary sentence card rules of section 4, and Part 1.3, R1, 3.5, and 4.4 of the plan.
- Measured: pixel values of `sim/gem-light.png` and `sim/gem-dark.png` (iPhone 17 Pro Max Simulator, 3 px for each point, default text size) in the evidence folder of the plan session. Each geometry value of Part 1 comes from these two images.
- Compared: the 13 reference images of `DifferenceCardSnapshotTests` with the 13 images that the plan session rendered on the base commit `7d6edf548`.
- Tested on the host: a five-case SwiftUI probe for the text color defect, and the currency format of eight locales.
- Built: throwaway target looks in the debug gallery (`LumenLabChip.swift`, `LumenLabChipPage.swift`) in six rounds, rendered on the iPhone 18 Pro Simulator in light and dark appearance.
- Not done: no render on a device, no tilt from a real device attitude, no frame measurement, no reference research in other products (the owner decisions fix the direction, and the variants differ only in the place of the caustic), and no test file for the lab code.

## Summary

1. The gem prototype is the sticker with three edges changed by less than 2 pt each. Its one new part, the caustic, is not visible, so the four gallery rows are one picture.
2. The caustic fails in the drawing, not only in the alpha value. The light vector throws it down, out of a capsule that is a horizontal strip; its limit is the flat value of today, so it can only remove color; and it uses the dark body color, which gives a gray stain on a light page.
3. The gray name and the gray amounts are a code defect on `main` since commit `be9e22a50` (2026-11-26). The reference images are correct for the data spans. The correction is small and must come first.
4. The line with "€." alone is a defect of the gallery text only. An amount of the product has no break point.
5. No code selects the flat chip for Increase Contrast or Reduce Transparency, and no code mirrors the tilt or the light for a right-to-left layout.
6. The plan keeps the `TextRenderer` and builds the chip from one geometry type and one paint type. The recommended look is a pool inside the capsule in the lit color of the category, with a smaller gem that is concentric with the round cap. It was rendered in light and dark appearance, in four hues, with the label tone, and in a right-to-left layout. The name on the pool has a contrast of 9.6:1 or more in light appearance and 5.15:1 or more in dark appearance.
7. A second round ([Part 3](#part-3-directions-after-look-a-second-round-2026-11-28)) proposes a stronger target: no capsule, and the name in a slab of light that the gem casts, with the lean of the light vector. It also proposes four behaviors that make the chip the legend and the readout of the hero.
8. A third round ([Part 4](#part-4-soft-native-forms-third-round-2026-11-29)) answers the owner finding that the tilted tile and the leaning slab are angular and not native. It recommends the capsule with its pool and a round gem that is concentric with the cap, with no tilt.
9. A fourth round ([Part 5](#part-5-the-spacing-of-the-gem-fourth-round-2026-11-29)) measures each space of that form and corrects three defects: the glyph was too large for a circle, it was 1.2 pt above the center, and the space to the name was too wide.
10. A fifth round ([Part 6](#part-6-identity-and-motion-fifth-round-2026-11-29)) answers the owner finding that the corrected form looks default. The identity comes from the material and the behavior, not from the outline: the gem is a glass bead, the capsule is an open trail of light, and a change of the category plays a new cast. This is the current recommendation.
11. A sixth round ([Part 7](#part-7-the-glass-and-the-cast-second-pass-sixth-round-2026-11-29)) builds the glass and the cast again, because the owner found them too simple. The bead has seven optical layers. The cast is one motion with one front: the bead turns as a ball, the new light removes the old light, and the letters change below the front.

## Part 1. Audit

### 1.1 What the code draws today

`SummarySentence` builds one `Text`. The chip is a run group with the `ChipMark` attribute: a no-break space with a kerning of 1.4 pt, the glyph image (`ChipGlyphMark`), a no-break space, the name with a word joiner between each two characters, and a second no-break space with kerning. `ChipRenderer` (a `TextRenderer`) fills a capsule behind the run group and draws the tile under the glyph run. `ViewThatFits` selects this form only when the chip and the punctuation after it fit on one line; if not, the sentence shows the plain form: the glyph in the category color and the words, with no capsule and no renderer.

Measured values at the lead size (sentence: Geist SemiBold 22 pt; chip: Geist Medium 19 pt):

| Part | Value | Source in the code |
| --- | --- | --- |
| Cap height of the sentence text | 15.7 pt | The font |
| Cap height of the chip name | 13.3 pt | The font |
| Capsule height | 23.3 pt | The typographic bounds of the chip runs (ascent plus descent of the 19 pt font) |
| Space above the cap line of the name | 6.0 pt | The same bounds |
| Space below the baseline of the name | 4.0 pt | The same bounds |
| Capsule width for "Housing" | 111 pt | The run widths |
| Tile side | 18.2 pt | 0.92 of the height of the glyph run |
| Box of the tilted tile | 20.0 pt to 20.7 pt | The tilt of 6 degrees |
| Space between the tilted tile and the top or the bottom of the capsule | 1.7 pt | No rule |
| Space between the tilted tile and the leading end of the capsule | 6.7 pt | The no-break space and its kerning |
| Space between the tile and the name | 6.3 pt | The no-break space |
| Space between the name and the trailing end | 8.3 pt | The no-break space and its kerning |
| Tile corner radius | 0.34 of the side | `drawSticker` |
| Glyph | 0.68 of its text size, Medium weight | `NativeStickerStyle.glyphScale` |

Colors in the gallery image, sRGB, light appearance. The page is (223, 227, 249).

| Row | Capsule near the tile | Capsule at the trailing end | Name |
| --- | --- | --- | --- |
| Sticker | (210, 202, 222) | (210, 202, 222) | (95, 93, 103) |
| Gem, 1 times | (213, 206, 228) | (218, 217, 241) | (96, 95, 106) |
| Gem, 2 times | (204, 191, 211) | (219, 217, 239) | (95, 92, 103) |
| Gem, 3 times | (195, 176, 193) | (218, 218, 239) | (93, 90, 100) |

Dark appearance. The page is (15, 25, 49). Sticker capsule: (60, 48, 72). Gem at 1 times: (48, 41, 60) near the tile and (28, 33, 55) at the trailing end. Gem at 3 times: (105, 66, 78) and (26, 28, 45). Name: (173, 169, 184).

### 1.2 Why the four rows are one picture

1. **The differences are smaller than 2 pt.** Between the sticker and the gem, these parts change: a keyline of 1.5 pt, a shadow of 3 pt, and a rim of 1 pt. These parts do not change: the capsule shape and size, the tile size, color, radius, and tilt, the glyph, the name, and each space. On a tile of 18 pt in a sentence of 22 pt, the eye sees the same block.
2. **The one new idea is not visible.** The caustic is the only part that the sticker does not have. At the value of today it makes the capsule weaker, not stronger ([1.5](#15-the-caustic)).
3. **The three strengths change only a small area.** The strength multiplies the peak only. The peak is below the tile and at the bottom edge of the capsule. The far value does not change, so the trailing two thirds of the capsule are equal in the three rows: (218, 217, 241), (219, 217, 239), and (218, 218, 239).
4. **The row has one gray.** The name and the two amounts have the same gray as the connective words ([1.6](#16-the-text-color)). The chip does not stand out as data, and the tile is the only color in the row. The tile is a dark red square, so the row does not become more colorful with the gem.
5. **The gem lost two edges and got none that the eye can see.** The keyline and the shadow separated the tile from the capsule. The rim is white at 60 % on a stroke that is half outside the tile, on a page that is almost white. In light appearance it shows only as a soft top edge.

### 1.3 The capsule

- **Color.** The fill is the category color at 14 % (light) or 22 % (dark), with normal blending. In light appearance the category color is dark, because the white glyph on the tile needs contrast: Housing is `#86323E`. A dark red at 14 % on the page (223, 227, 249) gives (210, 202, 222). The red channel goes down by 13, the green by 25, and the blue by 27. The result is darker than the page and has less blue. It reads as a gray stain on a lavender page, not as a tint of red. This is the "gray and muddy" look. A wash made from the body color cannot be colorful in light appearance at a low strength; a caustic needs a lighter color with more chroma than the body.
- **Height.** 23.3 pt is the sum of the ascent and the descent of the chip font. No rule sets it. It is 1.06 of the sentence size and 1.48 of the sentence cap height. It leaves about 3 pt to the descenders of the line above and about 6 pt to the cap line of the line below, which is sufficient.
- **Baseline.** The name is 1 pt below the optical center: 6.0 pt above its cap line and 4.0 pt below its baseline. The descender of "g" comes to less than 0.5 pt from the bottom edge of the capsule.
- **Inner space.** The tile is 6.7 pt from the leading end and 1.7 pt from the top and the bottom. The center of the tile is 16.9 pt from the leading end, and the center of the round cap is 11.7 pt from it. The tile is thus not concentric with the cap: it is tight to the long edges and loose to the end. The trailing space of 8.3 pt is correct for a cap radius of 11.7 pt.
- **Radius.** The capsule has a full radius, which is correct. `rect.height / 2` with the continuous style gives a circle cap.
- **Two type sizes.** The name is Geist Medium at 19 pt next to Geist SemiBold at 22 pt. Section 4 sets this (0.86 of the sentence size). With the gray of [1.6](#16-the-text-color) the name looks weaker than each word around it, which is the opposite of the rule "data spans use the label color".

### 1.4 The tile

- **Size.** The side is 18.2 pt: 1.16 of the sentence cap height and 1.37 of the cap height of the name. The tilted tile fills 0.86 of the capsule height. A tilted body needs free space around it; with 1.7 pt the corners almost touch the capsule edge, and the tilt reads as an alignment defect. The owner keeps the tilt, so the tile must be smaller or the space must be larger.
- **Glyph.** The glyph is the chip text size multiplied by 0.68, at the Medium weight. The scale also makes the stroke thinner: 1.0 pt (3 px), next to stems of 2.2 pt in the name and 2.7 pt in the sentence text. The symbol files have the Ultralight, Regular, and Black masters, so a heavier weight is available with no new artwork.
- **Tilt.** -6 degrees with no mirror for a right-to-left layout. At this size the tilt moves the end of each edge by about 1 pt. It reads as intended only when the tile has an equal free space on each side.
- **Rim.** `LumenGemPaint.rim` strokes the full tile path with a line of 1 pt, centered on the path, with a linear gradient from white at 60 % (light) or 35 % (dark) to clear. R1 and the grammar ask 1 px at 35 % and 20 %. Half of the line is outside the tile. In light appearance the outer half is white on an almost white capsule; the inner half makes the top edge of the tile soft. In dark appearance the tile is `#D57981` and a white line at 35 % on it is not visible.
- **The lost keyline.** In light appearance the dark tile on the light capsule has sufficient contrast with no keyline. In dark appearance the sticker has a keyline of `#1C1C1E` around a light tile on a dark capsule, so the keyline was a weak dark line there before the gem. The loss is real only for the neutral tile (`#6C6C70` light, `#A1A1A6` dark) on the neutral capsule: there the tile has a weak edge.

### 1.5 The caustic

The caustic of the prototype is `LumenGemPaint.caustic`: a radial gradient with two stops, from the peak at its center to 35 % of the peak at a radius of 2.2 tile sides (40 pt). Its center is the tile center moved by 0.6 of the side along the light vector (0.26, 0.97).

1. **The throw goes out of the container.** The light vector is 15 degrees from the vertical, so the center moves 2.8 pt to the trailing side and 10.6 pt down. The capsule is a horizontal strip, and its bottom edge is 11.7 pt below the tile center. The peak is thus 1 pt from the bottom edge and below the tile. The capsule clips it and the tile covers it. A strip that is 1.3 tile sides high has no room for a throw of 0.6 sides down.
2. **The gradient can only remove color.** The peak has the limit of the flat value (R1: "its strongest value is the tile mix of today"). The first pixel that is visible, at the trailing edge of the tile, is 12 pt from the center: 80 % of the peak. At 40 pt it is 35 % of the peak, and it stays there to the trailing end. At the value of today the alpha thus goes from 0.11 to 0.05, where the flat capsule has 0.14 at each pixel. The measured colors agree: (213, 206, 228) near the tile against (210, 202, 222) for the flat capsule. The gem capsule is paler than the sticker capsule at each point.
3. **The capsule loses its form.** At the trailing end the alpha is 0.05. The capsule is then (218, 217, 241) on a page of (223, 227, 249): a difference of 5 to 10 levels. The trailing end of the capsule is almost not visible, at each strength.
4. **The ramp has no core and no edge.** Two stops over 40 pt give a slope of 0.2 % of alpha for each point at the value of today. A caustic is a small bright area with a clear end. A linear ramp over the full capsule reads as an uneven fill.
5. **The color is the body color.** See [1.3](#13-the-capsule). Light that goes through a colored body is lighter than the body and has more chroma. The prototype uses the dark body color at a low alpha, which is a shadow of the body, not its light.

At three times the value the prototype reads as "light from the gem" in dark appearance only, because there the category color is light (`#D57981`) and the page is dark.

### 1.6 The text color

**Finding: a code defect on `main`, in the style and not in the text renderer.** The reference images are correct for the data spans.

- Section 4 states: "Data spans use the label color, and connective words use the secondary label color", and "The chip text uses the label color". The reference images of 2026-11-08 show this.
- Until 2026-11-26 the paragraph had `.foregroundStyle(.secondary)`, and each data span (`SentenceSpans.money`, `SentenceSpans.data`, the chip name) had `.foregroundStyle(.primary)`. The two are levels of one hierarchical style, so a span got the first level, which is the label color.
- Commit `be9e22a50` (2026-11-26, "put the other pushed pages and the Settings cover on the neutral light and the veil") replaced `.secondary` with `Lumen.secondaryInk`, a fixed color, in the paragraph. Commit `d868fede3` then used the `ShellSecondaryLabel` asset for the host build. `.primary` in a span is `HierarchicalShapeStyle.primary`: the first level of the current foreground style. The current style is now the fixed gray, so each span resolves to the same gray.
- The commit message of `be9e22a50` states that each `.secondary` text style uses the new ink. It does not state a change of the data spans, and no decision removes the rule of section 4. The change of the connective words is deliberate; the loss of the label color in the spans is a side effect.

Evidence:

1. The pairs of reference image and base render of `testCardEstimate`, `testCardAccessibility3`, `testCardLongNameNarrow`, `testCardUncategorized`, `testCardPageDark`, and `testSentenceAccountChip`. In each pair the geometry is equal, and the amounts and the name change from the label color to the gray.
2. `testCardLongNameNarrow` shows the plain form, which has no `TextRenderer`. Its amounts and its name are gray also. Thus the renderer path is not the cause.
3. In `testCardEstimate` the word "Estimate" of the caption stays in the label color. Its code is `.foregroundStyle(Color.primary)` (`DifferenceCard+Parts.swift`), a color and not a hierarchy level.
4. A host probe with `ImageRenderer` (the SwiftUI of the same toolchain): a span with `.foregroundStyle(.primary)` in a text with `.foregroundStyle(.secondary)` renders in the label color; the same span in a text with a fixed `Color` renders in that color; a span with `Color.primary` in a text with a fixed `Color` renders in the label color.

Consequences:

- The correction is small: each data span uses `Color.primary` in place of `.primary`. The files are `DifferenceSentence+Text.swift`, `SummarySentence.swift` (the name, and the glyph of the label tone), `NativeSummarySentences.swift`, `NativeMonthStoryBody.swift`, `NativeBudgetEnvelopeFiguresSection.swift`, and `DifferenceCard+Parts.swift` line 61. Other files that got `Lumen.secondaryInk` in the same commit can have the same defect; this record did not examine them.
- The 13 reference images stay stale after the correction for one reason only: the connective words changed from the system secondary color to the darker `ShellSecondaryLabel` (`#3C3C43` at 77 %). That part is deliberate, so the images must be recorded again after the correction, not before it.
- In the gallery, the two amounts are gray for a second reason: the gallery text gives them no style.
- With the gray, the name on the capsule has a contrast of 4.1:1 today. With the label color it has 13:1. Each contrast value of [2.7](#27-the-contrast-test) needs the correction first.

### 1.7 The line that is "€." alone

**Only the gallery text does it.** The gallery writes the amount as the literal "752,50 €." with a common space (U+0020), so the line can break before the currency sign. The product formats an amount with `Decimal.FormatStyle.Currency` in `Localizer.money`. In the eight locales of the host check (de_DE, ru_RU, fr_FR, sv_SE, ar_SA, he_IL, en_US, en_GB) the space between the number and the sign is U+00A0, the group separator is U+00A0 or U+202F, and a locale with the sign first has no space. An amount of the product thus has no break point. No test states this rule ("An amount never breaks", section 4); [2.8](#28-tests-and-snapshot-work) adds one.

The gallery differs from the product in two more points: it passes the amount in the `trailing` parameter, so its fit probe measures the chip together with the amount, and the product passes the punctuation only; and its sentence has no data span style.

### 1.8 States and settings

| Case | What happens today | Assessment |
| --- | --- | --- |
| Dark appearance | Capsule at 22 % of the light category color; a light tile with a dark glyph; the sticker has no shadow and a dark keyline that is weak on the dark capsule | The tile is a bright block. The gem at three times the value reads as emission; at the value of today it does not |
| Increase Contrast | The color assets change to their Increase Contrast values. No code selects the flat treatment. The capsule stays at 14 % or 22 %, and the tile keeps its tilt and its keyline | Not as the grammar states (a flat tile with an outline; no rim and no caustic) |
| Reduce Transparency | No change. The capsule stays a translucent fill | Not as the grammar states (a flat tile; no caustic) |
| Accessibility text size | No rule moves the chip. It wraps as one word. `testCardAccessibility3` shows it alone on a line, with its capsule. The tile and the capsule scale with the font; the keyline of 1.5 pt and the shadow do not scale | Correct. Fixed stroke values look thin at a large size |
| Long name | When the chip and the punctuation do not fit on one line, the plain form shows: the glyph as a line icon in the category color, then the words, which can wrap | Correct, and it stays |
| Right-to-left layout | The runs follow the text direction. The tilt is always -6 degrees. No code mirrors `lumenLight`. No snapshot uses a right-to-left layout | The caustic would fall away from the name. Not built |
| Label tone (account, trip, uncategorized) | A neutral tile (`OverviewCategoryUncat`) on a capsule with the tertiary fill. The gem treatment gives it a rim and no caustic | Acceptable. The tile has a weak edge on the neutral capsule |
| Hidden amounts | The Difference sentence becomes "Amounts are hidden." with no chip | Correct |
| A chip on two lines | Cannot occur: the name has a word joiner between each two characters. If it did occur, the renderer would draw the glyph in the on-identity color with no tile, which is white on a light page | A latent defect of the code path; the rebuild removes the path |

### 1.9 The same mark in other places

| Mark | File | Size | Radius | Body | Glyph | Edge | Shadow | Tilt |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Sentence chip tile | `SummarySentence.swift` | 18.2 pt, scales | 0.34 | Solid category color | On-identity color, 0.68 | Keyline 1.5 pt | 3 pt, 28 %, light only | -6 degrees |
| Cover sticker | `NativeEntityMark.swift` (`NativeCoverSticker`) | 36 pt, fixed | 12 pt (0.33) | Solid cover color | The literal white, 20 pt | Border 2.5 pt, the literal white | The same, in the two appearances | -6 degrees |
| Lead mark | `NativeEntityMark` with `.lead` | 56 pt, fixed | 0.32 | Category color at 14 % or 22 % | The category color, 28 pt | None | None | None |
| Row tile | `NativeEntityMark` with `.tile` | 40 pt, fixed | 0.32 | The same tint | The category color, 22 pt | None | None | None |
| Card badge | `LumenSurface.swift` (`LumenBadge`) | 30 pt, scales | Circle | The tint at 16 %, or 26 % with Increase Contrast | An SF Symbol in the tint | None | None | None |

One refactor must cover these points:

- One drawing of the gem (body, rim, glyph place) for the sentence chip, the cover mark, the lead mark, and the card badge. The row tile stays flat.
- One radius (0.32), one glyph ratio, and the on-identity token in place of the literal white.
- The caustic of each place falls into its own container: the capsule for the chip, the cover ground for the cover mark, the card veil for the badge (`lumenCard(hue:)` moves its wash to the badge), and the header veil for the lead mark.
- `NativeStickerStyle` loses the shadow and keyline values; `NativeEntityMarkTests.aStickerUsesTheAcceptedTiltAndShadow` asserts them and must change.
- The mirror of the tilt and of the light vector, in one place.

### 1.10 The gem prototype against the grammar

| Rule of Part 1.3 | Prototype | Status |
| --- | --- | --- |
| A solid body with the glyph in the on-identity color | Yes | Agrees |
| Radius 0.32 of the side | 0.34 | Differs |
| A rim of 1 px on the lit side: white at 35 % (light), 20 % (dark) | 1 pt, centered on the path, 60 % and 35 % | Differs |
| The tilt of 6 degrees, no keyline, no shadow | Yes | Agrees |
| The caustic is a pool on the far side of the gem, inside its container | The center is at the edge of the container and below the gem | Fails |
| A highlight faces the light; no second direction | Yes | Agrees |
| The light vector mirrors in a right-to-left layout | No code | Not built |
| Reduce Transparency: a flat tile, no caustic. Increase Contrast: a flat tile with an outline | No code selects the flat treatment | Not built |
| A gem is lit only where it is the subject | The plain form and the row tile stay flat | Agrees |
| A color has a source | The capsule of a category has its gem as the source | Agrees in principle; the color does not read as light from the gem |

### 1.11 Other findings

1. **The connector after the chip.** Section 4 (owner decision 2026-10-14) states that a colon flush to the chip connects the chip and the amount, in English and in Russian: "The largest share went to Housing: €752.50." The Russian string has the colon. The English string is "The largest share went to %@ %@." with a space, and the reference images show it with no colon. The history of the string catalog has no English value with a colon. This record does not change it; it is a question for the owner in [2.11](#211-questions-for-the-owner).
2. **A limit of R1 that must change.** "The strongest value of the caustic is the tile mix of today" is a start value of R1, not an owner decision. Finding 4.4.4 of the plan and [1.5](#15-the-caustic) show that it makes the caustic impossible.
3. **The lab controls.** `lumenGemBoost` and the three treatments of `SummaryChipTreatment` are a public environment surface for a prototype question. The rebuild removes them.

## Part 2. Refactoring plan

### 2.1 Target looks

Three looks were built as throwaway code in the debug gallery (`-lumen-lab gem`) and rendered on the iPhone 18 Pro Simulator. The three use the same gem, the same geometry, and the same text; they differ only in the place where the caustic falls. The label color of the data spans is on in each look.

| Look | The caustic | Result in the render | Cost |
| --- | --- | --- | --- |
| **A. Pool in the capsule** | An elliptical pool inside the capsule. It starts next to the gem, on the side of the name, and fades to a floor value that keeps the capsule form | The capsule reads as a tint that comes from the gem, in the two appearances and in each of the four hues that were rendered. The form of the chip of today stays. It is the smallest change | One gradient fill |
| **B. Pool and crescent** | Look A, and a bright line on the bottom edge of the capsule, where light collects at the far edge | Dark appearance: the line reads as emission, but below the name it reads as an underline. Section 9 does not permit a sticker treatment that becomes a text decoration. Light appearance: a sharp line reads as a second border, and a soft line is almost not visible | One more stroke; in light appearance one blur filter |
| **C. Open pool, no capsule** | No capsule. A pool on the page below the gem and the start of the name | The name has no container, so the chip is no longer one unit. In light appearance the pool reads as a stain on the page. The fit rule and the flat fallback of section 4 are written for a capsule and would change | One gradient fill; the largest change of the contracts |

**Recommendation: look A.** It makes the one new idea visible, it is the most colorful of the three at the same contrast, it keeps each rule of section 4, and it has the fewest parts. Look B is an option only if the owner wants more emission in dark appearance; then the line must not go below the name. Look C is rejected.

The other parts of this plan describe look A.

### 2.2 Geometry

Each value is a ratio, so the chip scales with the text size. `em` is the point size of the chip font after the Dynamic Type scale (19 pt at the lead size, 17 pt at the card size). The values in points are for the lead size at the default text size. The lab code uses these values.

| Part | Rule | Lead size | Today |
| --- | --- | --- | --- |
| Cap height of the chip font | 0.70 em (Geist Medium) | 13.3 pt | The same |
| Capsule height | The cap height and 0.26 em above and below it: 1.22 em | 23.2 pt | 23.3 pt |
| Capsule place | From 0.26 em above the cap line to 0.26 em below the baseline | Centered on the cap height | 1 pt low |
| Capsule radius | Half of the height, continuous | 11.6 pt | The same |
| Gem side | 0.75 of the capsule height | 17.4 pt | 18.2 pt |
| Gem corner radius | 0.32 of the side | 5.6 pt | 0.34 |
| Gem tilt | 6 degrees, counter-clockwise in a left-to-right layout | | The same, no mirror |
| Gem place | Its center is the center of the leading round cap of the capsule | Concentric | 5 pt off the cap center |
| Free space around the tilted gem | (capsule height - 1.10 gem side) / 2 at the sides, and 1.6 pt at the corners | 2.0 pt | 1.7 pt and 6.7 pt |
| Glyph | An ink side of 0.60 of the gem side, Bold weight, in the on-identity color, centered on the gem by its ink | 10.4 pt | 0.68 of the text size, Medium |
| Space between the gem and the name | A no-break space with a kerning of -1.5 pt | 5.5 pt | 6.3 pt |
| Space between the name and the trailing end | A no-break space with a kerning of 1.4 pt | 8.3 pt | The same |
| Rim | An inner line of 1 px, 0.5 pt at the least, on the lit side | 0.5 pt | 1 pt, centered |

Notes:

- The capsule takes its place from the baseline and the cap height, not from the typographic bounds. `Text.Layout.Run.typographicBounds.origin.y` is the baseline. The cap height comes from the font (`CTFontGetCapHeight` of the scaled chip font); a test compares it with the ratio 0.70.
- The leading end of the capsule comes from the glyph run: the center of the glyph run minus half of the capsule height. The chip text has no leading no-break space. The gem is then concentric by construction, in each text size.
- The center of the ink of a symbol is 0.084 em below the center of its text run (measured in the first render: the glyph was 1 pt low). The drawing moves the run up by this value. A snapshot test of the enlarged gem holds it.
- The gem is smaller than today by 0.8 pt. The free space of 2 pt on each side is what makes the tilt read as intended.

### 2.3 Color

- **Gem body.** The category color of the current appearance, solid, as today. The label tone uses `OverviewCategoryUncat`.
- **Glyph.** The on-identity token, as today.
- **Rim.** White at 60 % in light appearance and 45 % in dark appearance at the lit point, to clear at 0.05 of the side after the center, along the light vector. The line is inside the tile: clip to the tile path and stroke twice the width. The grammar states 35 % and 20 %; at 1 px these values are not visible in the render, so this plan asks the higher values.
- **Pool color: the lit color.** The pool uses the dark appearance value of the category color in the two appearances (Housing: `#D57981`). It is lighter than the body and has more chroma, as light that went through a colored body. It needs no new token. The token gate gets one check: the dark value of each category has a higher luminance than its light value (true for the eight categories today).
- **Pool strength.** Normal blending. Light appearance: a peak alpha of 0.62 and a floor of 0.20. Dark appearance: a peak of 0.46 and a floor of 0.14. The lab used 0.52 in dark appearance; [2.7](#27-the-contrast-test) gives the reason for 0.46.
- **Pool shape.** A radial gradient with four stops, made elliptical by a scale of 0.5 on the vertical axis: the peak at the center; the floor plus 66 % of the difference at 0.30 of the radius; the floor plus 22 % at 0.66; the floor at the radius and after it. The horizontal radius is 2.6 gem sides. The floor fills the capsule to its trailing end.
- **Label tone.** The capsule is the tertiary fill, flat, as today. A neutral gem gives no color, so it has no pool.
- **Measured result** for Housing in light appearance on the lab page: the pool core is (220, 169, 177) on a page of (222, 232, 240), where the sticker capsule of today is (210, 202, 222).

### 2.4 Drawing approach

**Keep the `TextRenderer`.** Reasons:

- The chip must be a part of one wrapped paragraph: it shares the baseline, it obeys the fit rule, it follows the order of a localized string, and it changes with the text in one content transition. Only a text run does this.
- The renderer draws the capsule and the gem in the same pass as the glyphs, so the chip cannot be out of step with the text.
- The 13 snapshot tests cover this path.

Alternatives that were examined and rejected:

- **`Text.LayoutKey` with a background and an overlay.** The gem could then be the same SwiftUI view as on a cover. But the capsule and the text become two layers that must stay in step during a transition, and the hidden fit probe of `ChipFitLayout` gives a second layout in the same subtree. It becomes the correct answer in one case only: if a tilt must redraw the pool 60 times each second and the text redraw is too expensive ([2.6](#26-the-tilt-response)).
- **An image of the chip in the text.** It loses Dynamic Type, the label color, and the localized name.
- **A flow layout of word views.** It loses the line break rules, the bidirectional text, and the numeric text transition.

Structure:

- **One paint type.** `LumenGemPaint` (in `Sources/VeyrandiUI/DesignSystem`, where the gradient lint rule permits a gradient) owns two functions that take a `GraphicsContext`: the ground (capsule and pool) and the gem (body, rim, glyph). It is not a view type, so a `Canvas` that renders off the main thread can call it.
- **One geometry type.** A value type computes the capsule, the gem, the direction, and the pool center from the glyph run, the run bounds, the baseline, `em`, and the light vector. It has no SwiftUI view state, so a host test can check it. `LumenLabChipPlan` in the lab is its model.
- **Two hosts.** `ChipRenderer` calls the paint for the sentence. A `LumenGem` view (a `Canvas`) calls the same gem function for the cover mark, the lead mark, and the card badge. The glyph of the view host is a resolved image; the glyph of the sentence is the text run.
- **Removed.** The `.sticker` treatment, `SummaryChipTreatment` and its environment value, `lumenGemBoost`, the shadow and keyline values of `NativeStickerStyle`, `NativeCoverSticker`, and the code path for a chip on two lines. The project has no released version, so no compatibility path stays.
- **The display padding** of the renderer goes from (6, 6, 8, 6) to 2 pt on each side: the gem and the pool are inside the capsule, and only the leading end of the capsule goes 1 pt outside the run bounds.

### 2.5 States and fallbacks

`SummarySentence` reads the environment and selects one of three forms. No caller sets a treatment.

| Case | Form |
| --- | --- |
| Default, light and dark | The gem with the pool |
| Reduce Transparency | The gem with no rim and no pool. The capsule is an opaque fill: the lit color mixed into the surface color at the floor value |
| Increase Contrast | The gem with no rim and no pool, in the Increase Contrast color. The capsule is the opaque fill with a line of 1 pt in the category color. The name keeps the label color |
| Reduce Motion, the Tilt effects switch off, Low Power Mode, a serious thermal state | The pool and the rim at the rest vector. The chip has no other motion |
| Dim Flashing Lights | No change; the chip has no pulse |
| Differentiate Without Color | No change; the name is next to the gem |
| Hidden amounts | No chip, as today |
| Accessibility text size | Each part scales with `em`. The chip wraps as one word, and it is alone on its line when the line has no room, as `testCardAccessibility3` shows |
| A name that does not fit on one line | The plain form of today: the glyph as flat ink in the category color, then the words. No gem and no pool, because the name has no container |
| Label tone | The neutral gem with the rim; the flat tertiary capsule |
| Right-to-left layout | The direction comes from the place of the name relative to the gem. The gem is at the right end, the tilt is +6 degrees, and the horizontal part of the light vector changes its sign, so the pool falls to the left, below the name. Rendered in the lab with an Arabic sentence |
| VoiceOver | The gem is hidden; the name is in the text, as today |
| Snapshot test and preview | The rest vector |

The tilt mirror is a proposal of this plan: the owner decision covers the light vector only ([2.11](#211-questions-for-the-owner)).

### 2.6 The tilt response

- **Input.** The light vector of `LumenOptics` (Part 1.3 of the plan), which point 4 of the direction builds. Until that exists, the chip uses the rest vector: 15 degrees from the vertical, (0.26, 0.97).
- **Rim.** The gradient axis of the rim follows the vector. The drawing turns the vector back by the tilt of the gem, so the lit side stays in screen space.
- **Pool.** The pool center is the gem center plus the gem side multiplied by (0.35 + 2.0 × dx) along the capsule, and plus 0.22 of the capsule height multiplied by dy down. A capsule is a strip, so only the horizontal part of the vector moves the pool. At rest the center is 0.87 sides from the gem center, below the first letter of the name. Over the tilt range of 20 degrees to each side, dx goes from -0.09 to 0.57, and the center goes from 0.17 to 1.49 sides. The pool never moves to the side of the gem that has no name.
- **Cost.** A `TextRenderer` draws the full sentence again when its input changes. Finding 4.2 of the plan shows that a redraw at 60 times each second loses frames. The renderer must get the vector in steps of 1 degree (41 values over the range; each step moves the pool by about 0.6 pt), so a slow tilt gives few redraws. With no tilt the chip draws one time, which costs less than the sticker of today: one gradient fill in place of one shadow filter. If the in-app meter shows a frame loss with a tilt, the pool moves to its own layer with `Text.LayoutKey`, and the text does not redraw.
- **Not rendered.** The lab shows the two ends of the range as still rows. No capture shows the motion, and no frame value exists.

### 2.7 The contrast test

The name on the pool must keep the text floor of the token gate (4.5:1) at the strongest point of the pool, on each surface that can be behind the chip.

- **Rule.** For each category and each appearance: the label color against the lit color at the peak alpha, composited on each surface, has a contrast of 4.5:1 or more. Surfaces: the Lumen page, the Lumen card, the darkest light field and the lightest dark field of the light, and the opaque card of Increase Contrast.
- **Place.** The gate of `tools/color_tokens.py`, which holds each other contrast floor. The peak alpha values become stored values of `color-tokens.json`, next to `tileMix`. This plan cannot edit that file; the session that owns it must add them.
- **Computed values** for the eight categories with the values of [2.3](#23-color). Light appearance, peak 0.62: 9.6:1 (Housing) to 14.2:1 (Fees). Dark appearance, peak 0.46: 5.15:1 (Groceries) to 7.8:1 (Housing). At 0.52 in dark appearance, Groceries and Fees are at 4.4:1, below the floor; this is the reason for 0.46.
- **Measured values** in the lab render (dark peak 0.52, on the lab page): light appearance 10.0:1 (Housing), 12.0:1 (Transport), 13.8:1 (Eating out and Groceries); dark appearance 7.2:1 (Housing), 5.9:1 (Transport), 4.9:1 (Eating out), 4.8:1 (Groceries). The measured values agree with the computed values for the page.
- **Precondition.** The data spans must use the label color ([1.6](#16-the-text-color)). With the gray of today the name has 3.3:1 to 4.3:1 on the pool in light appearance and fails the floor.
- **A second value to hold.** The gem body against the pool core has 3.2:1 to 4.1:1 in light appearance and 2.6:1 to 3.3:1 in dark appearance. In dark appearance four hues are below the graphic floor of 3:1. The gem is not the only cue (the name is next to it), and the rim separates its lit side; the owner must judge this on the device.

### 2.8 Tests and snapshot work

| Test | Level | Checks |
| --- | --- | --- |
| Geometry | Host unit test | For each text size: the tilted gem is inside the capsule with 1.5 pt or more of free space; the gem is concentric with the cap; the pool center is on the name side for each vector in the tilt range; a right-to-left run order mirrors each value |
| Cap height | Host unit test | The cap height of the chip font is 0.70 of its size, within 2 % |
| Amount has no break point | Host unit test | `Localizer.money` gives no U+0020 for a set of locales and currencies |
| Data span color | Host render test | A data span of a sentence renders in the label color, not in the paragraph color. This is the test that the defect of [1.6](#16-the-text-color) did not have |
| Contrast | Token gate | [2.7](#27-the-contrast-test) |
| Form selection | Host unit test | Increase Contrast and Reduce Transparency select the correct form |
| `NativeEntityMarkTests` | Existing | The sticker test asserts the tilt only; the shadow assertions go |
| Snapshots | `DifferenceCardSnapshotTests` | Record the 13 images again. Add four: a dark page with a category gem, a right-to-left sentence, Increase Contrast, and Reduce Transparency. Add one enlarged image of the chip, so that a change of 1 pt is visible in a review |

The snapshot work has an order. The 13 images fail today. First correct the data span color and record them: the difference is then the secondary ink only, which a reviewer can confirm. Then build the gem and record them again: the difference is then the chip only.

### 2.9 Order and cost

Cost: S is one day or less. M is two to four days.

| Step | Work | Cost | Depends on |
| --- | --- | --- | --- |
| 0 | Correct the data span color in six files; add the host render test; record the 13 images | S | Nothing. It is not a part of the gem, but each later step needs it |
| 1 | The geometry type and `LumenGemPaint` with the ground and the gem; the geometry and cap height tests | S | Nothing |
| 2 | `ChipRenderer` on the new paint; the chip text with no leading space; the three forms from the environment; remove the sticker, the treatments, and the lab controls; record the snapshots and add the new ones | M | Steps 0 and 1 |
| 3 | The contrast check and the peak values in the token source | S | The session that owns `color-tokens.json` |
| 4 | The `LumenGem` view for the cover mark, the lead mark, and the card badge; the wash of `lumenCard(hue:)` moves to the badge; remove `NativeCoverSticker` | M | Step 1; R4 of the plan for the cover ground |
| 5 | The tilt response with the 1 degree steps, and a frame measurement on the device | S | `LumenOptics` of point 4 |
| 6 | The contract text: the sticker paragraph of section 9, the chip rules of section 4, and the decision log | S | The main session |

Steps 0 to 3 give the complete sentence chip: about one week. Step 4 gives the same gem in the other places.

### 2.10 Risks

1. **The field behind the chip changes.** The mood of a root changes the light, and a red pool on a deficit field has less separation than on the neutral field. The lab shows one field. The contrast check covers the name; only a device check on the three moods covers the look.
2. **The pool on a veil.** On a card the surface is the veil, not the open page. The pool was rendered on the open page only.
3. **A name in another script.** The capsule takes its height from the cap height of Geist. An Arabic or a Devanagari name uses a fallback font with other metrics. In the lab the Arabic name is inside the capsule; no test holds this for other scripts.
4. **The glyph center.** The value of 0.084 em comes from one render of four glyphs. A glyph with another ink box can be off by a part of a point.
5. **The tilt redraw.** See [2.6](#26-the-tilt-response). The cost is not measured.
6. **The lit color rule.** It is true for the palette of today. A new palette can break it; the gate check of [2.3](#23-color) makes that visible.
7. **Snapshot churn.** The five element sessions change snapshots at the same time. Step 0 must merge before a second branch records the Difference card images.
8. **The gem edge in dark appearance.** See the last point of [2.7](#27-the-contrast-test).

### 2.11 Questions for the owner

No owner decision of section 3.5 makes this element worse. The gem with the tilt works when the tile has free space, and the wash as a caustic works when it has its own color. These points need an answer:

1. **The look.** A (recommended), or B with a line that does not go below the name.
2. **The tilt in a right-to-left layout.** The decision of 2026-11-28 mirrors the light vector. This plan also mirrors the tilt of the gem to +6 degrees, so that the gem leans the same way relative to the reading direction. Confirm or keep -6 degrees.
3. **The rim values.** 60 % and 45 % in place of the 35 % and 20 % of the grammar, because the lower values are not visible at 1 px.
4. **The English connector.** The decision of 2026-10-14 asks a colon after the chip. The English string has a space. Restore the colon, or change the rule of section 4.
5. **The secondary ink of the sentence.** The connective words are now `ShellSecondaryLabel`, which is darker than the system secondary color of the reference images. With the label color back in the data spans, the brightness step between a word and a value is smaller than on 2026-11-08. Confirm that this step is sufficient, on the device.

## Part 3. Directions after look A (second round, 2026-11-28)

The owner looked at the first round and asked how to make the element more its own and closer to the system, with the same essence: a part of the sentence that the data changes. This part is a proposal. Look A of Part 2 stays the smallest correct build; this part proposes a stronger target.

### 3.1 What look A does not solve

The chip is a slot in a sentence. It has three jobs: it marks a word as an object, it links the sentence to the mark above it and to the rows below it, and it changes when the data changes. Look A corrects the drawing. These points stay:

1. **A capsule is the shape of a button.** Section 4 states that a chip is not a separate control. A filled pill in a text tells the person that it can be pressed, and it cannot.
2. **The capsule is not a material of the grammar.** It is not light, not a veil, not ink, and not a gem. Each finance product has the same pill, so the form gives the product nothing of its own.
3. **The chip is the legend of the hero, and nothing shows it.** The outgoing threads of the current already have the category colors (`LumenHeroThreads.split` gives each spent part its threads). The gem has the color of one thread group. Only the color links the two.
4. **The name is the weakest data span.** It is Geist Medium at 0.86 of the sentence size, next to amounts in Geist SemiBold at the full size.
5. **A change has no form.** When the category changes, the sentence fades to the new sentence.

### 3.2 Three forms

Three more looks were built in the lab and rendered on the same Simulator. Each keeps the gem, its tilt, the lit color, and the data span color of Part 2.

| Look | Form | Result in the render | Verdict |
| --- | --- | --- | --- |
| **D. Cast light** | No capsule. The name stands in a slab of light that starts at the gem. The ends of the slab lean with the light vector, as the light of a window on a floor. The light is clear below the gem, strongest at its trailing edge, and at half strength at the end | It reads as light from the gem, not as a button, in the two appearances. The lean is the lean of the curtain, so the chip and the hero use one angle. A tilt changes the lean, which is visible in a still image; the pool shift of look A is not. It works in three more hues, with the label tone, and in a right-to-left layout | **Recommended** |
| D with the name at the sentence size | The same, and the name in Geist SemiBold at the size of the sentence | The name, the gem, and the amount read as one statement of data. This is the strongest row of the two rounds | **Recommended**, with an owner decision |
| E. Track and share | The capsule is the neutral track of each bar of the product. The lit color fills it from the gem to the share of the category (53 % in the lab) | The decoration becomes data. But the edge of the fill goes through the name, the scale is the width of a name, and only a sentence about a share can have it. It reads as a progress bar | Rejected |
| F. Gem on a thread | No container. One thread of the category color, with a head, runs below the name | It uses the primitive of the system, and it is the lightest form. But a line below a word is a link in each product, and section 9 does not permit a sticker treatment that becomes a text decoration | Rejected as the chip. It is correct only if the chip becomes a control |

### 3.3 Look D: geometry and color

The values are the lab values. `em`, the gem, the glyph, the lit color, and the peak values are those of Part 2.

| Part | Rule | Lead size |
| --- | --- | --- |
| Slab height | The cap height and 0.26 em above and below it; 0.20 em when the name has the sentence size | 23.2 pt; 24.2 pt |
| Slab start | The center of the gem | |
| Slab end | 2 pt after the trailing no-break space | |
| Lean | Each end moves by the shear multiplied by half of the height: to the leading side at the top and to the trailing side at the bottom. The shear is dx / dy of the light vector, with a limit of 0.5 | 0.27 at rest: 3.1 pt |
| Corner radius | 0.20 of the height | 4.6 pt |
| Fill | A linear gradient along the line: clear at the gem center, the peak at half of a gem side, 50 % of the peak at the end | |
| Edge | A blur of 0.25 pt, so that the edge is the edge of light and not of a shape | |
| Gem | 0.75 of the slab height; half of it is outside the slab, on the leading side | 17.4 pt; 18.2 pt |
| Label tone | The slab in the tertiary fill, with no gradient | |
| Right-to-left layout | The gem is at the right end, and the lean and the tilt change their sign | |

- **Tilt.** Over the tilt range the shear goes from -0.09 to the limit of 0.5, so the trailing end goes from almost vertical to a lean of 6 pt. The limit keeps the top of the end 2 pt or more from the last letter.
- **Contrast.** Measured in the render: the name on the slab has 9.9:1 in light appearance and 7.6:1 in dark appearance (Housing, dark peak 0.52). The color and the peak are those of look A, so the computed values of [2.7](#27-the-contrast-test) apply.
- **Fallbacks.** As [2.5](#25-states-and-fallbacks), with the slab in place of the capsule: an opaque slab at the rest lean for Reduce Transparency, and the same with a line of 1 pt for Increase Contrast. The plain form for a long name does not change.
- **Fit rule.** The rule of section 4 stays, with the slab in place of the capsule: the slab shows only when the chip and the punctuation fit on one line.
- **Cost.** The same paint type and the same renderer as look A. One gradient fill with one small blur replaces the capsule and the pool. It is not more expensive than the shadow filter of the sticker of today.

### 3.4 Behavior: the slot that changes

These four points are proposals. None is built.

1. **The hold on the hero shows what the sentence names.** A press and hold on the current shows the exact amounts today. During the hold, the thread group of the chip category keeps its strength and the other outgoing threads go to 30 %, as the selection rule of the grammar states. The person then sees that the gem and these threads are one thing. Cost: S. It needs one parameter of the current.
2. **The sentence is the readout of the hero.** A scrub across the outgoing threads selects a category, and the chip and the amount of the sentence change to that category for the time of the scrub. The grammar asks "a caret or a readout" for a selection; the sentence is that readout, and the chip is then a live slot in the full sense. This is product behavior: it needs the rules of sections 4 and 5 and a spec update. Cost: M.
3. **A change is a new cast.** When the category changes, the light goes back into the gem (Fast), the gem turns to its new color through its edge, the light goes out again along the new name (Medium, no bounce), and the name fades. The renderer is `Animatable` and a custom transition drives it, in place of the opacity transition of today. With Reduce Motion the sentence fades as today. The first view has no reveal, as section 4 states. Cost: S to M. The lean and the cast are geometry, so the motion has something to move; look A has only a gradient.
4. **One language for "this is the subject".** `NativeTitleChip` uses the chip as a page title, where a pill is not correct; the gem with its cast light is. The same form can be the selected row of a legend, such as a row of the spectrum. The rule is then one: where an entity is the subject, it stands in the light of its gem.

### 3.5 Owner decisions that this direction touches

| Decision | Effect |
| --- | --- |
| 2026-10-06, section 4: "a capsule around an icon and short text" | The capsule becomes the slab. The fit rule, the one-chip limit, and the plain form stay |
| 2026-10-06 and 2026-10-07, section 4: the chip uses Geist Medium at 0.86 of the sentence size | The name takes the sentence size and weight, as each other data span. The value 0.86 gave the capsule its inner space; a slab needs none |
| Section 9: no text decoration | Look D is a ground behind a word, as the capsule is. Look F is rejected by this rule |
| 2026-11-28, rows 1, 9, and 12 of the plan | Kept: the gem with its tilt, a wash only as the caustic of a gem, and the mirror of the light vector. Look D is the most direct form of row 9 |

### 3.6 Questions for the owner

1. Look A (the pill with a pool) or look D (the cast light)?
2. With look D: the name at the sentence size, or at 0.86 as today?
3. Which of the four behaviors of [3.4](#34-behavior-the-slot-that-changes) go into the plan? Points 1 and 3 need no contract change of the product; point 2 does.

## Part 4. Soft native forms (third round, 2026-11-29)

The owner looked at look D and said that the icon and the highlight look angular and not native, and that they stand out too much. This part gives the cause and a soft form. It replaces the recommendation of [Part 3](#part-3-directions-after-look-a-second-round-2026-11-28) for the form; the behaviors of [3.4](#34-behavior-the-slot-that-changes) and the name at the sentence size stay.

### 4.1 Why the forms of the second round read as angular

1. **The tilt.** A rounded square with a tilt of 6 degrees has four corners at four heights and no edge that is parallel to the line of text. No mark of the system is tilted in a text. At 17 pt the eye reads the tilt as an error of the drawing, not as a decision.
2. **A square in a round cap.** A shape that sits in the cap of a capsule with an equal space on each side is a circle. A rounded square with a radius of 0.32 has corners that do not follow the cap, so the space changes along the edge. This is the reason that the gem looks like a part from another set.
3. **The slab of look D.** Its ends lean, so it has four corners with a radius of 4.6 pt and two directions that no other part of a screen has. The veil, the tracks, the controls, and the tiles of the product are capsules and continuous rounded rectangles.
4. **The weight.** A dark solid tile with a Bold glyph is the darkest and the most saturated block of the line, next to a name that is now also at the full weight.

### 4.2 Forms that were rendered

Each form has the name at the sentence size. The lab page shows them first.

| Look | Form | Result in the render | Verdict |
| --- | --- | --- | --- |
| **G. Capsule and pool, round gem** | The capsule of look A with its full radius and its pool. The gem is a circle that is concentric with the leading cap, with no tilt. The glyph is Semibold | No corner and no lean. The gem, the cap, and the pool have one center. It reads as a native token, and the pool still shows that the color comes from the gem. It works in four hues, with the label tone, in a right-to-left layout, and at the two name sizes | **Recommended** |
| G with a soft round gem | The same, and the gem takes the lit color of the category with a glyph in a deeper value of the same hue, in light appearance. Dark appearance does not change | The quietest form: the gem is the most saturated point of one hue, not a dark block. The identity of the category is weaker | An option for the owner |
| H. Soft light | A capsule with a blur of 2 pt in place of an edge | Dark appearance: it reads as emission. Light appearance: it reads as a text that is out of focus, and the blur around the gem reads as a colored shadow, which the grammar does not permit | Rejected |
| H with an upright tile, and with the tilted tile | The rounded square of today, with and with no tilt | Next to the round gem, the upright tile is acceptable and the tilted tile is the angular form that the owner named | For comparison only |

### 4.3 Look G: geometry and color

| Part | Rule | Lead size |
| --- | --- | --- |
| Capsule | As [2.2](#22-geometry), with 0.20 em above the cap line and below the baseline at the sentence size | 24.2 pt high |
| Gem | A circle. Its diameter is 0.78 of the capsule height, and its center is the center of the leading cap | 18.9 pt; a space of 2.7 pt on each side |
| Tilt | None | |
| Glyph | An ink side of 0.60 of the diameter, Semibold, centered by its ink | 11.3 pt |
| Rim, pool, lit color, peak values | As [2.3](#23-color) | |
| Soft gem, light appearance | The body is the lit color. The glyph is a deeper value of the hue. The light value of the category on the lit color has only 2.7:1 to 2.9:1, below the graphic floor of 3:1. The Increase Contrast light value has 3.5:1 to 4.0:1 for the eight categories; the lab used the light value with 22 % of black, which has 3.6:1 to 4.2:1 | |

- **It is a form that the product has.** `NativeEntityMark` has the `disc` form: a solid circle in the identity color with the on-identity glyph, at 30 pt. The round gem is that form at the size of the line, with the rim.
- **The plan of Part 2 does not change** in its structure: one geometry type, one paint type, the `TextRenderer`, the states, the contrast test, and the order of the steps. Only the gem shape and its size change, and the tilt and its mirror go.
- **The behaviors of 3.4 stay.** The change of a category as a new cast is then the pool that goes back into the gem and comes out again; it needs no lean.

### 4.4 Owner decisions that this form touches

| Decision | Effect |
| --- | --- |
| 2026-11-28, row 1 of section 3.5 of the plan: the gem keeps the tilt of 6 degrees | A circle has no tilt. In the chip the tilt goes. The trip cover is a different place: its mark is 36 pt, alone on a ground, and its tilt is not judged here |
| The grammar of the plan: a rounded square for a category, a circle for a system subject | In a capsule the gem of each subject is a circle. The row tile, the lead mark, and the cover mark stay rounded squares |
| Section 4: the chip font at 0.86 of the sentence size | The name at the sentence size, as in [3.5](#35-owner-decisions-that-this-direction-touches). The lab also shows look G at 0.86 |

### 4.5 Questions for the owner

1. The round gem: solid (the category color with a white glyph) or soft (the lit color with a deeper glyph)?
2. Confirm that the tilt leaves the chip. Does it stay on the trip cover?
3. The name: at the sentence size, or at 0.86?

## Part 5. The spacing of the gem (fourth round, 2026-11-29)

The owner looked at look G and said that the icon in the element still has a problem, and asked for better paddings and margins. This part measures each space of look G, gives the cause of each defect, and sets the rules. The lab page shows the form before and after the correction.

### 5.1 Measured spaces

Look G at the lead size, with the name at the sentence size: a capsule of 24.3 pt and a gem of 18.3 pt. Each value is in points, from the pixels of the Simulator image in light appearance. One pixel is 0.33 pt.

| Space | Before | After | Rule |
| --- | --- | --- | --- |
| Gem to the capsule edge: leading, top, bottom | 3.0, 3.3, 3.0 | The same | One eighth of the capsule height, equal on the three sides |
| Glyph ink, house | 11.7 by 12.3 | 9.3 by 9.7 | The largest ink side is 0.55 of the gem diameter at most |
| Glyph ink, cutlery | 11.7 by 13.0 | 9.3 by 10.0 | |
| Glyph ink, bus | 13.0 by 9.7 | 10.0 by 7.3 | |
| Glyph to the gem edge, at the sides | 3.3 and 3.7 | 4.7 and 4.7 | Equal |
| Glyph to the gem edge, top and bottom (house) | 1.7 and 4.0 | 4.3 and 4.0 | Equal within one pixel |
| Glyph center below the gem center | -1.2 to -1.5 | 0.0 to 0.2 | Centered by the ink |
| Corner of the glyph box to the circle | 0.4 to 1.1 | 2.3 to 3.0 | One eighth of the diameter or more |
| Gem to the name | 8.0 | 6.3 (5.0 before a "T") | About a quarter of the capsule height |
| Name to the trailing end | 8.3 | 8.3 | About a third of the capsule height |
| Cap line to the top, baseline to the bottom | 4.3 and 4.3 | The same | Equal |
| Descender of "g" to the bottom edge | 1.0 | The same | See the note |

The spaces outside the capsule were read from the enlarged image, not from the pixel script: about 6.4 pt from the word before the capsule and about 6.4 pt to the word after it, and the capsule starts at the paragraph margin when it starts a line. These spaces were correct before, and they do not change.

### 5.2 The three defects

1. **The glyph was too large for a circle.** Its size came from the square tile: 0.60 of the side by the rule, and 0.64 to 0.71 of the diameter in the render. In a square the space is at the sides. In a circle it is at the corners of the glyph box: a box of 0.66 of the diameter has its corners at 0.47 of the diameter from the center, and the circle is at 0.50. The house and the cutlery were less than 1 pt from the edge.
2. **The glyph was 1.2 pt to 1.5 pt above the center.** The correction of 0.084 em of the first round came from an enlarged image of a tilted tile, judged by eye. Measured, it moves the glyph up by 1.1 pt too much. The measured correction is small and has the opposite sign: the glyph moves down by 0.027 em of its text size (0.3 pt).
3. **The space between the gem and the name was the largest inner space.** 8.0 pt, against 3.0 pt from the gem to the capsule edge. The name did not read as a part of the same token.

### 5.3 The rules

One unit sets each inner space: `i`, one eighth of the capsule height (3.0 pt at the lead size).

| Part | Rule | Lead size |
| --- | --- | --- |
| Gem to the capsule edge | `i` on the leading side, the top, and the bottom. The gem center is half of the capsule height from the start of the chip runs | 3.0 pt |
| Glyph size | The glyph box is 0.47 of the gem diameter in the lab scale, which gives a largest ink side of 0.51 to 0.55 of the diameter | 9.3 pt to 10.0 pt |
| Glyph place | Centered on the gem by its ink: the center of its text run, moved down by 0.027 em | Within 0.2 pt |
| Glyph weight | Bold, because the smaller scale makes the stroke thinner | |
| Gem to the name | `2 i`, as ink to ink | 6.3 pt |
| Name to the trailing end | `2.75 i` | 8.3 pt |
| Word to capsule, capsule to word | One word space of the sentence on each side. The capsule starts at the start of the chip runs and ends at their end | About 6.4 pt |

Notes:

- **The descender.** With the name at the sentence size, the descender of "g" is 1.0 pt from the bottom edge. More space is not possible: 1 pt more at the top and the bottom gives a capsule of 26.3 pt in a line of 26.4 pt. By the ratios, the name at 0.86 of the sentence size has about 2 pt (a descender of 2.9 pt in a space of 4.9 pt), which is one more input for the question of the name size in [4.5](#45-questions-for-the-owner).
- **The text reserve.** The space between the gem and the name is a no-break space with a kerning of -3.2 pt at 22 pt in the lab. In production the value is a ratio of the font size, and a geometry test holds the result of `2 i`.
- **A test for each glyph.** The product has 11 bundled glyphs with different ink boxes. A snapshot of the enlarged gem for each glyph must show the center within 0.5 pt and the corner space of the table.

### 5.4 Limits

- Three glyphs were measured (house, cutlery, bus), in light appearance only. The wallet was judged on the enlarged image. Dark appearance was rendered and not measured.
- The stroke width of the glyph after the correction was not measured.
- The row with the name at 0.86 was not captured in this round.

## Part 6. Identity and motion (fifth round, 2026-11-29)

The owner looked at look G with the corrected spacing and said that it now looks too default, with no identity, and asked how to correct this and which motion effects to add. This part gives the cause, a form with the identity of the product in a soft shape, and three motion effects. It replaces the form of [Part 4](#part-4-soft-native-forms-third-round-2026-11-29); the geometry of [Part 5](#part-5-the-spacing-of-the-gem-fourth-round-2026-11-29) stays.

### 6.1 Why look G reads as default

A tinted capsule with a round icon and a label is the token of the system: a recipient in Mail, a variable in Shortcuts, a tag in Reminders. The round gem and the capsule removed each angle, and with the angles they removed each part that was the product: the gem became a flat disc, and the light became a weak gradient in a closed pill. The identity cannot come back through the outline, because the owner rejected the angular outlines. It must come from the material and from the behavior:

- **The material.** The direction of the product is light optics. A gem is a body that light goes through, and a caustic is light that falls on a surface. A flat disc and a closed tint show neither.
- **The behavior.** The chip is the one part of the sentence that the data changes. A default token changes with a fade.

### 6.2 Forms that were rendered

Each form keeps the capsule shape, the round gem, and the spacing of Part 5.

| Look | Form | Result in the render | Verdict |
| --- | --- | --- | --- |
| **J. Bead and light trail** | The gem is a glass bead: the body color, the rim on the lit side, and an inner light on the far side, where light collects in a glass ball. The capsule is open: its color is strongest at the gem and goes to clear before the trailing end, so it has no trailing cap | The gem reads as glass, not as a disc. The light reads as light that leaves the gem, not as a container, so the chip no longer reads as a button. No angle and no blur. Name contrast: 9.8:1 in light appearance and 7.4:1 in dark appearance (Housing) | **Recommended** |
| K. Bead and thread light | Look J at half strength, and five threads of the lit color from the gem through the capsule, as the threads of the hero current | It is the form with the most of the product in it. But the threads go through the letters and read as speed lines, and in dark appearance the name contrast is 5.1:1 | Rejected as the still form |
| K with threads only | The threads with almost no fill | The same, and the name contrast in dark appearance is 4.0:1, below the floor | Rejected |

### 6.3 Look J: the drawing

| Part | Rule |
| --- | --- |
| Bead body | The category color, as before |
| Bead inner light | A radial gradient inside the circle. Its center is 0.42 of the diameter from the gem center, along the light vector (the far side). Its radius is half of the diameter. Light appearance: the lit color at 80 % to clear. Dark appearance: white at 60 % to clear |
| Bead rim | As [2.3](#23-color) |
| Light trail | A linear gradient along the capsule, clipped to the capsule shape: the peak at the gem center, 42 % of the peak at half of the reach, clear at the reach. At rest the reach is the full length, so the color is clear at the trailing end. The lab peak is 0.71 in light appearance and 0.60 in dark appearance, at the gem center, which the gem covers |
| Label tone | The flat tertiary capsule, closed, as before. A neutral gem has no light |

The trailing end has no edge. This is correct for light, and it was a defect of the first prototype only because there the color was 5 % at each point. In look J the color under the first letter is about 0.5 in light appearance and about 0.43 in dark appearance.

### 6.4 Motion

The motion plan follows section 10: each effect has a purpose and a frequency row, each value is a token of `Motion`, and each effect has a Reduce Motion form.

| Effect | Trigger and frequency | What moves | Tokens | Reduce Motion |
| --- | --- | --- | --- | --- |
| **1. The new cast** | The category of the chip changes: a period or a filter change. Sometimes | Leave: the light goes back into the gem and the old name goes out of focus. Turn: the gem turns through its edge and takes the new color. Arrive: the light goes out along the capsule, and the new name comes into focus letter by letter behind the front of the light | Leave: `Motion.settle(Motion.fast)`. Arrive: `Motion.settle(Motion.medium)`. 0.47 s in total, no overshoot | One fade over `Motion.reduced` |
| **2. The hero is held** | The press and hold on the hero current, which shows the exact amounts today. Sometimes | The light goes to the trailing end and fills the capsule, and it goes back at the release. With behavior 1 of [3.4](#34-behavior-the-slot-that-changes), the threads of the same category stay lit in the hero | `Motion.settle(Motion.fast)`, under the limit of 150 ms for a press | The filled capsule with no transition |
| **3. The tilt** | The device attitude. Continuous | The inner light of the bead and the rim turn with the light vector. The trail does not move | The light vector of `LumenOptics`, in steps of 1 degree | The rest vector |

Purpose of each effect: the new cast explains changed data; the hold shows a selection; the tilt is the common response of the gem material.

**The new cast is the one signature moment of the chip.** It uses three motifs that the product has: light that is cast, a gem that turns, and a text that comes into focus, which is the same family as the frost reveal of hidden amounts. The amount next to the chip keeps the numeric text roll of today.

Rules for the new cast:

- **Interruption.** A second change during a cast starts the leave again from the current reach of the light. The gem does not turn back.
- **First view.** No cast plays when the sentence first shows, as section 4 states for a hero. It plays only when a value that was on screen changes.
- **Hidden amounts.** The sentence has no chip, so no cast.
- **Haptic.** None. The period control is a native control and has its own feedback.
- **Build.** The renderer is `Animatable` with one progress value, and two chained animations drive it. In the lab a view that is `Animatable` selects the old or the new chip from the progress.

Effects that this plan does not add:

| Effect | Reason |
| --- | --- |
| A loop: a pulse, a shimmer, or a light that runs along the trail | Section 10 permits a loop only for a data mark whose motion shows the direction or the pace of its data. The chip is an identity mark |
| A press scale on the chip | The chip is not a control; the card has the press |
| A glint | The plan rejects glints (section 2.8) |
| A reveal on first view | Section 4 |
| Threads during the cast | Possible, and not built: the light can go out as threads that settle into the trail. It needs its own render before a decision |

### 6.5 What was verified

- The three forms, the storyboard of the new cast at eight progress values, the filled capsule, the two tilt ends, three more hues, and a right-to-left layout were rendered in light and dark appearance.
- The new cast was played on the Simulator: AXe pressed the lab button, and a screen recording was cut into frames. The frames show each phase, and the cast takes 0.40 s to 0.47 s from the press to the last frame that changes.

### 6.6 Limits and open points

- **The line moves at the swap.** The new name has another width, so the text after the chip moves in one frame when the gem is at its edge. The frames show it. Production must decide: the amount fades with the swap, or the chip keeps the larger width until the cast ends.
- No frame measurement was made. The cast redraws the sentence for 0.47 s, which is short; the tilt cost is the open point of [2.6](#26-the-tilt-response).
- The hold was shown with a lab switch on `Motion.short`, not with the hero and not on `Motion.fast`.
- The interruption rule is text only.
- A Simulator only; the open page; one field.
- The peak values of look J are lab values. The contrast check of [2.7](#27-the-contrast-test) must use the color under the first letter, not the peak at the gem center.

### 6.7 Questions for the owner

1. Look J as the form of the chip?
2. The new cast as the one signature motion of the chip, with the two smaller effects?
3. The threads: only in the hero, or also during the cast?

## Part 7. The glass and the cast, second pass (sixth round, 2026-11-29)

The owner accepted the direction of [Part 6](#part-6-identity-and-motion-fifth-round-2026-11-29) and said that its implementation is too simple: the motion of the change is primitive, and the glass is not interesting enough. This part builds the two again. The form (a round gem, an open trail of light, the spacing of Part 5) does not change.

### 7.1 What was too simple

- **The glass.** The bead of Part 6 had two parts: a flat body and one inner gradient. The eye reads glass from more cues: the body has volume, its surface reflects, light collects on the far side, that light has a colored edge, a thing inside the body has depth, and a bright spot shows behind the body where it focuses the light.
- **The cast.** The cast of Part 6 was three steps in a row: the light goes off, the gem makes a flat flip, the light goes on. In the middle the chip was empty. Each part moved alone, and no part moved as a body with a volume.

### 7.2 The glass bead

Seven layers, in the order of the drawing. Each layer is a fill or a stroke in a `GraphicsContext`; no shader is necessary. `d` is the diameter of the bead.

| Layer | Drawing | What it shows |
| --- | --- | --- |
| 1. Body | A radial gradient of the category color: 16 % lighter at a point 0.18 d from the center on the lit side, the color at 55 % of the radius, 26 % darker at the edge (20 % and 12 % in dark appearance) | Volume |
| 2. Inner caustic | A radial light on the far side (center 0.4 d from the bead center), and a bright arc of 1.3 pt on the far inner edge. Light appearance: the lit color. Dark appearance: white with 35 % of the lit color | Light that collects in the body |
| 3. Dispersion | Two arcs of 0.8 pt at the far edge: a warm arc at the edge and a cool arc 1.5 pt inside it, each strongest at the far point | The colored edge of a caustic |
| 4. Glyph in depth | The glyph, and below it a copy at 28 % that is moved 0.9 pt along the light vector | The glyph is inside the body, not on it |
| 5. Reflection | One thin arc near the lit edge: radius 0.37 d, 0.085 d wide, 69 degrees long, white at 62 % (50 % in dark appearance), with a small blur | The surface |
| 6. Rim | The inner line of [2.3](#23-color) | The edge |
| 7. Focus | Outside the bead, on the capsule: an ellipse of the lit color with 40 % of white, 0.92 d from the bead center on the side of the name | A glass ball focuses the light behind it |

- **Tilt.** The reflection moves with the lit side, the caustic and its colored edge move to the far side, and the glyph moves by one tenth of the diameter multiplied by the change of the vector. Three layers that move by different amounts give depth. This replaces effect 3 of [6.4](#64-motion).
- **The reflection is thin.** The first render had a wider arc (0.13 d), which read as a glossy button of an older style. The arc is now an edge reflection.
- **Size.** At 19 pt the layers read as one glass body. At an accessibility text size the bead scales, and each layer is visible; the lab has that row.
- **Cost.** Eight fills and strokes and one small blur, drawn one time when the chip does not move.
- **Against the grammar.** A gem is not ink, so the rule "ink is flat" does not apply. The plan rejects glints (its section 2.8), which are sparkles; one still reflection is a wider form of the rim. The copy below the glyph is a shade inside the gem along the one light vector, not a drop shadow on the content layer. The owner must confirm the last two readings.

### 7.3 The cast

One motion with one front. The chip is never empty, and each part follows the same front.

| Part | Motion |
| --- | --- |
| Bead | It turns as a ball about its vertical axis. The new color comes across the disc behind a curved line, as the edge of day on a planet. The old glyph moves to the trailing limb and becomes narrow; the new glyph comes in from the leading limb. The reflection and the rim do not move, as on a real ball that turns |
| Light | The new light leaves the bead with a bright crest at its front. The old light stays ahead of the front, and the front removes it. The focus swells one time when the front leaves the bead |
| Name | The front reaches an old letter: the letter goes out of focus, moves 6 pt along the line, and fades. Behind the front a new letter comes out of the blur, rises 3 pt to its place, and is 10 % larger while the crest is on it, as below a lens |
| Text after the chip | The same wipe, letter by letter. Two amounts are never at one place for more than the width of the front |
| Inner caustic and its colored edge | They fade from the old color to the new color |

- **Timing.** One animation drives the cast: `Motion.settle(Motion.long)`, 0.45 s. The settle curve starts fast, so a front that follows it passes the chip in the first tenth of a second. The front uses the progress to the power of 1.8, which gives it a soft start and spreads the wipe over the full time. The bead completes its turn at 60 % of the front. The wave of letters is 70 pt wide, so three to five letters change at one time.
- **Build.** During the cast the old sentence and the new sentence are both on screen, one above the other: the old sentence draws what leaves, and the new sentence draws what arrives and the words before the chip. This is the removal and the insertion of one SwiftUI transition, so the two layouts can have different widths and nothing moves in one frame. It solves the open point of [6.6](#66-limits-and-open-points).
- **Reduce Motion.** One fade over `Motion.reduced`. **Dim Flashing Lights.** No crest and no swell of the focus.
- **Owner decision (2026-11-29): the cast takes 0.45 s**, `Motion.settle(Motion.long)`. The owner compared it with the same cast on `Motion.lumen` (0.9 s), which the second button of the lab plays, and selected the shorter form.

### 7.4 What the renders showed and what was corrected

1. **The new light covered the bead.** In the first storyboard the trail of the new color was drawn over the old half of the bead, so the bead had the new color from the first frame. The trail of the arriving sentence is now clipped out of the bead.
2. **Two amounts at one place.** The text after the chip faded as one block, so the old amount and the new amount were on screen together at different places. It now uses the wipe of the name.
3. **The cast was too fast.** The first recording showed the full change in two to three frames at 20 frames each second. The cause was the settle curve with a front that used the progress directly. With the power applied, the recording of the last build shows the change over about 0.3 s from the first frame that changes to the last, with no still time at the start, and the bead in two colors for about one third of that time. On `Motion.lumen` the same change takes about 0.6 s.
4. **The reflection.** See [7.2](#72-the-glass-bead).
5. **A jump at the start.** In the first frame of the cast the first letter of the old name was 14 % weaker than at rest. The lead of the old letters now grows with the front, so the first frame is equal to the still chip.

### 7.5 Verified and not verified

- Rendered on a Simulator in light and dark appearance: the bead at the normal size and at an accessibility text size, the storyboard of the cast, and the filled capsule.
- The cast was played with AXe and checked in the frames of a screen recording.
- The lab moved to its own Simulator, `iPhone 18 Pro iOS 27.0 lumen-chip`. Two sibling sessions installed their builds of the same application on the two existing iPhone 18 Simulators, and a capture then showed their pages.
- Not verified: a device; a veil card; the tilt in motion; a frame measurement of the cast, which draws two sentences with a blur for each letter in the wave; the cast in a right-to-left layout; a name that wraps to a second line during a cast; the interruption rule of [6.4](#64-motion), which is still text only.

## Part 8. The chip in the app (2026-11-29)

The change `replace-sentence-chip-with-light-bead` puts the chip into each summary sentence. This part states what the app has and where it differs from Parts 5 to 7.

| Point | In the app | Difference from the lab |
| --- | --- | --- |
| Bead | A solid disc of the category color with a thin rim on the lit side | **Owner finding (2026-11-29):** the glass bead of [7.2](#72-the-glass-bead) looked generated and out of the style of the app in the production sentence. The body gradient, the inner caustic, the colored edge, the copy below the glyph, the reflection, and the focus spot are removed. The bead is the gem of the grammar: a solid body and a rim. The owner has not yet said if this disc agrees with the style; it is the built form, not an owner decision |
| Light | The open trail of [6.3](#63-look-j-the-drawing): 0.71 at the bead in light appearance and 0.44 in dark appearance. No focus spot | The lab value of dark appearance was 0.60. The white name had 3.3:1 on the lightest dark surface, below the floor of 4.5:1. The token gate now holds the value (`chipLight` of the token source) |
| Name | The size and the weight of the sentence | Owner decision of 2026-11-29 |
| Mark after the chip | A colon in English and in Russian, flush to the last letter of the name; the light ends 2.75 units after the name | The chip text of a category has no trailing space, because the light has no edge. A label chip keeps the closed capsule with its space |
| Increase Contrast | A flat disc, a closed opaque capsule, and a line of 1 pt in the color of the bead | As [2.5](#25-states-and-fallbacks). A label chip takes the same form with the Uncategorized color (2026-11-30) |
| Reduce Transparency | A flat disc and a closed opaque capsule | As [2.5](#25-states-and-fallbacks). A label chip takes the same form (2026-11-30); before, it kept the translucent system fill |
| Right-to-left | The bead at the right end; the light vector and the trail mirror. The renderer has no horizontal display padding there | As [2.5](#25-states-and-fallbacks); a round bead has no tilt to mirror. SwiftUI moves a text with a renderer by the sum of the horizontal display padding in a right-to-left layout, so the end of the light can clip at the end of a line |
| Cast | One animatable view draws the old sentence and the new sentence; `Motion.settle(Motion.long)`. It also plays when the caller animates the change. A space change plays no cast: the shell has the identity of the space, so the sentence of the new space is a first view | A SwiftUI transition does not update the content of the view that it removes, so the transition of [7.3](#73-the-cast) is not the build. The cast plays in each sentence, not only in the Overview hero. The old bead fades in the last part of its turn, because the new bead can be at another place |
| Cast, the other words | Before the chip: the old words fade out in the first third, the new words show at once. After the chip line: the old words go first, then the new words come | New. It is the answer to the two layouts of [6.6](#66-limits-and-open-points) |
| Reduce Motion | The new chip shows at once | [7.3](#73-the-cast) asked one fade; the summary card contract asks an immediate change |
| Tilt | The chip reads the `lumenLight` environment value, which is the rest vector today | The light optics work sets the value later |

Not built: the light that fills the capsule while the hero is held (effect 2 of [6.4](#64-motion)), and the continue rule of an interrupted cast (a second change starts a new cast from the complete chip).

Tests of the built form: `LumenChipMathTests` (the geometry, the mirror, the cast math, the form selection, the kept entry, and the light values against the token source), the Difference card suites of `VeyrandiCardTests` (the sentences with the colon), and nineteen cases of `DifferenceCardSnapshotTests`, of which six are for the chip: Values in dark appearance, a category chip alone at AX3, a right-to-left sentence, a chip with Increase Contrast, a category chip and an account chip with Reduce Transparency, and the middle frame of the cast. No UI test plays the cast: the old sentence is hidden from assistive technology, so the accessibility tree holds only the new sentence from the first frame. The evidence of the build is in the change `replace-sentence-chip-with-light-bead` (Git history).

Not verified in the app: a device, a frame measurement of the cast, the cast in the Overview hero (the example book has records in one month, so a period change gives a change of state), the cast in a right-to-left layout, and Reduce Motion on a Simulator.

## Evidence

Local only, in `.local-output/chip/` of the worktree of this branch:

- `sheet-zoom-looks.png`: the sticker, the gem prototype, and the looks A, B, and C, enlarged three times, in light and dark appearance.
- `sheet-states.png`: the two tilt ends, three more hues, the label tone, and the right-to-left row, in light and dark appearance.
- `sheet-zoom-directions.png`: the looks A, D, D with the name at the sentence size, E, and F, enlarged three times, in light and dark appearance (second round).
- `sheet-directions-states.png`: look D at the two tilt ends, in two more hues, with the label tone, and in a right-to-left layout; look F in one more hue (second round). `r6-*` are the full screens.
- `sheet-zoom-native.png`: look D, look G with the round gem, look H with the round gem, the upright tile, the tilted tile, and the soft gem, and look G with the soft gem, enlarged three times, in light and dark appearance (third round, first build).
- `sheet-native-states.png` and `sheet-native-more.png`: look G with the solid and the soft round gem, in four hues, with the label tone, in a right-to-left layout, and with the name at 0.86 (third round, last build). `r7-*` and `r8-*` are the full screens.
- `sheet-spacing.png`: look G before and after the spacing correction, the soft gem, three more hues, the form in a line, and a right-to-left layout, in light and dark appearance (fourth round). `sheet-zoom-spacing.png`: the before and after rows at the start of a line and in a line, enlarged three times. `r11-*` are the full screens.
- `sheet-zoom-identity.png`: look G and the looks J, K, and K with threads only, enlarged three times, in light and dark appearance (fifth round). `sheet-motion-storyboard.png`: the storyboard of the new cast, the filled capsule, and the two tilt ends, in light and dark appearance. `r12-*` are the full screens.
- `cast-light.mp4`: the screen recording of the new cast on the Simulator. `cast-clip.mp4` is the part with the cast, and `cast-clip-slow.mp4` is the same part at one fifth of the speed. `sheet-cast-frames.png`: 15 frames of the recording, each third frame.
- Sixth round: `glass-large-light.png` and `glass-large-dark.png` (the bead at an accessibility text size), `glass-normal-light.png` and `glass-normal-dark.png` (the bead at the normal size, enlarged three times), `storyboard-light.png` and `storyboard-dark.png` (the cast at eight progress values), `sheet-cast-frames.png` (the recording of the cast at 60 frames each second), `sheet-cast-frames-slow.png` (the cast on `Motion.lumen` at 30 frames each second), `cast-clip.mp4`, `cast-clip-slow.mp4` (one fifth of the speed), and `cast-clip-lumen.mp4`. `r17-*` are the full screens. The clips and the frame strips of the fifth round have the same names and were replaced.
- `r3-light-1.png`, `r3-light-2.png`, `r3-dark-1.png`, `r3-dark-2.png`: the full screens of the last build. `r1-*` and `r2-*` are the two earlier rounds.
- `build-1.log` to `build-17.log`: seventeen `xcodebuild build` runs for an iPhone 18 Pro Simulator (iOS 27.0), each with exit 0. The first-round screenshots (`r3-*`) are from the third run, the second round (`r6-*`) from the sixth, the third round (`r8-*`) from the eighth, the fourth round (`r11-*`) from the eleventh, the fifth round (`r12-*`) from the twelfth, and the sixth round (`r17-*`) from the seventeenth, which has the lab code of the last commit.
- `lint.log`, `screen-text.log`, `rules.log`: `tools/lint.sh`, `tools/screen_text_lint.py --check`, and `python3 -m unittest tools.tests.test_repository_rules` (7 tests), each with exit 0.

The lab code of the six rounds was `LumenLabChip.swift`, `LumenLabChipSentence.swift`, `LumenLabChipMotion.swift`, and `LumenLabChipGlass.swift` in `Sources/VeyrandiUI/DesignSystem/`, in a DEBUG condition. The build removed these files; they are in the Git history before commit `9c34a31ce`. `LumenLabChipPage.swift` stays and shows the production sentence.

## Limits of this evidence

- Each render is from a Simulator. No look was seen on a device, where the light field, the display, and a real tilt differ.
- The looks were rendered on the open page with one field. A veil card, the three moods, Increase Contrast, Reduce Transparency, and an accessibility text size were not rendered with the new looks; their rows in [2.5](#25-states-and-fallbacks) are rules, not results.
- The tilt response has two still rows and no motion capture. Its drawing cost is not measured.
- The lab draws its own sentence. It does not go through `SummarySentence`, the fit rule, or a localized string, so the first build in production can show a difference.
- The text color finding comes from the commit history, the snapshot pairs, and a host probe on macOS. No test ran on iOS with the correction.
- The geometry of Part 1 comes from one Simulator image at one text size. Other sizes follow from the ratios and were not measured.
- Part 3 has the same limits: a Simulator, the open page, one field, and still rows for the tilt. Its four behaviors are text only.
- Part 4 has the same limits. The soft gem glyph of the lab is the light value with 22 % of black, not a token.
- The lab code has no test of its own.
- The judge step of the design review skill did not run on the lab page; the page is throwaway code, and this record is its review.
