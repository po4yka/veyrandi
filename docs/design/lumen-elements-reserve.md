# Lumen elements: the reserve (2026-11-28)

Status: a dated design record, not a rule. The reserve is in the app since 2026-11-30: it is the mark of the main budget block of the Planning root, in the form Wedge with the thread edge. [Part 9](#part-9-the-reserve-in-the-app-2026-11-30) has the production build, its differences from the lab form, and the [open points](#97-open-points). [Section 5](spec/05-cash-flow-and-chart-language.md) and [section 10](spec/10-motion-and-feedback.md) own the rules of the mark, the [Lumen foundation](overview-visual-foundation.md) owns its values, and [ADR 0019](../adr/0019-design-system.md#veyrandiui-reserve) and [ADR 0037](../adr/0037-planning.md#veyrandiui-budget-reserve) have the reasons of its code.

Superseded in part (2026-12-21): the mark has ink threads, with no glow, no blur, no mood gradient, and no moving light. Only the part over the limit has a color. See the [decision log](decision-log.md).

Parts 1 to 8 are the history of the lab. They audit the first prototype and record five DEBUG variants with synthetic data. Each lab file, lab page, launch argument, and lab test that they name is removed, and each value in them is a value of that day. One value changed after them: the band of a tilt has no control and no value of the reserve. The hero kit owns it (`LumenHeroBand.limit`, 25 % for each hero bundle), and it does not show on the Planning root, which has no light optics.

The owner answered the questions of this record on 2026-11-29; Parts 1 to 4 are the state before the answers, [Part 5](#part-5-work-after-the-answers-2026-11-29) is the work after them, [Part 6](#part-6-the-thread-edge-2026-11-29) is the change of the edge after the owner looked at the sheets, and [Part 7](#part-7-the-second-round-of-answers-2026-11-29) is the second round of answers. [The Lumen elements plan](lumen-elements-plan.md) owns the shared grammar, the owner decisions, and the first prototype; this record does not change it. [DESIGN.md](../../DESIGN.md) owns each rule that this record quotes.

## Question

The owner looked at the first prototype of the reserve on 2026-11-28 and put it in the group "write a more suitable and more colorful variant". Why does the first prototype not agree with the system, and which form of the reserve agrees with it and keeps the exact reading?

## Method and limits

- Read: `LumenLabReserve.swift`, the reserve types of `LumenLabMath.swift`, `LumenLabKit.swift`, the hero current (`LumenHeroFlow.swift`, `LumenHeroMotion.swift`), the Planning lead as built (`NativeBudgetLeadCard.swift`, `NativeBudgetPacePlot.swift`, `NativeBudgetBar.swift`), the budget rules of section 5, and sections 1.3, 2.3, 3.5, 4.2, 4.3, and 4.4 of the plan.
- Looked at: the device and Simulator screenshots of the first prototype in `.local-output/lumen-lab/` of the plan worktree, and the new Simulator screenshots that [Evidence](#part-3-evidence) lists.
- References: this record uses the reference set of the plan (12 screens of 10 finance apps, section "Method and limits" of the plan). Its finding stands: a budget mark in that set is a donut, a bar, or a line with a dashed pace line. No new reference research was made.
- Each new image is from the iPhone 18 Pro Max Simulator in a Debug build. No variant was seen on a device. The owner did not look at a variant.
- The fixed owner decisions of this element are in [2.5](#25-the-fixed-decisions). Each variant keeps them. Where the audit finds that a decision makes the mark worse, [Owner answers](#owner-answers-2026-11-29) has the point and its answer; this record changed no decision before the answer.

## Summary

1. The first prototype is a burn-down chart with a hatch fill: a rectangle of straight lines in one ink color. It uses none of the properties that make the hero current a mark of this product, although the grammar permits them for a hero thread.
2. Its reading has three defects. The lit area states the past and not the remainder; the even pace line is the least visible in the state in which the person does well; and the overspend of the sample is two dots with a length of zero.
3. Three new variants are in the lab. Glow changes the paint, Strata adds the category colors of the spent part, and Wedge removes each track that the even pace does not keep. Each variant keeps the fixed decisions and the exact reading.
4. This record recommends Wedge. Its outline is the budget, it is the nearest relative of the current, and it states the pace in two places with no line across the light.
5. In a Debug build on the Simulator the loop of each new variant costs the same as the loop of the first prototype, and a tilt costs no more. The Simulator cannot show the frames that the display gets; a device trace is necessary.
6. Six points needed the owner. The owner answered them on 2026-11-29; [Owner answers](#owner-answers-2026-11-29) has the answers, and [Part 5](#part-5-work-after-the-answers-2026-11-29) has the work that they made.

## Part 1. Audit of the first prototype

### 1.1 Why it reads as a striped area chart

The first prototype is a burn-down chart with a hatch fill. Each part of the drawing agrees with that reading, and no part agrees with the hero current.

| Property | The hero current | The first prototype of the reserve |
| --- | --- | --- |
| Outline of the bundle | A free form: the lit threads lift, gather, and end in a point; the other threads sink and fade before the edge | A rectangle of 72 pt, from the first pixel to the last pixel of the width |
| Thread path | A curve; the pitch of the bundle changes along its length | 24 straight parallel lines at a fixed pitch of 3 pt |
| Thread ends | Each thread has its own end; the start fades in | Each thread starts and ends at the same two verticals |
| Color along a thread | A gradient: the income color, two mood colors, a bright end | One flat ink color at 70 % |
| Color of a thread with no light | The color of the category that took the money, then a fade | The same ink at 22 % |
| Emission in dark appearance | A blurred copy of the lit threads | None on the threads; a shadow on each head only |
| The light of the root | The threads have the mood colors of the page | The page has a mood; the mark has no color from it |

The grammar of the plan permits each of these properties for a hero thread: a fade that is data, a glow in dark appearance, a head, and the mood of the root. The first prototype uses none of them. Its only color is the tint on the heads and on the running light. Thus a person sees a filled step area with a diagonal line, which is the default burn-down chart of the category.

### 1.2 The reading

The mark must answer two questions in one look: how much is left, and is the spending on the pace.

1. **The light states the past, not the remainder.** A lit thread is lit from the first day to the day on which it went out, and after today each thread is a track. Thus the lit area is the sum of the remainder over the past days. On the first day, with the whole budget left, 97 % of the mark is tracks. On the last day, with 5 % left, the mark shows its largest lit area (`sheets/edges-light.png`, first row). The remainder itself is only the column of heads at today, at a different place each day.
2. **A track has two meanings.** Above the edge and before today a track is money that went out. After today a track is a day that did not come. The two areas have the same look, so the area after today reads as money that is gone.
3. **The column of heads is a bar.** A head has a diameter of 3.6 pt and the pitch is 3 pt, so the heads touch. The person sees one vertical bar at today, not the ends of 15 threads. In dark appearance each head has its own shadow filter, 24 filters in each frame.
4. **The even pace line crosses the lit block.** In the state "slower than the even pace" the line is inside the lit threads, a 1 pt line at 55 % of the ink on lines at 70 % of the ink. The state in which the person does well is the state in which the pace line is the least visible. The line has the same weight and color as the baseline and as the planned step.
5. **Four different marks have one stroke.** The baseline, the even pace, the planned step, and the today marker are hairlines at one opacity. The planned step and the today marker are also two dash patterns, `[4, 4]` and `[1, 3]`.
6. **The today marker goes across the whole mark** and below it, 111 pt, as a dotted line. It is the tallest mark of the drawing and it states the least.
7. **The label of today is not at today.** The row below the mark shows "Day 18 of 30" in the center of the width. The marker is at 60 % of the width.
8. **The count of 24 has no cue.** At a pitch of 3 pt a person does not count 15 threads. The proportion reads, the count does not. This is a property of each variant with 24 threads in 72 pt. This record leaves it open.

### 1.3 Over the limit

The owner looked at this state. The audit finds that the overspend is almost not drawn.

- The sample is 52.80 EUR over a limit of 1,200 EUR on day 18. `over(spent:)` gives 2 threads. Each thread starts at the end of the day on which the spending passed its part, and it ends at today. The limit was passed today, so each thread has a length of zero. The two round caps are two red dots of 1.4 pt on the today marker (`audit/first-overLimit-dark-device-zoom.png`).
- The dashed line on the baseline after today is not the overspend. It is the planned step: the edge stops at the baseline, so a planned item over the limit is a flat dashed line.
- The length of an overspend thread is the time after the limit was passed. It is not an amount. An overspend of one day and an overspend of ten days have the same count of threads and a different length.
- The rule "over the limit no light runs" stops the loop, and each of the 24 threads is a track. Thus the state with the strongest message has the mark with the least contrast, no motion, and no color except two dots.
- The ink bleed of the owner decision of 2026-10-17 is not built. Nothing grows when the state changes.

### 1.4 Motion

- **The running light in light appearance.** The light is the tint at 80 % on a thread of ink at 70 %. A blue part of 1.4 pt on a line that is almost black has a low contrast, so the loop reads as a faint dash (finding 4.4.1 of the plan). The current does not have this problem: its threads have a color at a medium strength, and its light is the same color at a larger weight.
- **The speed is not a reading.** The speed goes from half of the base speed to twice the base speed, so one light takes from 3 to 17 seconds for the width. A person cannot read a pace from one speed with no second speed next to it. The speed is a mood, and the pace needs its static cue.
- **The direction is correct.** A light that goes from the first day to today agrees with the loop rule: it shows the direction of the time of the data.
- **The highlight band.** The band changes the opacity of a lit thread from 70 % to 60 % in light appearance. On a line of 1.4 pt this change is not visible, as section 4.3 of the plan records. The band also draws the whole mark again for each change of the tilt, which loses one third of the frames (section 4.2).
- **Each frame draws the whole mark.** The threads, the guides, the heads, and their shadows are static, and the loop draws them 30 times each second with the light.
- **Reduce Motion.** The static form is the same drawing with no light. It is correct.

### 1.5 States

| State | Finding |
| --- | --- |
| No budget | 24 tracks, with a figure of 0,00 EUR. The zero is not a fact: no budget is not a budget of zero. The action that sets a budget is not there |
| Hidden amounts | 24 tracks and the masked figure. Correct. The mood is neutral |
| Incomplete | Not built |
| The first day | Almost no light; see 1.2, point 1 |
| The last day | Not built as a state. The even pace line ends at the foot of the last day, so the heads and the end of the line are at one point |
| A period of a few days | Not built as a state. A day is 70 pt wide at five days, so a step is a wide block |
| A planned item | A dashed step. Over the limit it is a flat line on the baseline |
| Light and dark appearance | The lit block is a dark block in light appearance and a pale block in dark appearance. The mood of the page does not reach the mark |
| Increase Contrast | The threads are 2 pt at a pitch of 3 pt. The lit block is almost a solid fill |
| Accessibility text size | The thread weight follows the text size and the pitch does not, so the threads join in one block. At the size `accessibility-extra-large` the lit part is a solid fill (`sheets/textsize-light.png`) |
| Scrub | The gesture maps the whole width to the days to date. A finger at today selects day 10 of 18. The readout shows the remainder of the day and its date; it does not show the spending of the day |
| VoiceOver | The mark is hidden and it has no spoken equivalent |

### 1.6 What is correct and stays

- The 24 threads as the limit, the axis of days, and the exact step edge.
- The count of lit threads from the remaining part of the limit, with one lit thread at least while money is left.
- The three moods of the page by the pace, and the stop conditions of the loop.
- The test of the band limit and of the order of a lit thread and a track.

## Part 2. The variants

The lab page `-lumen-lab reserve` has a native picker with four entries: the first prototype and three new variants. The argument `-lumen-lab-variant` takes `prototype`, `glow`, `strata`, or `wedge`. The state picker stays, and it has four new states: `firstDay`, `lastDay`, `fewDays`, and `incomplete`.

The three variants are a chain. Each variant adds one named axis to the variant before it, so a difference between two neighbors has one cause.

| Variant | Axis that it adds | What changes |
| --- | --- | --- |
| Glow | The paint | The lit threads take the colors of the pace state. The geometry is the block of the first prototype |
| Strata | What the color states | A spent thread keeps the color of the category that took its part |
| Wedge | The tracks | A track stays only while the even pace keeps it, so the bundle narrows to the last day |

### 2.1 What each new variant has

These parts answer the audit and are the same in the three variants.

- **A day owns its slot.** The slot of a day shows the level after the spending of that day, and today is the end of the slot of today. Thus the spending of today has the width of one day, and an overspend that starts today is visible. In the first prototype the spending of a day came at the end of its slot, which gave the zero length of 1.3.
- **A lit thread has the color of the state.** Its gradient goes from a quiet start on the first day to the bright end at today, as a thread of the current does. The colors are the arc colors of the mood of the Planning root: the surplus colors below the even pace and the tint above it. The side of the front against the even pace is the cue with no color.
- **Dark appearance emits, light appearance does not.** In dark appearance a blurred copy of the lit threads glows, with its strength toward today. In light appearance the threads are flat color.
- **The front has beads.** Each lit thread ends at today with a dot that is smaller than the pitch, so the dots do not join. In dark appearance the column has one glow, not one filter for each head.
- **The even pace starts at the front.** A strong stub of 14 pt starts at today, at the level that the even pace leaves at today. The person compares two things at one place: the top of the beads and the stub. The part of the line before today is not drawn, because it crossed the lit block.
- **Today is a small tick above the bundle**, and the label of today is below the mark at the place of today.
- **One scale above and below the baseline.** The step edge continues below the baseline at the same scale, in the overspend color. The threads below it stay inside the exact edge, with one thread at least. The baseline has the overspend color from the day on which the limit was passed. Each overspend thread ends in a bead.
- **The ink bleed.** The area below the baseline is one layer with the ink bleed of section 10. It grows one time when the state changes from within the limit to over the limit. Reduce Motion shows the final state at once.
- **The running light** uses the drawing of the first prototype with new colors. Dark appearance: white on a colored thread, as on the current. Light appearance: a deeper tone of the color of the thread at a larger weight, which is a pulse of pigment and not an emission.
- **Layers.** The static drawing is one layer that draws when the data changes. The loop draws only the lights. The highlight band is a gradient with the lit threads as its mask, so a tilt moves a gradient and draws no thread again. The band covers 15 % at most.
- **The height follows the text size.** The pitch grows with the thread weight, and the weight stops at 2.6 pt.
- **The scrub** maps a finger to the day below it. The readout shows the remainder, the date, the spending of the day, and in Strata and Wedge the largest category of the day. A dot on the edge marks the day, and the part after it goes to 30 % (45 % with Increase Contrast).
- **States.** No budget: the tracks, a sentence, and the action; no figure. Incomplete: the tracks, a dashed edge, and the sentence of the product. Hidden: the tracks only.
- **A spoken equivalent.** The mark is one adjustable element. Its value states the lit parts of 24, the day, and the parts above or below the even pace. Each step moves one day.

### 2.2 Glow

The axis is the paint. The geometry is the geometry of the first prototype: 24 tracks across the period, and the even pace as a line from the front to the foot of the last day. This variant shows how far color, emission, and the new front go with no change of the form.

### 2.3 Strata

The axis is what the color states. Each thread is one 24th of the limit. A thread that went out takes the color of the category with the largest amount inside its 24th, in the order of the spending. From the day on which it went out to today the thread has that color: strong at the day, then at a rest level of 40 %. After today it is a track. The area above the edge thus shows what took each part of the budget, in the order of time, as the threads that go out of the current show the categories of the spending.

The color of a category has no cue with no color on the mark. The scrub readout names the largest category of a day, and the envelope rows below the lead state each category with its name.

### 2.4 Wedge

The axis is the tracks. In Glow and Strata a thread is always there, as light or as a track, so the outline is a rectangle. In Wedge a thread is there for one of two reasons only: it has light, or the even pace still keeps it. A track goes from the day on which the thread went out to the day on which the even pace takes that part. A category color has no track to rest on, so it fades to nothing over 36 pt.

The result has three readings:

- **The outline is the budget.** The bundle is whole on the first day and it ends in a point on the last day.
- **Light above the wedge is money ahead of the pace.** When the spending is slower than the even pace, the lit front stands above the dim wedge that goes on after today.
- **A dim band above the light is money behind the pace.** When the spending is faster, the tracks between the edge and the even pace show the part that the even pace would still have.

After today the drawing is the even pace only. It is the same line that the plan accepted as a hairline; nothing extrapolates the spending.

### 2.5 The fixed decisions

| Decision | In each new variant |
| --- | --- |
| 24 threads are the limit | Kept. 24 threads start on the first day |
| A thread has its light until the day on which the spending reached its part | Kept. The light stops at the start of the slot of that day |
| The count of lit threads is the remaining part of the limit; the edge is the exact cumulative spending | Kept. The shared `lit(spent:)` gives the count; the edge is a hairline on one linear scale |
| The reserve replaces the pace chart and the 14 pt bar | Kept. The front against the even pace stub states what the bar and the chart state |
| Nothing extrapolates after today; a planned item is a dashed step | Kept. After today the mark has tracks, the even pace, and the dashed step |
| Spending over the limit hangs below the baseline in the overspend color and grows one time with an irregular edge | Kept, and built with the ink bleed of section 10 |
| A loop in which only the light moves, with its speed from the pace | Kept. The speed function is the shared one |
| The tilt changes a thread by 15 % at most; a lit thread stays stronger than a track | Kept. The band is an overlay of 15 % at most on the lit threads only. A test holds the limit and the order |
| Three moods of the Planning root by the pace | Kept. The lit threads also take the colors of the mood |
| Each color cue has a cue with no color | Kept for the pace (the side of the front) and for the overspend (the side of the baseline). The category color of Strata and Wedge has its cue in the readout and in the rows, not on the mark |

## Part 3. Evidence

Each file is local only, in `.local-output/reserve/` of the worktree `lumen-reserve-variant-2ed36c`. Device: the iPhone 18 Pro Max Simulator, iOS 27, a Debug build of this branch, 2026-11-28.

### 3.1 Images

| File | Shows |
| --- | --- |
| `sheets/state-<state>-<look>.png` | One state in the four entries of the picker, from left to right: the first prototype, Glow, Strata, Wedge. States: `under`, `overPace`, `overLimit`, `empty`, `hidden`; looks: `light`, `dark` |
| `sheets/variant-<variant>-<look>.png` | One variant in the five states |
| `sheets/edges-<look>.png` | Rows: the first prototype, Strata, Wedge. Columns: the first day, the last day, a period of five days, incomplete |
| `sheets/access-<look>.png` | Row 1, Increase Contrast: the first prototype and Wedge, each below the pace and over the limit. Row 2: a fixed tilt of -0.4 and the loop stopped, each for the first prototype and for Wedge |
| `sheets/band-compare.png` | Wedge with the band and with no band, dark and light |
| `sheets/loop-<variant>-<look>.png`, `loop/` | Six frames of the loop of the first prototype and of Wedge, 24 frames in total |
| `sheets/textsize-light.png` | The first prototype and Wedge at the text size `accessibility-extra-large` |
| `sheets/ink-bleed-frames.png`, `operate/flip.mp4` | The change from below the pace to over the limit, operated with AXe |
| `operate/wedge-scrub-day10-dark.png` | A tap on day 10 with AXe: the readout, the dot on the edge, and the part after the day at 30 % |
| `audit/first-overLimit-dark-device-zoom.png` | The two dots of the first prototype, from the device screenshot of the plan |
| `sheets/carry-<look>.png`, `sheets/wedge-against-carry-<look>.png` | Carry in eight states; Wedge (left) against Carry (right) below the pace, above the pace, and on the first day |
| `sheets/overspend-light-<look>.png`, `sheets/band-strength-<look>.png` | Eight frames of the light on the overspend; the band at no strength, 15 %, 25 %, and 40 % |
| `shots/` | The 104 full screenshots |

### 3.2 What the images show

- **The three new variants read as relatives of the current in dark appearance.** The lit threads have the blue to green arc with a bright end and a glow, and the lights run on them in white. The first prototype next to them is a pale block.
- **Light appearance holds.** The threads are flat color with no glow. The running light is a darker pulse on a colored thread and is visible in each frame of `sheets/loop-wedge-light.png`. In the first prototype the light is a faint mark on a dark line.
- **The three moods separate at one look.** Below the pace the threads are blue to green. Above the pace they are the tint, which is almost white in dark appearance and a dark slate in light appearance with the default palette. Over the limit the threads that were lit are orange, and red hangs below the baseline.
- **Over the limit is visible.** The area of today is one thread high and one day wide, with a red baseline, a bead, and a glow in dark appearance. It is small because 52.80 EUR is 4 % of the limit, and the scale is the scale of the bundle. The planned step hangs below the baseline as a dashed line.
- **Strata is the most colorful and the least calm.** With a large spent part, the area above the edge is many thin lines of four colors (`sheets/state-overLimit-dark.png`, third image). It reads as a second hatch.
- **Wedge has the clearest outline.** The dim wedge after today is short and quiet. On the first day it shows the whole budget in front of the person, which no other variant shows. Behind the pace, the wedge stands above the lit front by the missing threads.
- **The even pace stub is small.** It is 14 pt long. It is clear in Glow and Strata, where the line goes on from it. In Wedge it lies on the top track and needs a look.
- **The first day stays weak in each variant.** The light of one day is 13 pt wide. This comes from a fixed decision; the Carry variant of Part 5 is the answer to it.
- **Increase Contrast.** Heavier threads, no glow, and the colors stay. At 2.2 pt on a pitch of 3 pt the lit part is dense; the pitch does not grow with the contrast setting.
- **The band is still faint.** With a fixed tilt the band is hard to find in the dark screenshot and it is not visible in the light screenshot (`sheets/band-compare.png`). The limit of 15 % sets this, not the drawing.
- **The scrub is correct.** The tap on day 10 gave "Left on 10 Sep", 999,00 EUR, and "spent 0,00 EUR", which agree with the sample.
- **The ink bleed ran below the state menu.** The red area changed over four frames while the menu closed, so the growth is not clear in the frames. An overspend of one day is 12 pt wide, so the growth is short.

### 3.3 Cost

The in-app meter gives the CPU time of the process as a share of one core and the late frames of the main thread. The values are relative: a Simulator, a Debug build, and four other sessions that built on the same Mac at the same time. Each run is 12 seconds, in dark appearance, in the state below the pace. `measure/pass-<n>/` has the files and `measure-table.txt` has the table.

| Case | Runs | CPU share of one core, each run | Median | Late frames of the main thread, each run |
| --- | --- | --- | --- | --- |
| The light only | 3 | 8.6, 5.6, 8.9 | 8.6 | 2, 0, 3 |
| Wedge with the loops stopped | 2 | 1.8, 5.6 | 3.7 | 3, 0 |
| First prototype, loop | 5 | 9.3, 21.6, 12.5, 12.1, 13.3 | 12.5 | 0, 1, 0, 1, 1 |
| Glow, loop | 5 | 9.6, 20.2, 10.9, 12.4, 11.4 | 11.4 | 1, 0, 0, 0, 1 |
| Strata, loop | 5 | 12.8, 12.5, 12.2, 12.4, 12.4 | 12.4 | 6, 1, 1, 2, 1 |
| Wedge, loop | 5 | 12.7, 11.7, 11.7, 13.2, 12.6 | 12.6 | 4, 10, 0, 0, 0 |
| First prototype, loop and a tilt that changes 60 times each second | 5 | 46.1, 50.2, 21.1, 19.8, 19.3 | 21.1 | 110, 123, 18, 3, 4 |
| Wedge, loop and the same tilt | 5 | 17.3, 21.1, 18.7, 18.5, 18.6 | 18.6 | 6, 1, 11, 6, 4 |
| Glow, loop and the same tilt | 2 | 34.9, 15.9 | 25.4 | 3, 0 |
| Strata, loop and the same tilt | 2 | 17.8, 17.8 | 17.8 | 1, 3 |

What the values state:

- **The loop of each new variant costs the same as the loop of the first prototype.** The medians are 11.4 to 12.6 against 12.5, and the light alone is 8.6. The new variants draw more static paint, but they draw it one time; the loop draws only the lights. The limit of the task holds: no variant costs more than the prototype that it replaces.
- **The cost of a hero loop on the Simulator is mostly not the threads.** The difference between the light alone and a loop is about 4 points. A cheaper thread drawing thus gives a small part only.
- **With a tilt, the new variants did not go above 21 % in the 7 runs of Wedge and Strata; the first prototype went to 50 % with 123 late frames in 2 of 5 runs.** The medians are near, 18.6 against 21.1, so these runs do not prove a saving. One run of Glow gave 34.9 %; Glow has the same band code as Wedge, so this run is noise or a cause that this record did not find.
- **By its structure a tilt draws no thread again.** The static layer has no tilt input, and the band is a gradient with a mask that is an equatable view. The plan measured the loss on a device as frames that the display did not get, which this meter cannot see. Only a device trace can confirm the gain.

### 3.4 Checks

| Check | Result |
| --- | --- |
| `mise exec -- ./tools/lint.sh` | Exit 0 (`lint-3.log`) |
| `xcodebuild -project Veyrandi.xcodeproj -scheme Veyrandi -destination "platform=iOS Simulator,id=3D8A8EE9-433B-44DD-90FD-D563089354B7" -derivedDataPath .local-output/dd build` | Build succeeded, exit 0 (`sim-build.log`) |
| `swift test --build-system native --filter "LumenLabReserveTests|LumenLabMathTests"` | 17 tests in 2 suites passed, exit 0 (`host-test-2.log`): the 8 shared tests and 9 new tests |
| Static review of the patch by a second reader | No compile defect found. Two points corrected: the band stops during a scrub, and one test had no force |

The first run of the host test compiled each target and then failed at the link step with "No space left on device", because the disk of the Mac was full (`host-test-1.log`). The second run is the result in the table.

## Part 4. Recommendation

Take **Wedge** to the owner as the form of the reserve, with Glow as the fallback if the owner keeps the 24 tracks after today.

- Wedge is the only variant with an outline of its own. Glow and Strata improve the paint of a rectangle; a person still sees a block with a step edge. The audit names the outline as the first cause of "a striped area chart".
- It states the pace in two places with no line across the light: the front against the wedge at today, and the dim band between the edge and the even pace on the days behind the pace.
- It is the only variant with a clear first day and a clear state with no budget: the wedge is the form of a budget with no light.
- It has the category colors as short traces at the edge, where the spending is recent. Strata keeps them across the whole area, which is more information and less calm.
- Its cost is the cost of the others.

The work that this record proposes after a decision of the owner:

1. The owner looks at the four entries on the device, in the two appearances, with the loop and with a tilt.
2. A device trace of Wedge with the tilt, against the values of section 4.2 of the plan.
3. The production mark reads `NativeBudgetPace`: the planned-aware even pace line gives the ends of the tracks, so the wedge has a step at each planned payment.
4. The motion of a change of the data (a save, a Cover) is not designed. The current settles its lit count with `Motion.settle`; the reserve needs the same answer.

## Owner answers (2026-11-29)

The first version of this record had six questions and two points to confirm. The owner answered each of them in the session of this record, from text options and from the three contact sheets of [3.1](#31-images). The owner saw no variant on a device. An answer in bold made new lab work; [Part 5](#part-5-work-after-the-answers-2026-11-29) has its result.

| # | Question | Owner answer | Effect |
| --- | --- | --- | --- |
| 1 | After today: 24 tracks to the last day, or only the tracks that the even pace keeps | The wedge | Wedge is the accepted form of the tracks. The text "after today the bundle is tracks" of the plan changes to "after today a track stays while the even pace keeps it" |
| 2 | The light states the past. Does a lit thread go on after today in a quiet form | **Build it and compare** | The Carry variant |
| 3 | Over the limit no light runs. Does a light run on the overspend threads | **A light runs** | The rule "over the limit no light runs" of the plan goes. Each new variant has the light |
| 4 | The scale of the area below the baseline | The exact scale | One thread is one 24th of the limit above and below the baseline |
| 5 | The highlight band at 15 % | **Select the value on the device** | The lab has a control from 15 % to 40 %. The owner decision of 15 % stays until the owner selects a value |
| 6 | The color of the threads in the state "faster than the even pace" | Neutral threads | The lit threads take the tint. Color below the pace, no hue above it, orange over the limit |
| 7 | A day owns its slot | Confirmed | The level in the slot of a day is the level after the spending of that day |
| 8 | The count below the baseline rounds to the nearest thread, with one at least | Confirmed | The threads stay inside the exact edge |

## Part 5. Work after the answers (2026-11-29)

Three answers made lab work. Each part is on the lab page; the first prototype did not change.

### 5.1 Carry: the light after today

The picker has a fifth entry, `-lumen-lab-variant carry`. Its axis is the light after today. Carry is Wedge with one change: a thread that is lit today goes on after today while the even pace keeps it, in a quiet form. The quiet form is the color of the front at 45 % (80 % with Increase Contrast), with no glow, no bead at its end, and no running light. [Part 8](#part-8-carry-against-wedge-on-the-device-2026-11-29) changes this value. A thread that the even pace does not keep stops at today, as in Wedge.

Thus the light after today is the part of the remainder that the even pace gives to the days that come, and a dim track after today is money that the even pace expects and the person does not have.

- **The first day reads.** The whole wedge is quiet light, so the mark states "the budget is in front of you" (`sheets/wedge-against-carry-<look>.png`, third row). In Wedge the same area is gray tracks.
- **Below the pace** the wedge after today is quiet green in place of gray. The lit threads above the even pace stop at today.
- **Above the pace** the quiet light has the tint, which has no hue, so it is near the look of a track. The tracks above the lit front stay dim; they are the shortfall.
- **Over the limit, hidden, incomplete, and no budget** are the same as Wedge, because no thread is lit.

Carry draws light after today, where the decision "nothing extrapolates after today" permits tracks, the even pace, and the planned step. It adds no forecast of the spending: the quiet light follows the even pace line and not a trend. The owner asked for it as a comparison; the owner decides after a look at Wedge and Carry on the device.

### 5.2 The light on the overspend

Over the limit, a light now runs on each thread below the baseline, from the day on which the limit was passed to today, with the speed of the pace. It is white on the red thread in dark appearance and a deeper red in light appearance. A light on a short thread has a length of 10 pt at least, or the length of the thread, so an overspend of one day shows it (`sheets/overspend-light-<look>.png`, eight frames). The state over the limit is thus a loop as the other states are, and Reduce Motion stops it.

### 5.3 The strength of the highlight band

The card of the variant picker has a control for the strength of the band, from 15 % to 40 %, and the argument `-lumen-lab-band-limit` sets it at launch. A test holds the order for each value of that range: a lit thread stays stronger than a track. `sheets/band-strength-<look>.png` shows no band, 15 %, 25 %, and 40 % with a fixed tilt. At 25 % the band is visible in light appearance and faint in dark appearance; at 40 % it is clear in the two appearances. The value of 15 % of the owner decision of 2026-11-28 stays in force until the owner selects a value on the device.

### 5.4 Checks and cost

| Check | Result |
| --- | --- |
| `mise exec -- ./tools/lint.sh` | Exit 0 (`lint-4.log`) |
| `swift test --build-system native --filter "LumenLabReserveTests|LumenLabMathTests"` | 19 tests in 2 suites passed, exit 0 (`host-test-3.log`): the 8 shared tests and 11 tests of this record |
| `xcodebuild` for the same Simulator | Build succeeded, exit 0 (`sim-build.log`, the second build) |

Cost, with the same meter and the same limits as [3.3](#33-cost). The Mac was busy: 6 of the 15 runs wrote no result, and each value is higher than on 2026-11-28 (`measure-2-table.txt`).

| Case | CPU share of one core, each run |
| --- | --- |
| First prototype, over the limit | 19.1, 18.5, 12.3 |
| Wedge, over the limit, with the light on the overspend | 21.1, 19.2 |
| Wedge, below the pace | 11.0, 20.5 |
| Carry, below the pace | 14.0, 16.5 |

The values are in one range and do not separate the cases. The static paint of Carry draws one time. The state over the limit now has a loop, which the first prototype also ran with no light to draw.

## Part 6. The thread edge (2026-11-29)

After the answers the owner looked at the contact sheets of the variants and said two things: the mark is hard to read and has too much in it because of its many vertical lines, and the steps are too straight and do not agree with the direction of the threads. This part records the change. The lab has a second picker, Thread edge or Step edge, and the argument `-lumen-lab-edge steps` gives the edge of Parts 2 to 5. The thread edge is the default of each new variant.

### 6.1 What caused the two defects

- **The vertical lines.** The step edge was a hairline with one riser for each day with spending, 13 risers in the sample, and one more at the left end. The front had a column of beads. Today had a tick, and the even pace had a stub. Each of them is a line across the threads.
- **The straight steps.** Each thread that the spending of one day took stopped at the same vertical, so the ends of the threads made a stair. A stair is the form of a bar chart; a thread mark ends each thread at its own place, as the current does.

### 6.2 The change

- **Each thread stops at its own place.** The spending of a day now goes across the slot of that day. The edge is a smooth curve that goes through the exact total at the end of each day and never goes back (a monotone cubic through the day totals). A thread stops where that curve passes its part of the limit, so the threads stop one after the other along a slope. A day with no spending is a flat part.
- **No contour.** The hairline of the edge is gone. The ends of the threads are the edge.
- **A soft end.** Each spent thread ends in a short trace that lifts from the bundle by 1.2 of the pitch and fades: 36 pt in the color of its category in Wedge and Carry, 18 pt in its own color in Glow. Strata keeps its trace straight, because it goes on to today. **Owner decision (2026-11-29):** the lift stays. The owner saw it in the contact sheets and selected it against a straight fade.
- **No beads, no tick, and no stub in Wedge and Carry.** The front is the bright ends of the lit threads with their glow. The label below the mark states today. The wedge states the even pace. Glow and Strata keep the even pace line with its stub, because they have no wedge.
- **Below the baseline** an overspend thread starts where the curve passes the limit, inside the day. The red hairline and the beads are gone; the red baseline and the light stay.
- **Incomplete** shows the curve itself as one dashed line. It is the only state with a drawn edge.
- **The scrub** puts its dot on the curve at the end of the selected day, where the curve is exact.

### 6.3 What the change costs in the reading

- **The edge is exact at the end of each day, and it is a model inside a day.** The app does not know the time of a record inside a day, so the curve inside a slot is not data. The stair had the same limit in a different form: it put the whole spending of a day at one moment.
- **The exact level is no longer drawn.** The step hairline showed the level to a part of a thread. The thread ends show it to one thread, one 24th of the limit. The figure and the scrub readout state the exact amounts.
- **"A day owns its slot" has a new form.** The owner confirmed that the level in the slot of a day is the level after the spending of that day. With the thread edge the level reaches that value at the end of the slot. The count of lit threads at today and each day total are the same in the two forms.
- **An overspend that starts today is shorter**, because it starts inside the day and not at its start. In the sample it is about 10 pt wide in place of 13 pt.

The task of this session asked for an edge that is the exact cumulative spending. The thread edge keeps that at each day end and not as a drawn line. This is a change that the owner asked for with the words above; the Step edge stays in the lab for the comparison.

### 6.4 Evidence and checks

| File | Shows |
| --- | --- |
| `sheets/steps-against-flow-<look>.png` | Wedge with the step edge (left) and with the thread edge (right), below the pace, above the pace, and over the limit |
| `sheets/flow-variants-<look>.png` | The thread edge in Glow, Strata, Wedge, and Carry, in the same three states |
| `sheets/flow-wedge-states-<look>.png` | Wedge with the thread edge on the first day, the last day, in a period of five days, incomplete, and hidden |
| `zoom/flow-wedge-<state>-dark.png` | The thread ends at the full size of the screenshot |

| Check | Result |
| --- | --- |
| `mise exec -- ./tools/lint.sh` | Exit 0 (`lint-7.log`) |
| `swift test --build-system native --filter "LumenLabReserveTests|LumenLabMathTests"` | 21 tests in 2 suites passed, exit 0 (`host-test-5.log`). The first run of the new tests failed for two threads: a day total that is equal to the part of a thread stopped the thread one day early. The rule now needs more than the part, as the count of lit threads does |
| `xcodebuild` for the same Simulator | Build succeeded, exit 0 (`sim-build.log`, the last build) |

The first screenshot run of this part is not evidence: a different session installed its build on the same Simulator during the run, and the images showed that build. The run was made again, and a comparison of the installed binary with the binary of this branch confirmed the app after the run.

The cost was not measured again. The change is in the static layer, which draws one time; the loop draws the same lights.

## Part 7. The second round of answers (2026-11-29)

The owner saw the thread edge in the contact sheets of Part 6 and answered eight more points from text options. No answer came from a device.

| # | Point | Owner answer | Effect |
| --- | --- | --- | --- |
| 1 | Wedge or Carry | The owner decides on the device | The two variants stay in the lab |
| 2 | The thread edge has no drawn exact level | **Add a thin curve** | A hairline at the exact level goes through the ends of the threads |
| 3 | The planned payment is a dashed step with a vertical part | **A smooth dashed line** | The level goes down across the slot of the planned day on a curve |
| 4 | The strength of the highlight band | **25 %** | The default of the reserve is 25 %. The control from 15 % to 40 % stays |
| 5 | 24 threads at a pitch of 3 pt cannot be counted | **A pitch of 4 pt** | The bundle is 96 pt high at the default text size |
| 6 | The empty area below the baseline | **It closes** | The mark has room below the baseline only for an overspend or for a planned payment that goes over the limit |
| 7 | Which variants stay in the lab | Each of them, until the owner sees the device | No variant and no edge was removed |
| 8 | The next step | Build for the iPhone | [7.2](#72-the-device) |

### 7.1 What changed in the lab

- **The exact curve.** The thread edge now has one hairline at 55 % of the ink (2 pt with Increase Contrast). It is the same monotone curve that sets the thread ends, so it goes through the end of each thread at the level of that thread, and it is exact at the end of each day. It has no vertical part. Below the baseline it goes on in the overspend color. In the incomplete state it is dashed and stronger, as before. This returns the drawn exact level that [6.3](#63-what-the-change-costs-in-the-reading) lost.
- **The planned payment.** The dashed line stays level from today to the start of the planned day, goes down across the slot of that day on an S curve, and stays level to the end of the period. The decision "a known planned item is a dashed step" keeps its meaning; the step has no corner. With the Step edge the corner stays.
- **The band at 25 %.** The owner decision of 2026-11-28 was 15 % for each hero bundle. The owner selected 25 % from the screenshots of the reserve. This record applied it to the reserve only. On the same day the owner made 25 % the limit of each hero bundle, and the value is `LumenHeroBand.limit` of the hero kit now.
- **The pitch.** 4 pt at the default text size, with the thread weight of 1.4 pt as before; the pitch follows the text size to 6 pt at most. The first prototype keeps 3 pt.
- **The area below the baseline.** The height of the mark is the bundle and its two margins. An overspend adds one row for each thread below the baseline and one more; a planned payment that goes over the limit adds the rows that its line needs. The height changes with `Motion.settle`, and at once with Reduce Motion.

### 7.2 The device

The Debug build of this branch is on the check device, the iPhone 17 Pro Max of the owner, by the request of the owner. `xcodebuild` for the device succeeded (`device-build.log`, exit 0), `devicectl device install app` installed it, and the lab opened with the reserve page, the Wedge variant, the thread edge, the band at 25 %, and the tilt from the device attitude. One screenshot, `device/wedge-under.png`, shows the page in light appearance. The build replaced the build of a different session on that device.

To open the page again:

```sh
xcrun devicectl device process launch --device <device-udid> --terminate-existing dev.po4yka.veyrandi -- -lumen-lab reserve -lumen-lab-variant wedge -lumen-lab-tilt device
```

Nothing was measured on the device, and no trace was recorded. The owner looks at Wedge against Carry, the two edges, and the band strength there.

### 7.3 Evidence and checks

| File | Shows |
| --- | --- |
| `sheets/round4-<look>.png` | Wedge and Carry with each change of this part: below the pace, above the pace, over the limit, and the first day |
| `zoom/r4-wedge-overPace-dark.png`, `zoom/r4-wedge-under-light.png` | The exact curve through the thread ends and the smooth planned line, at the full size of the screenshot |

| Check | Result |
| --- | --- |
| `mise exec -- ./tools/lint.sh` | Exit 0 (`lint-8.log`) |
| `swift test --build-system native --filter "LumenLabReserveTests|LumenLabMathTests"` | 21 tests in 2 suites passed, exit 0 (`host-test-6.log`) |
| `xcodebuild` for the Simulator | Build succeeded, exit 0. The installed binary was the binary of this branch after the screenshot run |

## Part 8. Carry against Wedge on the device (2026-11-29)

The owner looked at Wedge and Carry on the iPhone and saw no difference that a person can tell. The quiet light of Carry was the color of the front at 45 %, and next to it a track of Wedge is the ink at 22 %. In light appearance the two have almost the same strength, so the comparison could not answer its question.

Carry changed in two points:

- **The light after today is stronger.** It is the color of the front at 72 % (90 % with Increase Contrast). It still has no glow, no running light, and no bright end.
- **Today is a gap.** A lit thread stops at today, and its part after today starts 4 pt later. The gap is the cue for today with no color, because the two parts now have a near strength.

`sheets/round5-wedge-against-carry-<look>.png` shows Wedge (left) and the new Carry (right) below the pace, above the pace, and on the first day, from the Simulator. The difference is clear in the two appearances, also above the pace, where the light has no hue.

The check device had two sessions on it. A session on the branch `main` installed its build at 13:08, and that build has no lab, so the reserve page did not open. The device screenshots of this record are `device/wedge-under.png` and `device/installed.png` only.

### 8.1 Owner decision: Wedge

The owner looked at the new Carry and at Wedge on the iPhone on 2026-11-29 and selected **Wedge**. After today the mark shows only the tracks that the even pace keeps, with no light. The decision "nothing extrapolates after today" stays as it is. Carry stays in the lab as the rejected comparison; no production work uses it.

The form of the reserve after the answers of this record:

- Wedge, with the thread edge and its thin exact curve.
- A pitch of 4 pt, a smooth dashed line for a planned payment, and room below the baseline only when something is there.
- Neutral threads above the even pace, the exact scale below the baseline, and a running light on the overspend.
- A highlight band of 25 %.

The weak first day stays: on the first days the mark is mostly the dim wedge. The owner accepted this with the choice of Wedge.

## Part 9. The reserve in the app (2026-11-30)

The reserve is the mark of the main budget block of Planning. The change `add-planning-reserve-hero` has the contract, and [section 5](spec/05-cash-flow-and-chart-language.md) and [section 10](spec/10-motion-and-feedback.md) have the rule text. The lab page `reserve`, its five variants, its launch arguments, and its tests are removed; Parts 1 to 8 are the record of that lab work. The lab page "Four loops on one page" shows the production mark with synthetic numbers.

### 9.1 What is in the app

| Part | Where |
| --- | --- |
| The math: 24 threads, the thread edge, the track ends from the even pace line, the settle of a data change | `LumenReserve` and `LumenReserveFlow` in `LumenReserveMath.swift`, with no platform and no DEBUG condition |
| The drawing on the hero kit | `LumenReserveScene.swift`, `LumenReserveMark.swift` |
| The adapter from `NativeBudgetPace`, the day selection, the date axis, the spoken value | `NativeBudgetReserve.swift` |
| The block | `NativeBudgetLeadCard.swift`: header, figure, sentence, reserve, even pace line |
| The mood of the root | `PlanningRoot` gives `LumenHeroMood(pace:).lumen` to the `mood` argument of `rootChrome(for:)`, as the Capital root does |

The form is the one that the owner selected: the wedge, the thread edge with the thin exact curve, the lift of the thread ends, a pitch of 4 pt, the exact scale below the baseline, a light on the overspend, and neutral threads above the even pace. The band is the kit band at 25 %.

### 9.2 Differences from the lab form

- **A spent thread has no category color.** `NativeBudgetPace` has the spending of each day as one amount. The trace of a spent thread has the color of the bundle at that place. The lift and the fade stay.
- **No dashed line for a planned payment.** The pace has no list of planned items. The even pace line knows them, so a planned payment takes its threads of the wedge inside its own day.
- **The tracks are stronger.** The kit gives a thread with no light 40 % of the ink (70 % with Increase Contrast). The lab had 22 %. In light appearance the wedge is now near the strength of the lit threads.
- **The light on a short overspend thread.** The kit run has a tail of 22 % of its track, and it draws nothing on a part shorter than 3 pt. The reserve gives each overspend thread the track of the whole lit width, so a short thread shows a light for a part of each turn only.
- **The selection.** A tap selects a day and a second tap clears it; a press of 0.25 s and a drag scrubs. This is the gesture of the Upcoming runway, because the mark is in a list. The lab had a plain drag.
- **No incomplete state and no empty state in the mark.** Planning shows the main budget block only when the pace is ready and today is in the period; its other states have their own text.
- **The block is in the Budgets section of the list, on its veil.** The Overview hero is on the open page. This record did not move the block.

### 9.3 Where the kit did not fit

1. A root cannot reach `LumenRootBackdrop(mood:hero:)`: `RootChrome` owns the backdrop. The Planning root and the Capital root give the mood of their hero with the `mood` argument of `rootChrome(for:)`, so no root calls that initializer.
2. `LumenThreadPaint.dim` has one value for each thread with no light. The reserve needs a quieter track than a thread of the current.
3. `LumenThreadPaint.run` has no form for a short thread (see 9.2).
4. The kit line follows the text size with no upper limit. The reserve caps it at 2.6 pt, because 24 threads in a pitch of 6 pt join above that weight.
5. `LumenHeroClock` has no switch for a still form. The reserve has the environment value `lumenReserveStill` for its snapshot tests.
6. The band has no tilt source outside the Overview root: `lumenOpticsResponses` is in the environment only below the optics page. The reserve calls `.lumenHeroBand(across:)`, and it draws no band on Planning.

### 9.4 Checks

Each log is local, below `.local-output/` of the worktree `lumen-reserve-variant-2ed36c`. The revision is the branch `claude/lumen-reserve-variant-2ed36c`.

| Gate | Check | Result |
| --- | --- | --- |
| 1 | `swift test --build-system native --filter LumenReserveTests` | 7 tests in 1 suite passed, exit 0 (`reserve-app/host-test-1.log`). The math has no DEBUG condition and no platform condition |
| 2 | `./tools/test-ios.sh snapshot VeyrandiSnapshotTests/NativeBudgetReserveSnapshotTests` | 5 of 5 passed, exit 0 (`tests-snapshot-20261129T220217Z-45408.log`). Five images, each with eight states: light, dark, Increase Contrast in light and in dark, and an accessibility text size. Each recorded image was inspected before the comparison |
| 3 | `./tools/test-ios.sh ui VeyrandiUITests/NativeCardSystemTests/testPlanningReserveSelectsADayAndStatesItsValue` (first run, before the merge of `main`) | 2 of 2 passed, exit 0, with the neighbor test `testPlanningLeadStatesTheFirstBudget` (`tests-ui-20261130T005936Z-33199.log`). The test finds the reserve of the budget of the example book (a limit of 400 EUR) and reads its label "Cumulative spending" and its value "Spent About 560.47 euros of the 400.00 euros limit through September 24, 2026. Over About 160.47 euros". A tap on the first day changes the value to that day and the figure to "Remaining · Sep 1"; a second tap brings the values of today back. Two runs before it did not start: the system stopped the test process, and the disk was full |
| 6 | A search of the sources for `LumenHeroClock`, `TimelineView`, and `repeatForever` | The Planning root has one hero loop: `LumenHeroClock` in `LumenReserveMark.swift`. The other timelines that the root can reach are the light, the band of a tilt, the unit change effect, and the timed shader runs; each of them is the light or the result of an event. This is a read of the code, not a measurement |
| 8 | A search for `LumenLabReserve` and the lab launch arguments | No result in `Sources`, `App`, `Tests`, `UITests`, `SnapshotTests`, and `tools` |
| | `mise exec -- ./tools/lint.sh` | Exit 0 (`reserve-app/lint-2.log`) |
| | `mise exec -- python3 tools/verify-project.py --write` | Exit 0 |
| | `xcodebuild -scheme Veyrandi -destination "platform=iOS Simulator,id=EE911D70-A761-4347-8515-06F447301FFF" build` | BUILD SUCCEEDED, exit 0 (`reserve-app/sim-build-2.log`) |
| | `swift build --build-system native --jobs 4 --target VeyrandiMotionTests -Xswiftc -warnings-as-errors` | Exit 0 (`reserve-app/host-warnings.log`). The snapshot and UI test targets compiled in their test runs with no flag for warnings |
| | Strict validation of the change `add-planning-reserve-hero` (Git history) | Valid |

After the merge of `origin/main` `9ae2564d5` (the spectrum, the hem, the goal mark, the day line) and the ink bleed correction, each check ran again on the merged tree on 2026-11-30:

| Check | Result |
| --- | --- |
| `mise exec -- ./tools/lint.sh` | Exit 0 (`reserve-app/lint-final.log`) |
| `swift test --build-system native --filter "LumenReserveTests|LumenLabMathTests"` | 12 tests in 2 suites passed, exit 0 (`reserve-app/merge-host-test.log`) |
| `mise exec -- python3 -m unittest discover -s tools/tests` | Exit 0 (`reserve-app/merge-tool-tests.log`); the recording inventory had 76 cases with the five reserve cases; on `main` it has 78 |
| `./tools/test-ios.sh snapshot VeyrandiSnapshotTests/NativeBudgetReserveSnapshotTests` | 5 of 5, exit 0 (`reserve-app/final-snapshot.log`), with the baselines of the first recording |
| `./tools/test-ios.sh unit VeyrandiShellTests/NativeShaderPlanTests VeyrandiShellTests/NativeBudgetLeadCardTests` | 14 of 14, exit 0 (`reserve-app/final-unit.log`) |
| `./tools/test-ios.sh ui VeyrandiUITests/NativeCardSystemTests/testPlanningReserveSelectsADayAndStatesItsValue VeyrandiUITests/NativeCardSystemTests/testPlanningLeadStatesTheFirstBudget VeyrandiUITests/NativeCardSystemTests/testAnExpenseOverTheLimitGrowsTheReserveAfterTheSheetCloses` | 3 of 3, exit 0 (`reserve-app/final-ui.log`) |

Not verified in the app:

- **The spoken value with AXe.** AXe cannot read the accessibility tree of the app while the Overview root is on screen: eight tries gave "deadlineExceeded", also with `-native-test-no-animation` and at a normal load. AXe reads the lab page of the same build. The app starts on the Overview root and has no launch argument for a different root, so AXe could not reach Planning. The UI test of gate 3 reads the label and the value of the reserve through the accessibility interface of XCTest.
- **The settle of a data change.** The view animates the total and the limit with `Motion.settle`. The frames of 9.6 show the state before and after a save, and no frame shows the settle itself.
- **The hand-off in the list, the selection by a press and a drag, the adjustable action, and a right-to-left layout.**
- **The cost of the loop.** No measurement of the production mark.

Two screenshots of the app from that UI test are in `reserve-app/shots/`: `planning-root-lead.png` (the Planning root with the reserve over its limit and the deficit light) and `planning-root-selected-day.png` (the first day selected).

The Mac was the limit of this work: the two build slots had waits of one hour to three hours, the disk was full two times, and one test process was stopped by the system before it started.


### 9.5 What the device trace must show

The reserve needs a budget, and the example book has one: a limit of 400 EUR with three envelopes (250, 120, and 30 EUR). State: start the app with `-native-test-store <uuid> -native-test-demo` and open Planning. The example data is on 24 September 2026, so the reserve shows 24 of 30 days. The spending of the example book is about 560 EUR, so the budget is over its limit at rest: the reserve shows threads below the baseline, and the root has the deficit light. For a state within the limit, raise the first envelope; an expense that is larger than the remaining amount then plays the ink bleed (the steps of `testAnExpenseOverTheLimitGrowsTheReserveAfterTheSheetCloses`). A second start with the same store identifier keeps the book.

- **Gate 4:** a trace with the Animation Hitches template on the Planning root at rest, with the reserve on screen: 58 or more displayed frames each second with the loop. The band does not show on the Planning root today: only the optics page of the Overview root puts `lumenOpticsResponses` into the environment, so `LumenHeroTilt` has no source on Planning. A trace with a tilt needs that value on the Planning root first, or the lab page `-lumen-lab loops -lumen-lab-tilt sweep`.
- **Gate 5:** the CPU share of the process on the Planning root at rest against 12.5 % of one core.
- **Gate 7:** the owner looks at the tracks (9.2), at the light on the overspend, and at the hand-off when the block leaves the top of the screen.
- A synthetic form with no ledger is on the lab page: `-lumen-lab loops`.

### 9.6 The ink bleed after the sheet closes (2026-11-30)

The run of the ink bleed started at the moment of the change. A save comes from the entry sheet, which covers the Planning root, so the growth of 0.35 s was complete before the sheet closed; the bar that the reserve replaced had the same timing. The owner decided on 2026-11-30 that the growth starts when the person can see it.

- **The rule.** `NativeShaderPlan.run(plays:held:)` gives `still`, `now`, or `held`. A timed run that is held shows its start state and starts when the hold ends. The frost effects do not use the hold.
- **The hold of the reserve.** A probe view reports that the block is covered when a sheet dims the root or the block is out of its window (a different tab, or a row that the list removed). The probe is the one of the mark: the cover of the page that the hero kit has (`LumenCover`) came into `main` after this work and has only the dim of a sheet or an alert. The hold ends the long duration (0.45 s) after the block is visible again, so the sheet is away before the growth starts. The lights of the overspend threads wait for the same hold.
- **Evidence.** The UI test `testAnExpenseOverTheLimitGrowsTheReserveAfterTheSheetCloses` raises the first envelope of the example budget (the limit becomes 1 400 EUR), saves an expense of 2 000 EUR in Groceries, and takes 14 screenshots from the tap that closes the sheet. `reserve-app/ink-bleed-run-1/strip.png` has the overspend zone of each frame. Frames 0 to 3: the sheet is away and no thread shows below the baseline. Frame 4: the threads grow with an irregular edge. Frames 5 to 13: eight threads. The count of red pixels in the zone is 514, 514, 514, 513, 782, 1211, and then 1160 to 1243.
- **A defect that the frames showed.** In frames 1 to 3 two dots of the running light showed on overspend threads that were not there yet. The lights now wait for the hold. A second run after that correction passed, and `reserve-app/ink-bleed-run-2/strip.png` shows frames 0 to 3 with no red mark, frame 4 with the growth, and the lights from frame 9.

### 9.7 Open points

1. **The owner did not see the production mark on a device.** The stronger tracks (9.2), the light on a short thread below the baseline, and the hand-off of the block are the points to look at. The frame rate and the cost of the loop have no device trace (9.5).
2. **Two parts of the selected form need data that the pace does not have.** The category color of a spent thread needs the spending of a day by category, and the dashed line of a planned payment needs the list of planned items. `NativeBudgetPace` gives the two as totals only.
3. **The band of a tilt does not show.** The Planning root has no light optics. The reserve calls the band of the hero kit, so the band shows when the root gets the responses of the light optics with a live tilt.
4. **The change `add-planning-reserve-hero` is not closed.** Its task for a read of the spoken value with AXe is open, and AXe cannot give that evidence for an adjustable element ([testing](../testing.md#inspect-the-running-app)). Until the task closes, `docs/specs/planning-models.md` does not have the requirements of the reserve.
5. **The mark has two sources of a cover.** The hero clock stops its lights with the cover of the page, and the hold of the ink bleed has the probe of the mark (9.6).
6. **No test covers** the scrub by a press and a drag, the adjustable action, the settle of a data change, or a right-to-left layout ([Reserve coverage](../testing.md#reserve-coverage)).

## Not verified in the lab (Parts 1 to 8)

The points below are the state of the lab work. 9.4 has the points that are not verified in the app.

- No variant ran on a device. The owner saw three contact sheets and no variant in motion. Each judgment of this record is from Simulator screenshots.
- The thread edge and the changes of Part 7 were seen in Simulator screenshots and in one device screenshot. Their look in motion, with Increase Contrast, and at an accessibility text size was not captured. The change of the height when a budget goes over the limit was not recorded.
- Carry, the light on the overspend, and the band control were seen in screenshots only. No person operated the band control; the launch argument set its value.
- The displayed frames with a tilt, the energy, the heat, a Release build, and a 120 Hz display. The cost values are relative and noisy.
- The device attitude as the source of the tilt. The lab used a fixed tilt and a sweep.
- VoiceOver. The mark is one adjustable element with a label and a value in the code; AXe shows the element and its label, and it shows the text value of an adjustable element as "nan". No person heard it.
- The haptic of the scrub, a drag (only a tap was operated), and a right-to-left layout.
- The growth of the ink bleed was not seen in clear frames in the lab; [9.6](#96-the-ink-bleed-after-the-sheet-closes-2026-11-30) has the frames from the app. Its look with an overspend of many days was not seen.
- Reduce Motion as a system setting. The lab argument `-lumen-lab-still` gave the static form.
- The contrast of each thread color against the light of the page. No value was measured.
- The planned-aware even pace, an estimated amount, more than four categories, and a category with no color.
- The states of loading and of an error.
