# Lumen elements: the goal mark and the goal moment (2026-11-28, round 2 on 2026-11-29)

This record is for the owner and for the agent that builds the goal element. It belongs to the [Lumen elements plan](lumen-elements-plan.md). It is a dated record, not a rule. The rules of the goal mark are in sections [4](spec/04-modular-dashboard.md), [5](spec/05-cash-flow-and-chart-language.md), and [10](spec/10-motion-and-feedback.md), its values are in the [Lumen foundation](overview-visual-foundation.md), and the reasons for its code are in the ADRs of the [design system](../adr/0019-design-system.md) and of [Planning](../adr/0037-planning.md).

Superseded in part (2026-12-21): the goal mark keeps its tint and has no glow. See the [decision log](decision-log.md).

The parts from "Question" to Part 7 are the history of the lab. They name the ring, the lab forms, and lab files that the repository does not have now. [Part 8](#part-8-production-2026-11-29) states what the app has.

## Question

On 2026-11-28 the owner looked at the goal page of the Lumen lab and put it in the group "write a more suitable and more colorful variant". This record answers two questions. What is wrong with the goal ring and its "goal reached" moment, against the [shared grammar](lumen-elements-plan.md#13-the-shared-grammar) and against plain craft quality? Which form of the element agrees with the system and has more color?

## Method and limits

- The audit read the prototype code (`LumenLabGoal.swift`, the `lumenFilm` shader), the production ring (`LumenTileRing.swift` and its one caller, the Overview goal tile), sections [4](spec/04-modular-dashboard.md), [5](spec/05-cash-flow-and-chart-language.md), [9](spec/09-visual-system.md), and [10](spec/10-motion-and-feedback.md), and the Simulator frames of the plan session (`goal-before-*`, `goal-film-*`, `goal-live-*`).
- The timing values of the audit come from the code and from the settle curve, not from a recording.
- The variants are DEBUG SwiftUI code with synthetic data. They ran on the iPhone 18 Pro Simulator only. No variant ran on a device, and the owner did not see a variant in motion.
- The owner decisions of [3.5](lumen-elements-plan.md#35-owner-decisions-2026-11-28) stay fixed. Where the audit speaks against a decision, the text states it as a question for the owner ([Questions for the owner](#questions-for-the-owner)).

## Summary

**Production (2026-11-29).** Focus is in the app: the Strip in the goal tile of the Overview and the large form on the goal page, with the moment "goal reached" and the film in the colors of the light. The ring and the lab page `goal` are removed. [Part 8](#part-8-production-2026-11-29) states what production has, where it differs from the lab frames, and what the device trace must show. Open: the device trace, the cost of the film pass, and the look of the owner at the production card on the device; [Not verified](#not-verified) has the list.

**The Overview tile (2026-11-29).** [Part 7](#part-7-the-compact-form-for-the-overview-tile-2026-11-29) shows three compact forms of Focus in a copy of the goal tile. **The owner selected Strip on 2026-11-29**, the mark of the goal page at a smaller size across the tile. In the same round the owner selected **the film in the colors of the light** and **the neutral mood** (the palette tint) for a goal page and its mark ([7.6](#76-owner-selection-2026-11-29)).

**Round 2 (2026-11-29).** The owner saw the ring variants of round 1 and said that the ring is too default and stands apart from the other elements. [Part 6](#part-6-round-2-the-goal-as-a-thread-mark-2026-11-29) replaces the ring with a mark from the thread language of the heroes. **The owner selected Focus on 2026-11-29** ([Owner decision](#owner-decision-2026-11-29)): a bundle of 24 threads goes through a lens, and the lens gathers the threads to one point, the target. An independent review prefers the plainer form, Gate ([6.7](#67-independent-review-of-round-2)). Parts 2 to 5 are the record of round 1.

Round 1:

- **The ring at rest is generic because nothing in it is from this system.** It is one flat stroke in the muted tint. It is not the ring that ships, it has no head, and its gap rule holds by chance.
- **The moment is three events with a wrong order.** The check and the haptic come before the ring closes. The film is two bands in two frames with one clock. On the ring it is a color change of the whole ring, not a pass. Its colors are neon, and they have meanings in this app: the positive status and the deficit light.
- **Three variants are in the lab**, on one axis: what the ring is made of. **Arc** is the production ring with the grammar applied. **Rays** is 50 radial threads, 2 % each. **Lens** is a thin line with a head around a lens that shows the light of the page.
- **One new moment for the three.** The wave starts at the point where the ring closes. The film on the ring, the film on the card edge, and the ring in the field are the same wave. The owner decision stays: one pass, 1.5 s, full strength, on the ring and on the edge.
- **Recommendation:** Lens where the goal is the subject, the wave, and the film in the three colors of the light of the page. The film color, the form of the pass, the caustic color, and the lens are [questions for the owner](#questions-for-the-owner).
- **An independent review does not agree with the lens.** It recommends the thin line and the head with no lens, and it leaves the question of more color to the owner. [Part 4](#part-4-independent-review) has its findings and what this work did with each one.

## Part 1. Audit of the prototype

### 1.1 What the ring must show

Section 4 gives the goal one compact form: the saved amount of its target, a progress ring with what is left, and the next contribution. Section 5 lets a ring show one clear progress measure, and it makes the gap the cue for "not reached". Section 10 makes the closed ring, the check, and the date the cue for "reached". Thus the ring has three duties:

1. **The funded share**, as one arc from the top.
2. **What is left**, as a gap that is always visible below the target.
3. **Where the money is now**: the lit end of the arc is the head of the mark, as on each other mark of the grammar.

### 1.2 The ring at rest

| # | Finding | Evidence |
| --- | --- | --- |
| A1 | **The prototype does not show the ring that ships.** The production ring brightens from 50 % to its head and has a head dot. The prototype draws one flat stroke with a round cap. The owner judged a ring that is weaker than the ring of the Overview tile | `LumenLabGoal.swift` lines 73 to 89; `LumenTileRing.swift` |
| A2 | **Nothing in the ring is from this system.** A 10 pt stroke with round caps, a percent in the center, a headline, and a secondary line are the default progress ring of each platform. The ring has no thread, no head, and no relation to the light. This is what makes it look generic | `goal-before-light.png` |
| A3 | **The ring states one number three times, and it does not state what is left.** The arc states 92 %, the figure states 92 %, and the line states 1,840 € of 2,000 €. The 160 € that are left have no text, and the gap is not the subject of the mark | The same image |
| A4 | **The gap rule holds by chance.** The prototype trims to the plain fraction and does not call `OverviewChartGeometry.progressRingTrim`. At 92 % the gap is 21.6 pt, and the rule needs 20 pt. At 93 % the gap is 18.9 pt, and the rule breaks | Circumference 270 pt for a diameter of 86 pt |
| A5 | **No head.** The lit end is a cap in the color of the arc. In dark appearance it has no glow. Nothing marks "now" | `goal-before-dark.png` |
| A6 | **The only color is the muted tint.** The default tint is Slate (`#3D5E7A`). One flat stroke in it is the full color of the card. A progress ring uses the ink or the tint (section 5), and a reached goal is neutral (section 9). So more color cannot come from a new hue of the arc. It can come only from the two sources that the grammar permits: the field, and the optics of the moment | `color-tokens.json` |
| A7 | **A lab control is in the content.** The "Reach the goal" button is inside the card. In the image it reads as a part of the design. The `ios-ui-prototype` skill asks for controls outside the content under review | `goal-before-light.png` |

### 1.3 The moment

Times are from the tap, from the code. The settle curve covers 50 % of its way in the first 20 % of its time.

| # | Finding | Evidence |
| --- | --- | --- |
| B1 | **The result comes before its cause.** At 0 s the check replaces the percent with no motion, the line changes to "Reached today", and the haptic plays. The ring closes from 0 s to 0.9 s. The film starts at 0.35 s, on a ring that is still open. The order must be: the ring closes, then the check and the haptic, then the light | `reach()`; frame 2 of `s-goal-live.png` shows the check on top of "92 %" |
| B2 | **Two bands, not one.** The ring and the card edge each compute the band in their own frame (96 by 96 pt, and the card), with one clock. The band on the ring and the band on the edge are at two places and have two scales. They read as two effects that start together | `LumenLabFilmEffect`, the `size` argument |
| B3 | **On the ring the film is not a pass.** Across its direction the band has more than half of its strength over 50 pt, and more than one tenth over 92 pt, of the 96 pt ring. In the middle of the pass the whole ring has the film colors, so the ring changes its color and then changes it back. The edge shows a part of the band only, because the card is larger | `lumenFilm`: `exp(-(4.5 x)²)` |
| B4 | **Most of the pass shows nothing.** The band is in the middle of the ring 0.30 s after the film starts, and it leaves the ring after 1.02 s. The last third of the 1.5 s moves a band that is already outside | The settle curve over 1.5 s |
| B5 | **A second direction.** The band moves along the 45 degree diagonal. The light vector is 15 degrees from the vertical. The grammar permits one direction | `along = (x + y) / (w + h)` |
| B6 | **The film has no origin.** It enters at the corner of each layer. Nothing connects it to the place where the ring closes, so the close and the film are two events | The same |
| B7 | **Section 10 is not complete.** The check has no scale and no bounce, although this moment is one of the two places that can have the bounce of 0.1. The reached state has "Reached today" and no date | Section 10, Goal reached |
| B8 | **Nothing stays, and this is correct.** One pass leaves no color (owner decision). But then the reached state is the ring of 92 % with 8 % more arc and a check. The state needs its date and its closed ring as the lasting cue | `goal-live-4.png` to `goal-live-7.png` |

### 1.4 The film color

| # | Finding | Evidence |
| --- | --- | --- |
| C1 | **The normalization makes neon.** The shader divides the film color by its largest channel. Each pixel then has one channel at full value. The thickness goes from 260 nm to 840 nm, which is the range of the pink and green interference orders. The result is pure green, magenta, yellow, and cyan | `lumenFilm`; `goal-film-35-light.png` |
| C2 | **The film colors have meanings in this app.** Green is the positive status. Pink and orange are the deficit light. Red is the negative status. Section 9 states that a reached goal is neutral. The film paints the one neutral moment with the status colors and the deficit colors | `color-tokens.json`: `status`, `lumen.deficit*` |
| C3 | **In light appearance the film is not light.** Full colors on a white veil read as a color print, not as a shine. The yellow parts of the edge are near the limit of sight on white. In dark appearance the same colors read as emission, and they agree better | `goal-film-35-light.png`, `goal-film-60-dark.png` |
| C4 | **The film removes the mark.** At full strength the band replaces the tint. With finding B3 the ring has no tint for a part of the pass | The same |
| C5 | **The color pattern has no relation to the light.** The thickness grows along the diagonal, with a ripple along the vertical | `lumenFilm` |

### 1.5 What the grammar asks and the prototype does not have

- **A stronger caustic at the mark** (Press, tilt, and scroll: a rare moment). None.
- **One ring in the light field** (owner decision 8: a hero and a rare moment). None.
- **The glow of the head in dark appearance** (Edges and strokes: Head). None.
- **One light vector.** See B5 and C5.
- **A color has a source.** The film is the one color of the moment, and it comes from no source on the screen.

### 1.6 Settings and states

| Setting or state | The prototype | Verdict |
| --- | --- | --- |
| Reduce Motion | The final state at once, no film | Correct. The date is absent |
| Dim Flashing Lights | No film; the ring closes with motion | Correct |
| Increase Contrast | No film. The strokes are not heavier | Part |
| Reduce Transparency | The card is opaque through `lumenCard` | Correct |
| Accessibility text size | No branch. The percent stays in a ring of a fixed 96 pt, and the production tile removes it at these sizes | Absent |
| Hidden amounts | No form. The amounts and the arc stay | Absent |
| A later visit | Only the launch argument gives the reached state, with "Reached today" | Part |
| VoiceOver | The card is not one element. The check reads as an image | Absent |
| Right-to-left | The band direction does not mirror | Absent |

## Part 2. The variants

### 2.1 The comparison

The open question: what is the ring made of? The three variants differ on this one axis. The card, the data, the moment, the film, and each fallback are the same code for the three variants.

| Variant | The ring is | Color at rest comes from | What it gives | What it costs |
| --- | --- | --- | --- | --- |
| **Arc** | One solid arc of 10 pt, as the production ring: it brightens to its head, and the head glows in dark appearance | The tint only | The smallest change. The Overview tile already draws it | The least new color. In light appearance it is the ring of today with a correct gap |
| **Rays** | 50 radial threads of 1.4 pt. One thread is 2 % of the target. A lit thread has the tint; a thread with no light has the ink at 22 %, as on a hero. The last lit thread is the head: longer, 2 pt, with a glow in dark appearance | The tint only | The thread is the stroke of the system, so the goal agrees with the heroes. The gap is a count: four dark rays are 8 % that are left. The close lights the last rays one after the other | It shows steps of 2 %; the text stays exact. A ring of radial ticks is near the system activity indicator and near a timer dial; with hidden amounts the gray ring can read as "loading" (independent review). A smaller ring needs fewer rays, so one ray changes its meaning with the size |
| **Lens** | A thin line of 2.5 pt with a head dot of 6.5 pt, around a lens of 76 pt. The lens is a part of the veil with a higher transmission: it shows the light of the page, and its strength is the funded share | The field: the three colors of the mood of the page | The most color, and each color has a source. Optics in light appearance, emission in dark appearance. The reached state keeps a full lens, so it differs from 99 % after the moment also | A second cue for one measure. The lens is still in this prototype; the real veil shader of point 3 makes it move with the field. A lens in a row of a list is against "a gem is lit only where it is the subject", so a list row needs the line only |

The gallery page `-lumen-lab goal` has a segmented picker for the variant, with the prototype of the plan session as "Before". Replay plays the moment from the rest state, and Reset returns to the rest state. No control is inside the card.

### 2.2 The card

The card has no button and three lines of text: the name, the saved amount of the target, and the amount that is left. The figure in the ring is the percent. In the reached state the lines are the name, the full amount, and "Reached" with its date, and the check is in the ring, in the ink of the percent. The percent does not count while the ring closes: a value such as 96 % never was a value of this goal. At the closure the digits of the amount roll to the full amount, and the third line changes at once. The card is one accessibility element: its label is the name, and its value is the percent, the amounts, and the left amount, or the reached text. The value changes to the reached text when the moment starts, before the ring closes.

Each variant keeps the gap of section 5. The arc and the line use `OverviewChartGeometry.progressRingTrim`. The rays use a count that rounds down and keeps one dark ray below the target; a test holds this for each share from 0 % to 99.9 %.

### 2.3 The moment

One cause, one order, one origin. The wave starts at the point where the ring closes, the top of the ring. The film on the ring, the film on the card edge, and the ring in the field are the same wave: a circle around that point.

| Time from the save | What plays | Token |
| --- | --- | --- |
| 0 s to 0.35 s | The ring closes: the head goes to the top. The lens gets its full strength. The percent and the amounts stay | `Motion.select` (the bounce of 0.1 that section 10 permits here) |
| 0.35 s | The ring is closed. The check replaces the percent and scales once from 60 %. The digits of the amount roll, and the third line changes. The Success haptic plays | `Motion.select`, `Motion.medium` |
| 0.35 s to 1.85 s | The film pass, 1.5 s, at full strength (owner decision 22). The front is at the closure point after about 0.2 s, at the bottom of the ring after about 0.4 s, and at the far corner of the card after about 1.1 s. On the ring the band goes down the two sides from the top. On the card edge two lit parts go from the ring to the far side and meet there | `Motion.settle` over 1.5 s |
| The same time | The ring in the field: one soft ring behind the veil, at the same front. It is white in dark appearance and has the second color of the mood of the page in light appearance, because a white ring does not show on a light page. It shows on the page outside the card, and weaker through the veil | The same clock |
| The same time | The stronger caustic: a pool of light on the veil around the mark, in the second color of the mood of the page. It rises to 50 % (light appearance) or 40 % (dark appearance) at 20 % of the pass, and then falls to zero | The same clock |
| After 1.85 s | The static reached state. No color of the film stays | None |

The film band has a Gaussian width of 30 pt, so the ring always shows a part with the film and a part with the tint. The first build drew the caustic in the tint, as the caustic of a gem. In light appearance a pool of the Slate tint read as a gray shadow behind the ring (finding 4.4.1 of the plan, the same defect). The caustic now has the color of the light, and it reads as light in the two appearances. This is a change to the grammar for a mark with a muted color, and it is a question for the owner. The color bands of the film lie across the light vector, and they move while the front moves. The direction of the wave mirrors in a right-to-left layout with the ring.

### 2.4 The film color

The lab has a switch, "Film in the colors of the light". When it is off, the film has the color of the owner decision: two-beam interference at three wavelengths, at full brightness. This is the default, because the decision is fixed. When it is on, the film has only the three colors of the mood of the page. The goal page of the lab has the neutral mood, so the colors are `#2F7BFF`, `#6B4BFF`, and `#1E9BD8`. The thickness of the film sets a phase, and three weights that are 120 degrees apart mix the three colors, as the aurora mixes them. This is the proposal of this record. A thin film can return only the light that falls on it, and the light of a page has three colors. The film then has the full strength of the decision, no status color, and no color of a mood that the page does not have, and its color has a source: the field.

The film uses the values of dark appearance of the three colors in the two appearances. The values of light appearance are pale, and a pale line of 2 pt does not show on the white veil edge. The independent review reads this as a break of "optics in light appearance, emission in dark appearance". It is open.

### 2.5 Settings and states

| Setting or state | Each variant |
| --- | --- |
| Reduce Motion | The reached state at once: the closed ring, the check, the full amount, and "Reached" with the date. No close, no film, no ring, no caustic. The haptic stays |
| Dim Flashing Lights | The ring closes and the check comes with their motion. No film, no ring in the field, and no stronger caustic |
| Increase Contrast | As Dim Flashing Lights. The strokes are 0.6 pt heavier, the arc has no fade, no head glows, and the lens is absent |
| Reduce Transparency | The card is opaque. No lens and no caustic. The film stays, because it is on a mark and on the edge |
| Accessibility text size | The ring moves above the text, and the percent leaves the ring and becomes a line of the text |
| Hidden amounts | Tracks only: no arc, no lit ray, no head, and no lens. The amounts are the mask. A reached goal keeps its check and "Reached" with the date |
| A later visit | The static reached state. The lab opens it with `-lumen-lab-film 1` |
| VoiceOver | One element with the final value. The ring and the film are hidden |

The lab picker "Moment" selects the full moment, the Dim Flashing Lights form, or the Reduce Motion form, so the three forms can be compared without a change of the system settings. A system setting always wins.

### 2.6 Cost

No variant has a loop. At rest each variant draws one time. The lens adds one shader layer of 76 pt that draws one time, at a fixed time of the field. The moment draws for 1.85 s: one canvas of 128 pt, two color effects, one blurred ring, and one gradient. The prototype of the plan session also has no loop and two color effects. The frame time of the moment was not measured.

## Part 3. Evidence

All images of round 1 are local, in `.local-output/goal/round1/` of the worktree `lumen-goal-variant-1e661a` (the folder moved there on 2026-11-29). Device: the iPhone 18 Pro Simulator (`43E1A303-3A75-4A22-9001-46435FDA77B1`), iOS 27, Debug build of the final code. The values of the film frames are the eased phase of the pass (`-lumen-lab-film`). The render script of round 1 is in commit history only; `all.sh` in `.local-output/goal/` now renders round 2.

| What | Where |
| --- | --- |
| Each variant in light and dark appearance: rest, the close at one half, the film at phase 0.45, 0.6, 0.75, and 0.9 in the two film colors, and the reached state. 66 full frames | `shots/<variant>-<light or dark>-*.png`; twelve contact sheets `sheets/<variant>-<light or dark>-film-spectral.png` (the color of the owner decision) and `sheets/<variant>-<light or dark>-film-light.png` (the proposal) |
| The prototype of the plan session and the three variants at rest | `sheets/rest-compare.png` |
| The two film colors next to each other, on the same frames | `sheets/film-colors.png` |
| Hidden amounts, Increase Contrast, and Reduce Transparency | `sheets/states.png` |
| The accessibility text size "extra large" | `sheets/text-size.png` |
| The live moment after a tap on Replay with AXe: ten screen recordings, and their frames at 10 frames each second | `live/*.mp4`; contact sheets `sheets/live-*.png`, with 0.2 s between two frames |
| The frame meter at rest, two runs of 10 s for each entry, from the build before the review fixes | `measure/rest-*.json` |
| The logs of the builds, the lint, and the host tests | `build-5.log`, `lint-3.log`, `screen-text.log`, `test-host.log` |

What the images show:

- **The order is correct in the live frames.** The ring closes while the percent and the amounts stay. Then the check, the full amount, and "Reached" with the date come. Then the film goes from the top of the ring to the far side of the card. The Dim Flashing Lights form shows the close and the check with no film. The Reduce Motion form shows the reached state in the next frame.
- **The film is one wave.** At phase 0.45 the film is on the top of the ring and on the card edge next to it. At 0.6 it is on the bottom of the ring and on the leading edge. At 0.75 and 0.9 two parts of the edge go to the far side. At no frame is the whole ring in the film colors.
- **The two film colors.** The film of the owner decision shows green, magenta, yellow, and red on the ring and on the edge in the two appearances. The film in the colors of the light shows blue, violet, and sky blue, which are the colors of the field behind the card and of the lens.
- **The lens.** In light appearance it is a pale violet and blue disc. In dark appearance it is a strong violet and blue disc. The percent and the check are in the primary ink and stay clear on it.
- **The settings.** With Increase Contrast the card is opaque, the strokes are heavier, and the lens is absent. With Reduce Transparency the card is opaque and the lens is absent. With hidden amounts each variant shows tracks only. At the accessibility text size the ring is above the text, no value is clipped, and the rays stay apart.

Checks, on the final code:

| Check | Command | Result |
| --- | --- | --- |
| Host tests | `swift test --build-system native --filter 'LumenLabGoalMathTests\|LumenLabMathTests'` | 12 tests in 2 suites passed (4 new tests), exit 0 |
| Lint | `mise exec -- ./tools/lint.sh` | exit 0 |
| Screen text | `python3 tools/screen_text_lint.py --check` | exit 0 |
| Simulator build | `xcodebuild -project Veyrandi.xcodeproj -scheme Veyrandi -destination "platform=iOS Simulator,id=43E1A303-…" build` | BUILD SUCCEEDED, exit 0; no warning in a file of this work |
| Xcode project | `mise exec -- python3 tools/verify-project.py --write` | exit 0; `project.pbxproj` has the new test file |

The frame meter at rest gave 60 frames each second for each entry, with one late frame in one of eight runs. The CPU share was 7 % to 10 % for "Before", 7 % to 9 % for Arc, 8 % to 18 % for Rays, and 9 % to 13 % for Lens. The host compiled the tests at the same time, so the spread between two runs of one entry is as large as the difference between the entries. The values show no cost that the meter can separate from the light of the page. They are Simulator values and relative values only, and they are from the build before the review fixes; the fixes changed colors, text, and the ray width, and no drawing path.

Contrast, as an estimate from the token values and not from a gate: the percent and the check on the strongest color of the lens have about 10:1 in light appearance and about 8:1 in dark appearance (floor 4.5:1 for text, 3:1 for a graphic mark). The tint line and its head do not lie on the lens.

## Part 4. Independent review

A separate reviewer (the `design-reviewer` agent) judged the first build from the code and the images, with no view of the reasons of this record. Its verdict: it recommends none of the three variants as built, and it names the line and the head of the Lens variant, with no lens, as the best base.

| Finding of the review | Outcome |
| --- | --- |
| The colors of the moment came from the surplus mood on a page with the neutral mood | Fixed. The film, the caustic, and the ring in the field take the mood of the page |
| The percent counted from 93 to 99 while the amounts stayed: figures that never were values | Fixed. The percent stays until the check comes |
| The cross-fade of the text lines put two lines on the same place | Fixed. The digits of the amount roll, and the third line changes at once |
| The check in the tint had about 3.2:1 on the lens in dark appearance | Fixed. The check has the primary ink |
| At an accessibility text size the rays got wider and joined | Fixed. A ray is 1.4 pt and the head ray is 2 pt at each text size, which also puts them in the stroke set |
| The task of the moment was not cancelled when the view left | Fixed |
| The contact sheets showed only the proposed film color | Fixed. Each variant has a sheet for each film color |
| The film uses the values of dark appearance in light appearance | Open. See [2.4](#24-the-film-color) |
| In light appearance the ring in the field reads as a blue smudge on the page | Part. Its strength is now 50 %, down from 70 %. The owner must judge it in motion |
| After the film leaves the ring, the light on the card edge reads as a common "border beam" | Not changed: the edge of the goal card is a part of owner decision 22. It is a question for the owner |
| Arc: the fade toward the head is not data, and in light appearance the head has no mark | Not changed. The Arc is the production ring, and the plan keeps that ring. Recorded under "Not verified" |
| Rays: the ring reads as the system activity indicator, and the hidden form reads as "loading" | Not changed. Recorded as a cost of Rays in [2.1](#21-the-comparison) |
| Lens: it is not one of the five materials; it draws its own field with a fixed seed, so it does not agree with the field behind it; in dark appearance it reads as a purple disc; its strength is a second cue for one measure | Not changed. This record names the lens of the lab as a stand-in for a veil part with a higher transmission. The review is correct that the stand-in does not show the real field. The lens is a question for the owner |
| The track of the line uses 22 % and not the track opacity | Not changed. A line of 2.5 pt at 8 % does not show; 22 % is the value of a thread with no light on a hero |
| The percent has a space before its sign, and the title and the percent use the system headline | Not changed. They are sample text of the lab; production formats the percent for the locale |

## Part 5. Recommendation

1. **The ring: Lens, where the goal is the subject, if the owner accepts a lens.** It is the only variant that answers "more colorful" at rest. It gives the two appearances their own answer with one rule: the lens passes the light on a light page and emits on a dark page. The reached state keeps a full lens. The condition: production builds the lens as a part of the veil of point 3, so that it shows the real field. The disc of the lab is a stand-in.
2. **If the owner does not accept a lens: the line and the head with no lens.** This is the recommendation of the independent review, and it is the form that the Lens variant already has with Increase Contrast and Reduce Transparency (`sheets/states.png`). It obeys each rule of the grammar. It has no more color at rest than the prototype; its color comes from the moment only.
3. **Rays is the alternative for the thread language.** Its close is the best motion of the three. Its costs are the steps of 2 % and the look of an activity indicator.
4. **Arc is the smallest change** and has the least gain.
5. **The moment: the wave from the closure point**, for each ring. It replaces the diagonal band. It keeps each part of the owner decision: one pass, 1.5 s, full strength, on the ring and on the edge of the goal card.
6. **The film color: the three colors of the light of the page.** See the first question below.

## Part 6. Round 2: the goal as a thread mark (2026-11-29)

### 6.1 The owner verdict on round 1

On 2026-11-29 the owner looked at the variants of round 1 and said: the ring is too default and it stands apart; make it more unique and more interesting, as the other sessions do. The other sessions replaced a common chart with a mark of threads: the spectrum is a fan behind a glass prism, the hem is a sheet of rays, and the reserve is a block of threads. A ring with a new stroke stays a ring. Round 2 thus changes the form.

Arc and Rays left the lab; commit `481eda8ea` has their code, and `.local-output/goal/round1/` has their images. Lens stays in the picker as the one ring of round 1, and "Before" stays as the prototype of the plan session.

### 6.2 The idea: a goal is a focus

The spectrum takes one bundle of threads and a prism divides it into the categories. The goal is the opposite optical element: a lens takes the bundle and gathers it to one point. The bundle is the money that the person saved, and the point is the target. The light goes along the threads from the leading side, and the funded share is the part of the way that the light has gone. Below the target the light stops before the point, and the point is an empty ring. At the target the light is in the point, and the point is full.

The mark uses the parts that the owner already selected for the spectrum on 2026-11-29, with the same values:

- **24 threads of 1.4 pt** with the soft treatment: a body under the bundle at 24 %, inner threads from 30 % to 65 % along their way, and two edge threads from 55 % to 100 %. In dark appearance the lit threads have a glow.
- **The colors of the mood arc**, as the current and the reserve have them: with the surplus mood the threads go from blue at the start to teal at the front. With the neutral mood they have the tint. No thread has a status color.
- **A glass lens**, drawn as the prism of the spectrum is drawn: a white body at 40 % in light appearance and 10 % in dark appearance, with a rim of 1 pt on the side that faces the light.
- **A head**: a bar of 3 pt across the bundle at the front of the light, with a glow in dark appearance.
- **A target**: a ring of 2 pt in the guide ink below the target, and a full dot in the color of the front with a glow when the goal is reached. This is the cue for "not reached" and "reached" with no color: empty against full.

### 6.3 The three forms

The open question of round 2: which way do the threads take to the target? The three forms differ on this one axis. The data, the threads, the colors, the moment, and each fallback are the same code.

| Form | The way of the threads | What it gives | What it costs |
| --- | --- | --- | --- |
| **Focus** | Parallel threads, a lens at 40 % of the way, then straight lines to one point | The only form that no other product has and that this app does not have in another place. It states the meaning of a goal with its shape: many amounts become one result. It is the pair of the spectrum, so the goal and Analytics are one family | It needs the width of a card. The funded share is a length, not an area: the cone gets thin, so 92 % of the way looks like more than 92 % of the ink. The percent and the amounts state the exact value. The part that is left is short and near the point at a high share |
| **Gate** | Parallel threads to a bar at the end | The exact reading of a bar, with the look of the threads | It is a progress bar made of threads, and it is near the reserve of Planning. It is the least new form |
| **Orbit** | Seven threads in a ring around the percent | It fits a square tile. It is the ring in the thread language | It is a ring, and the owner rejected the ring. The start of the light is next to the gap, so the gap is less clear than on a straight form |

### 6.4 The card and the rules that stay

- **The card** of Focus and Gate has three rows: the name with the percent at the trailing side, the mark, and the saved amount of the target with the left amount at the trailing side, under the part that is left. In the reached state the percent becomes the check, the amount becomes the full amount, and the left amount becomes "Reached" with its date. Orbit keeps the layout of round 1.
- **The gap of section 5.** Below its target a straight bundle keeps 10 pt of dark thread before the target, and it never shows more than the funded share; a test holds this for each share and for three lengths. Orbit uses `OverviewChartGeometry.progressRingTrim`.
- **No thread crosses another thread** after the lens; a test holds this.
- **The moment** is the moment of round 1 with a new origin: the wave starts at the target point. The light goes the last part of the way, the target fills, the check and the haptic come, and then the film goes from the target back along the threads and along the card edge. The owner decision stays: one pass, 1.5 s, full strength, on the mark and on the edge.
- **The light of the page.** The goal page of the lab now has the surplus mood, as a goal that is on its plan. The threads, the film in the colors of the light, the caustic, and the ring in the field take that mood.

### 6.5 Settings and states

| Setting or state | Focus, Gate, and Orbit |
| --- | --- |
| Reduce Motion | The reached state at once. The haptic stays |
| Dim Flashing Lights | The light goes to the target and the check comes with their motion. No film, no ring in the field, no caustic |
| Increase Contrast | As Dim Flashing Lights. The threads are 2 pt and have one flat color, with no body and no glow. The lens is an outline |
| Reduce Transparency | The card is opaque, and the lens is an outline. No caustic |
| Accessibility text size | The rows of the card become lines one below the other. The threads keep 1.4 pt |
| Hidden amounts | Threads with no light only: no lit thread, no head, an empty target in the weaker ink. The amounts are the mask. A reached goal keeps its check and "Reached" with the date |
| VoiceOver | One element with the name as its label and the percent, the amounts, and the left amount as its value. The mark is hidden |
| Right-to-left | The mark mirrors: the light goes from the leading side to the target at the trailing side |

### 6.6 Evidence of round 2

All images are in `.local-output/goal/round2/` of the worktree `lumen-goal-variant-1e661a`, from the iPhone 18 Pro Simulator, Debug build of the final code. `all.sh` in `.local-output/goal/` renders the set again.

| What | Where |
| --- | --- |
| Focus in light and dark appearance: rest, the film, and the reached state | `sheets/focus.png` |
| Each form in light and dark appearance: rest, the close at one half, the film at phase 0.45, 0.6, 0.75, and 0.9 in the two film colors, and the reached state. 66 full frames | `shots/`; twelve sheets `sheets/<form>-<light or dark>-film-light.png` and `-film-spectral.png` |
| "Before", Lens, and the three forms at rest | `sheets/rest-compare.png` |
| The two film colors on Focus | `sheets/film-colors.png` |
| Hidden amounts, Increase Contrast, and Reduce Transparency | `sheets/states.png` |
| The accessibility text size "extra large" | `sheets/text-size.png` |
| The live moment after a tap on Replay with AXe: ten screen recordings and their frames | `live/*.mp4`; `sheets/live-*.png`, with 0.2 s between two frames |

What the images show:

- **Focus at rest.** A block of pale blue threads goes into the lens, and a cone of threads goes from the lens to the target and gets teal and stronger on its way. At 92 % the head is near the point, a short gray part of the cone stays dark, and the target is an empty ring. In dark appearance the threads and the head glow.
- **The reached state.** The cone is lit to the point, and the target is a full dot. The percent is the check.
- **The live moment.** The light goes the last part of the way, then the target fills, the check comes, and the digits of the amount roll. Then the film starts at the target, goes back along the cone and the block of threads, and goes along the card edge to the leading side. The Dim Flashing Lights form shows the same with no film. The Reduce Motion form shows the reached state in the next frame.
- **The two film colors.** On Focus the film of the owner decision gives the threads orange, red, yellow, and magenta bands. The film in the colors of the light gives teal, blue, and violet bands, which are the colors of the threads and of the field.
- **Gate and Orbit.** Gate is a block of threads with a head and a bar at the end. Orbit is a ring of seven threads with a head across them.
- **The settings.** With hidden amounts each form shows threads with no light; a reached goal has a full target in the guide ink. With Increase Contrast each thread stays apart, in one flat color, and the lens is an outline. With Reduce Transparency the lens is an outline. At the accessibility text size the rows are lines one below the other, and no value is clipped.

Checks, on the final code of round 2:

| Check | Command | Result |
| --- | --- | --- |
| Host tests | `swift test --build-system native --filter 'LumenLabGoalMathTests\|LumenLabMathTests'` | 13 tests in 2 suites passed (5 goal tests), exit 0 |
| Lint | `mise exec -- ./tools/lint.sh` | exit 0 |
| Screen text | `python3 tools/screen_text_lint.py --check` | exit 0 |
| Simulator build | `xcodebuild -project Veyrandi.xcodeproj -scheme Veyrandi -destination "platform=iOS Simulator,id=43E1A303-…" build` | BUILD SUCCEEDED, exit 0; no warning in a file of this work |

Three renders of round 2 were not usable or not complete, and none of the reasons was in the code. Another session installed its build on the same Simulator ten seconds after the first start, so 81 of 82 frames showed that build. The disk was full during the second render. Then the Simulator was shut down and erased. The render scripts now check before each launch that the installed app is the build of this worktree, and they take a frame again when the capture shows the start of the app and not the page. The set of this part is from one complete render of the final build; each of its 82 frames passed the capture check.

### 6.7 Independent review of round 2

A separate reviewer (the `design-reviewer` agent) judged the first build of round 2 from the code and five image sheets. **Its verdict is against the recommendation of this record: it recommends Gate, not Focus.** Its reason: Focus reads as a shape first (a funnel, a beam, a play wedge) and as progress second, the lens at a fixed place looks like a step at 40 %, and the convergence is a second encoding that carries no data. Gate reads as "filled to here, then the target" at one look.

| Finding of the review | Outcome |
| --- | --- |
| Focus reads as a shape before it reads as progress; the fixed lens looks like a step at 40 % | Not changed. This is the cost of a unique form, and [6.3](#63-the-three-forms) names it. The owner decides between a unique form and the plainest reading. A lens with a place from data, for example the share that the plan asks for today, is a possible next step and is not built |
| The threads get stronger along their length, and this is not data | Not changed. It is the soft treatment that the owner selected for the spectrum on 2026-11-29, with the same values, and the blue to teal of the mood arc, as on the reserve. The review read the spectrum values as steps across the group; the spectrum code applies them along the thread |
| At 99 % the dark part can be too short | Not a defect. The 10 pt are from the front of the light to the edge of the target ring, not to its center |
| The frame at phase 0.75 shows a card with no contrast | A capture during the start of the app, not the design. The render script now takes such a frame again |
| With hidden amounts a reached goal had an empty target next to its check | Fixed. The target is full, in the guide ink |
| With Increase Contrast the threads joined into one solid shape | Fixed. The stroke is not wider than the step of the threads permits, so each thread stays apart |
| In dark appearance the reached target glows, and a reached goal is neutral | Not changed. The target is the head of the mark, and a head glows in dark appearance; its color is the mood arc, not a status color |
| The percent and the check used a headline style | Fixed. They use the tile figure style (Subheadline, semibold). The card title keeps the Lumen card title style |

### 6.8 Recommendation of round 2

1. **Focus for the goal card and the goal page, if the owner wants a unique mark.** It is the form that no other product has, it states what a goal is, and it makes the goal the pair of the spectrum. Its cost is real: it is a shape first, and its share is a length in a cone.
2. **Gate, if the owner wants the plainest reading.** This is the recommendation of the independent review. It keeps the thread language and loses the idea.
3. **The compact form is open.** The Overview tile and the widget are square, and section 4 names a progress ring there. Orbit is the form that fits a square today. A short Focus for a tile is not built. The owner must decide if the tile keeps a ring.
4. **The moment and the film** stay as round 1 recommends: the wave, now from the target point, and the film in the three colors of the light of the page.

## Owner decision (2026-11-29)

The owner saw the sheets of round 2 (Focus at rest, in the film, and reached, in light and dark appearance; the five forms at rest; the live frames of Focus; the two film colors) and both views of [6.8](#68-recommendation-of-round-2), and selected **Focus**. The owner decided from frames of the Simulator, not from the mark on a device.

| Question | Owner answer |
| --- | --- |
| The form of the goal mark: Focus (a unique form) or Gate (the plainest reading, the choice of the independent review) | Focus |

What this decision does not settle: the compact form for the Overview tile and the widget, the film color, the mood of the goal page, the place of the lens, and each other question below. `docs/design/decision-log.md` does not have this decision; another session owns that file.

**Removal (2026-11-29, on the word of the owner).** The forms that were not selected left the lab: Gate, Orbit, Lens, and "Before" with `LumenLabGoal.swift` and the `lumenFilm` shader function. The goal page of the lab now shows Focus only, with Replay, Reset, the moment picker, the film switch, and the hidden switch. Commit `ca8cbf9ab` has the code of each form of round 2, of Lens, and of "Before"; commit `481eda8ea` has Arc and Rays. Their images stay in `.local-output/goal/round1/` and `.local-output/goal/round2/`. Parts 2 to 6 describe those forms as they were. `docs/design/lumen-elements-plan.md` still names `lumenFilm` and the old goal page in its section 4.1; another session owns that file.

## Part 7. The compact form for the Overview tile (2026-11-29)

### 7.1 The task

Focus breaks the contract of a ring, and the place that a person sees most often, the goal tile of the Overview, had no form. The owner answered question 4 of the [integration record](lumen-elements-integration.md#9-owner-answers-2026-11-29) with "show compact variants first". This part shows three compact forms of Focus in a copy of the tile and records the selection. The same round asked the two other open points that change the picture: the film color and the mood of a goal page.

The rule of one loop binds the mark: only the hero of a root moves in a loop. The compact mark has no loop. It moves only as the result of an event: the entrance of the tile, and a change of the funded share. The moment "goal reached" plays on the goal page, not in the tile.

### 7.2 The tile today

`Overview/NativeOverviewTileChart.swift` is the one caller of `DesignSystem/LumenTileRing.swift`. The chart row of the goal tile is 72 pt high: a ring of 72 pt with a line of 10 pt and the percent in its center, and the caption ("To go" and the amount, or a check and "Reached") beside it. When the caption does not fit beside the ring, `ViewThatFits` puts it below the ring. In the lab copy of the tile (about 173 pt wide on the iPhone 18 Pro Simulator) an amount of four digits with two decimal places does not fit beside the ring, so the caption goes below and the tile becomes higher.

### 7.3 The three forms

The axis of the comparison is how much of Focus stays at the size of the tile, and where the mark is.

| Form | What it is | Place | Size | Texts |
| --- | --- | --- | --- | --- |
| **Strip** | The mark of the goal page at a smaller size: parallel threads, the lens at 40 % of the way, the target point | Across the tile | 10 threads with a pitch of 2.5 pt; 32 pt high | Below the mark, one row: the caption at the leading edge, the percent at the trailing edge, below the target |
| **Wedge** | The lens at the start and the cone only | Across the tile | 10 threads; 32 pt high | As the Strip |
| **Cone** | The lens at the start and the cone only | The place of the ring, 72 pt wide | 9 threads with a pitch of 4 pt; 41 pt high | The percent below the mark; the caption beside, or below when it does not fit |

What the frames show:

- **Strip** is the only form that a person knows from the goal page. A low share (8 %) lights the wide parallel part, so it reads. The caption always fits, and the tile is the lowest of the four.
- **Wedge** is plainer. With no lens in the middle it reads as a common bar that becomes narrow, and the link to the goal page is weaker.
- **Cone** keeps the layout of today. Its way is 63 pt, so 8 % is a part of 5 pt. With a long amount the caption goes below the mark, as it does with the ring.

Each form uses the drawing type and the paint of the page form; the shape is a value (`LumenLabGoalShape`). A lens at the start of the way is flat on its exit side, so that the light starts at its face.

### 7.4 States and rules

- **Below the target** the light stops before the target, and the target is an empty ring. The gap is 8 pt for the forms across the tile and 6 pt for the Cone (the page form has 10 pt). A host test checks the gap and the gather of a compact mark.
- **Reached** fills the target point. **An over-funded goal (112 %)** has the mark of a reached goal; only the number shows the difference. No form shows the part above the target.
- **Hidden amounts** show the dark threads and the empty target, with no percent and no caption, as the ring shows its track only.
- **Increase Contrast** draws thicker threads in one flat color with no fade and an outline lens. In the parallel part the threads stay apart.
- **The entrance and a change of the share** are the only motion. The production mark must read `lumenTileGrowth` and animate a change of the share with `Motion.settle`, as the ring does. The lab forms are still.

### 7.5 Evidence

Simulator iPhone 18 Pro (iOS 27), palette Slate, the build of commit `8c2080269`. The images are local, in `.local-output/goal/tile/`.

- `choice-forms.png`: Strip, Wedge, Cone, and the ring of today; each with a goal at 8 %, 55 %, 100 %, and 112 %; light and dark appearance; the surplus mood.
- `choice-film.png`: the goal page at phase 0.6 of the pass with the spectral film and with the film in the colors of the light; light and dark appearance.
- `choice-mood.png`: the goal page at rest with the surplus mood, the neutral mood, and the deficit mood; light and dark appearance.
- `sheet-neutral.png`, `sheet-hidden.png`, `sheet-contrast.png`: the three forms with the neutral mood, with hidden amounts, and with Increase Contrast.
- `.local-output/goal/selected/`: the selected state, from a build with the selected values as the defaults: the Strip tiles and the goal page at rest, in the pass, and reached, in light and dark appearance.

Checks: `mise exec -- ./tools/lint.sh` exit 0; `swift test --build-system native --filter LumenLab`, 45 tests in 5 suites pass; the Simulator build succeeded with no warning in the goal files.

### 7.6 Owner selection (2026-11-29)

The owner saw `choice-forms.png`, `choice-film.png`, and `choice-mood.png` in the goal session and answered three questions, each from a list of options.

| Question | Owner answer | What it changes |
| --- | --- | --- |
| The compact form of Focus in the goal tile of the Overview: Strip, Wedge, or Cone | **Strip** | The tile gets the mark of the goal page at a smaller size, across the tile. The ring leaves the tile. The percent moves from the center of the ring to the row below the mark |
| The film color of the moment "goal reached": the spectral film (plan decisions 11 and 22) or the colors of the light of the page (question 1) | **The colors of the light** | The film takes the three colors of the light of the page. The strong form stays: one pass of 1.5 s at full strength on the mark and on the edge of the goal card. This replaces the spectral color of plan decisions 11 and 22 for the goal moment |
| The mood of a goal page and of its mark in the tile: surplus always, the neutral mood, or neutral until the goal is reached (question 5) | **Neutral: the palette tint** | The mark has the palette tint on the goal page and in the tile, as the ring of today has it. The goal page shows the neutral light. The mood does not change when the goal is reached |

The owner decided from frames of the Simulator. The owner saw the film in the colors of the light with the surplus mood, and the neutral mood at rest. The two answers together give a film in the blue and the violet of the neutral light on a mark in the palette tint; `.local-output/goal/selected/sheet-page.png` shows this state.

The lab defaults are the selected values now: the film in the colors of the light and the neutral mood.

**Removal (2026-11-29, on the word of the owner).** Wedge and Cone left the lab, with the flat exit side of a lens at the start of the way. The Place picker now has Page, Strip, and Ring. The ring of today stays for the comparison until the production change replaces it. Commit `54972db97` has the code of Wedge and Cone, and their images stay in `.local-output/goal/tile/`. Sections 7.3 to 7.5 describe the three forms as they were.

### 7.7 What part 2 takes from this part

Part 2 is the production change. It waits for the shared hero kit and it is not in this record.

- The values of the Strip: 10 threads, a pitch of 2.5 pt, the lens at 40 % of the way, a target of 4 pt, a gap of 8 pt, a bleed of 10 pt for the glow in dark appearance.
- The layout of the chart row: the mark across the tile, then one row with the caption at the leading edge and the percent at the trailing edge.
- The rule text of sections 4 and 10, where "ring" becomes the goal mark, and the dated entries of the decision log for the three answers of 7.6. `docs/design/decision-log.md` and `docs/design/lumen-elements-plan.md` do not have them; other sessions own those files.

## Part 8. Production (2026-11-29)

The change `replace-goal-ring-with-focus` puts Focus into the app. Its `evidence.md` has the checks and their results. This part states what production has and where it differs from the lab frames that the owner saw.

### 8.1 What production has

- **The Overview tile.** `LumenTileGoal` draws the Strip in place of `LumenTileRing`: 10 threads with a pitch of 2.5 pt, the lens at 40 % of the way, a target of 4 pt, a gap of 8 pt, and a height of 32 pt. The caption ("To go" with the amount, or the check with "Reached") and the percent are in one row below the mark. At an accessibility text size the percent and the caption are lines below the mark, as before. The ring, its trim geometry, and their tests are removed.
- **The motion of the tile mark.** The light grows with the entrance of the tile (`lumenTileGrowth`, 0.9 s) and moves to a new funded share with `Motion.settle`. Reduce Motion shows the final state at once. The mark has no loop and no timeline: the current is the one hero loop of the Overview root.
- **The goal page.** `NativeGoalLead` is the lead of the goal page when the progress of the goal is complete: one card with the percent and the large mark (24 threads, a gap of 10 pt). The amounts stay in the rows of the page, so no amount is on the page two times. A reached goal shows a check with "Reached" in place of the percent. The card is one accessibility element: the name of the goal is its label, and the percent or "Reached" is its value.
- **The moment "goal reached".** The goal page records the funded share as the funding surface opens. A goal that was below its target as the surface opened and is at its target as the surface closes gets the moment: the page scrolls to the card (the Set aside control is one screen below it on a phone), the light closes the way, the check replaces the percent, the success haptic plays, and one film pass of 1.5 s goes from the target point along the mark and the edge of the card, with the caustic and the ring in the field. Each other cause shows the still reached state.
- **The film.** `lumenGoalFilm` has one color path: the three colors of the neutral light. The spectral color is removed from the shader.
- **The mood.** The mark has the palette tint in each state. No code path has another mood.
- **One percent.** `NativeGoalEvaluation.compactPercent()` is the source for the tile and for the goal page.

### 8.2 Settings and states

| Setting or state | The tile mark | The goal page |
| --- | --- | --- |
| Reduce Motion | The final state at once | The reached state at once; the haptic stays |
| Dim Flashing Lights, Increase Contrast | No change at rest | The light and the check move; no film, no caustic, no ring in the field |
| Low Power Mode, a serious thermal state, the card not on screen | No change | The light and the check move; no film (`LumenLoopGate`) |
| Increase Contrast | Thicker threads in one flat color, an outline lens | The same |
| Reduce Transparency | An outline lens | An outline lens; no caustic |
| Hidden amounts | Threads with no light, an empty target, no percent, no caption | Threads with no light, an empty target, no percent, no reached state, no accessibility value |
| Right-to-left | The mark mirrors | The mark, the origin of the wave, and the lean of the film mirror |

### 8.3 Differences from the lab frames

- **A thread with no light keeps 22 % of the ink,** as in the lab. The shared thread paint (`LumenThreadPaint`) has 40 %, and the first production build used it: the threads come together behind the lens, so the part with no light was heavier than the part with the light. With Increase Contrast the mark takes the 70 % of the shared paint.
- **The glow is the glow of the kit:** a blur of 8 pt (the lab had 7 pt).
- **The card of the goal page has two rows, not three.** The lab card had the name, the mark, and the amounts with synthetic strings. The page has the name in its title and the amounts in its rows, so the card has the percent and the mark only.
- **A reached goal shows "Reached" with no date.** The goal data has no date of the reached state. Section 10 names the date for the reduced form; this is not built.
- **A hidden reached goal shows nothing.** The lab kept the check and "Reached" with hidden amounts. The page conceals the reached state, as the tile does and as the planning contract for financial ratios requires.

### 8.4 What the device trace must show

The gates 4, 5, and 7 of the [integration record](lumen-elements-integration.md#6-gates-for-each-element) need a physical device; this session did not use one.

- Launch arguments for the example book: `-native-test-store goal-trace -native-test-demo`. The example book has the goal "Emergency fund".
- **The Overview root:** the goal tile at rest, in a scroll of the root, and at its entrance after a launch. The trace must show that the goal mark adds no frame work at rest (it has no timeline), and that the current stays the one loop.
- **The goal page:** open Planning, open "Emergency fund", select "Set aside", set aside the amount of "Still needed" from the money not set aside, and close the confirmation. The trace must show 58 or more displayed frames each second during the 1.5 s of the film pass, and no work after the pass.
- The look of the owner: the tile at a low share, the film in the blue and the violet of the neutral light on the palette tint, and the strength of the haptic.

## Questions for the owner

Questions 1 and 5 have an owner answer of 2026-11-29 ([7.6](#76-owner-selection-2026-11-29)). The compact form of question 8 has an answer also; its rule text is open. Questions 2, 3, 6, and 7 are open for Focus. Question 4 is for the Lens of round 1 only.

1. **The film color (decisions 11 and 22).** The spectral film at full brightness paints the neutral "reached" moment with the green of the positive status and with the pink and orange of the deficit light. This record proposes the film in the three colors of the light of the page, at the same full strength. The lab keeps the spectral film as its default and has a switch for the proposal. Which one stays?
2. **The form of the pass (decision 22).** The decision states "one pass on the ring and on the edge of the goal card". The wave from the closure point is one pass, but it is not a band that crosses the card. Is the wave inside the decision? The review also reads the light on the edge as a common "border beam" after the film leaves the ring. Does the edge stay?
3. **The caustic color.** The grammar gives a caustic the color of its mark. A pool in a muted tint reads as a shadow in light appearance. Can the caustic of the goal moment have the color of the light?
4. **The lens, and color at rest.** The lens is a new use of the veil: a part with a higher transmission, bound to the funded share. Section 5 lets a ring use the ink or the tint only, and section 9 makes a reached goal neutral. Is more color at rest wanted for a goal, and is the lens the permitted way to it?
5. **The mood of the goal page.** The film, the caustic, and the lens take the mood of the page. On a page with the deficit light they are amber, coral, and pink. Which mood does a goal page have, and does it change when the goal is reached?
6. **The film on a mark that is not a ring (decisions 11 and 22, round 2).** The decisions name "the goal ring". With Focus the film passes on the threads, on the target, and on the edge of the goal card. Does the decision follow the mark?
7. **The icon of section 10.** The row states "the icon scales once". A goal has an optional image and no icon. In the variants the check scales once. Is this the intent?
8. **The contracts that name a ring (round 2).** Section 4 gives the goal tile "a progress ring with what is left", and section 10 states "the ring fills". If the owner takes Focus, these texts need a change, and the compact form of the tile needs a decision ([6.8](#68-recommendation-of-round-2)).

## Not verified

- No variant ran on a device. The haptic cannot play on the Simulator. The frame time of the moment was not measured; only the rest state has meter values.
- The owner did not see a variant, in an image or in motion. Each judgment of this record is from Simulator frames, and the independent review is from the same frames.
- The lens is still. It shows a field of its own at a fixed time, with the neutral mood. No image shows the lens, the film, or the caustic with the surplus mood, with the deficit mood, or with a palette other than Slate.
- The contrast values are estimates. No test checks the percent or the check on the lens.
- The system settings Reduce Motion and Dim Flashing Lights were not set. The lab picker selects the same code paths, and the images of these two forms come from the picker. Increase Contrast, Reduce Transparency, and the text size were set on the Simulator.
- VoiceOver did not run. The AXe tree shows the card as one element with the label "Vacation fund" and the value "92 percent. 1,840 € of 2,000 €. 160 € left".
- A right-to-left layout was not rendered. The code mirrors the origin of the wave and the lean of the film.
- The ring at the size of the Overview tile was not built. The count of the rays must change with the size.
- The fringe of the veil edge of point 3 is not built, so the order of the fringe and the film on the edge is still open (point 5 of [3.6](lumen-elements-plan.md#36-open-after-the-decisions)).
- The Arc keeps the fade of the production ring toward its head. The grammar asks for flat ink, and the plan keeps this ring; this record did not decide between them.
- The independent review did not see the build after the fixes.
- Round 2: the thread marks have the same limits as round 1. No form ran on a device, the owner did not see a form, the independent review saw the first build of round 2 and not the final frames, and no frame meter ran on a thread mark. A thread mark draws more than a ring: 24 threads, one blur in dark appearance, and one gradient fill, one time at rest.
- Round 2: the mood of the goal page is the surplus mood in each image. No image shows a thread mark with the neutral mood (the tint), with the deficit mood, or with a goal at a low share.
- Round 2: a right-to-left layout was not rendered, and the lean of the film does not mirror correctly on a mirrored mark.
- Round 2: the compact form for a widget is not built. [Part 7](#part-7-the-compact-form-for-the-overview-tile-2026-11-29) has the form for the Overview tile.
- Part 7: the compact forms are in a lab copy of the tile, not in the production tile. The copy has the layout, the fonts, and the card of the tile, with synthetic values; its width is about 173 pt, and the production tile was not measured. The statement that the caption of the ring goes below with a long amount comes from this copy.
- Part 7: the compact forms are still. The entrance and the change of the share were not built or seen. No compact form ran on a device or on an iPad, and no frame meter ran.
- Part 7: Reduce Transparency, a right-to-left layout, and VoiceOver were not checked for a compact form. The copy of the tile has no accessibility label of its own. At an accessibility text size the copy keeps two columns and breaks its texts; the production tile has one column and its own heading at that size, so no image of a compact form at that size is evidence.
- Part 7: each image has the palette Slate. No image shows the Strip or the film with another palette.

- Part 8: no test asserts the trigger of the moment; the evidence is one screen recording of the Simulator at 12 frames each second. The forms of the moment for Reduce Motion, Dim Flashing Lights, Increase Contrast, Low Power Mode, and a serious thermal state were not run, and the absence of the moment with hidden amounts was not run.
- Part 8: no physical device and no iPad. The frame rate of the film pass, the haptic, and the look of the film in the colors of the neutral light on a device are not known. VoiceOver did not run; AXe lists the inner texts of the lead beside the combined element.
- Part 8: the owner did not see the production card of the goal page (the percent and the mark, with no name and no amounts) and did not see the page scroll to the card before the moment.

## Code

After the production change (2026-11-29, [part 8](#part-8-production-2026-11-29)):

- `Sources/VeyrandiUI/DesignSystem/LumenGoalMath.swift`: the shape values of the two forms (`LumenGoalShape`) and the math of the mark and of the moment. It has no platform condition and no DEBUG condition. `Tests/VeyrandiMotionTests/LumenGoalMathTests.swift` has its host tests.
- `Sources/VeyrandiUI/DesignSystem/LumenGoalMark.swift`: the paint on the shared thread paint (`LumenGoalPaint`), the drawing of the threads, the lens, the head, and the target (`LumenGoalStrip`), and the view (`LumenGoalMark`).
- `Sources/VeyrandiUI/DesignSystem/LumenGoalMoment.swift`: the film modifier and the layers of the moment.
- `Sources/VeyrandiUI/DesignSystem/LumenTileGoal.swift`: the compact mark of the Overview tile, with the entrance and the change of the share.
- `Sources/VeyrandiUI/Goals/NativeGoalLead.swift`: the lead of the goal page and the trigger of the moment.
- `Sources/VeyrandiUI/DesignSystem/LumenEffects.metal`: the function `lumenGoalFilm`.
- `SnapshotTests/GoalMarkSnapshotTests.swift` and `UITests/NativeGoalMarkTests.swift`: the image cases and the spoken value.

The lab files `LumenLabGoal*.swift`, the lab page `goal`, and its launch arguments are removed; commit `d69e883cb` has the last lab state. The render scripts of the lab rounds are local, in `.local-output/goal/`.
