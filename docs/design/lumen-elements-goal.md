# Lumen elements: the goal ring and the goal moment (2026-11-28)

This record is for the owner and for the agent that builds the goal element. It belongs to the [Lumen elements plan](lumen-elements-plan.md). It is a dated proposal. It changes no rule.

## Question

On 2026-11-28 the owner looked at the goal page of the Lumen lab and put it in the group "write a more suitable and more colorful variant". This record answers two questions. What is wrong with the goal ring and its "goal reached" moment, against the [shared grammar](lumen-elements-plan.md#13-the-shared-grammar) and against plain craft quality? Which form of the element agrees with the system and has more color?

## Method and limits

- The audit read the prototype code (`LumenLabGoal.swift`, the `lumenFilm` shader), the production ring (`LumenTileRing.swift` and its one caller, the Overview goal tile), sections [4](spec/04-modular-dashboard.md), [5](spec/05-cash-flow-and-chart-language.md), [9](spec/09-visual-system.md), and [10](spec/10-motion-and-feedback.md), and the Simulator frames of the plan session (`goal-before-*`, `goal-film-*`, `goal-live-*`).
- The timing values of the audit come from the code and from the settle curve, not from a recording.
- The variants are DEBUG SwiftUI code with synthetic data. They ran on the iPhone 18 Pro Simulator only. No variant ran on a device, and the owner did not see a variant in motion.
- The owner decisions of [3.5](lumen-elements-plan.md#35-owner-decisions-2026-11-28) stay fixed. Where the audit speaks against a decision, the text states it as a question for the owner ([Questions for the owner](#questions-for-the-owner)).

## Summary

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

All images are local, in `.local-output/goal/` of the worktree `lumen-goal-variant-1e661a`. Device: the iPhone 18 Pro Simulator (`43E1A303-3A75-4A22-9001-46435FDA77B1`), iOS 27, Debug build of the final code. The values of the film frames are the eased phase of the pass (`-lumen-lab-film`). `all.sh` in that folder renders the whole set again.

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

## Questions for the owner

1. **The film color (decisions 11 and 22).** The spectral film at full brightness paints the neutral "reached" moment with the green of the positive status and with the pink and orange of the deficit light. This record proposes the film in the three colors of the light of the page, at the same full strength. The lab keeps the spectral film as its default and has a switch for the proposal. Which one stays?
2. **The form of the pass (decision 22).** The decision states "one pass on the ring and on the edge of the goal card". The wave from the closure point is one pass, but it is not a band that crosses the card. Is the wave inside the decision? The review also reads the light on the edge as a common "border beam" after the film leaves the ring. Does the edge stay?
3. **The caustic color.** The grammar gives a caustic the color of its mark. A pool in a muted tint reads as a shadow in light appearance. Can the caustic of the goal moment have the color of the light?
4. **The lens, and color at rest.** The lens is a new use of the veil: a part with a higher transmission, bound to the funded share. Section 5 lets a ring use the ink or the tint only, and section 9 makes a reached goal neutral. Is more color at rest wanted for a goal, and is the lens the permitted way to it?
5. **The mood of the goal page.** The film, the caustic, and the lens take the mood of the page. On a page with the deficit light they are amber, coral, and pink. Which mood does a goal page have, and does it change when the goal is reached?
6. **The icon of section 10.** The row states "the icon scales once". A goal has an optional image and no icon. In the variants the check scales once. Is this the intent?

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

## Code

- `Sources/VeyrandiUI/DesignSystem/LumenLabGoalVariants.swift`: the card, the moment, and the lab controls.
- `Sources/VeyrandiUI/DesignSystem/LumenLabGoalRing.swift`: the drawing of the three rings, the lens, and the film modifier.
- `Sources/VeyrandiUI/DesignSystem/LumenLabGoalMath.swift` and `Tests/VeyrandiMotionTests/LumenLabGoalMathTests.swift`: the ray count, the close, the front of the wave, and their tests.
- `Sources/VeyrandiUI/DesignSystem/LumenEffects.metal`: the new function `lumenGoalFilm`. `lumenFilm` stays for the "Before" entry.
- `Sources/VeyrandiUI/DesignSystem/LumenLabGallery.swift`: one line, `case .goal: LumenLabGoalLab()`.

Launch arguments, after `-lumen-lab goal`: `-lumen-lab-goal before|arc|rays|lens`; `-lumen-lab-film <value>`, where a value from 0 to 1 is the phase of the pass, 1 is the reached state, and a value from -1 to 0 is the close; `-lumen-lab-goal-film field` for the film in the colors of the light; `-lumen-lab-goal-form full|dim|still`; `-lumen-lab-state hidden`.

When the owner selects a variant, the files of the other variants are few: the three rings share one file. Remove the cases that were not selected from `LumenLabGoalDraw`, remove the "Before" entry with `LumenLabGoal.swift`, and remove `lumenFilm` or `lumenGoalFilm`.
