# Lumen elements: the spectrum (2026-11-28)

Status: a dated design record, not a rule. The spectrum is production code since 2026-11-30: it is the hero mark of the Analytics root. [Part 5](#part-5-the-production-build-2026-11-29) is the built state: the files, what the build changed, the known behavior, what is not built, and what no check covers. Parts 1 to 4 are the history of the lab: the audit of the first prototype, the plan to build the element again from zero, the throwaway variant, and the owner review. Each file, lab page, launch argument, and test name of Parts 1 to 4 is removed, and a check there is a check of that code. Part 2 is still the description of the geometry, the color, and the motion of the built form A; where Part 5 disagrees with Part 2, Part 5 is correct. [DESIGN.md](../../DESIGN.md) owns each rule: [section 5](spec/05-cash-flow-and-chart-language.md) has the rule of the mark, [section 4](spec/04-modular-dashboard.md) has its percent exception, and the [Lumen foundation](overview-visual-foundation.md#motion) has the highlight band. [ADR 0019](../adr/0019-design-system.md#veyrandiui-spectrum) has the reasons of the code. Each number is a start value until the owner sees it on a device. The owner looked at the first renders on 2026-11-28 and found the threads too harsh; [Part 4](#part-4-owner-review-the-threads-and-the-ui-2026-11-28) has the fix, and Part 2 has the values after that review. On 2026-11-29 the owner answered the nine questions of this record from pictures; [Owner decisions](#owner-decisions-2026-11-29) has the answers, and Part 2 includes them.

Superseded in part (2026-12-21): the mark has ink threads, with no glow, no blur, no mood gradient, and no moving light. Only the head and the face line of each group have its category color. See the [decision log](decision-log.md).

## Question

What is wrong with the spectrum prototype, and what must a developer build in its place?

## Method and limits

- Read: `LumenLabSpectrum.swift`, `LumenLabKit.swift`, `LumenLabMath.swift`, `LumenHeroFlow.swift`, `NativeOverviewFlowBands.swift`, `LumenChart.swift`, `LumenCategoryStrip.swift`, `NativeAnalyticsLead.swift`, section [5](spec/05-cash-flow-and-chart-language.md), the percent rules of section [4](spec/04-modular-dashboard.md), and Parts 1.3, 2.5, 2.7, 4.2, 4.3, and 4.4 of the plan.
- Looked at: the renders of the prototype from the session of the plan (`shots/spectrum-dark.png`, `shots/spectrum-light.png`, `shots/spectrum-hidden-light.png`, `sim/spectrum-select-1.png` to `-3.png`, `sim/spectrum-hidden-*.png`, `sheets/s-heroes-dark.png`). They are in the worktree of that session and are not in the repository.
- Calculated: each geometry value of the audit comes from the constants of the prototype, for a mark that is 400 pt wide (iPhone 17 Pro Max) and 350 pt wide (iPhone 17e).
- Built: one throwaway variant of the three target forms in the debug gallery, with tests of its geometry, rendered on the Simulator iPhone 17e. [Part 3](#part-3-the-throwaway-variant-and-the-evidence) has its evidence and its limits.
- Not done: no measurement on a device, no look by the owner, no right-to-left render, no accessibility text size render. [Not verified](#not-verified) has the full list.

## Summary

1. The idea is correct and the drawing is not. A whole that goes through a prism and divides into its parts is the correct picture for Analytics, and the rows at the ends of the groups are the best part of the prototype. The prototype fails in its geometry, its color, its light, and six of its states.
2. The largest defects are these. The lead bundle is a gray block that has no data and uses one quarter of the width. The wedge is a needle outline, and the colors start inside it. The group colors are at 70 % with no glow and no head. The running lights of the fan are solid pieces with no fade. The percents add up to 101. A category of 60 % or more goes out of the canvas. The hidden state shows the real shares and the category names. A row is 32 pt high.
3. The plan gives three target forms. This record recommends **form A, the prism fan**: a short lead that fades in, a glass slab that leans with the light, straight rays with soft shoulders that keep their pitch, one head for each group, and a two-line label at each head. Form B puts a wide, shallow fan above its rows. Form C is form A with no prism.
4. The geometry of the three forms is in tests: no thread comes nearer to the next thread than one pitch in 165 layouts, each group stays in the mark, and the slope stays below 45 degrees on a phone.
5. The owner found the threads too harsh in each form. The cause is a grating: parallel lines at full strength with the bare page between them. The fix keeps the thread and lowers its contrast to one third to one half: a body under each group, a strength that grows along the thread, and strong threads at the two edges of a group only. The owner selected this soft treatment on 2026-11-29 ([Part 4](#part-4-owner-review-the-threads-and-the-ui-2026-11-28)).
6. Only the light moves, so the threads are drawn one time. The light is one soft front for each group, white before the prism and in the group color after it. With that light the variant costs 9.7 % to 12.5 % of one core on the Simulator against 11.9 % to 18.0 % for the prototype. No device measured it.
7. The owner answered the nine questions of this record on 2026-11-29, each from a sheet of pictures ([Owner decisions](#owner-decisions-2026-11-29)): form A with the prism, one action for a group, one front of light, a neutral fan in hidden mode, and a band on the glow layer in dark appearance, because the highlight band at 15 % is not visible on the threads.

## Part 1. The audit

### 1.1 What the prototype draws

Values for a mark of 400 pt (and 350 pt in brackets), from `LumenLabSpectrumMetrics` and `LumenLabSpectrumDrawing`.

| Part | Value |
| --- | --- |
| Mark height | 160 pt: five rows of 32 pt |
| Lead bundle | 24 threads at a pitch of 2.3 pt: 55 pt high, from 0 to 96 pt (84 pt). Ink at 70 % |
| Wedge | An outline of 22 pt by 75 pt at 24 % of the width, with its apex at the top. One side has a white line |
| Fan | From 96 pt to 224 pt (84 pt to 196 pt): 128 pt (112 pt) long. One cubic curve for each thread, with its two handles at half of the length |
| Group | Its threads keep the pitch of 2.3 pt and end at the center of their row, all at the same x |
| Rows | The other 44 % of the width: the name at the leading side and the percent at the trailing side |
| Thread counts of the sample | 13, 5, 3, 2, 1 for shares of 52.6 %, 21.7 %, 13.2 %, 6.7 %, and 5.9 % |
| Loop | Each frame builds and strokes the 24 lead lines, the 24 curves, and as many as 24 lights, 30 times each second |

### 1.2 Findings

Severity: **A** is a wrong value, a rule that the prototype breaks, or a state that fails. **B** is a defect of craft that a person sees. **C** is a smaller point.

#### Geometry

| # | Finding | Evidence | Severity |
| --- | --- | --- | --- |
| G1 | The lead bundle is the largest area of the mark and it has no data. It is 55 pt by 96 pt of ink at 70 %, with a coverage of 61 %, so it reads as a gray block. The hero figure above it already states the total | `lead(_:from:to:)`, `LumenLabSpectrumMetrics.wedge = 0.24`; `shots/spectrum-dark.png` | B |
| G2 | The fan has 128 pt (112 pt) for a vertical travel of 51 pt. The largest slope is 0.60 (0.69), which is 31 (35) degrees. Each thread is the same curve moved up or down, so the distance between two threads across the bundle goes from 2.3 pt to 1.97 pt (1.90 pt). With a stroke of 1.4 pt the gap is 0.5 pt, and the group reads as a solid ribbon in the middle of its curve | `branch(_:to:)`; the Housing group in `shots/spectrum-light.png` | B |
| G3 | A group of 15 threads or more goes out of the canvas at the top. The row is 32 pt and 15 threads are 34.5 pt: the first thread ends at y = -0.1 pt. One category alone ends 10 pt above the canvas | `exit(_:of:group:)` with `row = 32` and `pitch = 2.3` | A |
| G4 | The curve starts with a visible bend. A cubic curve with level handles has a curvature of 2Δ/(3b²) at its start, which is a radius of 120 pt after a straight line. On 13 parallel lines the eye sees the step in the curvature. The hero current uses a quintic ease, which starts with no curvature | `branch(_:to:)` against `LumenHeroCurrentShape.ease` | B |
| G5 | The lead line and the curve are two strokes with round caps at 70 % that meet at one point. The two caps add up, so each thread has a brighter dot at the wedge | `frame.stroke` with `lineCap: .round`; the dots at the wedge in `shots/spectrum-dark.png` | B |
| G6 | The smallest group is one thread that goes down alone, at 24 degrees, through the lower part of the wedge. It reads as a pointer line to the word Other, not as a part of the fan | `shots/spectrum-dark.png` | B |
| G7 | The ends of the groups and the rows are two objects. Each group stops with a plain cut at the same x. A group of 13 threads is 30 pt high next to a text of 20 pt, and one thread next to a text reads as a strike line. The percent is 150 pt away from the group, at the far edge, so the rows read as a table | `rows(_:)`; `shots/spectrum-light.png` | B |
| G8 | A row is 32 pt high. The least touch target is 44 pt | `LumenLabSpectrumMetrics.row = 32` | A |
| G9 | The row height does not follow the text size. The thread width does | `row` is a constant; `line` is a `ScaledMetric` | C |

#### The wedge

| # | Finding | Evidence | Severity |
| --- | --- | --- | --- |
| W1 | A person does not read the triangle as a prism. It is 22 pt wide and 75 pt high, a needle with a ratio of 3.4 to 1, drawn as a hairline with no body. The threads go straight through it. It reads as a marker or a pointer, and the reserve prototype uses a vertical line for today, so it can read as "today" | `drawWedge(in:)`; `shots/spectrum-dark.png` | B |
| W2 | The color starts on the center line of the triangle, not on its far face. The colored threads show for 1.6 pt to 9.4 pt inside the triangle | `gate` is the start of each curve and also the apex of the wedge | B |
| W3 | The lit side is white at 70 % in light appearance. On a light page it is not visible, so in light appearance the wedge is a gray outline only | `shots/spectrum-light.png` | B |
| W4 | The wedge has no material in the grammar. It is not ink (it is not data), not a gem (it has no identity color and no body), not a veil, and not glass. The plan gives it "a rim, as a gem", and a gem has a solid body | Materials table of Part 1.3 | B |
| W5 | The element needs the wedge. It is the only reason for a neutral thread to get a color, and it is the event that the running light goes through. With no wedge the mark is the Flow chart in threads, and Analytics has no mark of its own ([form C](#21-target-forms)) | Assessment | |

#### Color

| # | Finding | Evidence | Severity |
| --- | --- | --- | --- |
| C1 | The group colors are at 70 %. That value is `LumenLabThread.lit`, which finding 4.4.2 of the plan lowered for the black ink of the reserve. It mutes each category color. The hero current draws its category colors at 90 % | `frame.stroke(fan, color, base: base, …)` | B |
| C2 | The mark has no emission in dark appearance: no glow layer and no head. The hero current has a blurred glow layer at 80 % in dark appearance | `LumenHeroCurrentGlow` against `LumenLabSpectrumDrawing.draw` | B |
| C3 | The lead bundle is one flat gray. In the hero current no thread has one flat color: each thread fades in from the leading edge and changes along its length | `LumenHeroCurrentPaint.light(_:)` | B |
| C4 | The color is correct in one point: each color on the mark is a category color, and the Other group is neutral. The mark has no hue that is not data | `LumenLabSpectrumGroup.sample` | Keep |

#### Motion

| # | Finding | Evidence | Severity |
| --- | --- | --- | --- |
| M1 | The light on a curve is not the light of the hero current. It is a solid piece at 70 % with round caps, 2.1 pt wide, 40 % of the curve long, with no fade. The current draws a gradient that rises to its front and falls to zero, with flat caps. The owner saw "thick white pieces that look like a different element" | `drawRuns`: `context.stroke(… .color(…opacity(0.7)), … lineCap: .round)` against `frame.run` | B |
| M2 | One thread has two different lights. On the lead line the light is the tint with a gradient. On the curve it is white, or the group color, with no gradient | `drawRuns`, the two branches of `if front <= gate` | B |
| M3 | The light jumps at the wedge. When the front goes past the wedge, the code stops the light of the lead line, so its tail goes out in one frame. On the curve the position is the parameter of the curve and not its length, so the speed changes along the curve | `drawRuns` | B |
| M4 | Light appearance has no answer (finding 4.4.1 of the plan). The light of a curve is the group color at 70 % on a thread of the same color at 70 %: a darker, thicker piece, which reads as a smudge. The light of the lead line is the tint, and the tint is not a color of a neutral root | `shots/spectrum-light.png` | A |
| M5 | The highlight band is not visible, and half of its travel is not on the threads. Its center goes from 8 % to 92 % of the width, and the threads end at 56 %, so for 43 % of the tilt range the band is on the rows. On a thread it changes 70 % to 80 % or to 60 % | `LumenLabBand.center`, `frame.shading`; finding 4.3.3 of the plan | A |
| M6 | A tilt draws the whole canvas again 60 times each second, with a gradient of 33 stops for each stroke. The plan measured the loss: one third of the frames | `LumenLabFrame.shading`; Part 4.2 of the plan | A |
| M7 | The canvas draws each static thread again in each frame. In this mark only the light moves, so 48 of the 72 paths of a frame never change | `LumenLabMark` puts the whole drawing in the clock | B |
| M8 | A period change has no motion. The plan asks that the threads move between the groups | `LumenLabSpectrumPlan` is a plain value with no animation | A |

#### Reading

| # | Finding | Evidence | Severity |
| --- | --- | --- | --- |
| R1 | The percents add up to 101: 53, 22, 13, 7, 6. The prototype rounds each percent alone. The percent rules of section 4 use the largest remainder, which gives 52, 22, 13, 7, 6 | `share(_:of:)` | A |
| R2 | One thread is 4.2 % of the total. Transport (6.7 %) has two threads and Other (5.9 %) has one, so the picture shows 2 to 1 for a relation of 1.15 to 1 | `LumenHeroThreads.split` into 24 | B |
| R3 | A category with a small share can get no thread. Shares of 61, 25, 9, 4, and 1 give 15, 6, 2, 1, and 0 threads: the row of the last category has no group | `LumenHeroThreads.split` has no least count | A |
| R4 | The row has no amount. The plan asks for the name, the amount, and the percent | `rows(_:)` | A |
| R5 | A selection replaces the hero figure and its label with the amount and the name of the group. The total and the period go out of view while the row shows "22 %" of that total. The figure changes its width at each step of a selection, which is a large motion of ink | `LumenLabSpectrumHero.body`; `sim/spectrum-select-3.png` | B |
| R6 | A person cannot select a group on the fan, and cannot drag. Only a row is a button. The plan asks for a tap on a group and for a drag | The canvas has no gesture | A |
| R7 | The haptic plays on each tap. The grammar plays it during a scrub only | `.nativeScrubHaptic(selection)` on taps | C |
| R8 | The threads cannot give a fine comparison, and they do not need to. The mark shows the form of the spending at one look: one large category, or many equal parts. The exact value is the text of the row. A ranked list with bars stays the tool for a comparison | Assessment | |

#### Agreement with the hero current, the strip, and the Flow chart

| # | Finding | Evidence | Severity |
| --- | --- | --- | --- |
| A1 | The groups and the colors agree in the lab only because the lab gives the same sample to the current and to the spectrum. In the app the spectrum must take its groups from the function that the strip and the Flow chart use | `LumenLabContent.spent` | B |
| A2 | The thread counts cannot agree with the current. The current divides the categories into the threads that go out (24 less the lit threads), and the spectrum divides them into 24. The agreement is the groups, the colors, and the order | `LumenHeroCurrentPaint.init` | Note |
| A3 | The curve is the curve of the Flow bands of today (a cubic with handles at the middle), not the ease of the current. The plan turns the Flow bands into thread groups, so the two marks need one curve | `NativeOverviewFlowBands.band` | B |
| A4 | The fade of a group that is not selected is 35 % (`NativeChartStyle.dimOpacity`). The strip and the grammar use 30 %, and 45 % with Increase Contrast | `draw(in:)` | C |

#### States

| # | State | What the prototype does | Severity |
| --- | --- | --- | --- |
| S1 | One category | 24 threads of 55 pt in a row of 32 pt: the group goes 10 pt out of the canvas at the top (G3) | A |
| S2 | A category of 60 % or more | The same defect | A |
| S3 | More than five categories | The prototype takes each group that it gets. The grouping to four and Other is not in it | A |
| S4 | A negative category, an incomplete total | Not built. Section 5 hides a share mark in the two states | A |
| S5 | Hidden amounts | The fan shows the real thread counts, and the rows show the category names. Section 5 shows no names and no shares in the hidden Flow chart, and plan 2.5 states that the fan is not shown | A |
| S6 | An empty period | Not built | A |
| S7 | A period change | No motion (M8) | A |
| S8 | Light appearance | The light is a smudge (M4), and the wedge is a gray outline (W3) | A |
| S9 | Increase Contrast | Heavier threads and no lit side. The plan asks for a gap and a separator between groups. Not rendered | B |
| S10 | Reduce Motion | The loop stops. Correct | Keep |
| S11 | An accessibility text size | The row height is fixed (G9), and the ranked list of the plan is not built | A |
| S12 | A right-to-left layout | The canvas mirrors and the rows move to the other side. Correct in the code; not rendered | Not seen |
| S13 | VoiceOver | The canvas is hidden. A row speaks its name and its percent, with no amount and no selected state | B |

### 1.3 Against the grammar of Part 1.3

| Rule | Verdict |
| --- | --- |
| Five materials | The wedge has none (W4) |
| One light vector | The lit side of the wedge is on the leading side, which agrees. It does not show in light appearance (W3) |
| Flat ink | Correct |
| A color has a source | Correct in idea: the wedge is the source. Not in the drawing: the color starts inside the wedge (W2) |
| No drop shadow | Correct |
| Stroke set | The thread is 1.4 pt and scales. The light is 2.1 pt with round caps, which is not in the set (M1) |
| Head | No group has a head. The rule gives a mark its lit end |
| Glow in dark appearance only | No glow (C2) |
| The band of a hero bundle | Present, not visible, and half off the threads (M5) |
| Selection | The fade is correct. The selected group gets no head, no glow, and no outline |
| Each color cue has a cue with no color | Correct: each group ends at its name |

### 1.4 Against the hero current

| Quality of the current | The spectrum prototype |
| --- | --- |
| The threads use the full width | The fan uses 32 % of the width, and the block of the lead uses 24 % |
| The largest slope is about 0.34 | 0.60 to 0.69 |
| Each thread leaves at its own place, so the lifted group opens as a comb | Each curve starts at one x |
| A quintic ease with no curvature at its ends | A cubic with a step in the curvature (G4) |
| Each thread fades in and changes its color along its length | Two flat strokes that meet in a dot (G5) |
| A glow layer in dark appearance | None |
| The light is a soft gradient with the color of its thread in light appearance | Solid pieces (M1) |
| The thread ends are soft and at different places | A plain cut at one x |

### 1.5 What to keep

- The picture: a whole, a prism, and its parts.
- The groups end at their rows. This is direct labeling, and it is the reason that finding 4.4.6 of the plan states "the spectrum works as drawn".
- The order: the largest group at the top, as the rows of each ranked list.
- Each color is a category color.
- The stop conditions of the loop, and the mirror of the canvas in a right-to-left layout.

## Part 2. The refactoring plan

### 2.1 Target forms

The three forms use the same threads, the same colors, the same light, and the same states. They differ in two choices: the place of the rows, and the prism.

| | Form A: the prism fan | Form B: the wide fan | Form C: the open fan |
| --- | --- | --- | --- |
| Rows | Beside the fan. Each group ends at the head of its label | Below the fan, as a list. A short label is at each group end | As form A |
| Prism | A glass slab that leans with the light | As form A | None. Each thread changes from the ink to its color in a zone of 24 pt |
| Height for five groups | 220 pt | 132 pt and 220 pt of rows | 220 pt |
| Largest slope at 350 pt | 0.74 | 0.29, near the 0.34 of the current | 0.70 |
| Gives | One object: the mark is its own legend. It is the most compact form | The proportions of the hero current. The mark and its rows are two objects, as the share strip and its rows are today | The most simple drawing |
| Costs | The fan is as steep as the prototype. The pitch that stays and the straight rays make it clean, not flat | 132 pt more on the root. The name and the percent show two times | The color has no source. Analytics has no mark of its own: it is the Flow chart in threads |
| Owner decisions | Keeps each decision | Keeps each decision | The decision "the dispersion at the wedge is the only color from optics on this mark" has no object |

**Owner decision (2026-11-29): form A, with the prism.** It was the recommendation of this record. It keeps the one part of the prototype that worked, it is one object and not two, and it keeps each owner decision. Form B is the answer if the owner finds the fan of form A too steep on the device. Form C needs an owner decision, and this record does not recommend it: the prism is the reason for the color and the identity of the root.

The renders of [Part 3](#part-3-the-throwaway-variant-and-the-evidence) put two limits on this recommendation, and the owner must know them. The fan of form B is the cleanest of the three: it has the proportions of the hero current. The wedge of form A is its weakest part: in light appearance it reads as a small gray sail with a color line, and form C, with no wedge, looks cleaner there. Thus the recommendation of form A is a recommendation to keep the prism and to tune its drawing in step 2, not a statement that its drawing is ready.

A variant of form B is possible with no list: the wide fan with its short labels only, 132 pt high. Then the lead shows no amounts, the whole mark is one button that opens the Categories page, and a touch and hold scrubs the groups. It is the most compact form, and it changes the picture of plan 2.5, in which each row has its amount.

The text below specifies form A. Form B changes only the values that [2.2](#22-geometry) marks.

### 2.2 Geometry

All values are in points, for a mark of width W. The largest W is 520: on a wide pane the mark stays at the leading side.

**Threads and counts.**

- 24 threads at a pitch of 2.3. The stroke is the thread of the stroke set: 1.4, scaled with the text size. With Increase Contrast a group is a solid band with no threads ([4.3](#43-the-fix-a-soft-thread)).
- The count of a group is its share of 24 by the largest remainder, as `LumenHeroThreads.split` gives it. Then each group with an amount above zero gets one thread or more: a group with no thread takes one thread from the largest group. The sample gives 13, 5, 3, 2, 1. Shares of 61, 25, 9, 4, and 1 give 14, 6, 2, 1, 1.
- The order is the order of the rows: the largest group has the top threads, and Other has the last threads.

**Zones along the width.**

| Zone | Rule | At W = 350 | At W = 400 |
| --- | --- | --- | --- |
| Lead | From 0 to the entry face at E = 0.10 W, held from 28 to 48 | 0 to 35 | 0 to 40 |
| Prism | From E to E + 31: a slab 12 thick that leans 15 degrees | 35 to 66 | 40 to 71 |
| Fan | From the start of a group to the heads at F | 68 to 216 | 73 to 248 |
| Text | T = 0.36 W, held from 118 to 160. F = W - T - 8 | 224 to 350 | 256 to 400 |

Form B: T = 0.28 W, held from 96 to 120.

**Rows.**

- A group owns a row. The row height is the larger of 44 (scaled with the text size) and the thread span of the group plus 14. This is the Flow rule of section 5: "A node owns a row as tall as its label or its node". A group of 20 threads has a row of 58, so no group can leave its row.
- The mark height is the sum of the row heights, and 73 or more. Five groups of the sample give 220. One category gives 73.
- The bundle is at the vertical center of the mark.
- Form B: the least row height is 24 and the span has 8 added. The sample gives 132.

**The lead.** 24 level threads from x = 0 to the far face of the prism. The opacity goes from 0 at x = 0 to its full value at 0.6 E, as the threads of the current fade in. The lead is short because it has no data: it shows that the total comes in as one bundle, and no more.

**The prism.** A glass slab: a parallelogram 12 thick, from 8 above the bundle to 8 below it (71 high). Its two faces are parallel and lean 15 degrees from the vertical, with the top at the leading side. This is the lean of the light vector, so the light falls along the faces. The entry face starts at x = E at its top. A thread gets its color exactly on the far face, so the color front is the face, and no color shows inside the slab. The first drawing was a right triangle with a gray body; in the renders it read as a small sail ([3.2](#32-renders)).

**The ray of a group.** Each group has one center line. Its threads are that line moved along its normal by a multiple of the pitch, so the distance between two threads is the pitch at each point.

- The center line is level to its start x, then it goes to the center of its row, and it ends level at the head.
- The form of the travel is a straight ray with two soft shoulders. With u from 0 to 1 along the travel and a shoulder of a = 0.3: the slope is `ramp(min(u, 1 - u) / a) / (1 - a)`, with `ramp(t) = t²(3 - 2t)`. The middle 40 % of the ray is a straight line. The curvature is zero at the two ends, so the bend has no visible start. The largest slope is 1.43 times the mean slope; a quintic ease gives 1.88 times.
- The start x of a group is the far end of the prism plus 2, plus 8 for each group on the same side that has a longer travel. Thus the outer groups leave first and the fan opens as a comb, as the lifted threads of the current do.
- The largest slope is 0.74 at W = 350 and 0.62 at W = 400 for the sample, and 0.80 and 0.68 for a category of 84 %. When the largest slope is 1 or more, the mark does not fit: use the ranked list ([2.6](#26-states-and-fallbacks)).

**The head of a group.** Each group ends in one head: a capsule in the group color, 3.6 wide (2.6 times the thread), as high as the thread span of the group. The head of a group of one thread is the dot of the grammar. The threads end at the center of the head, so no thread end shows.

**The label.** The label starts 8 after the head, at the vertical center of the row. Line one is the category name in the subheadline style, on one line. Line two is the amount, a middle dot, and the percent, in the footnote style with tabular digits and the secondary ink. Thus the group, its head, and its label are one object, and the percent is next to its group. Form B: one line in the caption style with the name and the percent; the rows below the fan have the amounts.

**Hit areas.** A row is a button as wide as the text zone and as high as its row. A tap on the fan selects the group with the nearest center line at that x.

### 2.3 Color

| Part | Light appearance | Dark appearance |
| --- | --- | --- |
| Lead threads | The chart ink at 35 %, with the fade from the edge, on a body of the ink that rises to 12 % | The chart ink at 56 %: the white light that comes in |
| Group body | The category color at 24 %, flat, between the first and the last thread of the group | The same |
| Inner threads of a group | The category color: 30 % at the prism to 65 % at the head | The same |
| The two edge threads of a group | The category color: 55 % at the prism to 100 % at the head | The same |
| Group Other | The neutral chart color with the same values | The same |
| Head | The category color, solid | The category color, solid, with a glow of its color with a radius equal to its width |
| Glow layer | None: a light page cannot emit | The group threads again, 2.6 times as wide, in the group color at 30 %, with a blur of 7 pt |
| Prism body | White at 40 %: a facet that is brighter than the page | White at 10 % |
| Prism rim | A line of 1 pt on the entry face: white at 90 % | White at 50 % |
| Dispersion | The far face of the prism has a line of 2 pt. Each part of the line has the color of the group that leaves there | The same |
| A group that is not selected | 30 % of its strength; 45 % with Increase Contrast | The same |

[4.3](#43-the-fix-a-soft-thread) gives the reason for the body and for the two thread strengths.

Rules:

- **The dispersion is the data.** The colors on the far face are the category colors, in the order and with the lengths of the groups. The mark has no rainbow and no hue that is not a category. This is the one color from optics on the mark, as the owner decided.
- **The prism is a clear gem.** This record proposes one addition to the materials of Part 1.3: a gem with no identity has a white body, so it is a facet that is brighter than its page. It keeps the rim on the lit side. Its caustic is the fan.
- **The source of each color is the far face.** No color shows before it.
- **Contrast.** The text of a label is the primary and the secondary ink on the open page, as each row of a list is. A category color on a thread is a mark, not text; section 5 asks 3:1 for a mark against its surface, and the category colors of today are in use on the same page in the strip.

### 2.4 Motion

**The loop.** One front of light for each group. A white front comes in along the lead, reaches the prism, and leaves it as one front in each group, in the color of that group. The motion shows the direction from the whole to its parts, and it shows the division at the prism. The thread, the head, and the label do not move.

- A front is a soft window, 25 % of the path long. Its strength rises to its strongest value at 75 % of its length and falls to zero at its front edge. In the window the body of the group and its threads get stronger; no line gets wider.
- The position is the length along the middle thread of the group, so the front is across the ray and not a vertical line. The outer groups have longer paths, so they leave the prism a moment before the inner groups.
- One cycle is 6.4 s: the front moves for 5.1 s, and then the mark is at rest for 1.3 s. The speed is fixed: the spectrum has no pace.
- A group that is not selected has no front.

| | Before the prism | After the prism |
| --- | --- | --- |
| Dark appearance | White: the body of the lead at 18 %, its threads at 60 % | The group color mixed with white by 60 %: the body at 30 %, the threads at 85 % |
| Light appearance | No front | The group color: the body gets 30 % more, the threads go to 85 % |

**Light appearance (finding 4.4.1).** A light page cannot emit. The front is thus not a brighter piece: it is a window of deeper color, on a group that is soft at rest. No front runs on the neutral lead, because a darker piece of the ink reads as a smudge. The direction still shows, because each front leaves the prism and goes out to its head. This is the split of the direction itself: optics in light appearance, emission in dark appearance.

The first form of the loop was one light for each thread, as in the hero current. On the soft threads those 24 lights read as dark strokes in light appearance, and they cost more to draw than the prototype ([3.3](#33-the-meter-on-the-simulator)).

**Stop conditions.** Those of the current, with the thermal state that the plan adds: the loop draws at 30 frames each second only while the mark is on screen, the scene is active, Reduce Motion is off, Low Power Mode is off, and the thermal state is below serious.

**Reduce Motion.** No light and no tilt response. The static form is the full mark: the threads, the heads, the wedge, and the labels. A period change shows the new groups with a fade (`Motion.fade`).

**Tilt.** Two responses, and the two stop with the Tilt effects switch.

- The rim of the prism follows the light vector: its strength goes from 50 % to 100 % of its value with the turn of the vector.
- The highlight band crosses the threads from x = 0 to the heads, not the full width. It is the band of the hero kit, `.lumenHeroBand(across:)`: 25 % at most (`LumenHeroBand.limit`, owner decision 2026-11-29), and a Gaussian with a width of 14 % (`LumenHeroBand.width`). [2.8](#28-drawing-and-cost) gives its drawing. The first limit was 15 %, and the band was not visible on this mark at that value.
- **Owner decision (2026-11-29): a band on the glow layer.** In dark appearance the same band also crosses the glow layer, and the glow is two times as strong in the band. The threads keep the limit of 15 %, so owner decision 18 of the plan holds for the thread. Light appearance has no glow layer, so there the tilt response of the threads stays below the level of notice.
- **Replaced on the same day.** The owner answer of the [integration record](lumen-elements-integration.md#9-owner-answers-2026-11-29) gives one band limit of 25 % to each hero bundle. The production spectrum has the band of the hero kit on its thread layer and no separate band on its glow layer ([Part 5](#part-5-the-production-build-2026-11-29)).

**A period change.** The threads move between the groups with no pass through zero.

- A thread keeps its index. Its line is a list of points; each point moves from its old place to its new place over `Motion.long` on the settle curve. A thread that changes its group changes its color over the same time.
- The heads and the labels move with their rows. A category that leaves the four largest fades out with `Motion.fade`, and the new category fades in.
- An interrupted change starts from the places that are on screen, not from the last settled places.
- The change does not replay on a first view, a visit, or a selection.

**Scroll.** The hero hand-off of the Lumen foundation, as each hero.

**Haptics.** `nativeScrubHaptic` for each new group during a scrub. No haptic on a tap.

### 2.5 The action and the readout

**Owner decision (2026-11-29): one action for a group.** The mark has no selection that stays.

- **A tap** on a group, on its head, or on its label opens the category page.
- **During a press** the group under the finger keeps its strength, its head, its glow, and its light. The other groups, heads, and labels go to 30 % (45 % with Increase Contrast). The label has no chevron and no change of weight. With Increase Contrast the band in focus and its head also get an outline.
- **A touch and hold, then a drag** up or down moves that focus from group to group, with the scrub haptic. The hold of 0.25 s is necessary: the rows are one above the other, so a plain drag is the scroll of the page. This is the gate of section 5 for a drag that competes with the scroll view. When the finger lifts after a drag, the mark goes back to rest and no page opens.
- **The readout is the label.** The label always shows the amount and the percent, so a focus needs no other readout. **Owner decision (2026-11-29):** the hero figure stays the total of the period, and its label stays "Expense". Reasons: the percent of a label is a share of that total; the figure is ink and ink does not move; and section 5 gives the share strip the same rule: "The rows are its legend".
- **A press and hold on the mark with no drag** starts the one ring in the field, as the grammar gives each hero.
- **The percent** is a whole percent, and the parts add up to 100 by the largest remainder, from `NativeOverviewShares.allocate`, which gives each `NativeOverviewCategory` its percent (owner decision 2026-11-29). The percent rules of section 4 give a full view of Analytics two decimals, so section 4 needs this exception. An estimated amount keeps its ≈ mark.

The first form of this section had a selection that stayed after a tap, with a semibold name and a chevron that opened the category page. The throwaway variant still toggles its focus on a tap, because it has no category page.

### 2.6 States and fallbacks

| State | Form |
| --- | --- |
| Two to five groups | The full mark |
| One category | One group of 24 threads. It goes level through the prism, gets its color on the far face, and ends at one head and one label. Height 73. No fan |
| More than five categories | The grouping of section 5: the four largest and Other. A single leftover category stays its own group. The spectrum takes its groups from the function that the strip and the Flow chart use ([2.7](#27-agreement-with-the-other-marks)) |
| Uncategorized | Its own group with its color, as in the Flow chart |
| A small category | One thread at least (owner decision 2026-11-29). The row gives the exact amount and percent |
| A category of 85 % or more | Its row grows to its thread span plus 14. The small groups keep rows of 44 |
| A negative category | No fan and no prism light: the share strip rule of section 5. The lead threads are tracks. The rows stay as a ranked list with signed amounts and no percent. A caption gives the reason |
| An incomplete total | No fan. The lead threads are dashed tracks (`NativeChartStyle.dash`), the rows show the amounts that are known and no percent, and the caption has the word Incomplete |
| Hidden amounts | **Owner decision (2026-11-29): a neutral fan.** The lead threads at the track strength, the prism body, and a fan of equal groups in the ink at the track strength (5, 5, 5, 5, and 4 threads for five groups). No color, no heads, no names. In the place of each label: one neutral capsule track of one size. The caption states only that amounts are hidden. The geometry does not use the amounts, and a test holds this. The fan shows the count of the groups and no share, as the hidden Flow chart of section 5 shows its equal tracks |
| An empty period | The hidden form with no row tracks, and the one action of the empty root. This is "the hero with no light" of plan 2.1 |
| Loading | The placeholder of the lead. No loop |
| Light and dark appearance | [2.3](#23-color) and [2.4](#24-motion) |
| Increase Contrast | A group is a solid band in its color with no threads: a pattern of lines with more contrast is the wrong answer to this setting. No glow and no rim. The prism gets the plain hairline of 2 pt. The gap between two groups at the heads is 14 or more by the row rule; the plan asks for 2 or more. The selected band and its head get an outline. The fade is 45 % |
| Reduce Transparency | No change: the mark is ink. The prism body is a flat fill, not a material |
| Differentiate Without Color | No change: each group ends at its name, and the order is the rank |
| Reduce Motion, Low Power Mode, a thermal state of serious or more | No light and no tilt response. The static form |
| Tilt effects off | No band, and a still rim |
| An accessibility text size, or a largest slope of 1 or more | The ranked list replaces the fan: one row for each group with the name, the amount, the percent, and a `LumenCategoryBar` in the group color. The lead figure stays above it |
| A right-to-left layout | The canvas mirrors. The total comes in from the right, and the labels are at the left with their text not mirrored. The light vector mirrors, so the rim is on the right face |
| iPad and a wide pane | W is 520 at most. The fan does not get longer than that |
| VoiceOver | The canvas is hidden. Each row is one button that opens its category: "Housing, 752.50 euros, 52 percent". The spoken percent is the shown percent |
| A pointer on iPad | A hover on a group or a row shows the focus, and it goes when the pointer leaves, as section 5 states for Over time |

### 2.7 Agreement with the other marks

- **One grouping.** The spectrum, the hero current, the Categories strip, and the Flow chart take their groups, their order, and their colors from one function. Today `NativeOverviewProjection` makes the four largest categories and Other as `NativeOverviewCategory` values, with the name, the color, the amount, and the percent. The spectrum takes those values and has no grouping of its own. A test compares the marks for one set of data.
- **One curve.** When the Flow bands become thread groups (plan 2.7), they use the ray of [2.2](#22-geometry). The category page uses the same mark with one group lit and the other groups as tracks.
- **One light.** The loop light is the drawing of the current, moved to one shared function.
- **The split is shared code.** `LumenHeroThreads.split` is in a file with an iOS condition, so a host test cannot reach it. Move it to a file with no platform condition, and add the least count of one there as a parameter.

### 2.8 Drawing and cost

The prototype draws 72 paths in each frame. In this mark only the light moves, so the target has three layers.

| Layer | Content | Draws |
| --- | --- | --- |
| Glow | The group threads with a blur, in dark appearance only | When the data, the size, the appearance, or the selection changes |
| Threads | The lead, the group bodies, the group threads, the heads, the prism, the dispersion line | The same |
| Light | One fill and one stroke for each group and for the lead: 12 at most | 30 times each second, with `rendersAsynchronously` |

Rules:

- The geometry is a value with no view: the points of each thread, the length to each point, and the paths of each group. It is made one time for a size and a set of counts. A front is one gradient between two points of the middle thread; the loop builds no path.
- The view that owns the three layers does not read the tilt and does not read the clock. Thus a tilt or a tick does not make the static layers draw again.
- **The tilt band is one composited gradient.** The built mark has the band layer of the hero kit, `.lumenHeroBand(across:)`: the thread layer is in a compositing group with one gradient above it, and a tilt moves the gradient, so no canvas draws again. [ADR 0019](../adr/0019-design-system.md#veyrandiui-hero-kit) has the drawing in the two appearances and the limits of the band. The lab variant drew its own band at 15 % (`LumenLabBand`, removed) in the destination-out blend mode in the two appearances.

Cost against the prototype (10.2 % to 12.5 % of one core, plan 4.2):

- With one light for each thread the variant was not cheaper than the prototype ([3.3](#33-the-meter-on-the-simulator)). With one front for each group it is: 9.7 % to 12.5 % against 11.9 % to 18.0 % on the Simulator, where the light field alone is 8.5 % to 10.7 % ([4.6](#46-evidence-of-the-review)). The ranges of the two meet at their ends, and a Simulator is not a device, so the gate below still needs a device trace.
- The glow layer has a blur. It draws only on a change, so it has no cost in the loop.
- The band has no canvas cost. Its cost is one composite of the threads layer on the GPU for each tilt value. The plan measured the loss of one third of the frames for the band of the prototype; the same trace must run for this drawing before the band ships.
- The gate: the new mark must show a CPU share that is not above the prototype in the in-app meter on the check device, with the loop on, and must keep 58 to 60 displayed frames with a tilt that changes 60 times each second.

### 2.9 Tests

Host tests of the geometry and the counts, with no view (the names are those of the throwaway variant; the production names follow the production types):

| Test | Holds |
| --- | --- |
| Thread counts | The counts add up to 24; each group with an amount has one thread or more; the sample gives 13, 5, 3, 2, 1 |
| Percents | The whole percents add up to 100; the sample gives 52, 22, 13, 7, 6 |
| Curve | The ray starts and ends level, has no turn back, and its slope function is the derivative of its travel |
| Pitch | For 11 sets of amounts and 5 widths: no thread comes nearer to the next thread than 0.97 of the pitch, also across two groups |
| Rows | Each point of each thread is in the mark; each thread ends in the row of its group; a tap at a group end and at a label selects that group |
| Slope | Form A stays below 1 from 320 pt; form B stays below 0.5 |
| Hidden | The hidden geometry is the same for each set of amounts |
| Band | The tests of `LumenLabMathTests` for the limit of 15 % and for the order of a lit thread and a track, with the band limited to the thread zone |
| Grouping | The spectrum, the strip, and the Flow chart give the same groups and colors for one set of data |

Other tests:

- Snapshot tests of the static form, with the loop stopped at time zero: the sample, one category, a category of 85 %, a small tail, hidden, incomplete, a negative category, and empty; each in light and dark appearance; the sample also with Increase Contrast, in a right-to-left layout, and at the largest text size that is not an accessibility size.
- A UI test: a tap on a row selects it, a second tap clears it, the chevron opens the category page, and the period control changes the groups.
- An accessibility test: each row has its label, its value, and its action; the canvas is hidden.
- A device trace with the Animation Hitches template for the loop and for the tilt, against the values of plan 4.2.

### 2.10 Order of the steps

| # | Step | Result | Needs |
| --- | --- | --- | --- |
| 1 | The geometry value and the counts, with the host tests | The numbers of 2.2 are in tests | Nothing. The throwaway variant has a first version |
| 2 | The static form: bodies, threads, heads, prism, labels, in light and dark appearance | The owner can judge the form on the device | Step 1; the owner answers of questions 2 and 3 |
| 3 | The states: one category, a large category, hidden, incomplete, negative, empty, the ranked list | Each state of 2.6 has a snapshot | Step 2 |
| 4 | Selection, the scrub, the chevron, VoiceOver, the pointer | The mark is usable | Step 2; question 4 |
| 5 | The period change | The threads move between groups | Step 2 |
| 6 | The loop as one front for each group, with its stop conditions | A device trace against 10 % to 12.5 % | Step 2; question 6 |
| 7 | The tilt band and the rim | A device trace with the tilt | Step 6; point 4 of the direction; question 1 |
| 8 | The mark in `NativeAnalyticsLead`, with the shared grouping | The Analytics root shows it | Steps 3 to 5; the contract changes of plan 3.4 |
| 9 | Remove `LumenLabSpectrum.swift`, the throwaway variant, and its gallery pages | No dead prototype | Step 8 |

Steps 1 to 5 need no shader work and no point of the direction.

### 2.11 Risks

| Risk | Answer |
| --- | --- |
| One front in each cycle can read as a scan or as a loading mark | The front is soft, it follows each ray, and the mark is at rest for 1.3 s in each cycle. The owner must see it in motion. The other choice is a front for each group with its own start time |
| Form A is steeper than the prototype (0.74 against 0.69 at 350 pt). The pitch that stays and the straight rays can still read as crowded | The owner compares form A and form B on the device before step 3. Form B has a slope of 0.29 |
| The prism can still not read as a prism. It is a thin slab, because the bundle is 55 pt high and a wide prism is a large empty form. In light appearance it can read as a strip of paper | Step 2 shows it on the device. The thickness (12) and the white of the body (40 %) are the values to tune. The body, the rim, and the color line on the far face are its three cues |
| The mark is 220 pt high: twice the hero current | It is also the legend of five rows, so the root needs no category list below it. Form B is higher in total |
| A long category name, for example in Russian, is cut at 118 pt to 160 pt | One line with a tail cut. The category page has the full name. The text zone can take 0.40 W if step 2 shows many cut names |
| The category colors at 85 % on the light page can be below 3:1 for a pale color | Measure each category color on the light field in step 2. The thread is a mark, and the label carries the name |
| The front in light appearance is a window of deeper color. It can be too weak to show in motion | Step 6 shows it. The values to tune are the 30 % of the body and the strength of the group at rest, not a darker light |
| The band composite can cost frames on the GPU | Step 7 measures it. The fallback is the band on the glow layer only, in dark appearance only |
| The compositing group changes how the bodies, the heads, and the prism take the band | They are in the same layer and get the same 15 %. This is acceptable for a neutral band |
| Close to the Flow chart of the cash flow detail | One grouping and one curve ([2.7](#27-agreement-with-the-other-marks)). The prism and the labels make the root mark different |
| The thread count can mislead (4.2 % for each thread) | The label always has the amount and the percent. The mark states the form, not the value ([R8](#reading)) |

## Part 3. The throwaway variant and the evidence

**History.** The variant is removed (2026-11-30): the four files, the test file, the lab page `fan`, and the option words of this part are not in the repository. [Part 5](#part-5-the-production-build-2026-11-29) has the production files and the one lab page.

The variant was DEBUG code in four new files, with one new case in the gallery. It was for the choice of a form. It was not the production code. Sections 3.2 and 3.3 are the evidence of the first round, before the owner review; [4.6](#46-evidence-of-the-review) has the second round.

| File | Content |
| --- | --- |
| `Sources/VeyrandiUI/DesignSystem/LumenLabFanMath.swift` | The counts, the percents, and the layout of the three forms. No view, so a host test can reach it |
| `Sources/VeyrandiUI/DesignSystem/LumenLabFanPaint.swift` | The paths, the thread treatments, the prism, the heads, and the light |
| `Sources/VeyrandiUI/DesignSystem/LumenLabFan.swift` | The three layers, the band, the labels, and the selection |
| `Sources/VeyrandiUI/DesignSystem/LumenLabFanPage.swift` | The page with a form control, a thread control, a data control, and the hidden switch |
| `Tests/VeyrandiMotionTests/LumenLabFanMathTests.swift` | The first seven tests of [2.9](#29-tests) |
| `LumenLabGallery.swift` | One case, `fan` |

Open it with `-lumen-lab fan`. The argument `-lumen-lab-state` takes words with a hyphen between them: a form (`prism`, `open`, `wide`), a thread treatment (`lines`, `soft`, `dense`; `soft` with no word), a data set (`sample`, `one`, `dominant`, `even`, `tail`), `hidden`, the option words of [4.7](#47-pictures-for-each-choice-2026-11-29), and `s` with a group index for a selection, for example `-lumen-lab-state wide-dominant-s1`.

The variant does not have: the solid band of Increase Contrast, the one action for a group, the period change, the incomplete and the negative state, the ranked list for an accessibility text size, the ring, the pointer hover, the category page, the VoiceOver labels of 2.6, and the rim that follows the tilt. It does not limit its width to 520. In dark appearance its band layer lowers the lead, the bodies, the heads, and the prism by 13 % with the threads, so their strength is below the values of [2.3](#23-color).

### 3.1 Checks

| Check | Result |
| --- | --- |
| `swift test --build-system native --filter LumenLabFanMathTests` on the host | 7 tests, exit 0 |
| `mise exec -- ./tools/lint.sh` | Exit 0 |
| `xcodebuild … -scheme Veyrandi -destination "platform=iOS Simulator,id=8F49DC24-0381-432F-AD8A-3ED7D769381C" build` | Succeeded |
| `mise exec -- python3 tools/verify-project.py --write` | The project has the new test file |

### 3.2 Renders

Simulator iPhone 17e, iOS 27, Debug build, 2026-11-28. The mark is 350 pt wide. Evidence, local only, in `.local-output/lumen-spectrum/` of this worktree: 21 screenshots (`sim/`), three contact sheets (`sheets/`), 12 meter files (`measure/`), and the logs.

| Sheet | Shows |
| --- | --- |
| `sheets/sheet-forms.png` | The prototype and form A with the loop, in dark and light appearance; form A at rest in dark appearance; form C in light appearance |
| `sheets/sheet-wide.png` | Form B with its list, in dark and light appearance |
| `sheets/sheet-states.png` | Form A: one category, a category of 84 %, a small tail, five equal parts, a selection in light and dark appearance, hidden amounts in light and dark appearance |

What the renders show:

1. **The threads keep their pitch.** In form A each thread of the Housing group is a separate line along the whole ray. In the prototype on the same Simulator the same group is a ribbon in its curve.
2. **The group, its head, and its label read as one object.** The percent is next to its group. The single thread of Other ends in a dot at its label and no longer reads as a pointer line.
3. **The color is stronger in the two appearances.** In dark appearance the glow layer gives the mark the emission of the hero current. The glow of the largest group reads as a filled band; its strength (50 %) is a value to lower.
4. **The wedge is the weakest part.** In dark appearance it reads as a glass face with a color line. In light appearance it reads as a small gray sail; the white rim does not show well on the light page. Form C in light appearance is cleaner than form A.
5. **Form B has the cleanest fan.** Its slope is that of the hero current. Its list below repeats the names and the percents.
6. **The loop.** In dark appearance the lights are soft and have the color of their group; before the wedge they are white. They look like the lights of the current, not like the solid pieces of the prototype. In light appearance the lights are darker, thicker parts of the group threads with a soft fade. They are softer than those of the prototype and of the same kind, so [question 6](#questions-for-the-owner) stays open until the owner sees the motion.
7. **The states hold.** One category is a level block of 24 threads with one head and one label, and it reads as a striped bar. A category of 84 % stays in its row, which is 55 pt high. Categories of 2 % and 1 % show one thread each. Five equal parts give a symmetric fan.
8. **A selection** fades the other groups, heads, and labels. The selected label is semibold with a chevron.
9. **The hidden form** shows no name and no share. It has a large empty area ([question 8](#questions-for-the-owner)).
10. **The highlight band** is not visible in the still frame with a tilt of 0.2 in dark appearance.

Not rendered: form C in dark appearance (the one screenshot was blank, because the app had not drawn its first frame), Increase Contrast, Reduce Motion, a right-to-left layout, an accessibility text size, and the iPhone 17 Pro Max width.

### 3.3 The meter on the Simulator

The in-app meter, 12 seconds for each run, two runs for each case, on the Simulator in a Debug build. These are relative values, not device evidence. Other sessions built the app and used other Simulators on the same Mac during the runs, and the two runs of one case differ by a factor of as much as 2.4.

| Case | CPU share of one core: prototype | CPU share: form A variant | Frames each second: prototype | Frames each second: form A variant |
| --- | --- | --- | --- | --- |
| Loop, dark appearance | 12.0 %, 10.1 % | 24.5 %, 15.0 % | 59.8, 59.9 | 59.6, 59.2 |
| Loop, light appearance | 12.6 %, 19.4 % | 20.1 %, 15.2 % | 59.9, 60.0 | 60.0, 60.0 |
| Loop with a tilt that changes 60 times each second, dark appearance | 45.0 %, 18.6 % | 34.9 %, 18.5 % | 58.1, 60.0 | 58.8, 51.1 |

What the values state:

- **The variant is not cheaper than the prototype on the Simulator.** In dark appearance it is more expensive in the two runs. In light appearance the runs do not separate the two. The estimate of [2.8](#28-drawing-and-cost) is thus not confirmed, and the variant does not pass the cost gate.
- **The tilt runs give no result.** The two runs of each case differ too much, and one run of the variant lost frames (51.1).
- **Possible causes, none verified:** the canvas of the light is 220 pt high against 160 pt, which is 37 % more pixels in each frame; the glow layer and the compositing group can be composited again in each frame; dark appearance adds 24 white lights before the wedge. A run of form B, whose canvas is 132 pt high, and a run with the loop stopped could separate these causes. They were not done: the hem session needed the Simulator.


## Part 4. Owner review: the threads and the UI (2026-11-28)

The owner looked at the three forms of [Part 3](#part-3-the-throwaway-variant-and-the-evidence) and said that the threads are too harsh on the eye in each form. The owner asked for a fix and for a general improvement of the element. Part 2 has the values after this review. This part records the cause, the choice, and the evidence.

### 4.1 Why the threads are harsh

The defect is a grating: a field of parallel lines with a high contrast.

| Cause | In the first variant |
| --- | --- |
| Full contrast between a line and its gap | A line is the category color at 85 %, and the gap is the bare page. The line is 1.4 pt in a period of 2.3 pt |
| One strength along the whole thread | 13 lines of Housing keep 85 % for 160 pt, and the 24 lines are nearest to each other at the prism |
| No hierarchy in a group | Each thread has the same strength, so the eye has no edge and no rest |
| A slope of 36 degrees | The steps of the screen pixels on each line add a second pattern |
| Dark appearance is less harsh | The glow layer puts color in the gaps |

The hero current does not have the defect, for three reasons: its threads are between 40 % and 90 % and change along their length, a blurred layer under its lit threads puts color in the gaps, and its slope is 0.34. Finding 4.4.2 of the plan is the same defect in the reserve: 24 threads at 85 % read as a block.

The measure of this part is the **modulation**: the difference between the color in a line and the color in its gap, as a part of their sum. A value of 1.0 is the largest contrast of a grating.

### 4.2 Three treatments

The variant has three treatments with one geometry (`lines`, `soft`, `dense` in `-lumen-lab-state`).

| | Lines (the first variant) | Soft | Dense |
| --- | --- | --- | --- |
| Body under the group | None | The group color at 24 % | The group color at 42 % |
| Inner threads | 85 % | 30 % at the prism to 65 % at the head | 45 % to 80 % |
| The two edge threads | 85 % | 55 % to 100 % | 80 % to 100 % |
| Modulation | 1.0 | 0.32 at the prism to 0.51 at the head | 0.24 to 0.36 |
| In the renders | A grating in light appearance | A soft band with a fine texture and a clean edge | The most color; the threads are hard to count |

**Owner decision (2026-11-29): the soft treatment.** The owner saw the sheet of the three treatments and selected soft, which was the recommendation of this record. It lowers the modulation to one third at the place where the lines are nearest, it keeps each thread visible, and its color mass is larger than that of the lines. The body strength is the one value to tune on a device: from 18 % (more thread) to 42 % (more color). The owner saw still frames from the Simulator, not the mark on a device. The `lines` and `dense` treatments stay in the variant for a comparison only.

### 4.3 The fix: a soft thread

1. **A body.** Each group with two threads or more has a flat body in its color between its first and its last thread. The gap between two threads is then the body, not the page. The body is also the reason that the fan now agrees with the Flow chart: a band, with threads in it.
2. **The strength grows along the thread.** A thread is weakest at the prism, where the 24 threads are nearest, and strongest at its head, next to its label. This is the head rule of the grammar: the lit end of a mark.
3. **Two strong threads for each group.** Only the first and the last thread of a group are strong. They draw the form of the group, and the inner threads are its texture. A group of one thread is an edge thread, so a small category does not get weaker.
4. **The lead** has the same treatment in the ink: a body that rises to 12 % and threads at 35 % (56 % in dark appearance).
5. **Dark appearance.** The glow layer goes from 50 % to 30 %, because the body now carries the color.
6. **The heads** stay solid. They are the strongest ink of the mark, and they are at the labels.
7. **Increase Contrast.** A group is a solid band with no threads and with an outline when it is selected. A pattern of lines with more contrast makes the defect worse.
8. **The count stays.** A person can still count 13 threads in the Housing group. The owner decision "one thread is the stroke of the hero" holds.

### 4.4 The light as one front

The soft threads showed a second form of the same defect. With one light for each thread, a light at 100 % on a thread at 30 % is a dark stroke, and 24 of them are a busy pattern. The loop is now one soft front for each group ([2.4](#24-motion)). It is calmer, it shows the division at the prism, and it draws 12 marks in a frame in place of 48.

### 4.5 Other improvements of the element

| # | Improvement | Reason | Status |
| --- | --- | --- | --- |
| 1 | **One action for a group.** A tap on a group, its head, or its label opens the category page. During the press the other groups fade. A touch and hold, then a drag, moves the focus from group to group with the scrub haptic, and the mark goes back to rest when the finger lifts. The mark has no selection that stays, no chevron, and no second tap | The label always shows the amount and the percent, so a selection adds a state and a tap and no value. Section 5 states: "Selecting a period, category, or context opens the relevant breakdown" | Accepted by the owner on 2026-11-29 ([2.5](#25-the-action-and-the-readout)). The variant shows the look of the press and still toggles the focus on a tap |
| 2 | **The text zone fits its labels.** Its width is the width of the widest label, from 96 pt to 0.42 W, in place of a fixed 0.36 W. The fan takes the other part | The labels of the sample need 110 pt of 126 pt. With 16 pt more, the slope of form A goes from 0.74 to about 0.67 | Proposed |
| 3 | **The numbers of a label are never cut.** The name is cut first, with a tail | A cut amount is a wrong amount | Proposed |
| 4 | **The prism is a glass slab** that leans with the light vector, with a white body | The gray triangle read as a sail ([3.2](#32-renders)) | Built |
| 5 | **One front of light** for each group | [4.4](#44-the-light-as-one-front) | Built |
| 6 | **A spoken summary.** The mark has one label for VoiceOver before its rows: the total and the largest group with its percent | Section 5 asks a text summary for each chart | Proposed |
| 7 | **The hidden form is a neutral fan** of equal groups | The form of plan 2.5 has a large empty area | Accepted by the owner on 2026-11-29. Built in the variant |
| 8 | **The change from the period before.** During the scrub, line two of the label in focus shows the difference from the period before, with its arrow and its sign | The root is the analysis, and a composition alone states no change. It needs the data of two periods and a rule in section 5 | An idea for a later step, not for the first build |

### 4.6 Evidence of the review

Checks: `xcodebuild … build` for the Simulator succeeded for the two rounds; `swift test --build-system native --filter LumenLabFanMathTests`: 7 tests, exit 0; `mise exec -- ./tools/lint.sh`: exit 0.

Renders, Simulator iPhone 17e, Debug build, local only in `.local-output/lumen-spectrum/` of this worktree. `round2/` has the three treatments with one light for each thread. `round3/` has the final values with one front for each group.

| Sheet in `round3/` | Shows |
| --- | --- |
| `sheet-threads.png` | Lines, soft, and dense, in light and dark appearance |
| `sheet-loop.png` | Five frames of the front, 1.2 s apart, in light and dark appearance |
| `sheet-soft-forms.png` | Form C and a selection with the soft threads |
| `sheet-soft-states.png` | One category, a category of 84 %, a small tail, five equal parts |
| `sheet-soft-wide.png` | Form B with the soft threads |

What the renders show:

1. **The grating is gone in the soft treatment.** A group reads as a soft band with a fine texture and two clean edges, in the two appearances. The lines treatment next to it shows the grating that the owner named.
2. **The dense treatment has the most color.** Its threads are at the limit of what a person can count.
3. **The slab reads as glass in dark appearance.** In light appearance it is a white strip that leans; it no longer reads as a sail, and it can read as a strip of paper.
4. **The front.** In dark appearance one bright front leaves the prism in each group at the same time and goes to the heads. In light appearance it is a window of deeper color in each band. It has no stroke and no hard edge.
5. **The states hold** with the soft threads: one category, a category of 84 %, groups of one thread, and five equal parts.

The meter on the Simulator, 12 seconds for each run, two runs for each case, with no other build on the Mac. These are relative values, not device evidence.

| Case | CPU share of one core, two runs |
| --- | --- |
| The light field only | 10.7 %, 8.5 % |
| The prototype, dark appearance | 18.0 %, 13.4 % |
| The prototype, light appearance | 15.9 %, 11.9 % |
| Form A with the soft threads and the front, dark appearance | 12.5 %, 9.7 % |
| Form A with the soft threads and the front, light appearance | 10.9 %, 12.2 % |
| Form B with the soft threads and the front, dark appearance | 13.6 %, 11.1 % |
| Form A with each loop stopped, dark appearance | 3.3 %, 3.5 % |

Each run kept 59.8 to 60 frames each second. The variant is at the cost of the light field alone, and below the prototype in three of the four pairs; the ranges meet at 11.9 % to 12.5 %. The values of [3.3](#33-the-meter-on-the-simulator) are higher for the same prototype, because other sessions built the app during those runs: only the values of one table can be compared.

Not verified in this review: the owner selected the soft threads from still frames and did not see the front in motion; no device measured them; the solid band of Increase Contrast, the one action for a group, and the fitted text zone are not built; the highlight band was not rendered on the soft threads; no contrast was measured for a label next to a body.

### 4.7 Pictures for each choice (2026-11-29)

The owner asked for pictures of each open choice. The variant has one option word for each choice, in `-lumen-lab-state`. After the owner decisions of 2026-11-29 the variant shows the selected option with no word, and the word in the table gives the other option. The sheets were made before that change, with the words `glowband`, `hiddenfan`, and `press` for the options that are now the default. The sheets are in `.local-output/lumen-spectrum/choices/` of this worktree (local only). Each sheet has the two or three options side by side with a label.

| Question | Sheet | Option words |
| --- | --- | --- |
| 1. The highlight band | `choice-1-band.png`: 15 %, 30 %, and 15 % with a band on the glow layer, at a tilt of 0.2 | `band30`, `noglow` |
| 2. The prism | `choice-2-prism.png`: form A and form C | `prism`, `open` |
| 3. The place of the rows | `choice-3-rows.png`: form A, form B with its list, and form B with no list | `wide`, `nolist` |
| 4. The hero figure with a selection | `choice-4-figure.png` | `figure` |
| 5. The percent | `choice-5-percent.png`: whole percents and two decimals | `decimals` |
| 6. The loop | `choice-6-loop-frames.png`, and the animations `choice-6-loop-light.gif` and `choice-6-loop-dark.gif`: one front for each group at the left, one light for each thread at the right | `lights` |
| 7. The least count | `choice-7-least.png`: one thread for a small category, and a row with no thread | `nomin` |
| 8. The hidden form | `choice-8-hidden.png`: no fan, and a neutral fan of equal groups | `hiddenempty` |
| 9. One action for a group | `choice-9-action.png`: a selection that stays, and the look during a press | `select` |

Checks for the option code: `swift test --build-system native --filter LumenLabFanMathTests`, 8 tests, exit 0; `mise exec -- ./tools/lint.sh`, exit 0; `xcodebuild … build` for the Simulator succeeded.

What the sheets show that the text did not: the band at 15 % and at 30 % is not visible in a still frame in the two appearances, and only the band on the glow layer shows; the neutral fan fills the empty area of the hidden form; a row with no thread reads as a label that belongs to no group.

## Part 5. The production build (2026-11-29)

The spectrum is in the lead of the Analytics root. The change `add-analytics-spectrum-hero` (Git history) has the requirements, the tasks, and the evidence.

| File | Content |
| --- | --- |
| `Sources/VeyrandiUI/DesignSystem/LumenSpectrumMath.swift` | The layout of form A, the thread counts from `LumenHeroThreads.split(_:into:least:)`, the state, and the track of a front. It has no DEBUG condition and no platform condition |
| `Sources/VeyrandiUI/DesignSystem/LumenSpectrumPaint.swift` | The glow layer, the thread layer, and the front of light, with the strengths of `LumenThreadPaint` |
| `Sources/VeyrandiUI/DesignSystem/LumenSpectrum.swift` | The mark: the fan with `.lumenHeroBand(across:)` and `LumenHeroClock`, the labels, the action, the focus, and the ranked list |
| `Sources/VeyrandiUI/Analytics/NativeAnalyticsLead.swift` | `NativeAnalyticsSpectrum` gives the groups of `NativeOverviewProjection.chartCategoriesIfAvailable` to the mark |
| `Sources/VeyrandiUI/DesignSystem/LumenLabSpectrumPage.swift` | The one lab page: the production mark with synthetic data |

What the build changes in this record:

- **The band.** `.lumenHeroBand(across:)` at `LumenHeroBand.limit`, which is 25 %. The glow layer is below the thread layer and has no band of its own.
- **The grouping.** One function existed before this build: the strip, the Flow chart, the cash flow list, and the hero current call `chartCategoriesIfAvailable`. The spectrum calls it too. A host test holds the groups and the whole percents.
- **The period change.** Each point of each thread is a part of one animatable vector. A change moves the points with the settle curve over `Motion.long`, and an interrupted change starts from the places on the screen. A thread takes the color of its new group at the start of the change; the color does not change over time, because a resolved color read the wrong appearance in the lab. The light stops during the change. With Reduce Motion the change is a fade.
- **The Other group** opens the Categories report, because Other has no records page of its own in Analytics.
- **Increase Contrast.** A group is a solid band, and the light does not run.
- **The hold and drag** is on the fan only, with the gesture pattern of the category strip: a tap that is exclusive before the hold and drag. A gesture on the whole mark stopped a scroll that started on the mark, and a UI test found it. A press on a label fades the other groups.
- **The ranked list** shows at an accessibility text size and when the largest slope is 1 or more, for example at a large text size that is not an accessibility size.

Checks of the build (2026-11-30): the host tests of the math, 10 tests; the snapshot comparison, 14 of 14 in the profile `xcode27.1-ios27.0`, with hidden amounts at an accessibility text size; the UI tests of the Analytics root, 9 of 9, with a test that reads the spoken value of each group, checks that the whole percents add up to 100, and opens a category, and a test that starts a swipe on the fan and checks that the root scrolls; the lint; the screen text check. AXe reads one button for each group with the label "Housing" and the value "€752.50, 52 %". The evidence of the change `add-analytics-spectrum-hero` (Git history) has the commands and the gaps.

Not built: the caption or the action of an empty period; the ring of a press and hold; the focus of a pointer hover; the action of an empty root; the text zone that fits its labels; the spoken summary of the mark; the mirror of the light vector on the rim in a right-to-left layout (the canvas mirrors); the Flow bands as thread groups; the mark on the category page.

Known behavior of the build:

- **A tap on the fan while a menu is open.** The fan takes a tap on its whole area. A tap there while the period menu or the More menu is open closes the menu and opens the category below the tap. A system button does the same: a tap on the label of a group with the period menu open closed the menu and opened the category on the iOS 27.0 Simulator (2026-11-30). It is the behavior of the platform, so the fan has no code against it. A UI test must not dismiss a menu with a tap on the mark; [testing.md](../testing.md#dismiss-a-menu-with-a-tap-outside) has the rule.
- **The fan is not an accessibility element.** The label of each group is the button, with the name as its label and the amount and the percent as its value. With a menu open, the accessibility tree gives no control of the root.
- **Uncategorized** opens the records with no category.
- **States with no group.** With an incomplete total, a negative category, or an empty period, the mark draws the neutral threads into the prism and nothing after it. With hidden amounts at an accessibility text size it does the same, with the caption, because the equal groups do not fit the rows at that size. The thread line follows the text size only up to the pitch less 0.5 pt, so the neutral threads stay separate lines at each text size; before 2026-11-30 they were one solid block at an accessibility text size.
- **The loop** runs in the shares state only. It does not run with hidden amounts, during a period change, or with Increase Contrast.
- **The highlight band does not show in the app.** No root gives a live tilt to a hero today ([ADR 0019](../adr/0019-design-system.md#veyrandiui-hero-kit), known limits). The lab page shows it with `-lumen-lab-tilt`.

What no check covers: no device ran the mark, so the frame rate, the cost, the haptic, and the motion of the loop are not measured or seen. The snapshot baselines exist in the profile `xcode27.1-ios27.0` only. No test covers the period change, the hold and drag, the tap on a group of the fan (the UI test taps a label), or a right-to-left layout. A UI test starts a swipe on the fan and checks that the root scrolls and that no page opens; no person did it on a device. No image shows an incomplete total, a negative category, or an empty period at an accessibility text size, or the fan with Increase Contrast at a text size above the default. The Russian text of the caption for a negative category has no review. "One hero loop on the root" comes from a read of the source.

What a device trace must show (gates 4, 5, and 7 of the integration record): launch with `-lumen-lab spectrum -lumen-lab-state sample -lumen-lab-dark`, then with `-lumen-lab-light`, and with `-lumen-lab-tilt sweep` for the band. The page shows the production mark with five groups (13, 5, 3, 2, and 1 threads). The trace needs 58 or more displayed frames each second with the loop and with the sweep, and 12.5 % or less of one core for the loop. The same mark is on the Analytics root of the example book (`-native-test-demo`).

## Owner decisions (2026-11-29)

The owner answered each question below on 2026-11-29. The owner asked for pictures of each choice, saw the sheets of [4.7](#47-pictures-for-each-choice-2026-11-29), and took the recommendation of this record for each one. The owner saw frames and two animations from the Simulator, not the mark on a device.

| # | Question | Owner answer |
| --- | --- | --- |
| 1 | The highlight band, which is not visible at 15 % | 15 % on the threads, and a band on the glow layer in dark appearance. Replaced on the same day by the one limit of 25 % for each hero bundle |
| 2 | The prism | Form A: with the prism, as a glass slab |
| 3 | The place of the rows | Form A: the labels beside the fan |
| 4 | The hero figure when a group is in focus | It stays the total of the period |
| 5 | The percent in the label | Whole percents that add up to 100 |
| 6 | The loop | One front of light for each group |
| 7 | A category below one thread | One thread at least |
| 8 | The hidden form | A neutral fan of equal groups |
| 9 | The action | One action: a tap opens the category page; no selection that stays |
| | The thread treatment ([4.2](#42-three-treatments)) | Soft |

Before its removal the throwaway variant showed these answers with no option word. Control renders of it are in `.local-output/lumen-spectrum/final/sheet-final.png` of this worktree: light and dark appearance, a tilt of 0.2 in dark appearance, hidden amounts in the two appearances, and a group in focus. Checks for that code: `xcodebuild … build` for the Simulator succeeded; `swift test --build-system native --filter LumenLabFanMathTests`, 8 tests, exit 0; `mise exec -- ./tools/lint.sh`, exit 0.

These answers are in the rules: the [decision log](decision-log.md) has the decisions; [section 5](spec/05-cash-flow-and-chart-language.md) has the spectrum as the hero mark of Analytics with its glass prism and its hidden form; [section 4](spec/04-modular-dashboard.md) has the whole percents of the labels. Answer 1 was not built: the band of the hero kit at 25 % replaced the band on the glow layer (owner decision 2026-11-29, in the decision log).

## Questions for the owner

These are the questions as the owner got them. The table above has the answers.


1. **The highlight band at 15 % is not visible on this mark.** This is owner decision 18 of section 3.5, and this record keeps it. The plan found the same in its screenshots (finding 4.3.3). On the spectrum a thread at 85 % goes to 98 % or to 72 %, on a line of 1.4 pt. The new drawing removes the cost of the band, not its weakness. The choice: keep 15 % as a response below the level of notice, or permit a stronger band on the glow layer in dark appearance only, where it changes no thread.
2. **The prism.** Form A keeps it as a glass slab. Form C removes it. This record recommends form A.
3. **The place of the rows.** Form A has the rows beside the fan and is steep (0.74). Form B has a shallow fan (0.29) above its rows and is higher. This record recommends form A, and form B if the fan of form A reads as crowded on the device.
4. **The hero figure with a selection.** This record keeps the total in the figure and puts the readout in the row. The prototype replaced the figure with the amount of the group.
5. **The percent in the label.** The percent rules of section 4 give a full view of Analytics two decimals. The label of the hero is a secondary line, so this record uses whole percents that add up to 100. The owner of section 4 must confirm it.
6. **The loop.** One front for each group in each cycle, in place of one light for each thread. In light appearance no front runs on the neutral lead; each front starts at the prism in its group color. In dark appearance a white front also runs on the lead.
7. **The least count of one thread.** A group below 2.1 % gets one thread, so its picture is larger than its share. The other choice is a row with no group. This record recommends the one thread.
8. **The hidden form.** Plan 2.5 shows no fan in hidden mode, and the render of that form is a wedge, five tracks, and an empty area of 160 pt by 220 pt. The other choice is a neutral fan of equal groups (5, 5, 5, 5, and 4 threads) to the tracks: it shows the count of the groups and no share. The hidden Flow chart of section 5 shows its equal tracks in the same way.
9. **One action for a group.** A tap on a group, its head, or its label opens the category page, and the mark has no selection that stays ([4.5](#45-other-improvements-of-the-element)). The picture of plan 2.5 has a selection and a chevron.

## Not verified

This list is for the lab variant of Parts 3 and 4. [Part 5](#part-5-the-production-build-2026-11-29) has the checks of the production build and what no check covers.

- **The cost.** No device measured the variant. On the Simulator the variant with one front for each group is at or below the prototype ([4.6](#46-evidence-of-the-review)); with one light for each thread it was above it ([3.3](#33-the-meter-on-the-simulator)).
- **The motion.** No person saw the loop, the selection, or the scrub in motion on a device. The screenshots show still frames of the loop.
- **The tilt.** The composited band was rendered at one still value. No trace shows that it removes the frame loss of plan 4.2. The device attitude was not used.
- **The gestures.** No tap and no scrub was operated on the Simulator: the selection in the screenshots comes from a launch argument. The haptic was not felt.
- **The states that the variant does not have:** the period change, the incomplete total, the negative category, the ranked list, the pointer, VoiceOver, the ring.
- **The appearances and settings that were not rendered:** Increase Contrast, Reduce Motion, Reduce Transparency, a right-to-left layout, an accessibility text size, a wide pane, and form C in dark appearance.
- **Contrast.** No category color was measured against the light page or the dark page.
- **The owner.** Each owner decision of this record comes from frames and two short animations of the Simulator. The owner did not see the mark on a device, did not operate it, and did not see the tilt response in motion. Each reading claim ("reads as a prism", "reads as one object") is the assessment of this record from still frames.
- **References.** This record ran no new reference research. The plan viewed 12 screens of 10 finance apps and found no thread mark.
- **The audit values** come from the constants of the prototype and from its renders. The prototype was rendered again on the iPhone 17e Simulator for a comparison on one device; it was not measured on a device in this session.

## Sources

- Code at commit `ee5ca4d24`: the files of [Method and limits](#method-and-limits).
- The [Lumen elements plan](lumen-elements-plan.md): Parts 1.3, 2.1, 2.5, 2.7, 3.5, 4.2, 4.3, and 4.4.
- [DESIGN.md](../../DESIGN.md) section 1; sections [4](spec/04-modular-dashboard.md), [5](spec/05-cash-flow-and-chart-language.md), [9](spec/09-visual-system.md), and [10](spec/10-motion-and-feedback.md).
- The renders of the prototype in `.local-output/lumen-lab/` of the worktree of the plan session, viewed on 2026-11-28.
