# Lumen elements plan (2026-11-28)

Status: a dated design record and a proposal, not a rule. It applies the light optics direction of 2026-11-28 to each custom visual element and proposes a signature element for each root. The production design is not built. Prototypes of the new elements are in a debug gallery, and [Part 4](#part-4-prototypes-and-measurements-2026-11-28) has their findings and the device measurements. The owner answered the open questions on 2026-11-28; [Owner decisions](#35-owner-decisions-2026-11-28) holds the answers, and the text below includes them. Each number is still a start value for a prototype. The direction itself is in the Light optics part of the [Lumen foundation](overview-visual-foundation.md) and in `docs/design/light-optics-research.md`; this record does not change it. [DESIGN.md](../../DESIGN.md) owns each rule that this record quotes.

## Question

Which custom elements agree with the light optics direction, which elements must change, and which element gives each root screen its own identity with data and not with decoration?

## Method and limits

- Read: `Sources/VeyrandiUI/DesignSystem`, `Shaders`, `ThinkingOrbs`, `Charts`, `SummaryCard`, `Marks`, the lead view of each root, DESIGN.md section 1, and sections 3 to 10, 13, and 16.
- Device evidence: the Overview root in light appearance only (`.local-output/lumen-audit/` of the main checkout, and the owner screenshot that points at the sentence chip). The other roots, dark appearance, and a scroll were not seen on the device.
- References: 12 screens of 10 finance apps from the AppLlama library, viewed on 2026-11-28 (list in [Sources](#sources)). Five of the 12 show a donut for a budget or for category shares. The others show an axis chart with a plain line or plain bars. None has a data mark that belongs to the product. This supports the word "generic" below for the donut, the plain axis chart, and the pace chart with a dashed even line. For each other element, such as the area under a line, the skeleton shimmer, and the tinted icon tile, that word is the assessment of this record from known products, with no screen in this set.
- No prototype was built. Each value below is a start value for a prototype on the device.
- `LumenOptics`, `LumenGem`, `LumenHead`, and `LumenBar` are proposed names. They are not in the code. The `lumen-names` check reads DESIGN.md and the Lumen foundation, so these names must not go into those two files before the code has them.
- Not read in detail: the geometry of the radial plan chart, the story proof marks, the widget charts, and the count of Thinking Orb states that a screen uses.

## Summary

1. The system has one distinctive mark, the hero current, and one distinctive primitive inside it: the **thread**. The plan makes the thread the stroke of each root hero. Five roots show five relations with one primitive: a flow (Overview), a position in time (Transactions), a reserve against time (Planning), a level in time (Capital), and a composition (Analytics).
2. The elements have no common light. The code has at least six different baked top lights, two glows, two drop shadows, and three washes, each with its own values. The grammar below gives one light vector and three rules: ink is flat, a color on a surface has a visible source, and no content element has a drop shadow.
3. The sentence chip changes from a sticker to a **gem**: a solid tile that keeps its tilt of 6 degrees, loses its keyline and its shadow, has a rim on the lit side, and casts a caustic of its color into the capsule. The same gem replaces the cover sticker and gives the tile wash a source. **Built on 2026-11-30 in another form:** the chip is a round bead with no tilt and an open trail of light ([chip record](lumen-elements-chip.md#part-8-the-chip-in-the-app-2026-11-29)). The cover sticker and the tile wash did not change.
4. The four root heroes are ink on the open page. Their static form needs none of the six points of the direction, so their work can start at once, in parallel with the light and the veil. Their tilt response needs point 4.
5. The thin film has one use: one pass on the goal mark when a goal is reached. The fiber highlight has one use: the tilt response of a hero thread bundle. Glints are rejected.
6. The reserve, the spectrum, and the hem are loops, as the current is. The rule against decorative loops changes: a data mark can loop when its motion shows the direction or the pace of its data. The day line is static.
7. The light of a root takes the state of its hero. The Overview root is no longer the only root with a mood.

## Part 1. Existing elements

### 1.1 Findings across the elements

| Finding | Evidence in the code |
| --- | --- |
| Six baked top lights | `Lumen.columnFill` (ink to 50 % at the foot), `LumenColumnLight` (white 28 % to the center), the strip gloss (white 16 % to the center, `LumenCategoryStrip.light`), the card hairline (10 % or 20 % to 5 %), the trend area (tint 18 % or 28 % to 0), the trip track (ink 55 % to 100 %) |
| A color with no source | `lumenCard(hue:)` puts a radial wash in the top leading corner; the foundation says that it adds no meaning. `LumenTripGround` has a second wash. The sentence capsule is a flat fill at 14 % or 22 % |
| The only drop shadows | The sentence sticker and the cover sticker (3 pt offset, 28 % black, light appearance). A veil has no shadow, so these two shadows are the only ones in the content layer, and they state a light of their own |
| Two glows | `.shadow(color:)` on the current column (radius 6) and on the selected strip segment (radius 7), in the two appearances. A light page cannot show emission |
| Four press styles | `LumenPressStyle` (0.97), `LumenRowPressStyle` (0.98 and a raised cell), `LumenTilePressStyle` with `lumenTileMotion` (0.97, a hue overlay, impact 0.5), `LumenTripPressStyle` (0.97, impact 0.6), and the private `PressedRegionStyle` |
| Five or more fraction bars | `NativeShareTrack`, `LumenCategoryBar`, `LumenTileShareBar`, the bar of `LumenTileRanks`, `LumenInsightSegments`, `LumenTripTrack`, `NativeBudgetBar`, `NativeCapitalBalanceBar`. Two dash patterns: `[3, 3]` and `[4, 4]` |
| Three identity marks with one geometry | `NativeEntityMark` (radius 0.32 of the side), the sentence sticker (0.34), `NativeCoverSticker` (12 of 36). The keyline is 1.5 pt in one and a literal 2.5 pt in the other |
| Two hash functions | `lumenHash` in `LumenEffects.metal` has no sine. `veyrandiHash` in `VeyrandiEffects.metal` is `fract(sin(...))`. The GPU difference that the research names applies to the four native effects, not to the aurora |
| Motion values outside the tokens | The press scales, the entrance (0.94, 18 pt, 30 %), the hero hand-off, and the haptic intensities are literals in five files |

### 1.2 Inventory

Verdicts: **keep** (no change), **refit** (same role, new drawing), **merge** (one implementation in place of several), **replace** (new element in the same place), **remove**.

#### Light and surfaces

| Element | File | What it draws and how | Generic or distinctive | Verdict |
| --- | --- | --- | --- | --- |
| Aurora | `DesignSystem/LumenEffects.metal`, `LumenLight.swift` | A color effect with five value-noise reads; three mood colors; 30 frames each second | Generic: a pastel wash with no form (research) | Replace, as point 1 of the direction states |
| Card veil | `DesignSystem/LumenSurface.swift` (`lumenCard`) | A flat fill at the veil opacity, a radial wash, a gradient hairline | Generic: it does not read the light | Refit to the optical veil (point 3); the wash becomes a caustic ([R1](#r1-the-gem-and-its-caustic)) |
| List section veil | `DesignSystem/LumenListSurface.swift` (`LumenRowSurface`) | The same fill and hairline for each row place | Same | Merge with the card veil: one veil, one edge |
| Trip ground | `DesignSystem/LumenTripCover.swift` (`LumenTripGround`) | The card color mixed with the cover hue, a radial wash, a hairline in the hue | A third card variant | Merge: the one veil with a body tint ([R4](#r4-one-veil-for-the-card-the-list-the-trip-cover-and-the-placeholder)) |
| Placeholder and shimmer | `LumenLight.swift` (`LumenPlaceholder`), `lumenShimmer` | A bright band that crosses a fill at 60 frames each second | Generic: the usual skeleton shimmer | Replace with the loading window ([R4](#r4-one-veil-for-the-card-the-list-the-trip-cover-and-the-placeholder)) |
| Card entrance | `LumenSurface.swift` (`lumenEntrance`) | A scroll transition from 0.94 scale, 18 pt, 30 % | Common | Refit: opacity and offset only; the scroll shear of point 4 carries the motion |
| Floating glass | `LumenSurface.swift` (`lumenFloating`, `lumenPrimaryAction`) | System Liquid Glass | Native | Keep |

#### Identity marks

| Element | File | What it draws and how | Generic or distinctive | Verdict |
| --- | --- | --- | --- | --- |
| Sentence chip and sticker | `DesignSystem/SummarySentence.swift` (`ChipRenderer`, `NativeStickerStyle`) | A `TextRenderer` draws a capsule at 14 % or 22 % of the category color, and a solid tile at 0.92 of the line height with a tilt of 6 degrees, a 1.5 pt keyline, and a black shadow | The inline chip is distinctive: the sentence names a thing that the person can see. The sticker treatment is not: a keyline, a tilt, and a drop shadow are a common trend, the tilt at 17 pt looks like an alignment defect, and the shadow has a light of its own. The owner pointed at this element | Refit to the gem ([R1](#r1-the-gem-and-its-caustic)). The owner keeps the tilt (2026-11-28); the keyline and the shadow go. **Built on 2026-11-30:** the renderer is `DesignSystem/LumenChipRenderer.swift` with `LumenChipPlan` and `LumenChipPaint`; the sentence has no sticker, and `NativeStickerStyle` (in `DesignSystem/NativeStickerShadow.swift`) holds only the tilt and the shadow of the cover sticker ([chip record](lumen-elements-chip.md#part-8-the-chip-in-the-app-2026-11-29)) |
| Cover sticker | `Marks/NativeEntityMark.swift` (`NativeCoverSticker`) | A 36 pt tile with a plane glyph, a 2.5 pt white border, a shadow, a tilt | The same treatment in a second implementation | Merge into the gem |
| Entity mark | `Marks/NativeEntityMark.swift` (`NativeEntityMark`) | A tile at 14 % or 22 % of the color with a glyph in the color; forms tile, lead, ring, disc | Generic: the tinted icon tile of each finance app. It is correct for a dense list | Keep flat in rows; the lead form becomes a lit gem |
| Account monogram | `DesignSystem/LumenAccountMonogram.swift` | Initials on the tint at 13 % | Generic, quiet | Merge into one mark family ([R5](#r5-one-bar-and-one-mark-family)) |
| Card badge | `LumenSurface.swift` (`LumenBadge`) | An SF Symbol on a tint circle at 16 % | Generic | Refit: the badge is the source of the tile caustic |
| Due chip | `DesignSystem/LumenRowPressStyle.swift` (`LumenDueChip`) | A caption capsule; the tint when the date is near | Quiet; the text is the cue | Keep |
| Thinking Orb | `ThinkingOrbs/` | A `Canvas` of monochrome dots and lines from CPU geometry; nine states; 20 pt and 64 pt; 30 frames each second | Distinctive: it has states with a meaning and it is not a sparkle or a gradient ball. Its still frame is also the AI mark | Keep; small refit ([R7](#r7-the-thinking-orb)) |

#### Data marks

| Element | File | What it draws and how | Generic or distinctive | Verdict |
| --- | --- | --- | --- | --- |
| Hero current | `DesignSystem/LumenHeroFlow.swift`, `LumenHeroMotion.swift` | Two `Canvas` layers: 24 threads, a blurred glow layer, a running light; 30 frames each second | Distinctive: no other product has it | Keep; refit its link to the light ([R8](#r8-the-hero-current)) |
| Tile columns | `DesignSystem/LumenTileColumns.swift` | Capsule columns with a gradient fill; a tint glow on the current column | The gradient is a baked light | Refit: flat ink, one head ([R2](#r2-flat-ink-and-one-head)) |
| Tile shares and ranks | `DesignSystem/LumenTileShares.swift` | Flat capsule bars in category colors; a dashed track for an unknown share | Correct ink | Keep; merge the bar ([R5](#r5-one-bar-and-one-mark-family)) |
| Tile trend line | `DesignSystem/LumenTileTrend.swift` | A line with an area gradient below it and an end dot with a halo | Generic (assessment): the area under a line is a common chart of finance and trading apps | Refit: no area; the line is a thread with a head ([R2](#r2-flat-ink-and-one-head)) |
| Tile ring | `DesignSystem/LumenTileRing.swift` | A ring with an angular gradient to a lit head | Agrees with the thread: it brightens toward its head | Keep; use the common head. Replaced on 2026-11-29: the goal mark (`DesignSystem/LumenTileGoal.swift`) is in its place and the ring is removed |
| Tile delta | `DesignSystem/LumenTileDelta.swift` | An arrow and a signed amount | Correct: sign, arrow, and color | Keep |
| Category strip and bar | `DesignSystem/LumenCategoryStrip.swift` | Segments with a white gloss; the selected segment grows, glows, and gets a caret | The selection is good. The gloss is a baked light | Refit ([R2](#r2-flat-ink-and-one-head)) |
| Trip track, figure, countdown | `DesignSystem/LumenTripTrack.swift`, `LumenTripFigure.swift`, `LumenTripCover.swift` | A track with a gradient fill and a tick for today | Quiet | Keep; flat fill with a head; merge the bar |
| Insight segments | `DesignSystem/LumenInsightSegments.swift` | Ten segments in two halves | One more bar | Merge ([R5](#r5-one-bar-and-one-mark-family)) |
| Chart callout, day slot, flow band | `DesignSystem/LumenChart.swift` | A capsule callout; gradients for the day slot and the Flow bands | The Flow gradient is the usual Sankey gradient | Callout: keep. Flow bands: refit to thread groups with [the unfold](#27-smaller-forms) |
| Chart style | `DesignSystem/NativeChartStyle.swift`, `Charts/NativeShareTrack.swift` | Line widths, the dash, the planned stripes at 135 degrees, `NativeShareTrack` | The stripes are a good cue with no color | Keep; one dash value |
| Trend line chart | `Charts/NativeTrendLineChart.swift` | Swift Charts lines with a glass marker (owner decision 2026-11-23) | Native | Keep; the Capital lead gets [the hem](#24-capital-the-hem) |
| Budget pace chart and bar | `Planning/NativeBudgetPacePlot.swift`, `NativeBudgetBar.swift` | A Swift Charts step chart, and a 14 pt capsule bar | Generic: the same pace chart is in the reference set | Replaced in the Planning lead by [the reserve](#23-planning-the-reserve) (2026-11-30). The budget detail keeps the pace chart, and each budget row keeps its bar at 8 pt |
| Radial plan chart | `Planning/NativeRadialPlanChart.swift`, `NativeRadialPlanCanvas.swift` | A `Canvas` with rings and spokes, an area shape, and dots, for the planned subscription cost of 12 months; a list at an accessibility text size | Distinctive: a year as a circle agrees with a cost that repeats | Keep; apply the stroke set and the head of the grammar |

#### Shader effects

| Element | File | What it draws and how | Generic or distinctive | Verdict |
| --- | --- | --- | --- | --- |
| Frost reveal and grain | `Shaders/VeyrandiEffects.metal` (`veyrandiFrost`), `Resources/PageFrostGrain.png` | Amounts use a layer effect with 13 samples in two rings, up to 6 pt, under a monochrome grain. Unlock uses the system blur and a grain tile | It agrees with the direction: frost is the material of the veil, and "hidden" is "frosted" | Keep; the common hash ([R6](#r6-the-shader-effects)) |
| Ink bleed | `veyrandiInk` | A front with a noise edge that grows one time | Distinctive and bound to one event | Keep; the common hash |
| Scrub lens | `veyrandiLens` | A distortion effect: a flat magnification of 1.35 in a 36 pt circle with a hard edge | A flat magnifier, not a lens | Refit: the lens function of point 4 ([R6](#r6-the-shader-effects)) |
| Scan sweep | `veyrandiSweep` | A band with a hard edge in the label color at 12 % | Plain | Refit, low priority ([R6](#r6-the-shader-effects)) |

#### Press styles

| Element | File | Verdict |
| --- | --- | --- |
| `LumenPressStyle`, `LumenTilePressStyle` with `lumenTileMotion`, `LumenTripPressStyle`, `PressedRegionStyle` | `LumenSurface.swift`, `LumenTileMotion.swift`, `LumenTripCover.swift`, `SummaryCard/DifferenceCard.swift` | Merge into one surface press ([R3](#r3-one-press)) |
| `LumenRowPressStyle` | `LumenRowPressStyle.swift` | Keep as the row press |
| `ActionCapsuleButtonStyle` | `DesignSystem/ActionCapsuleButtonStyle.swift` | Keep: it is a control, not a surface |

### 1.3 The shared grammar

#### Materials

Each visual element is one of five materials. The material sets how the element reads the light and what it does on a press, a tilt, and a scroll.

| Material | Members | Reads the light | Tilt | Touch | Scroll |
| --- | --- | --- | --- | --- | --- |
| Light | The field behind a page | It is the field | Shifts by 6 pt at most | A ring that fades | Shears |
| Veil | The card, the list section, the trip cover, the placeholder, the lock cover | Its shader computes the field again at the refracted point (point 3) | The rim and the fringe move along the edge | A lens under the finger | The refraction at the edge stretches |
| Ink | Text, figures, each chart mark, the thread, the bar, the track | It does not read the field. It is a flat color | None, with one exception: the thread bundle of a hero gets a highlight band | Selection only | None |
| Gem | An identity mark where it is the subject: the sentence chip, the lead mark, the cover mark, the card badge | It reads the light vector only: a rim on the lit side and a caustic on the far side | The rim and the caustic turn | None of its own | None |
| Glass | System Liquid Glass | The system | The system | The system | The system |

Rules:

- **Ink does not move.** A figure, a text, and a chart mark have no tilt response and no scroll response. This keeps "financial text and chart marks remain stable" of section 10.
- **A hero thread bundle is the one exception (owner decision 2026-11-28).** A tilt moves one highlight band across the bundle of the current, the reserve, the hem, and the spectrum. The band has no hue. It changes the luminance of a thread by 25 % at most (owner decision 2026-11-29, one value for each hero bundle; the first limit was 15 %, and the band did not show at that value; a start value of 30 % came between the two). At each point a lit thread stays brighter than a thread with no light, so the band never changes what the data states. No thread changes its place or its length.
- **A hero thread has three more exceptions (owner decision 2026-11-29).** A thread of a hero bundle can have a fall of brightness along its length that is form and not data, the two mood colors along its length, and a glow in dark appearance. The hero current has each of them, and [the hem](lumen-elements-hem.md) uses them to make its edge the brightest part. The rules "Ink fill: flat", "Thread fade", and "Glow" of the table below stay for each other mark.
- **A gem is lit only where it is the subject.** In a row of a list an identity mark stays the flat tile of today. A list can have 50 rows, and 50 lit marks are noise and cost.
- **Glass is not a content surface.** A veil and a gem are not Liquid Glass and use no `glassEffect`.

#### One source for the light

- One value type, here named `LumenOptics`, holds the state that point 4 of the direction names: the time, the seed, the mood, the light vector, the tilt shift, the scroll shear, and the last touch (point and age). The owner of the page backdrop sets it in the environment.
- A veil shader gets the whole state as uniforms. A `Canvas` element (a gem, a head) reads the light vector only.
- No element computes a noise, a highlight direction, or a glow of its own. Only `Sources/VeyrandiUI/DesignSystem` reads `LumenOptics`, as the One source rule of section 9 states for the light and the veil.
- A snapshot test and a preview use one still state: time 0, the light vector at rest, no touch.

#### One light vector

- The light comes from the crown: from the top of the screen, with the lean of the curtain. Start value: about 15 degrees from the vertical, to the leading side. It mirrors in a right-to-left layout, and the lean of the curtain mirrors with it (owner decisions 2026-11-28), so the light always falls along the rays.
- A highlight is on the side of an edge that faces the light. A caustic falls on the opposite side. No element has a second direction.
- A tilt turns the vector by 20 degrees at most (start value). The 6 pt limit of the direction applies to the field.
- The fallback of the card edge with no shader is a 1 pt hairline with its gradient along the light vector. Today its gradient goes from the top to the bottom, which is the vector at rest with no lean.

#### Edges and strokes

| Part | Rule |
| --- | --- |
| Veil edge | One edge for the card, the list section, the trip cover, and the placeholder: the bevel of point 3. With Increase Contrast: the plain 1.5 pt hairline at 30 % of today |
| Ink fill | Flat. No gradient, no gloss, no stroke around a fill |
| Stroke set | Hairline 1 pt (a rule, a guide, a dash); thread 1.4 pt, scaled with the text size, and 2 pt with Increase Contrast; line 2 pt, and 2.5 pt for the current period. Round caps |
| Track | The ink at the track opacity (8 % light, 14 % dark). A value that is not known is a dashed 1 pt track with one dash value, `NativeChartStyle.dash` |
| Thread fade | A thread can fade along its length only when the fade is data: the light goes out where the money goes out |
| Head | The lit end of a mark: a solid dot in the color of the mark. Dark appearance: a glow with a radius equal to its diameter. Light appearance: no glow |
| Gem | A solid body in the identity color with the glyph in the on-identity color. A rounded square (radius 0.32 of the side) for a category or a context; a circle for a system subject. A 1 px rim on the lit side (white at 35 % light, 20 % dark). In the sentence chip and on a cover it keeps the tilt of 6 degrees (owner decision 2026-11-28). No keyline and no shadow. **Changed on 2026-11-29:** in the sentence chip the gem is a circle with no tilt, also for a category; the tilt stays only on a trip cover ([integration record, section 9](lumen-elements-integration.md#9-owner-answers-2026-11-29)) |
| Caustic | A radial pool of the gem color on the far side of the gem, inside its container. Its strongest value is the tile mix of today (14 % light, 22 % dark), so the contrast of text on it does not go below the value of today |
| Shadow | No drop shadow in the content layer |
| Glow | Dark appearance only, on a head and on a selected mark |

**A color has a source.** A veil, a capsule, or an area of the page has a color from two sources only: the field, or the caustic of a gem or the glow of a head that is visible in the same container. This rule removes each wash with no source.

#### Motion tokens

The token table of section 10 stays. The Lumen values that are literals today become named values in `Sources/VeyrandiUI/Motion/Motion.swift`, in one group. The values in the second table are start values for the prototype.

| Existing literal | Where | Proposed name |
| --- | --- | --- |
| 0.97 press scale; 0.98 row scale | Four press styles | `Motion.pressSurface`, `Motion.pressRow` |
| 0.94 scale, 18 pt, 30 % entrance | `lumenEntrance` | `Motion.entrance` (opacity and offset) |
| Impact 0.5 and 0.6 | Tile and trip press | One value through the Haptics switch of Settings |
| `LumenHeroMotion` values | The hero | Stay there; they belong to one mark |

| New token | Start value | Use |
| --- | --- | --- |
| Tilt shift | 6 pt | The largest shift of the field (the direction) |
| Tilt turn | 20 degrees | The largest turn of the light vector |
| Tilt filter | One Euro, least cutoff 1 Hz | The filter of the device attitude (research) |
| Ring speed and life | 600 pt each second; 0.45 s (Long) | The ring of a touch |
| Lens radius; in and out | 44 pt; Fast in, Medium out | The lens under a finger and under a pointer |
| Shear limit and settle | 12 pt; a closed-form spring over Medium with no bounce | The scroll response of the field |

#### Press, tilt, and scroll

**Owner rule (2026-11-29), entry in `decision-log.md`:** the speed of a scroll does not move the light; the light stays in place while its page scrolls. This replaces "Shears" in the material table, the token "Shear limit and settle", and the shear of the field in the tables of this section. The hero hand-off and the entrance of a card follow the position of the scroll, not its speed, and stay.

| Event | Response | Frequency gate of section 10 |
| --- | --- | --- |
| Press on a veil that opens a detail (a card, a tile, a trip cover) | The lens under the finger and one soft impact. No ring (owner decision 2026-11-28). The scale of today stays until the prototype shows that the lens is sufficient alone | Sometimes |
| Press on a row | The raised cell of today. No ring and no lens | Several times a day: under 150 ms |
| Press and hold on a hero mark | The exact amounts, as on the current today, and one ring in the field from the touch point | Sometimes |
| Selection of a mark | The selected mark gets a head or a glow (dark) and a caret or a readout; the other marks go to 30 % (45 % with Increase Contrast). A selection haptic during a scrub only | Sometimes |
| Pointer on iPad | The lens follows the pointer at half strength, with no ring | Native hover |
| Tilt | Light, veil, gem, and the highlight band of a hero thread bundle | Continuous; point 4 owns the values |
| Scroll | The field shears; the veil edge stretches; the hero hands off; a card enters with opacity and offset | Many times a day: an owner exception, as the entrance is today |
| A rare moment (a goal reached, the first account) | One ring and one stronger caustic at the mark, with one haptic pattern | Rarely |

#### Accessibility fallbacks

| Setting | Light | Veil | Ink | Gem |
| --- | --- | --- | --- | --- |
| Reduce Motion | A still field at a fixed time; no tilt, ring, or shear | A still rim; no lens; press is opacity | The final state at once; selection is static; no hero loop and no highlight band | A still rim and caustic |
| The Tilt effects switch of Settings is off | No tilt | A still rim | No highlight band | A still rim and caustic |
| Low Power Mode, or a thermal state of serious or more | As Reduce Motion for each loop and each sensor read | The press scale stays | No change | Still |
| Dim Flashing Lights | No ring and no stronger caustic | No change | No change | No change |
| Reduce Transparency | The field at 40 % | The opaque card; no refraction and no frost | No change | Flat tile; no caustic |
| Increase Contrast | The field as low as the 7:1 rule needs | The opaque card with the plain hairline | Heavier strokes; no glow; a selected mark gets an outline | Flat tile with an outline; no rim and no caustic |
| Differentiate Without Color | No change | No change | Each cue has a side, a shape, a sign, or a label; no mark states a value with color only | The name is always next to the gem |
| Accessibility text size | No change | No scale motion | A hero mark moves below the figure and the sentence; a mark that cannot fit becomes its list | The chip moves to its own line (section 4) |
| Hidden amounts | The neutral mood | No change | Tracks only; no mark, no head, no light | The neutral glyph of today |
| VoiceOver | Hidden | Hidden | The readout and the spoken amount | Hidden; the name is in the text |

The thermal state and Dim Flashing Lights are new stop conditions. Today the loops read Reduce Motion, Low Power Mode, the scene phase, and the visibility only. Since the hero kit (2026-11-29), a hero loop reads the thermal state also (`LumenLoopGate`); the aurora does not.

**Owner decisions (2026-11-28):** Settings gets one switch for the tilt response, next to the Haptics switch, on by default. Its name is "Tilt effects" in English and "Эффекты наклона" in Russian. It stops only the read of the device attitude and each tilt response. The lens, the ring, the scroll shear, and the loops stay; Reduce Motion stops them. Reduce Motion, Low Power Mode, and the thermal state stop the tilt response also when the switch is on. Its place belongs to section 12. The owner decision of 2026-12-01 replaces the name and the scope: the switch is "Tilt and touch effects", and it stops the ring of a touch also ([decision log](decision-log.md)).

### 1.4 Refit proposals

Cost: **S** is one day or less in one or two files. **M** is two to four days. **L** is one to two weeks with tuning on the device.

#### R1. The gem and its caustic

- **Build.** One view, `LumenGem`, in the design system, and the same drawing in `ChipRenderer`. In `drawSticker`: keep the rotation of 6 degrees (owner decision 2026-11-28); remove the shadow filter and the keyline stroke; fill the tile; stroke the part of the tile path that faces the light with the rim color at 1 px. In `draw(layout:in:)`: replace the flat capsule fill with a radial gradient of the category color. Its center is the gem center moved by 0.6 of the gem side to the far side, its radius is 2.2 of the side, and it goes from the tile mix of today to 35 % of that value, so the capsule keeps its form. Pass the light vector to the renderer as a property. `NativeCoverSticker` and the lead form of `NativeEntityMark` use `LumenGem`. In `lumenCard(hue:)`: move the center of the wash to the badge of the card header and make its radius about 90 pt, so that the badge is the visible source. A card with no badge gets no wash (owner decision 2026-11-28).
- **Fallback.** `SummaryChipTreatment.flat` stays, and Increase Contrast and Reduce Transparency select it.
- **Built on 2026-11-30, the chip part only.** The chip has no `LumenGem` view and no treatment: `SummaryChipTreatment`, its environment value, and `lumenGemBoost` are removed. `SummarySentence` selects one of three forms from the environment (lit, flat, flat with a line), and the caustic is an open trail of light, not a radial pool. The cover sticker, the lead form of `NativeEntityMark`, and the wash of `lumenCard(hue:)` are as before ([chip record](lumen-elements-chip.md#part-8-the-chip-in-the-app-2026-11-29)).
- **Cost.** S for the chip. S for the cover and the lead mark. S for the tile wash.
- **Risk.** The owner accepted the change on 2026-11-28; it replaces the keyline and the shadow of the decision of 2026-10-08 and keeps its tilt. Section 9 must name the caustic as a Lumen mark, because it is a gradient. The contrast of the chip name on the caustic must be in a test; the strongest value does not go above the value of today.

#### R2. Flat ink and one head

- **Build.** Remove `LumenColumnLight`, the strip gloss, the gradient of `Lumen.columnFill`, the area of `LumenTileTrendLine`, and the gradient of `LumenTripTrack`. Add one `LumenHead` view and use it for the end dot of a trend, the head of the ring, the tick of the trip track, the current column, and the head of a hero thread. Move the two `.shadow(color:)` glows behind a dark appearance condition. In light appearance a selected segment keeps its growth, its caret, and the fade of the other segments.
- **Cost.** S.
- **Risk.** Many snapshot images change. The columns are flatter; the veil and its edge carry the depth, so this risk is acceptable only after the optical veil is on the device. Before that, the change can look plain.

#### R3. One press

- **Build.** One `LumenPressStyle` with two levels, surface and row. It replaces the tile, trip, and region styles. The hue overlay of a pressed tile becomes the stronger caustic of its badge. One haptic value goes through the Haptics switch. The lens arrives with point 4; until then the style keeps the scale of today. A card press starts no ring: the ring is for a press and hold on a hero and for a rare moment (owner decision 2026-11-28).
- **Cost.** S now; M with the lens.
- **Risk.** The lens on a card that scrolls: the press state of a button in a scroll view starts late, so the lens must come in on the Fast duration or it is not seen.

#### R4. One veil for the card, the list, the trip cover, and the placeholder

- **Build.** This plan asks two parameters of the veil shader of point 3: a body tint (the trip cover is colored glass, so the light that goes through it takes the cover hue), and a transmission gain (a placeholder is a veil with a higher gain, so the slow luminance of the field shows through it). The loading pulse is then the light itself, and `lumenShimmer` goes. With Reduce Motion a placeholder is the static fill of today. The app lock cover can be the same veil at its heaviest frost with no content below it: the frost is analytic, so no value of the person is in the shader.
- **Cost.** S after point 3 is built.
- **Risk.** The hero placeholders are on the open page, not on a veil; each placeholder needs its own small veil shape. The lock cover must stay opaque for privacy; the heaviest frost must show no content, which is true only when the cover view has no content below it.

#### R5. One bar and one mark family

- **Build.** One `LumenBar` with these options: a fraction, parts, a tick, a head, segments, and the dashed unknown state. One mark family for the entity mark, the account monogram, and the card badge, with one radius rule.
- **Cost.** M, in steps, one caller at a time.
- **Risk.** The visible effect is small. The gain is for the developer and for the next agent. Do it after the visible work.

#### R6. The shader effects

- **Build.** Put the integer hash of the research in one shared header and use it in the frost, the grain, and the ink. Give the scrub lens the lens function of point 4: a smooth fall to the edge in place of the hard step, and the rim of the veil. The 36 pt size and the 1.35 scale of the owner decision of 2026-10-17 stay. The scan sweep becomes a thin line of light with a soft trailing fall, in the label color, in place of the flat band.
- **Cost.** S for the hash. S to M for the lens after point 4. S for the sweep.
- **Risk.** A new hash changes the grain image, so the snapshot of each effect changes one time.

#### R7. The Thinking Orb

- **Build.** Keep the geometry, the states, and the monochrome ink. Add the light vector to the opacity of a dot or a line: a mark on the lit side is stronger. The orb then has a lit side that agrees with each other element, and with a tilt the lit side turns, because the orb is not a financial mark. Use the stroke set of the grammar. Count the states that a screen uses and remove a state with no caller.
- **Cost.** S.
- **Risk.** The contrast rule of `OrbContrast` must stay true on the far side. No color: an AI state is not a state of the money.

#### R8. The hero current

- **Build.** Take the phase of the slow wave of the threads from the fold function of the new field at the same place, so that the current is the bright part of the curtain and not a second pattern. In light appearance remove the blurred glow layer at 30 %; a light page cannot emit. In dark appearance the glow stays. Add the highlight band of the grammar: a tilt moves one band with no hue across the threads, from the fiber model of the research (a highlight across parallel fibers). The band obeys the limit of the grammar, so the running light stays the only light that states the direction of the money.
- **Cost.** M, after points 1 and 4.
- **Risk.** The current is the one accepted signature. Each change needs the owner on the device.

## Part 2. New elements and heroes

### 2.1 Rules for a hero

- A hero shows one relation of the data of its root, with the thread as its stroke. It adds no second question to its block. The hem is the one exception: by the owner decision of 2026-11-28 it shows the level and its composition in one mark.
- It sits on the open page, as the lead of each root does today ("Fewer surfaces", section 9).
- It is ink. In light appearance it is ink and the tint. In dark appearance a head and a lit thread can glow.
- **Loops (owner decisions 2026-11-28).** The rule of section 10 against decorative loops changes to this: a data mark can loop when its motion shows the direction or the pace of its data. The rule is not for heroes only; it also permits a loop in a tile or on a pushed page that obeys it. The reserve, the spectrum, and the hem are loops; the day line is static. Each loop has the stop conditions of the current: it draws at 30 frames each second only while it is on screen, the scene is active, Reduce Motion is off, and Low Power Mode is off; this plan adds the thermal state. In a loop only the light moves. A thread, a figure, and a text keep their place and their length.
- **Tilt (owner decision 2026-11-28).** The thread bundle of a hero gets the highlight band of the grammar. The day line has no bundle and no band.
- **Mood (owner decision 2026-11-28).** The light of a root takes the state of its hero, as the Overview root does today. Mapping: Transactions takes the difference of the period, as Overview does. Planning has three states by the pace (owner decision 2026-11-28): the surplus mood when the spending is slower than the even pace, the neutral mood when it is faster than the even pace and within the limit, and the deficit mood over the limit. Capital reads the sign of the net worth (owner decision 2026-11-28): the surplus mood at zero or more and the deficit mood below zero; the range control does not change the light. Analytics shows an expense only and stays neutral. A hidden, incomplete, empty, or loading state is neutral on each root. The mark still states the same fact with its side, so the color is never the only cue.
- It plays no reveal on first view (section 4).
- It has a list or a text equivalent, a hidden form (tracks only), an incomplete form (a dashed track), and an empty form (tracks and one action). The empty form is the hero with no light, so a root needs no illustration for its empty state.
- The lead keeps its contract: no summary sentence on Transactions and Analytics, and one sentence at most on Planning and Capital.

| Root | Hero | Relation | Loop | Status |
| --- | --- | --- | --- | --- |
| Overview | The current | Income against spending; the difference | Yes | Built |
| Transactions | The day line | Each day of the period against its amounts in and out | No | Built (2026-11-29, the form Fringe) |
| Planning | The reserve | The part of the limit that remains, against the days of the period | Yes | Built (2026-11-30, the form Wedge) |
| Capital | The hem | Assets, liabilities, and net worth at each reviewed snapshot | Yes | Built (2026-11-29) |
| Analytics | The spectrum | The expense of the period divided into its categories | Yes | Built (2026-11-30) |

### 2.2 Transactions: the day line

- **Value.** For each day of the period: the amount that went out and the amount that came in. The lead of the root is the period row and the day line below it; the filter tokens, the record count, and the summary tiles follow the line.
- **Picture (owner selection 2026-11-29: the form Fringe of the [day line record](lumen-elements-dayline.md)).** One thread across the page is the period: ink to today, and a track after today. The spending of a day hangs below the thread as a strand that ends in the color of its largest category. The income of a day rises above it as a stem with a head in the positive color. This is "gains rise, losses hang" of section 5, and the side is the cue with no color. Today is a head at the end of the ink. One large day has the break mark and its amount, with the scale rule of the Over time chart. It is the Over time chart in one line, with the same data. A period of more than 62 days shows one slot for each calendar week; this is a rule of the built mark and not a part of the owner selection.
- **Why this picture.** The list below is the same period in rows. The line shows where the weight of the period is before a scroll, and it is the index of the list.
- **At rest.** Static, with no loop (owner selection 2026-11-29). Height 64 pt, and 24 pt for a period with no records.
- **Touch (owner selection 2026-11-29).** A tap on a day sets the day filter of the list to the nearest day with records, with a selection haptic. The list does not scroll, and the line stays on the screen with each day of the period. A second tap on the selected day removes the filter. A filter changes the line to the result set. This replaces the first text of 2026-11-28, in which a tap scrolled the list and a drag scrubbed the days. The owner selection has the tap on a day only. The built mark adds rules that the owner did not confirm: a tap on a week sets the date range of the filters to that week; a drag does not scrub the days; and Search, the Draft, Planned, and Dated after today states, a period of more than 366 days, and a date range with one open end show no line. [Section 6.3 of the day line record](lumen-elements-dayline.md#63-rules-of-the-built-mark-that-the-owner-did-not-confirm) owns these rules and their reasons.
- **Tilt.** None.
- **Scroll.** It leaves with the lead. The collapsed bar keeps the period as its subtitle.
- **Reduce Motion.** No change: the line does not move, and the selected day gets a head. **Increase Contrast.** Ink only, with heavier strokes and no category color. **Reduce Transparency.** No change. **Accessibility text size.** The strokes follow the text size and the line keeps its height above the summary tiles; its only text is the amount of a large day.
- **States.** Hidden amounts: the thread and one short mark of one length for each day with records; a tap on a day still filters. Incomplete: a dashed part of the thread for the days with no total. Empty: the thread and the head of today.
- **Accessibility.** One adjustable element. Each step moves one day with records and speaks the date, the count of its records, and the two amounts.
- **Cost.** M: one `Canvas`, the report rows that the Over time chart has, and the day filter of the list query. The first text had a scroll link through `lumenSectionID` as its risk; the built mark has no scroll link. **Risk.** The line loads the report again for each change of the filters other than the day. The owner accepted the mark on this root on 2026-11-28; it stays static, with no loop and no tilt response, because a person opens this root many times a day.

### 2.3 Planning: the reserve

- **Value.** The hero figure of the contract: Remaining (after overspend), against the days of the budget period. The contract has two marks for it: the daily step pace chart and the 14 pt spent bar.
- **Picture.** A bundle of 24 threads. The whole bundle is the limit; one thread is one 24th of it. The horizontal axis is the days of the period. Each thread has its light from the start of the period to the day on which the spending reached its part of the limit; from that day it is a track. The edge between the lit part and the tracks is the exact step line of the cumulative spending, drawn as a hairline, so the threads are the texture and the edge keeps the precision. The Even pace is one straight hairline from the top of the first day to the foot of the last day. Today has a marker and the heads of the lit threads. After today the bundle is tracks; a known planned item is a dashed step, and nothing extrapolates, as section 5 requires. Spending over the limit hangs below the baseline in the overspend color and grows with the ink bleed one time, as the owner decided on 2026-10-17.
- **Why this picture.** A budget is a fixed quantity for a period, and it goes out with time. The current already teaches the reading: a lit thread is money that the person keeps, and a thread with no light is money that went out. The person can count the lit threads at today ("7 of 24 remain"). The edge above the Even pace line means that the spending is slower than the even pace.
- **At rest.** A loop (owner decision 2026-11-28). A light runs along each lit thread from the start of the period to its head at today. Its speed follows the pace: the spending to date as a part of the even pace to date, from about half of the base speed to about twice, as the current does with its own ratio. A track has no light. Over the limit no light runs.
- **Touch.** A drag scrubs the days: the readout shows the date, the remaining amount, and the spending of that day; the part after the finger fades. A press and hold shows the exact amounts and starts one ring in the field. A tap opens the budget detail.
- **Tilt.** The highlight band. **Scroll.** The hero hand-off of the Lumen foundation.
- **Reduce Motion.** No running light; the final state at once; no ink bleed. **Increase Contrast.** Heavier threads, no glow, a 2 pt edge. **Reduce Transparency.** No change. **Accessibility text size.** The figure and the sentence come first; the bundle is below them with its height scaled.
- **States.** Hidden: 24 tracks, no edge. Incomplete: tracks and a dashed edge with the word Incomplete. No budget: 24 tracks and the action that sets a budget.
- **Contract change (owner decision 2026-11-28).** The reserve replaces the pace chart and the 14 pt spent bar in the lead: the column of today in the bundle says what the bar says. The ink bleed moves from the bar to the threads below the baseline. Each envelope row keeps its bar with the even-pace marker.
- **Cost.** M: one `Canvas` with the thread drawing of the current, the pace data of `NativeBudgetPace`, and `LumenHeroThreads.split` for the count. **Risk.** The reading of 24 threads on a first view; a prototype with the owner decides. A budget of a few days gives wide steps.
- **Built form (2026-11-30).** The text above is the first picture. The owner changed it on 2026-11-29, and [section 5](spec/05-cash-flow-and-chart-language.md) and [section 10](spec/10-motion-and-feedback.md) own the rule now. The differences: after today a track stays only while the even pace keeps it (the form Wedge); each thread stops at its own place on a smooth curve through the day totals, with one thin exact curve and no step line, no Even pace line, and the word Today below the mark in place of a marker; a light runs also on the threads below the baseline; the lit threads take the tint when the spending is ahead of the even pace; a tap selects a day and does not open the budget detail, and a scrub needs a press first; the mark has no incomplete state and no empty state, because the block shows only with a ready pace. Not built: the dashed line of a planned item and the category color of a spent thread. The [reserve record](lumen-elements-reserve.md#part-9-the-reserve-in-the-app-2026-11-30) has the build.

### 2.4 Capital: the hem

- **Value.** The assets, the liabilities, and the net worth at each reviewed snapshot in the selected range. The contract has a trend line of the net worth (the earlier periods are neutral, and the current period has the tint, a heavier stroke, and an end dot) and a balance bar for the last snapshot.
- **Picture (owner decision 2026-11-28: with the liabilities below the zero line).** Each snapshot has two rays on one vertical. The ray above the zero line is the assets: what the person owns. The ray below the zero line is the liabilities: what the person owes; it hangs, and it is dim. The hem is the line of the net worth through the snapshots, and it is the trend line of the contract: neutral for the earlier periods, the tint with a heavier stroke and a head for the current period. In dark appearance the earlier periods take the bright color of the light (owner decision 2026-11-29). [The hem record](lumen-elements-hem.md) has the form that the owner selected on 2026-11-29: the part of each ray between the zero line and the hem is lit in the mood colors, and the other parts have no light. The hem is below the top of the assets ray by the length of the liabilities ray, so one look gives assets = net worth + liabilities. A negative net worth puts the hem below the zero line. An incomplete snapshot has dashed rays, and the hem breaks there, as section 5 requires. With fewer than three snapshots the two-point comparison of the contract stays.
- **Why this picture.** The three values are known only on the day of a review. A plain line hides that fact; the rays show each review, and their spacing shows how often the person reviews. The side states the kind with no color: owned rises, owed hangs. The picture is the curtain of the direction: rays with a hem. A plain trend line on an axis is the default of the category in the reference set; the rays make the same data a mark of this product.
- **At rest.** A loop (owner decisions 2026-11-28). A light runs along the hem from the oldest snapshot of the range to the newest, so the motion shows the direction of time. Its speed follows the rate of change of the net worth in the range: a faster change gives a faster light, between about half of the base speed and about twice. It ends at the head of the current period. The rays, their lengths, and the hem do not move. A wave with no data meaning does not obey the new loop rule, so this record removed it.
- **Touch.** A drag selects a snapshot: the glass marker of the owner decision of 2026-11-23 sits on the hem, the two rays of the snapshot take full strength, and the readout gives the date and the three amounts. A press and hold starts one ring in the field. The range control changes the count of rays; the rays change their form from the old values to the new values with no pass through zero.
- **Tilt.** The highlight band across the rays. **Scroll.** The hero hand-off.
- **Reduce Motion.** No running light; values at once; the marker fades in. **Increase Contrast.** Heavier rays; the hem at 3 pt; the liabilities rays get a second cue, a square end in place of a round end. **Reduce Transparency.** No change. **Accessibility text size.** The figure and the sentence come first; the list equivalent of the chart stays.
- **States.** Hidden: tracks of one height and a rule at the foot, with no marker, no guide, and no label (owner decision 2026-11-29; the true zero line shows the ratio of the liabilities to the assets). Empty: the zero line and the action that adds an account.
- **Contract change.** The balance bar leaves the lead: the rays of the last snapshot state the same two parts. The lead now answers two questions in one mark, the level and its composition; the owner accepted this on 2026-11-28. The Assets block and the Liabilities block below the lead keep their own marks.
- **Cost.** M to L: one `Canvas` for the rays under the existing `NativeTrendLineChart`, or one `Canvas` for the whole mark so that the running light and the band draw in one pass. **Risk.** More than about 40 snapshots in a long range need bins by month. The rays must not read as the bars of a flow: they are thin, and the hem is the strong mark. Liabilities that are much smaller than the assets give rays that are too short to see; a least length of one head keeps them visible, and the readout gives the amount.
- **Built (2026-11-29).** The hem is the mark of the net worth history (`LumenHem`), on the Capital root and on the net worth page of Overview. The text above is the plan; [section 5](spec/05-cash-flow-and-chart-language.md) owns the rule, and [Part 7 of the hem record](lumen-elements-hem.md#part-7-the-hem-in-the-app-2026-11-29) has the build. The build differs from this plan in these points. A tap selects a snapshot, and a drag needs a press of 0.25 s first. The snapshots are the month ends of the capital snapshot, seven at most, so the rule for more than 40 snapshots has no data in the app and no bins by month exist. One canvas draws each layer, and `NativeTrendLineChart` is not below the mark. The band of a tilt and the ring of a press do not show: the Capital root has no light optics.

### 2.5 Analytics: the spectrum

**Since 2026-11-30** the spectrum is production code (`LumenSpectrum`) in the lead of the Analytics root. The text below is the first proposal. The built mark differs from it in these points: the prism is a glass slab with a fill; each label is beside its group and has a whole percent; the loop is one front of light for each group; a tap opens the records of the category and the mark keeps no selection; with hidden amounts the mark is a neutral fan of equal groups; with Increase Contrast a group is a solid band. [Section 5](spec/05-cash-flow-and-chart-language.md) has the rule, and the [spectrum record](lumen-elements-spectrum.md#part-5-the-production-build-2026-11-29) has the built state.

- **Value.** The Expense figure of the lead, divided into the four largest categories and Other. Today the lead is the Week, Month, Year control, the figure, and a caption, with no mark.
- **Picture.** 24 neutral ink threads come in from the leading side: the total. They go through one small wedge, a prism, drawn as a rim with no fill. Behind the wedge they fan out into groups in the category colors. The thread count of a group is its share (`LumenHeroThreads.split`, the largest remainder, as the current counts its spent threads). Each group ends at its legend row: the mark, the name, the amount, and the percent. Uncategorized is its own group and a shortfall stays neutral, as the Flow rules of section 5 state.
- **Why this picture.** Analysis is the division of a whole into its parts, and a prism does that to light. This is the one place where dispersion is the data and not an edge effect. The groups have the order of their size, not of a wavelength, and the fan angle states nothing; the widths and the rows state the values. The groups are the groups of the current and of the Categories strip, so the three marks agree.
- **At rest.** A loop (owner decision 2026-11-28). A light runs along each thread from the leading side through the wedge into its group, so the motion shows the direction from the whole to its parts. After the wedge the light has the color of its group. The threads do not move.
- **Touch.** A tap on a group or on its row selects it: the other groups go to 30 %, and the readout gives the amount and the share. A drag moves the selection with a selection haptic. The chevron of a row opens the category page.
- **Tilt.** The rim of the wedge, as a gem, and the highlight band across the threads. **Scroll.** The hero hand-off.
- **Period change.** The threads move between the groups with no pass through zero, on the settle curve.
- **Reduce Motion.** No running light; the new groups at once. **Increase Contrast.** A 2 pt gap and a separator between groups; no rim light. **Reduce Transparency.** No change. **Accessibility text size.** The ranked list with bars replaces the fan.
- **States.** Hidden, an incomplete total, or a negative category: the fan is not shown, as the share strip rule of section 5 states; the rows stay as neutral tracks. Empty: 24 tracks into the wedge and no fan.
- **Cost.** M. The geometry is new; the thread drawing, the split, and the selection of the strip exist. **Risk.** It is close to the Flow chart of the cash flow detail; the two must use the same groups and colors. A period with one category gives one group, which is correct and plain.

### 2.6 Other new elements

| Element | What it shows | Depends on | Cost |
| --- | --- | --- | --- |
| The saved moment | After a confirmed save from a root, one ring starts at the Add control and the hero mark of that root takes the new value (the current already lifts or lowers its threads). The Success haptic of section 10 | Point 4 | S |
| The goal moment | When a goal is reached under the conditions of section 10: the light of the goal mark closes the way to its target point, the target point throws one stronger caustic on the veil, one film pass of 1.5 s in the colors of the light crosses the mark and the edge of the goal card (owner decisions 2026-11-28 and 2026-11-29, [2.8](#28-the-open-techniques-of-the-research)), and one haptic pattern plays | Points 3 and 4 | S to M |
| The mood of a root | The light of each root takes the state of its hero ([2.1](#21-rules-for-a-hero)). `LumenRootBackdrop` already takes a mood; each root gives it the state of its hero in place of the neutral mood | Point 5 for the new colors; the mood colors of today work until then | S |
| The Tilt effects switch | One switch in Settings for the tilt response, on by default | Point 4; section 12 | S |
| The lock cover | The veil at its heaviest frost in place of a flat opaque cover ([R4](#r4-one-veil-for-the-card-the-list-the-trip-cover-and-the-placeholder)) | Point 3 | S |
| The empty root | The hero with no light is the empty state of its root | None | In each hero |
| The pointer lens | On iPad the lens follows the pointer on a veil | Point 4 | S |
| Frame rate | The field idles at 30 frames each second. While a tilt, a touch, or a scroll changes the state, it must draw at the display rate, or the highlight is late on a 120 Hz screen. It returns to 30 after the state settles | Point 4 | In point 4 |
| Frame time and energy | **Owner decision (2026-11-28):** when a hero loop with the light does not keep the frame time, the first step is to make the implementations faster. No motion is cut. If that is not sufficient, the next step is the Metal layer of point 6 | Point 6 | By measurement |

System APIs that the proposals use: Core Motion for the attitude (the privacy review of the research is still open), Core Haptics through the Haptics switch, the thermal state and Low Power Mode of `ProcessInfo`, Dim Flashing Lights, the pointer hover of iPadOS, and the display rate of the timeline. Extended dynamic range stays in point 6.

### 2.7 Smaller forms

| Place | Form | Reason |
| --- | --- | --- |
| Cash flow detail (pushed page) | The current opens into the Flow chart: each Flow band is a group of threads with the groups of the hero, and the page opens with the zoom from the hero | The Flow chart is the current with more detail; one picture in two sizes |
| Category page | The gather mark (since 2026-12-24): the threads of the total leave the bundle on the day of each purchase | When the total grew, and its usual level |
| Account detail | The hem for the balance of the account | A level in time |
| Budget and envelope detail | The reserve for one envelope | The same relation at a smaller scope |
| Record detail | None. The amount figure only | A record is one fact with no relation to show |
| Trip page | The cover as the tinted veil with its gem, and the trip track | The cover is the identity of the trip |
| Sheet and form | None | A sheet shows no light (owner decision 2026-11-22), and a form is work |
| Story page (accepted 2026-11-28) | The static final form of the mark of its subject in the cover, as white threads on the solid cover color: the current of the month, the reserve of a debt, the trip track. No motion and no gradient | Section 7: native navigation only, no reveal, a solid cover. The mark has the real values of the story |
| Widget (accepted 2026-11-28) | The static mark with plain strokes: the current under the figure of the Cash flow widget, and the hem line in the Net worth widget. No field, no glow, no gradient. The Budget widget keeps its bar, because the Lock Screen forms need a gauge | Section 16: no gradient, one chart, system transitions only, accentable ink |
| iPad | The same hero in the detail pane; one light for the window | Section 9 |

### 2.8 The open techniques of the research

The research left three techniques to this plan.

| Technique | Verdict | Reason |
| --- | --- | --- |
| Thin film (Airy sum) | One use (owner decision 2026-11-28): one pass across the goal mark in the goal moment. Rejected for each surface and each other mark | The color changes with the angle of view. Each color in the app has a meaning: a category, a mood, or the tint. A film color collides with them, and on a surface it reads as holographic foil. A rare moment can have a richer effect (section 10), and one pass leaves no color behind. The owner selected the strong form on 2026-11-28: one pass over 1.5 s with full color, on the ring and on the edge of the goal card. Corrected on 2026-11-29: the mark is Focus, and the film has the three colors of the light, not the spectral color (decision 11). None with Reduce Motion, Dim Flashing Lights, or Increase Contrast |
| Anisotropic highlight (GGX, or the fiber model) | One use (owner decision 2026-11-28: the threads respond to a tilt): the highlight band of a hero thread bundle, with the fiber model. Rejected for surfaces | Its natural place is a bundle of parallel threads. On a thread the light is the data, so the band has no hue and a luminance limit, and a lit thread stays brighter than a thread with no light at each point ([Materials](#materials)) |
| Glints | Reject | A sparkle is the common mark of generated design, and the `ai-sparkle-symbol` rule already keeps it out |

The dispersion fringe at the veil edge and at the wedge of the spectrum, and the one film pass of the goal moment, are the only colors that come from optics.

## Part 3. Order

### 3.1 Rank by effect against cost

Effect: 5 is a change that a person sees at once on a root; 1 is a change for the code only.

| Rank | Proposal | Effect | Cost | Needs |
| --- | --- | --- | --- | --- |
| 1 | The gem and the caustic for the sentence chip ([R1](#r1-the-gem-and-its-caustic)) | 4 | S | Nothing |
| 2 | The reserve (Planning), static form | 5 | M | Nothing |
| 3 | The spectrum (Analytics), static form | 5 | M | Nothing |
| 4 | The hem with the liabilities (Capital), static form | 4 | M to L | Nothing |
| 5 | The mood of each root from its hero | 4 | S | The heroes for their states; point 5 for the new colors |
| 6 | The gem for the cover, the lead mark, and the tile wash | 3 | S | Rank 1 |
| 7 | The loops of the reserve, the spectrum, and the hem | 4 | M | The static forms; the changed loop rule of section 10 |
| 8 | The day line (Transactions) | 3 | M | Nothing |
| 9 | The highlight band on the hero threads, with the Tilt effects switch | 3 | M | Point 4 |
| 10 | One press with the lens ([R3](#r3-one-press)) | 3 | M | Point 4 |
| 11 | Flat ink and one head ([R2](#r2-flat-ink-and-one-head)) | 3 | S | Point 3 on the device first |
| 12 | One veil: the trip cover, the loading window, the lock cover ([R4](#r4-one-veil-for-the-card-the-list-the-trip-cover-and-the-placeholder)) | 3 | S | Point 3 |
| 13 | The saved moment and the goal moment with the film pass | 3 | S to M | Points 3 and 4 |
| 14 | The current joined to the field ([R8](#r8-the-hero-current)) | 3 | M | Points 1 and 4 |
| 15 | The current opens into the Flow chart | 5 | L | The spectrum; a high risk in the transition |
| 16 | The static marks in widgets and story covers | 2 | S to M | The heroes; a change to sections 7 and 16 |
| 17 | The Thinking Orb lit side ([R7](#r7-the-thinking-orb)) | 2 | S | Point 4 for the tilt |
| 18 | The scrub lens, the hash, the sweep ([R6](#r6-the-shader-effects)) | 2 | S to M | Points 1 and 4 |
| 19 | One bar and one mark family ([R5](#r5-one-bar-and-one-mark-family)) | 1 | M | Nothing |

### 3.2 Dependencies on the six points of the direction

P1 is the one light field. P2 is optics in light appearance and emission in dark appearance. P3 is the optical veil. P4 is the responses. P5 is the mood palette. P6 is the Metal layer.

| Proposal | P1 | P2 | P3 | P4 | P5 | P6 |
| --- | --- | --- | --- | --- | --- | --- |
| Gem and caustic | | Rule only | | Tilt of the rim | | |
| Reserve, spectrum, hem, day line: static form | | Glow in dark | | | Overspend color | |
| Loops of the reserve, the spectrum, and the hem | | | | | | If the frame time fails after the code is faster |
| Highlight band on the hero threads | | | | Tilt | | |
| Mood of each root | Yes | | | | Mood colors | |
| Flat ink and one head | | Glow in dark | Depth comes from the veil | | | |
| One press | | | Lens on the veil | Lens | | |
| One veil, loading window, lock cover | Yes | | Yes | | | |
| Moments, with the film pass | | | Caustic on the veil | Ring | | Highlights above white, if measured |
| Current joined to the field | Yes | Glow rule | | | Mood colors | |
| Thinking Orb | | | | Tilt | | |
| Scrub lens, hash | Hash | | | Lens | | |
| Widgets and story covers | | | | | | |

The static form of the four heroes, the gem, and the mark family depend on no shader work. Two lines of work can go in parallel: the light and the veil (points 1 to 5), and the thread marks. The three new loops need no shader also: they use the running light of the current.

### 3.3 A possible sequence

1. Prototype the gem chip and the reserve in SwiftUI previews with the [ios-ui-prototype](../../.agents/skills/ios-ui-prototype/SKILL.md) skill. They are the cheapest test of the two ideas of this plan: a color with a source, and the thread as the stroke of each root.
2. The owner accepted the thread for each root on 2026-11-28. After the reserve is on the device: the spectrum, then the hem, then the mood of each root, then the loops, then the day line.
3. When point 3 is on the device: flat ink, the one veil, the loading window.
4. When point 4 is on the device: the highlight band and the Tilt effects switch, the one press, the moments, the scrub lens, the orb.
5. Last: the current into the Flow chart, the widgets and the story covers, the one bar.

### 3.4 Changes to the contracts

These files belong to the main session; this record changes none of them. The owner decisions of 3.5 need these changes before a build.

| File | Change |
| --- | --- |
| Section 9, Hierarchy, shape, and artwork | The gem replaces the keyline and the shadow of the restrained sticker and keeps its tilt; the caustic is a named Lumen mark; no drop shadow in the content layer; a card with no badge has no wash |
| Lumen foundation | The grammar (materials, the light vector that mirrors in a right-to-left layout, color with a source); the new components, after the code has them; the tile wash as a caustic; the hero list; the mood of each root from its hero with the mapping of 2.1, in place of the neutral mood of the decision of 2026-11-18; the three new loops; the mirrored lean of the curtain; the Metal layer of point 6 as the step after faster code, with no cut of motion |
| Section 5 | The reserve in place of the pace chart and the 14 pt bar of the Planning lead; the rays of assets and liabilities in the Capital lead, and no balance bar there; the day line and the spectrum as lead marks |
| Section 10 | The rule against decorative loops becomes: a data mark can loop when its motion shows the direction or the pace of its data, and in a loop only the light moves; the highlight band as an exception to stable chart marks; one press with no ring; the ring for a hero and a rare moment; the new stop conditions; the two moments with the film pass; the optics tokens |
| Section 12 | The Tilt effects switch ("Эффекты наклона"), next to Haptics; it stops the tilt response only |
| Sections 7 and 16 | The static mark in a story cover and in two widgets |

### 3.5 Owner decisions (2026-11-28)

The owner answered these questions in the session of this record. An answer in bold is different from the first proposal of this record; the text above has the answer, not the first proposal.

| # | Question | Owner answer |
| --- | --- | --- |
| 1 | The sticker in the sentence chip and on the trip cover | **The gem with the tilt of 6 degrees.** The keyline and the shadow go. **Changed on 2026-11-29 for the chip:** round, with no tilt; the tilt stays only on a trip cover |
| 2 | The thread as the stroke of the hero of each root | One thread for each root |
| 3 | A mark on Transactions | Add the day line |
| 4 | Planning: what the reserve replaces | The pace chart and the 14 pt bar |
| 5 | Capital: the scope of the hem | **With the liabilities below the zero line.** The balance bar leaves the lead |
| 6 | Loops | **The rule against decorative loops can change for the new heroes.** The reserve, the spectrum, and the hem are loops; the day line is static |
| 7 | The mood of the other roots | **The mood follows the hero of the root** |
| 8 | The ring in the field | For a hero and a rare moment only; a card press has the lens and no ring |
| 9 | The tile wash | Only as the caustic of a gem; a wash with no source goes |
| 10 | The tilt on data marks | **The hero threads respond to a tilt** |
| 11 | The thin film | **One pass on the goal mark in the goal moment.** Corrected on 2026-11-29: the mark is Focus, not a ring, and the film has the three colors of the light of the page, not the spectral color ([goal record](lumen-elements-goal.md#76-owner-selection-2026-11-29)) |
| 12 | The light vector in a right-to-left layout | **It mirrors** |
| 13 | The static mark in widgets and story covers | In the two places |
| 14 | The control of the tilt response | **One switch in Settings**, next to Haptics; the system settings still stop the response |
| 15 | The mood of Planning within the limit | **Three states by the pace**: surplus below the even pace, neutral above it and within the limit, deficit over the limit |
| 16 | The basis of the mood of Capital | The sign of the net worth |
| 17 | The text of the loop rule | **A data mark can loop when its motion shows the direction or the pace of its data.** Not for heroes only |
| 18 | The strength of the highlight band | 15 % at most. **Changed on 2026-11-29 to a start value of 30 %** ([3.7](#37-owner-decisions-for-the-hem-2026-11-29)) |
| 19 | The scope of the Settings switch | The tilt only |
| 20 | The name of the Settings switch | "Tilt effects" / "Эффекты наклона" |
| 21 | A loop that does not keep the frame time | **Make the implementations faster first; then the Metal layer of point 6.** No motion is cut |
| 22 | The form of the thin film pass | **The strong form: 1.5 s, full strength, on the goal mark and on the edge of the goal card.** Corrected on 2026-11-29: the film has the three colors of the light of the page, not the spectral color |
| 23 | The lean of the curtain in a right-to-left layout | It mirrors with the light vector |
| 24 | The loop of the hem under the new loop rule | A light along the hem from the past to today, with its speed from the rate of change of the net worth |

### 3.6 Open after the decisions

The owner answered each question of this record. These points needed a prototype or a measurement, not an answer. [Part 4](#part-4-prototypes-and-measurements-2026-11-28) has the result for each point.

1. **The neutral mood on Planning has two meanings.** It states "faster than the even pace, within the limit", and it also states "no data, hidden, or loading". The reserve states the difference with its lit threads against its tracks; a prototype must show that the light alone does not mislead.
2. **The loop rule is wide.** It permits a loop in each tile that obeys it, and the Overview root has many tiles. The stop conditions apply to each loop, but the rule sets no limit for the count of loops on one screen. A prototype of a root with more than one loop must show if a limit is necessary.
3. **The highlight band.** Its width, and a test that a lit thread stays brighter than a thread with no light at each tilt with the 15 % limit.
4. **The frame time and the energy.** No value exists. The measurement on the check device comes before the decision to start the Metal layer.
5. **The film pass on the edge of the goal card.** The edge is a veil edge with its own fringe (point 3). The two colors from optics must not show at the same time as two effects; the prototype sets the order.
6. **The speed of the light on the hem.** The rate of change of the net worth needs a scale that gives a visible difference between a slow range and a fast range, and a rule for a range with one snapshot.
7. **The slow wave of the current.** The current has a slow wave that moves its threads (owner decision 2026-11-18). The new loop rule lets only the light move. The wave stays as a named exception until the owner sees the current with no wave next to the current of today.

### 3.7 Owner decisions for the hem (2026-11-29)

The owner looked at the Simulator images of the hem variants and answered the questions of [the hem record](lumen-elements-hem.md#part-5-owner-decisions-2026-11-29). That record has each answer. These answers change the text of this plan:

| # | Question | Owner answer |
| --- | --- | --- |
| 25 | The form of the hem | The Sheet: fine threads fill the part of each ray between the zero line and the hem, in the mood colors. The light is the net worth. Decision 5 stays |
| 26 | The earlier periods of the hem in dark appearance | The bright color of the light, not the neutral color. Light appearance keeps the neutral color |
| 27 | A fall of brightness, two hues, and a glow on a hero thread | A named exception of the grammar ([1.3](#13-the-shared-grammar)) |
| 28 | The limit of the highlight band | A start value of 30 %; the final value comes from the device. This replaces decision 18. **Changed on 2026-11-29 to 25 % for each hero bundle** ([integration record, section 9](lumen-elements-integration.md#9-owner-answers-2026-11-29)) |
| 29 | The scrub marker on the hem | The lit part of the selected ray is the dotted guide of the marker |
| 30 | The hidden form of the hem | Tracks of one height and a rule at the foot, with no label. The true zero line shows a ratio |
| 31 | The parts of a ray with no light in a range of more than 40 snapshots | 1 pt hairlines |

## Part 4. Prototypes and measurements (2026-11-28)

The owner asked for the prototypes and the measurements that [3.6](#36-open-after-the-decisions) names. This part records what was built, what was measured, and what each open point now states.

### 4.1 What was built

The prototypes are SwiftUI code in `Sources/VeyrandiUI/DesignSystem/LumenLab*.swift`. Each file is in a DEBUG condition, so no prototype ships. The app opens the gallery when it starts with the `-lumen-lab` argument.

| Gallery page | Argument after `-lumen-lab` | Shows |
| --- | --- | --- |
| Planning: the reserve | removed | The reserve is production code from 2026-11-30 (`LumenReserveMark`); the lab page `reserve`, its five variants, and its launch arguments are gone. The page "Four loops on one page" shows the production mark with synthetic numbers |
| Analytics: the spectrum | `spectrum` | **Since 2026-11-30:** the production mark (`LumenSpectrum`) with synthetic data, a hidden switch, and eight data sets (`-lumen-lab-state sample`, `one`, `dominant`, `even`, `tail`, `negative`, `incomplete`, `empty`). The prototype and the page `fan` with its three forms are removed |
| Capital: the hem | removed | The hem is production code from 2026-11-29 (`LumenHem`); the lab pages `hem` and `capital` are gone. The page "Four loops on one page" shows the production mark |
| Transactions: the day line | None; the page `dayLine` left the lab on 2026-11-29 | The form Fringe is in the Transactions root; the [day line record](lumen-elements-dayline.md) has the audit and the variants |
| Sentence chip: the gem | `gem` | The sticker of today, the gem with three caustic strengths, and the flat chip. **Since 2026-11-30:** the production `SummarySentence` with synthetic chips (each hue, the label tone, the card size, an accessibility text size, a right-to-left sentence, a name that does not fit) and two controls that change the category, one of them in an animation of the caller |
| Goal moment: the film pass | `goal` | Removed on 2026-11-29: the goal mark and its moment are in production ([goal record](lumen-elements-goal.md#part-8-production-2026-11-29)) |
| Overview: the current and its wave | `current` | The hero current with a switch for its slow wave |
| Four loops on one page | `loops` | The current, the reserve, the spectrum, and the hem on one page |
| The light only | `aurora` | The aurora of today alone, as the baseline of a measurement |

Other arguments: `-lumen-lab-light` and `-lumen-lab-dark` set the appearance; `-lumen-lab-tilt` takes `off`, `sweep`, `device`, or a number from -1 to 1; `-lumen-lab-band` takes the width of the highlight band; `-lumen-lab-still` stops the loops; `-lumen-lab-measure <seconds>` runs the frame meter and writes its result to the Documents folder of the app.

To open the gallery on the check device:

```sh
xcrun devicectl device process launch --device <device-udid> --terminate-existing dev.po4yka.veyrandi -- -lumen-lab menu
```

Production code got three parts that change no default. The sentence chip has a third treatment, `.gem`, and the `lumenLight` environment value; the default stays the sticker (the treatments are removed since 2026-11-30, and `lumenLight` stays). `LumenHeroCurrent` has a `wave` parameter that is true by default. `LumenEffects.metal` had the `lumenFilm` function; since 2026-11-29 it has `lumenGoalFilm`, the film of the goal moment in the colors of the light, and production uses it. The read of the device attitude is in `App/VeyrandiApp.swift` in a DEBUG condition, because the module rules do not let VeyrandiUI import CoreMotion.

Checks: `swift test --build-system native --filter LumenLabMathTests` on the host, 8 tests, exit 0; `tools/lint.sh`, exit 0; `xcodebuild build` for the device and for an iOS 27.0 Simulator, each succeeded. The default host build system stops at the Metal compile step for each `.metal` file of the package; that failure is older than this work.

The chip code of `SummarySentence.swift` changed, so the Difference card snapshot tests ran as a check of the default look: `./tools/test-ios.sh snapshot VeyrandiSnapshotTests/DifferenceCardSnapshotTests`. The 13 tests fail on this branch and also on the base commit `7d6edf548`, with "Snapshot does not match reference". The 13 images of this branch are equal to the 13 images of the base commit, pixel for pixel. Thus the change did not move the default look, and the reference images of that class are older than the code of `main`. This record does not correct them. The card unit tests did not run on the Simulator.

Evidence, local only, in `.local-output/lumen-lab/` of this worktree: 45 device screenshots (`shots/`), 40 Simulator screenshots and the frames of three interactions (`sim/`), the contact sheets (`sheets/`), the measurement files (`measure/`, `measure-sim/`), and the exported trace tables (`traces/`).

Operated on the Simulator with AXe: the goal button with the film pass, a row of the spectrum, and a day of the day line. Not operated: the scrub of the reserve and of the hem, the tilt from the device attitude, and each haptic. Since 2026-11-29 the UI test `NativeCapitalHemTests` operates the scrub of the hem in the app. Since 2026-11-30 a UI test of `NativeCardSystemTests` taps a day of the reserve in the app; no test operates its scrub.

### 4.2 Device measurements

Configuration: iPhone 17 Pro Max, iOS 27.2.1 (24B156), Debug build of this branch, on a charger, thermal state Nominal in each trace. Each run is 12 seconds. The in-app meter reads a display link, which ran at 60 Hz, and the CPU time of the process; each case has two runs. Six cases also have an Instruments trace with the Animation Hitches template.

| Case | CPU share of one core, two runs | Late frames on the main thread | Displayed frames each second (trace) | Hitches (trace) |
| --- | --- | --- | --- | --- |
| The light with its loop stopped | 1.1 %, 1.1 % | 0 | Not traced | Not traced |
| The light only | 5.0 %, 4.9 % | 0 | 28 to 30 | 0 |
| The current (built today) | 23.0 %, 25.8 % | 0 | 58 to 60 | 1 of 16.67 ms |
| The reserve | 10.9 %, 12.5 % | 0 | 58 to 60 | 0 |
| The spectrum | 12.5 %, 10.2 % | 0 | Not traced | Not traced |
| The hem | 17.0 %, 17.0 % | 0 | Not traced | Not traced |
| The loops page: the current, the reserve, and the spectrum on screen | 34.8 %, 32.5 % | 0 | 58 to 60 | 0 |
| The loops page with a tilt that changes 60 times each second | 37.8 %, 39.0 % | 0 | 40 to 53, median 46 | 0 |
| The reserve with the same tilt | 25.8 %, 26.0 % | 0 | 39 to 41 | 0 |

What the values state:

- **Each loop keeps its frame time.** No run has a late frame on the main thread, and the traces have one hitch of one frame in total. The light draws 30 frames each second; a hero loop next to it gives 58 to 60 displayed frames, because the two loops are not in step.
- **The current is the most expensive loop.** It uses 23 % to 26 % of one core, about twice the reserve or the spectrum. By the owner decision of the same day, faster code comes first; the current is the first target.
- **Three hero loops on one screen cost about one third of one core**, without a stop. The frame time gives no reason for a limit of loops on one screen. The CPU share does.
- **The tilt response of the threads loses frames.** With a tilt that changes 60 times each second, the reserve alone shows 39 to 41 new frames each second, and three marks show 40 to 53. The hitch table is empty and the main thread has no late frame, because a canvas that draws off the main thread drops a frame; it does not delay it. A hitch count alone does not show this loss. The band adds about 14 points of CPU share to the reserve.
- **The Simulator agrees in direction only.** In a Debug build on the Simulator, the loops page with the tilt gave 55 frames each second with 52 to 62 late frames; each other case kept 60.

Not measured: the energy (no power trace was recorded; the CPU share is the nearest value), the heat of a long session (12 seconds cannot heat the device), a Release build, and a 120 Hz display link.

### 4.3 The open points after the prototypes

| Point of 3.6 | Status | Finding |
| --- | --- | --- |
| 1. The neutral mood on Planning has two meanings | Observed in screenshots; the owner did not judge it | "Faster than the even pace, within the limit" and "no budget" or "hidden" have the same neutral light, in light and dark appearance. The mark separates them at one look: lit threads with a step edge, against tracks only. The three moods of Planning show clearly: the surplus colors, the neutral colors, and the deficit colors |
| 2. The count of loops on one screen | Measured | See 4.2. A limit is not necessary for the frame time. This record proposes a limit for the energy: one hero loop on a screen, and no loop in a tile before a measurement of that tile |
| 3. The highlight band | Tested and measured; the owner must see it in motion | The test holds for each width from 4 % to 20 % of the bundle: the change is 15 % at most, and a lit thread stays stronger than a thread with no light. In the device screenshots the band is not visible in light appearance at a width of 14 % or of 6 %, and it is faint in dark appearance. The lab has a width control. The frame loss of 4.2 comes first: the band needs a cheaper drawing before a value for its width has a use |
| 4. The frame time and the energy | Frame time measured; energy not measured | See 4.2 |
| 5. The film pass | Built and operated; one part not possible | The pass plays on the ring and on the card edge after the goal button. The color is two-beam interference at three wavelengths, not the full Airy sum. In the middle of the pass the film covers the whole 96 pt ring, because the band is wider than the ring. The fringe of the veil edge is not built, so the order of the two effects was not tested |
| 6. The speed of the light on the hem | Built and tested | The speed is half of the base speed with no change, and it reaches twice the base speed at a change of 5 % of the net worth for each snapshot. A range with one snapshot has no light. The value of 5 % is a start value |
| 7. The slow wave of the current | Built; the owner did not judge it | The lab has the current with a switch for the wave. A still frame with the wave and a still frame with no wave look the same, so only the owner with the lab open can compare them |

### 4.4 Other findings

1. **A running light does not work on a light page as it works on a dark page.** In dark appearance the light is white on a lit thread, and it reads as light. In light appearance the first version made the ink darker, and it read as a smudge on the reserve. The lab now uses the tint. On the hem the tint is also the color of the current period, so the running light reads as a second "current period" part of the line. The three new loops need their own answer for light appearance before a build. This agrees with the direction: a light page cannot emit.
2. **The lit threads of the reserve were too heavy.** At 85 % of the ink, 24 threads read as a black block in light appearance. The lab uses 70 %.
3. **The hem with the liabilities reads as a range chart.** With 12 snapshots the rays are thin and far from each other. In light appearance the mark looks like a chart with error bars, not like a curtain. In dark appearance the rays read better. The owner selected this form from a text option and did not see it. The Sheet of [3.7](#37-owner-decisions-for-the-hem-2026-11-29) replaced this form on 2026-11-29: threads fill the lit part between the rays.
4. **The caustic of the gem is not visible at the value of today.** At 14 % (light) and 22 % (dark) the capsule looks like the flat capsule of today. At twice that value the color reads as light from the gem, and at three times it is clear. The proposal of [R1](#r1-the-gem-and-its-caustic) held the strongest value at the value of today to keep the contrast; a visible caustic needs a higher value and a contrast test for the chip name.
5. **The gem reads cleaner than the sticker at the size of the sentence.** With the tilt and with no keyline and no shadow, the tile has a clear edge on the page in light and dark appearance.
6. **The spectrum works as drawn.** The groups, the rows, and the selection agree. The fan uses 56 % of the width and the rows use the other part.
7. **The day line scrolls the list, and then it is not on the screen.** A tap on a day moved the list to that day, and the line left with the lead, as the first text of [2.2](#22-transactions-the-day-line) stated. The person cannot use it again before a scroll to the top. The owner selection of 2026-11-29 replaced the scroll with a filter.
8. **The film pass is strong.** In the frozen frames the whole ring has the film colors. This is the form that the owner selected.

### 4.5 What stays open

1. The owner must look at the lab on the device: the wave of the current, the highlight band at each width, the three moods of Planning, the hem (on the Capital root since 2026-11-29, not in the lab), the three caustic strengths, and the film pass. No screenshot can answer these points.
2. A cheaper drawing of the highlight band, then the same trace again. Until then the decision "the hero threads respond to a tilt" has a measured cost of one third of the frames.
3. Faster drawing of the current, with the CPU share of 4.2 as the baseline.
4. An answer for the running light in light appearance.
5. A power trace and a session of some minutes, for the energy and the heat.
6. The contrast of the chip name on a caustic of two and of three times the value of today.

## Limits of this evidence

- The elements of Part 2 exist as prototypes with synthetic data. The owner did not look at them in this session, so the reading of 24 threads as a budget, as a composition, and as a level is still a claim.
- The contrast of text on a caustic, and of a lit thread on the new field, is not measured.
- The device evidence is the Overview root in light appearance. The verdict "the flat columns need the optical veil first" comes from the code, not from a screen.
- The reference set is 12 screens. It supports "the donut and the plain line are the default of the category"; it does not show that no product has a thread mark.
- The frame time of each hero loop is in 4.2. The frame time during a scrub was not measured.
- The device measurements are from a Debug build, 12 seconds for each run, two runs for each case, on one device. They are not a Release measurement, and they do not cover heat or energy.
- The owner decisions of 3.5 are answers to questions with short text options, in two rounds. The owner saw no drawing of a hero, a loop, the highlight band, or the film pass. A prototype can change an answer.

## Sources

- Code: the files that the inventory names, at commit `7d6edf548`; the prototypes of Part 4, at commits `af9136f21` and `4e60acba7` of this branch.
- [DESIGN.md](../../DESIGN.md) section 1; sections [3](spec/03-information-architecture.md), [4](spec/04-modular-dashboard.md), [5](spec/05-cash-flow-and-chart-language.md), [6](spec/06-entry-editing-and-review.md), [7](spec/07-reports-facts-and-ai-dialogue.md), [8](spec/08-trips-and-other-contexts.md), [9](spec/09-visual-system.md), [10](spec/10-motion-and-feedback.md), [13](spec/13-state-and-recovery-design.md), and [16](spec/16-widgets.md); the [Lumen foundation](overview-visual-foundation.md); the [shader motion research](shader-motion-research.md).
- `docs/design/light-optics-research.md` and the Light optics part of the Lumen foundation, read in the main checkout on 2026-11-28 before they were committed.
- AppLlama, screens by reference (app id and screen id), viewed on 2026-11-28: `942571931/oth_5zivx`, `936422955/oth_zorva`, `635861140/oth_l7rc6`, `1032467659/oth_sbje5`, `486312413/oth_evk2m`, `471713959/oth_wte2o`, `6751181747/oth_53m3j`, `1525179720/oth_o7uuh`, `1525179720/oth_nyywf`, `1001257338/oth_ssruz`, `1001257338/onb_s2sqb`, `6445964121/oth_bs9ui`.
