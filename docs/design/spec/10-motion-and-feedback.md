# 10. Motion and feedback

This file holds section 10 of the [Veyrandi design](../../../DESIGN.md) router.

Motion is soft and spring-like. It explains cause, selection, changed data, and
navigation continuity. Conventional interactions use native motion. Custom motion
is local, interruptible, and tied to a state transition. Follow
[Apple Motion guidance](https://developer.apple.com/design/human-interface-guidelines/motion).

**Frequency gate.** Before you add custom motion, find how often a person does the
action, then name its purpose: preserve context, show selection, explain changed
data, confirm a completed action, or mark a rare moment. Motion with no purpose is
not added. When the frequency is not clear, use the lower motion level. The owner
decisions in this section are not gated again.

- **Many times a day** (tab switch, back, scroll, keyboard, list return): platform
  motion only.
- **Several times a day** (press, row selection, toggle): native control feedback; a
  custom effect stays under 150 ms.
- **Sometimes** (sheet, save, hide or show amounts, mode switch): the motion in the
  table below.
- **Rarely or once** (goal reached, first account saved): a richer moment is permitted.

**Owner decision (2026-11-22, Lumen wins):** the motion of the
[Lumen foundation](../overview-visual-foundation.md#motion) is current on a screen
that shows the light, and that document is the one home of its values. It has
four exceptions to this section:

- The aurora and the hero mark of a root are loops. They are exceptions to "no
  decorative loops" and to stable chart marks, with the stop conditions of the
  Lumen foundation. **Owner decision (2026-11-29):** only the hero of a root
  moves in a loop. Each other mark moves only as the result of an event.
  **Owner decision (2026-12-21):** the net worth history of the Capital root
  has no loop: with its neutral fill a running light read as an artifact.
- A Lumen card enters the viewport with a scroll transition. It is an exception to
  the platform-only level of the frequency gate and to "no reveal on first view"
  of section 4.
- The hero placeholders have the `lumenShimmer` loading pulse. It is an exception
  to static placeholders (this section and section 13).
- The Lumen durations and scales are not in the token table below.

**Owner decision (2026-11-28):** the light and the veil will respond to the tilt
of the device, to a touch, and to a scroll
([light optics](../overview-visual-foundation.md#light-optics)). This reverses
the verdict of 2026-10-17 against a device motion read for these two layers
only; a cover and a chart mark get no parallax. Reduce Motion, Low Power Mode,
and a serious thermal state stop each response. **Owner decision (2026-11-29):** the speed of a scroll does
not move the light. The first build made the folds lean with that speed; the
light then jumped to each side, and the owner rejected it. The light stays in
place while its page scrolls (section 9), and a card changes as it moves under
the light. The Overview root in a compact width has the responses to a tilt
and to a touch (2026-11-29). The App target reads the device motion sensor
only while the light moves; the values stay in memory, and the privacy review
found no permission, no manifest entry, and no stored value. A tap adds no
haptic. **Owner decision (2026-12-01):** Settings has one switch, "Tilt and
touch effects", below the Haptics switch, on by default. While it is off, the
tilt response, the touch response, and the read of the motion sensor stop; the
light continues to move. The tilt follows the orientation of the interface, and
the hero threads of the Overview root have the highlight band of a tilt.

**Owner decision (2026-10-04):** "soft and spring-like" means a soft spring with no
overshoot for figures, chart marks, layout, and sheets. Only selection indicators
and the goal-reached moment use a small bounce (SwiftUI bounce 0.1). Inspect new custom
effects when their behavior or timing changes; routine edits need no device tuning.

**Owner decision (2026-11-13):** the settle token stays a timing curve, the settle
curve of the token table, in the native build. "Spring-like" names
the feel of the motion, not the mechanism. A spring that keeps velocity is considered
again only for a custom gesture that settles on release.

**Owner decision (2026-12-23):** a thread mark and a scene
([section 9](09-visual-system.md#threads-and-scenes)) move only as the result of an
event, on the settle curve. **Design defaults:** an event is a selection, a saved
change, or a result that arrives; the opening of a screen is not an event, except the
welcome of the first launch ([section 12](12-setup-spaces-and-privacy.md)). The drawing
settles in the Lumen duration (0.9 s) at most. One object that crosses a scene can move
for about 2 s. With Reduce Motion the old drawing fades to the new one in the reduced
duration. The loop of a root hero, the entrance of a Lumen card, and the moment when a
goal is reached keep their own rules in this section.

**Design defaults:** the table applies the owner decision on motion.

| Interaction | Standard motion | Reduce Motion equivalent |
| --- | --- | --- |
| Card to detail | Source-linked expansion or native navigation | Native reduced transition or short fade |
| Dashboard reorder | Native list reorder; menu moves settle without overshoot | Immediate position update with clear target |
| Palette change | Local color transition and updated preview | Immediate palette change |
| Cash flow mode | Summary, scope, and controls stay; the old chart fades out and the new one fades in inside the chart frame; the frame height changes without overshoot; no grow from zero and no stagger, except that the Over time columns rise from the baseline on the stagger token after a switch to Over time or a period step (2026-10-11) | Immediate chart replacement or short fade |
| Period/filter change | Title, scope, and marks change together; marks reshape from old to new values without passing through zero, except the Over time columns, which rise from the baseline after a period step (section 5); slow data shows a neutral loading state; the latest input wins | Immediate values and selection update |
| Card to trip page | **Owner decision (2026-11-11):** the context card opens the trip page with a zoom from its cover over the medium duration on the settle curve, with no overshoot; the cover scales as one and Back reverses the zoom | The system reduced transition |
| Category branch to its page | On Analytics, the native zoom from the label of the branch; Back reverses it | Cross-fade |
| Category selection | Emphasis of the selected part and linked records | Static selection and text explanation |
| Chart scrub | While the finger is down on the Over time chart, a 36 pt lens above the axis magnifies the columns around the selected day by 1.35 with a hairline rim; the marks outside do not move (owner decision 2026-10-17: the one exception to stable chart marks). On a line chart, such as net worth, a selected value shows a 24 pt round marker of floating glass on the line, with a solid dot in the tint at its center and a dotted guide down to the baseline (owner decision 2026-11-23). The marker moves with the finger at once and stays in the plot, so it never covers the readout. The lens and the marker appear and leave on the fast duration; the readout stays the source of truth, and VoiceOver reads the readout, not the marker. Hidden amounts show no marker and no guide | No lens. The marker fades in and out in the reduced duration, with no movement or scale |
| Budget over the limit | When a save or a Cover flips the main budget from within to over its limit, the part of the reserve below the baseline grows once from the crossing point over the medium duration with an irregular leading edge (the ink bleed). The growth starts when the person can see the block: while a sheet covers the root, or the block is off screen, the growth waits, and it starts the long duration after the block is visible again (owner decision 2026-11-30); a first view, a sync, an import, or a rate change shows the final state; the envelope rows update at once (owner decisions 2026-10-17 and 2026-11-29) | Immediate final state |
| Budget reserve | **Owner decision (2026-11-29):** the reserve of the Planning lead is the hero loop of its root. A light runs along each lit thread and along each thread below the baseline, with a speed from the spending against the even pace; only the lights draw in the loop. A change of the spending or of the limit moves the level of the last day and the limit to their new values on the settle curve; a change of an earlier day shows at once. The room below the baseline opens and closes with the same motion. A tilt changes a lit thread by 25 % at most and does not change a track | No light runs; each change shows its final state at once |
| Categories cloth | **Design default (2026-12-24):** opening the report starts no motion. A selection moves the band of the category to the base, brings in its color, and grows it to the height of the plot on the settle curve over the long duration; the band goes to the base in one direction, and the other bands keep their size and their contact, go up together through the top of the plot, and fade. A new selection during the move starts from the present picture. While a finger moves the end of the period, the cut, the marker, and the figures follow it with no curve; a selection haptic marks each day. The marker and its guide appear and leave on the fast duration. A release brings the cut back to the last counted day over the medium duration. A filter or a period change shows the new report with no motion of the bands from the old one | The bands and the cut change at once; the row plate fades |
| Holding result | A changed price, trade, or corporate action reshapes the threads of the holding from the old to the new counts over the long duration on the settle curve, together with the value above them; a change that the person saves plays once after its sheet closes. A tap on a part dims the other parts with a fade. No motion on first view | The new values at once; the old threads fade to the new threads in the reduced duration |
| Amount update | Only the changed digits of a headline figure roll to the new value; a change from the person's save plays once when the sheet closes; a sync, import, or rate change animates only a visible figure; a sign, currency, unit, or Incomplete change crossfades the whole figure; progress marks move with their figure; no motion on first view, tab return, space change, or show after hidden mode | Immediate final value |
| Chip change | **Owner decision (2026-11-29):** when the chip of a summary sentence changes while the sentence stays on screen in the same state, the chip cast plays once over the long duration on the settle curve, with no overshoot: the bead turns as a ball to the new color, the new light replaces the old light, and the name and the text after it change letter by letter behind one front; no cast on first view, in hidden mode, or on a change of state; no loop, because only the hero of a root moves in a loop | The new chip shows at once |
| Account balance level | **Design default (2026-12-23):** a saved record, correction, or reconciliation bends the level line of the account page once from the old line to the new line on the long duration. The bend starts at the first changed day and moves to both ends, and the digits of the balance roll at the same time. While a sheet covers the page, the bend waits. A reconciliation with no difference draws one ring from the end dot. | The old line fades to the new line in the reduced duration; the new balance shows at once, with no ring |
| Hide or show amounts | Hide replaces values and marks at once; show returns the hero, the sentence values, and the tile figures through the frost reveal (a 6 pt blur under a transient monochrome grain that clears over about 0.2 s) while the chart marks and captions fade in over about 0.2 s (owner decision 2026-10-17); a hide stops a running show | Immediate change in both directions |
| Display unit change | **Owner decision (2026-11-27):** one band of light in the first `life` color starts at the unit switch and grows to the edges of the screen over the Lumen duration; the aurora changes to or from the `life` mood under it; each block of values takes its new unit when the band reaches it; one medium impact at the start. It is the one effect that covers the whole screen, and it runs only during the change. The return runs the band back to the switch | The values and the light cross-fade; no band. Low Power Mode uses the same cross-fade |
| Card height | When hiding or showing amounts shortens or lengthens a card, the card animates to its new height over the medium duration on the settle curve, with no overshoot, and the content below moves with it (owner decision 2026-10-15); catalogs and renders show the final state | Immediate height change |
| Space change | The old content leaves at once; the new content appears as one unit | Immediate replacement |
| Space marks in Settings | **Owner decision (2026-12-23):** the mark of the space shows the change of the space. Design default: a tap on the mark of another space opens the ring of that mark into its woven pattern, while the mark of the space before folds into a ring, on the medium duration and the settle curve. The space opens when the marks settle, and a tap on a different mark before that replaces the choice. When the space does not open, the marks go back from the position on the screen. No motion on first view, and no loop | The old mark fades to the new one in the reduced duration, with no movement |
| Eye of Hide amounts in Settings | The lid of the eye closes or opens on the short duration when the amounts change to hidden or shown | The eye changes at once |
| App lock | The opaque cover appears at once; after authentication the page returns through the frost reveal over about 0.2 s (owner decision 2026-10-17) | Immediate cover and removal |
| Context opening | Continuity between cover/summary and detail | Static cover and native reduced transition |
| Manual entry | The sheet opens with the standard motion, and the form is its first content, with no push (owner decision 2026-12-22). A pressed category chip scales to 0.97 on Fast. Extend the amount underline from the leading edge on focus. Draw the category outline on Fast. Reveal a category conflict on the settle curve. | Standard reduced navigation and immediate local feedback |
| Financial preview | Update the schedule when dates change. Merge the two balance markers only when the balances match. Keep the actual values available immediately. | Static dates, amounts and comparison |
| Confirmed save | After success the form closes and the new row enters the list at its place, with the undo banner (owner decision 2026-12-16, section 6). The result can give one success haptic. | The row shows at its place with no movement, with the same haptic setting |
| First record of an empty month | After the save, when the entry sheet is closed, the threads of the empty month let go of the new mark one time, from its day to the two ends of the full-width day line, and the line takes its full strength behind them. The line then draws back and the date of the row shows. The motion has the long duration, and the Lumen duration for the first record of the book. The row, the summary, and the spoken value are final before the motion starts | The final state at once |
| Country selection | **Owner decision (2026-12-22):** after a change of the country in the life-time profile, the flat scene of the country rises behind the ground line on the long duration, and one object moves across it for about 2 s. **Owner decision (2026-12-23):** the scene then stays as a still picture. It plays one time for each change; a first view shows the still picture. A new selection moves the old scene down on the medium duration before the new one rises | The old scene fades out and the new scene fades in, in the reduced duration, with no movement; no scene at an accessibility text size |
| Rule passage | When a person saves a classification rule or opens it in the list, a light for one record enters from the edge of the card and stops behind the mark of the last condition. It then takes the color of the category and goes to the disc of the category, which fills. The two parts use the settle curve and end in the Lumen duration (0.9 s); the passage plays one time. Each mark answers as the light goes behind it. A first view, an archived rule, and hidden amounts show the still thread (2026-12-23) | The still thread with its filled disc; Low Power Mode uses the same form |
| Subscription review | **Design default (2026-12-23):** after the save of a "No", the beads of the subscription leave the thread of the question one after another, on the stagger token, and hang on the thread of Could save, whose beads move together to make room. The yearly total rolls to its new value at the same time. After a "Yes" the beads fade at their place. The old name and costs leave in the fast duration, and only then the next name enters from the trailing edge, so two texts never cross. The answer buttons keep their place, and the content stays at the top edge when the height of the card changes. The result gives one success haptic. A failed save moves nothing | Nothing moves. The marks and the total have their new state at once; the beads on their new thread, the next name, and a new row enter with a fade |
| Template fields | On the Templates page, an open field of a record is a dashed thread. When the form of a new or changed template closes after a save, the dashes of each filled field close to a line from the mark to the last field over the Lumen duration, the line fades, and the value appears on it from the leading edge. It plays one time for each save; the opening of a page, a canceled form, or a restart shows the final values. A field that the template does not fill keeps its dashes (design default, 2026-12-23) | The dashes fade out and the values fade in over the reduced duration, with no movement |
| Plan path | The page with no plans shows its full drawing at once. After the person saves the first plan and the form closes, the thread of the selected action becomes the mark of the plan row and the other threads go back to the dot while the card closes to the height of the row, on the long duration and the settle curve; then the rest of the page shows on the medium duration (2026-12-24) | The plan row shows at once, and the drawing fades to the mark in the reduced duration |
| Purchase wait | After a change of the waits, when the sheet is closed, only the thread of the changed wait moves, one time, in the Lumen duration on the settle curve: a decided thread goes in its own lane to the decision line and then continues (bought) or turns back (skipped), a reopened one returns by the same path, a new one comes in from the leading edge, and an extended one gets a shorter lit part. The other open threads keep their lanes, and the "Not spent" figure rolls with the thread. The passage of time alone gives no motion, and a first view shows the still mark (2026-12-24) | The old thread fades to the new one in the reduced duration, and the figure changes with no roll. Low Power Mode shows the same |
| Purchase patterns | After an answer is saved, the next dashed loop of its group is drawn one time, and for "Not worth it" the first loop with no fill gets its fill; an answer from the review sheet plays after the sheet closes. A deleted record takes its loop away. A selection of another group reshapes the threads in place. Each has the long duration and the settle curve. The count, the percent, and the spoken value are final before the motion starts. No motion on first view (2026-12-24) | The old loops fade to the new loops in the reduced duration |
| Independence plot | A valid input or a trial cost moves the two lines, their meeting point, and the time axis from the presented result to the new one, over the long duration on the settle curve; the time and the amount left roll their changed digits. The lines keep one meeting point in each frame. The target label fades out on one side of its line and in on the other side; it does not cross the line. A new input starts from the presented state. No motion on first view (2026-12-24) | The new result at once |
| Restore from Trash | **Design default (2026-12-23):** after a restore, the loop of the record goes back into the thread of the Trash page, one time, with `Motion.lumen`. When the last loop goes back, the thread becomes straight. The thread keeps its place. When the row is gone, the text of the empty state fades in below it. Then one dashed loop, the free place for a record, fades in on the straight thread. A first view, a sync, and a final removal show the still picture | The returned loop fades out in the reduced duration, with no movement. After the last restore, the empty state with the dashed loop shows at once |
| Goal reached | Once, when the person's own confirmed funding reaches the target and the goal is on screen as the save surface closes: the light goes the last part of the way to the target point of the goal mark, a checkmark replaces the percentage and scales once, and one film pass of 1.5 s in the colors of the light of the page crosses the mark and the edge of the goal card; a rate change, sync, import, or later first view shows the static reached state. Dim Flashing Lights, Increase Contrast, and Low Power Mode remove the film pass. The goal mark of the Overview tile has no loop: it moves with the entrance of the tile and with a change of the funded share | Static reached state with its date |
| Lumen press and tile | The press scale of a card and a row, and the lit slab of a pressed tile, follow the [Lumen foundation](../overview-visual-foundation.md#motion) (owner decision 2026-11-22: "Lumen wins" covers them) | As the Lumen foundation states |
| Light in a transition | **Owner decision (2026-11-22):** each page of a navigation stack has its own light, and the light moves with its page in a transition, as an ordinary background does. On iPad, a split view has one light behind its columns, and a page in a column has no light of its own (section 9, iPad). **Owner decisions (2026-11-23):** the aurora loop also runs on a pushed page, as on a root; while a sheet is open, the light of the page below stays visible and its loop stops, and it continues from the same frame when the sheet closes. | The light of the old page cross-fades to the light of the new page with no movement, in the reduced duration; the loop does not run |
| AI package preview | Local highlighting of changed fields; per-change results after Apply | Before/after text and static emphasis |

### Icon motion and interactive feedback

Use modest icon feedback for a selection, a relevant touch action, or a changed
state. Inspect native feedback first; do not add a second press effect to a control
that already supplies it. Frequent actions need restraint. Provide the same action
and visible state through keyboard, pointer, and assistive input where applicable.

Animate a whole Lucide icon with native SwiftUI scale, rotation, position, or
opacity changes. Motion within the icon requires prepared native shapes or
separate layers, or a custom symbol with the required animation annotations.
An ordinary SVG does not gain SF Symbols effects automatically. Choose richer
sequences for a small set of meaningful events, such as a trip, a saved expense,
or an achieved goal. Do not loop category icons as decoration.

Feedback must follow the actual state: show save success only after the save
succeeds. Handle interruption, rapid repeated actions, cancellation, and task exit
without stale or repeated feedback. An animation never blocks a financial action;
canceling the visual effect does not undo a confirmed operation.

With Reduce Motion, show a static final icon and clear state, or use a small fade
when it helps explain the change. Remove nonessential spatial, spring, path, and
3D movement.
Meaning remains available without movement or haptics. Inspect new custom motion
on a representative affected screen; expand to iPad when its layout or input differs.

Present final calculated values to accessibility and actions immediately. A visual
transition does not determine a financial result or delay saving. Errors and
cancellation have clear states without relying on motion or haptics.

### Haptics

**Design defaults:** a haptic follows the result of an action.

| Result | Haptic |
| --- | --- |
| A durable save succeeds | Success |
| Validation blocks Save; the helper message shows and focus moves to the field | Error |
| The person scrubs a chart | Selection |
| Typing, navigation, Add, chips, toggles, day selection, and native controls | Only the native feedback |

A haptic plays once for each result and stays on with Reduce Motion. Meaning never
depends on a haptic.

**Owner decision (2026-10-05):** Settings has one Haptics switch, on by default. It
controls all haptics that Veyrandi adds and plays a sample when the person turns it on.
Native control feedback follows the system setting.

Use no decorative loops; financial text and chart marks remain stable, except under
a held finger on a chart (the scrub lens above) and for the Lumen exceptions at the
start of this section.
A processing indicator may loop only while its owning workflow is active. **Owner decision (2026-10-17):** the indicator follows the input kind. A text or voice run shows the monochrome particle marks (the Thinking Orb). A document run (a receipt, a photo, a bank file) shows the scan sweep instead: one hard-edged band in the label color at 12 % that crosses the document in about 1.2 s and repeats while the run is active, and that stands still at 40 % with Reduce Motion. Both come with a readable, localized status and an optional native
Cancel action. Stop scheduled drawing when inactive, offscreen, or backgrounded;
Reduce Motion uses a static representative frame. The indicator does not measure
progress, own work, or delay outcomes. Difference card loading retains its static
placeholders. [Section 13](13-state-and-recovery-design.md#waits) gives the form
of each other wait. Development galleries are available only in DEBUG builds. Respect
Reduce Transparency and Increase Contrast with readable surfaces. Exact spring
tuning and timing require real-screen inspection; this baseline does not claim
measured frame rates. The motion tokens below are review values that the
inspection can tune.

### Motion tokens

**Design defaults:** every custom transition reads these tokens and no other
duration or curve, except the Lumen motion (the exceptions at the start of this
section). The table below holds the values. A native build names them
once and tunes them on the device.

| Token | Value | Use |
| --- | --- | --- |
| Fast | 0.12 s | A readout or a content crossfade |
| Short | 0.2 s | A fade, a menu, a show after hidden mode, the app lock cover |
| Medium | 0.35 s | A travel or a frame change |
| Long | 0.45 s | A sheet; the chip cast |
| Reduced | 0.1 s | The one crossfade left when Reduce Motion is on |
| Stagger | 0.018 s per item | The delay between the Over time columns when they rise (section 5) |
| Settle curve | cubic-bezier(0.22, 0.61, 0.36, 1) | Every move without overshoot |
| Select curve | spring, bounce 0.1 over Medium | A selection indicator only; the small bounce above |
| Menu start scale | 0.92 | The scale a menu grows from |

## Continuous motion

Use this rule in all five roots and their shared components. Keep system navigation,
sheets and controls. Give each custom transition one cause and one visible anchor.
For example, the list moves under the week in Planning → Upcoming. The opening
closes before the week contracts. The first payment stays in the list throughout.

1. **Follow the input.** Derive one progress value from the current distance in
   the local viewport. Give each property its own interval. Use `Motion.phase`
   for a smooth start and stop. Keep the measured curve of a specific shape
   where it exists. During a drag, do no work on a timer and add no spring.
2. **Keep the object.** Preserve the identity of a row, chart or figure. Move
   the existing shape and change its scale before detail fades. A tap can
   start a settle. A second tap changes the destination from the visible
   position. Scope the animation to the object that changed.
3. **Keep the data true.** Update the readout and its accessible value together.
   During a new calculation, use a disabled placeholder for the previous
   layout only in a compatible scope. Do not expose old values to actions,
   export or VoiceOver. Discard a late response. A change of book or amount
   visibility takes effect at once. A visual completion never commits a payment.
4. **Check the return.** Test both directions, a reversal during travel,
   cancellation and Reduce Motion. Check each iteration frame by frame on
   a dedicated iPhone Simulator and a dedicated iPad Simulator. Compare the
   same distance in each direction, including the first and last frame.
   [Motion review](../../../.agents/skills/ios-motion-review/references/review-method.md)
   defines the evidence. Keep the [Lumen values](../overview-visual-foundation.md#motion)
   in the foundation.

| Screen | What stays in place | What changes |
| --- | --- | --- |
| Overview | Period, figure and mode picker | The plot crossfades while its frame settles. Cards enter with the scroll. |
| Transactions | Day line, record identities and the open pane | Apply the new list in one update after a filter, a save or an undo. |
| Planning | Week and dated payments, budget track, goal target | Follow the scroll or the selected day. Play the goal finish only for a confirmed crossing. |
| Capital | Identity of each snapshot and the current readout | Interpolate the range and the scale together. Keep the zero of the chart meaningful. |
| Analytics | Report layout and category identities | Reshape the spectrum for the new period. Clear a press when it ends or the category leaves. |

## Checks

[Rules and their checks](../../rules.md) maps the rules of this document to these checks:
[`direct-haptic`](../../rules.md#source-rules), [`ai-sparkle-symbol`](../../rules.md#source-rules), [`motion-tokens`](../../rules.md#repository-rules).
