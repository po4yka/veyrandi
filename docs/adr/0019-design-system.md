# 0019. Decisions in DesignSystem

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiUI: Accessibility

- The words of the due chip carry the meaning. The color does not. (`Sources/VeyrandiUI/DesignSystem/LumenRowPressStyle.swift`)

### VeyrandiUI: Chart geometry

- The strip fraction sets the width only. The text comes from the exact value. (`Sources/VeyrandiUI/DesignSystem/LumenCategoryStrip.swift`)
- The column `value` is a geometry hint only. The tile text carries the exact amount. (`Sources/VeyrandiUI/DesignSystem/LumenTileColumns.swift`)
- The tile share is a geometry hint from 0 to 1. The legend carries the exact percent. (`Sources/VeyrandiUI/DesignSystem/LumenTileShares.swift`)
- The rank share is a geometry hint. The `percent` text is the exact shown value. (`Sources/VeyrandiUI/DesignSystem/LumenTileShares.swift`)
- A share that is not known is not zero. The track is dashed. (`Sources/VeyrandiUI/DesignSystem/LumenTileShares.swift`)

### VeyrandiUI: Day line

- The math of the day line has no platform condition and no SwiftUI type, so the host tests reach each rule of the slots, the scale, and the selection. The drawing is in a different file with the iOS condition. (`Sources/VeyrandiUI/DesignSystem/LumenDayLineMath.swift`)
- The expense side and the income side have a scale each. With one scale, one salary makes each strand a dot. Each scale uses the rule of the Over time chart: when the largest slot is more than twice the next largest slot, the scale fits the next largest slot, and the largest slot gets the break mark. (`Sources/VeyrandiUI/DesignSystem/LumenDayLineMath.swift`)
- A slot with an amount has 12 % of the full length at least. A shorter strand is not visible next to the thread, and then a day with records looks the same as a day with none. (`Sources/VeyrandiUI/DesignSystem/LumenDayLineMath.swift`)
- A period of more than 62 days has week slots. The limit is two months of day slots: above it a day slot is narrower than about 6 pt on a compact width. `lead` is the count of days from the first day of a calendar week to the first day of the period, so each slot is a calendar week and the first and the last slot can have less than seven days. (`Sources/VeyrandiUI/DesignSystem/LumenDayLineMath.swift`)
- A tap takes the nearest slot that has records, not the slot below the finger. A slot can be narrower than a finger, and a slot with no records gives an empty list. (`Sources/VeyrandiUI/DesignSystem/LumenDayLineMath.swift`)
- The mark is one static Canvas that uses LumenThreadPaint only. It has no LumenHeroClock, no band, and no tilt, because the owner selected a rest state with no loop (2026-11-29). (`Sources/VeyrandiUI/DesignSystem/LumenDayLineMark.swift`)
- The drawing starts and ends half a head dot from each edge of the canvas. With no inset the canvas cut the head of today on the last day and the head of an income stem on the first day. The tap uses the same inset, so the slot of a tap is the slot that the person sees. (`Sources/VeyrandiUI/DesignSystem/LumenDayLineMark.swift`)
- A drag does not scrub the days. Each step of a scrub changes the day filter of the list, the list loads again, and the list has its own gestures. The owner did not confirm this rule. (`Sources/VeyrandiUI/DesignSystem/LumenDayLineMark.swift`)

### VeyrandiUI: Gestures

- A tap selects a segment. Scrubbing needs a long press first, so a swipe over the strip still scrolls the page. (`Sources/VeyrandiUI/DesignSystem/LumenCategoryStrip.swift`)

### VeyrandiUI: Goal mark

- The goal mark is not a ring (owner decision 2026-11-29: a ring is the default form of progress and stands apart from the thread marks). A ring shows the share as an angle and keeps a gap at its head below 100 percent. The mark shows the share as the part of a way to one point, so the gap rule has another form: below the target the light stops a fixed length before the target point, and only a reached goal fills the target point. LumenGoalMath.rest holds the rule for the two shapes. (`Sources/VeyrandiUI/DesignSystem/LumenGoalMath.swift`)
- The shape of the mark is a value, LumenGoalShape, with the instances page and tile. One drawing type and one paint draw the two, so the form of the tile cannot drift from the form of the goal page. (`Sources/VeyrandiUI/DesignSystem/LumenGoalMath.swift`, `Sources/VeyrandiUI/DesignSystem/LumenGoalMark.swift`)
- The tile mark has no loop and no timeline. A screen has one hero loop, and on the Overview root that loop is the current. The tile mark moves only with the entrance of its tile and with a change of the share. (`Sources/VeyrandiUI/DesignSystem/LumenTileGoal.swift`)
- A thread with no light has a strength of 0.22, not LumenThreadPaint.dim. The threads come together behind the lens, and at the kit value of 0.4 the part with no light looks heavier than the lit part. The plain paint of Increase Contrast uses the kit value. (`Sources/VeyrandiUI/DesignSystem/LumenGoalMark.swift`)
- LumenGoalMark is Animatable for the tile, where SwiftUI animates the share and the growth. The lead card of the goal page animates the same values itself and removes the animation from the mark. Two animations of one value made the light arrive later than the check. (`Sources/VeyrandiUI/DesignSystem/LumenGoalMark.swift`, `Sources/VeyrandiUI/Planning/NativeGoalLead.swift`)
- The mark mirrors its drawing for a right-to-left reading direction with a scale effect, so the drawing code has one direction. The film of the mark is in the mirrored layer and takes the opposite lean there; the light of the page does not mirror, so the lean stays toward the light. The film of the card edge is not mirrored and keeps its lean. (`Sources/VeyrandiUI/DesignSystem/LumenGoalMark.swift`, `Sources/VeyrandiUI/DesignSystem/LumenGoalMoment.swift`)
- The film of the goal moment has the three colors of the neutral light, not the spectral color of a thin film (owner decision 2026-11-29). The spectral shader divided the color by its largest channel. That gave neon colors with no relation to the light of the page, and each other color in the app has a meaning. lumenGoalFilm has one color path. (`Sources/VeyrandiUI/DesignSystem/LumenGoalMoment.swift`, `Sources/VeyrandiUI/DesignSystem/LumenEffects.metal`)
- The mark has the palette tint in each state and no status color (owner decision 2026-11-29). The words and the target point state the reached goal. (`Sources/VeyrandiUI/DesignSystem/LumenGoalMark.swift`)

### VeyrandiUI: Hem

- The amounts of a LumenHemSnapshot are geometry only. Each text and each spoken value of the net worth history comes from the exact Money of its row. (`Sources/VeyrandiUI/DesignSystem/LumenHemMath.swift`)
- A snapshot can have a net worth and no assets or liabilities, because the capital sources give no sides when a position has an unknown sign. The hem keeps the lit part and the place on the line, and it draws dashed verticals in place of the parts with no light. It does not make up a split. (`Sources/VeyrandiUI/DesignSystem/LumenHemMath.swift`, `Sources/VeyrandiUI/DesignSystem/LumenHemScene.swift`)
- When each amount of the range is zero, the scale has no span. The zero line is then at the foot of the mark, not at its top. (`Sources/VeyrandiUI/DesignSystem/LumenHemMath.swift`)
- The rule for more than 40 snapshots and the rule that starts the sheet at three snapshots count the snapshots of the selected range only. A long history with a short range keeps the full parts and the sheet rule of that range. (`Sources/VeyrandiUI/DesignSystem/LumenHemMath.swift`)
- Each layer of the hem is an equatable Canvas, not a cached picture. The band of the hero kit needs a layer with no state, and the cached pictures of the lab gained about one point of one core. The running light is a gradient mask that moves above the still hot layer, so the loop draws no canvas again. (`Sources/VeyrandiUI/DesignSystem/LumenHem.swift`)
- The range and the range before it are one state value, and `onChange(of: first)` sets the two together. The same change starts the KeyframeAnimator. With two values that changed in different updates, one frame showed the final form before the rays moved. (`Sources/VeyrandiUI/DesignSystem/LumenHem.swift`)
- The hem draws left to right and mirrors as one image for a right-to-left reading direction, as the hero current does. The marker and the window of the running light use `position` with the coordinates of that drawing, so they have a fixed left-to-right layout direction inside the mirror. Without it SwiftUI mirrors `position` a second time, and the marker is at the wrong side. The touch layer is outside the mirror and mirrors the x of a touch itself. (`Sources/VeyrandiUI/DesignSystem/LumenHem.swift`)
- A tap selects a snapshot. A scrub needs a press of 0.25 s first (a long press before a drag with no least distance), so that a swipe on the mark is not a scrub. A swipe that starts on the mark scrolls the page; `NativeCapitalHemTests` checks it on the Capital root and on the net worth page. The work on the light optics found that this gesture form on a card stopped a scroll on the Simulator, and the card has a system long press recognizer for that reason. The hem keeps the SwiftUI form, because the check found no such problem on the mark. (`Sources/VeyrandiUI/DesignSystem/LumenHem.swift`)
- With hidden amounts the tracks come from a layout of equal snapshots. The mark then shows no ratio and does not show which month is incomplete. A hold with hidden amounts sends no touch to the light optics. (`Sources/VeyrandiUI/DesignSystem/LumenHemScene.swift`, `Sources/VeyrandiUI/DesignSystem/LumenHem.swift`)
- The dotted guide of a selection is a stroke with a dash of 0.01 pt and a round cap, which gives round dots. Its period is the period of the guide of NativeChartValueMarker. (`Sources/VeyrandiUI/DesignSystem/LumenHemScene.swift`)
- Known limit: the hem is on the Capital root and on a pushed page of Overview, and the two have no light optics. The limit of the band in the hero kit applies: no band of a tilt shows, and the touch that the hem sends at the start of a hold starts no ring. (`Sources/VeyrandiUI/DesignSystem/LumenHem.swift`)

### VeyrandiUI: Hero current

- A hero loop outside a scroll view gets no visibility change, so it starts as visible. (`Sources/VeyrandiUI/DesignSystem/LumenHeroClock.swift`)
- LumenHeroThreads.speed uses max(0, pace), which gives 0 for a value that is not a number. (`Sources/VeyrandiUI/DesignSystem/LumenHeroMath.swift`)
- LumenHeroThreads.split gives each part the whole threads of its share. The leftover threads go to the parts with the largest remainders, so the counts add up to the thread total. (`Sources/VeyrandiUI/DesignSystem/LumenHeroMath.swift`)
- max(0, value) turns a value that is not a number into 0. (`Sources/VeyrandiUI/DesignSystem/LumenHeroMath.swift`)
- With equal remainders the earlier part gets the thread. (`Sources/VeyrandiUI/DesignSystem/LumenHeroMath.swift`)
- A least count takes threads from the part that has the most, one at a time, so the counts still add up to the thread total. When the threads cannot give each part its least count, the split stops and keeps the total. (`Sources/VeyrandiUI/DesignSystem/LumenHeroMath.swift`)

### VeyrandiUI: Hero current performance

- The glow is not part of the flow frames. A blur for each frame costs too much. (`Sources/VeyrandiUI/DesignSystem/LumenHeroFlow.swift`)
- LumenHeroCurrentGlow is a separate drawing. It changes only with the difference, the drawn part, and a press, so no frame of the flow has a blur. (`Sources/VeyrandiUI/DesignSystem/LumenHeroFlow.swift`)
- One Canvas draws all threads in one layer. Threads with the same light are one stroke, so a frame has few strokes. (`Sources/VeyrandiUI/DesignSystem/LumenHeroFlow.swift`)
- A canvas draws on the main thread and waits for it. At 30 frames each second the main thread has no idle time, so the canvas draws asynchronously. The frame is a value with no main-actor state, and the closure is @Sendable. (`Sources/VeyrandiUI/DesignSystem/LumenHeroFlow.swift`)
- The gradient of each thread does not change with the time, so the paint makes the 24 gradients one time for each data change, not for each frame. (`Sources/VeyrandiUI/DesignSystem/LumenHeroCurrentPaint.swift`)

### VeyrandiUI: Hero kit

- LumenLoop holds the time of a hero loop, as it does for the light, so the app has one loop clock. LumenLoopGate holds the stop conditions of a hero loop: on screen, scene active, no cover above its page, Reduce Motion, Low Power Mode, and a thermal state of serious or critical. It reads the power and the thermal state when it appears, not when it is made, because a view makes the gate again for each frame. (`Sources/VeyrandiUI/DesignSystem/LumenHeroClock.swift`)
- The page light stops in a serious or critical thermal state also (owner decision 2026-12-01): on 2026-11-30 the device went to a critical state while the light continued to draw. `LumenLoop.Conditions` is the one rule for the page light and a hero loop, so the two cannot differ again. It replaces a function with five conditions for the page and the type `LumenLoop.Hero`, which added the thermal state for a hero only. The rule is a type and not a function, because the lint limit of a function is five parameters. The DEBUG gallery of the light optics gives `hot: false`, because a trace of it in a hot device must show the moving light; a hero band in a sample card of the gallery has its own gate and stops in that state. (`Sources/VeyrandiUI/DesignSystem/LumenHeroMath.swift`, `Sources/VeyrandiUI/DesignSystem/LumenLight.swift`)
- LumenHeroPace holds the speed of the loop and keeps the loop time of the moment of a speed change. A frame that the view draws before the change still has the old speed, so a new pace does not make the threads jump, also not for one frame. (`Sources/VeyrandiUI/DesignSystem/LumenHeroMath.swift`)
- The highlight band is a gradient of a fixed shape above the thread layer in one compositing group. A tilt moves the gradient and draws no canvas again. (`Sources/VeyrandiUI/DesignSystem/LumenHeroBandLayer.swift`)
- In light appearance the band removes a part of the threads with the destination-out blend mode. In dark appearance it adds a masked copy of the thread layer with the plus-lighter blend mode, because no blend mode can make a layer more opaque than it is. The two results are the values of LumenHeroBand.strength. (`Sources/VeyrandiUI/DesignSystem/LumenHeroBandLayer.swift`)
- With no tilt source, with no live tilt, with Reduce Motion, or with Increase Contrast, the band modifier returns its content with no compositing group, so the picture is the one without the kit. Apply the band to a layer that has no state: the branch gives the layer a new identity. (`Sources/VeyrandiUI/DesignSystem/LumenHeroBandLayer.swift`)
- The hero mirrors its layer for a right-to-left reading direction, so the band takes the opposite lean there and moves with the device, not with the layout. (`Sources/VeyrandiUI/DesignSystem/LumenHeroBandLayer.swift`)
- In dark appearance the band draws its layer a second time below a mask while a tilt is live. The current draws its running lights in the thread layer, so it draws that layer two times for each frame then. A new hero keeps its thread layer still, draws it only on a data change, and draws its running lights in a layer above the band. (`Sources/VeyrandiUI/DesignSystem/LumenHeroBandLayer.swift`)
- Known limit: the band needs lumenOpticsResponses in the environment. LumenOpticsPage sets it only on a root with the light optics, which is the Overview root in a compact width; the two DEBUG galleries set it also. On each other root the band modifier draws no band. LumenOpticsPage makes its responses with no motion source, so the tilt stays zero and the app draws no band on Overview also. (`Sources/VeyrandiUI/DesignSystem/LumenHeroBandLayer.swift`)
- Known limit: while the loop gate stops the band (off screen, scene not active, Low Power Mode, a hot thermal state), the band stays at its last place. It does not go away. (`Sources/VeyrandiUI/DesignSystem/LumenHeroBandLayer.swift`)
- The loop gate reads the cover of its page from `LumenCover`, an observable object that `LumenPageBackdrop` holds and gives to its content in the environment value `lumenCover`. The probe that stops the light sets it, so a hero loop and the light stop below a sheet or an alert and start again together. The gate has no probe of its own, because a second probe is a second source that can disagree with the first. The cover is an object and not a plain environment value, because a mark reads the gate also outside a view update: the goal mark reads it in the task of its moment, where a plain environment value keeps the state from the start of the task, and the film of the moment did not play after the sheet closed. The object has only the cover of the page. The light stops also on a page that is in a sheet, because that page draws no light; a hero in a sheet is in view, so that condition is not in the object. With no page backdrop above it the gate reads no cover, which keeps the loops of the DEBUG galleries and of a test host. `LumenLoop` is in `LumenHeroMath.swift`, which has no platform condition, so a host test reaches the stop conditions and the loop time. (`Sources/VeyrandiUI/DesignSystem/LumenLight.swift`, `Sources/VeyrandiUI/DesignSystem/LumenHeroClock.swift`, `Sources/VeyrandiUI/DesignSystem/LumenHeroMath.swift`)
- The loop of the current is in a `GeometryReader` with the height outside it. The closure of a timeline makes new values for each frame; a layout modifier or the band modifier in it marks the layout of each parent as changed, and on the Overview page, which is not lazy, SwiftUI then examined the layout of the page 30 times each second (28 % of one core on the iPhone 17 Pro Max, 16 % to 17 % with the reader). The size of a reader does not come from its content, so the change stops there. The band can not go around the clock: that costs the same as before. Keep layout out of the closure of `LumenHeroClock` for a hero on a page that is not lazy, or give the clock such a boundary; the [device gates](../design/lumen-elements-integration.md#11-device-gates-2026-12-01) have the traces. (`Sources/VeyrandiUI/DesignSystem/LumenHeroFlow.swift`)
- Known limit: LumenHeroClock has no environment value that stops each hero loop. The enabled argument stops one clock and gives the time nil. A snapshot test of a hero has no switch of the kit for the still form. (`Sources/VeyrandiUI/DesignSystem/LumenHeroClock.swift`)
- Known limit: LumenThreadPaint.dim is one value for each thread with no light, with no second level. (`Sources/VeyrandiUI/DesignSystem/LumenThreadPaint.swift`)
- Known limit: LumenThreadPaint.run has one form. The length of the light is a fixed part of its track, and a lit part shorter than 3 pt draws no light, so a short thread has a short light or no light. (`Sources/VeyrandiUI/DesignSystem/LumenThreadPaint.swift`)
- Known limit: LumenThreadPaint takes the scaled line of the view and has no upper limit for it. A hero that must stay fine at a large text size limits the value itself. (`Sources/VeyrandiUI/DesignSystem/LumenThreadPaint.swift`)
- The lab gallery takes the motion source of the app and holds one LumenOpticsResponses for its pages. The lab tilt controls move these responses, so a kit band in the lab follows the controls, and VeyrandiUI imports no Core Motion. A held tilt has the least value that is not zero on its second axis, because a lean of exactly zero is read as no tilt. (`Sources/VeyrandiUI/DesignSystem/LumenLabGallery.swift`)
- Shortcut: LumenOpticsResponses has no value that tells if the tilt is live. A lean of exactly zero on the two axes is read as no tilt, and the band is not drawn. While the tilt is not live, the band reads it two times each second, not for each frame. Replace the two with a value of the responses when the light optics give one. (`Sources/VeyrandiUI/DesignSystem/LumenHeroBandLayer.swift`)

### VeyrandiUI: Liquid Glass layout

- The glass is an effect of the content, not a background. A glass container draws its glass above each view that is not glass, so a glass background would cover the text. (`Sources/VeyrandiUI/DesignSystem/LumenSurface.swift`)
- The floating glass takes no touch. A touch outside the controls of the element reaches the content below. (`Sources/VeyrandiUI/DesignSystem/LumenSurface.swift`)

### VeyrandiUI: Localization

- The translation keeps its word order. The first place where the shown value stands takes the lead attributes. A translation that does not show the value as given uses the base attributes only, so the phrase never loses text. (`Sources/VeyrandiUI/DesignSystem/LumenPhrase.swift`)

### VeyrandiUI: Lumen colors

- Lumen.tile mixes the color into the opaque card color, not into the veil. The veil changes with the aurora behind it. (`Sources/VeyrandiUI/DesignSystem/Lumen.swift`)
- The account monogram has no color of its own. Identity colors belong to categories, and a category color on an account would read as a link between them. (`Sources/VeyrandiUI/DesignSystem/LumenAccountMonogram.swift`)
- An overspend uses only the negative color, so a change never uses it. A change that needs a look uses the warning color. (`Sources/VeyrandiUI/DesignSystem/LumenTileDelta.swift`)

### VeyrandiUI: Lumen light

- The neutral mood has no mint, because mint tells a surplus. Its third stop is a sky blue that no other mood has. (`Sources/VeyrandiUI/DesignSystem/Lumen.swift`)
- Each stop limit is 92 percent of the alpha at which the secondary ink still has 4.5:1 contrast. Calculate the values again when a stop, the page, or the secondary ink changes. (`Sources/VeyrandiUI/DesignSystem/Lumen.swift`)
- The hero current threads are graphics, so each keeps 3:1 contrast on the page in every mode. The aurora stops do not. (`Sources/VeyrandiUI/DesignSystem/Lumen.swift`)
- LumenLoop counts only the time in which the loop runs. A loop that stops and starts again continues from the frame at which it stopped. (`Sources/VeyrandiUI/DesignSystem/LumenLight.swift`)
- The field time goes up for 14400 seconds and then down again, so the Float argument of the shader stays exact and the pattern never jumps. (`Sources/VeyrandiUI/DesignSystem/LumenLight.swift`)
- Page text can be at each place below the bars, so no curtain strength is more than 1. (`Sources/VeyrandiUI/DesignSystem/LumenLight.swift`)
- A color on the near-black page shows more than a pastel on the light page, so dark mode uses a part of the strength. The neutral mood uses a smaller part, because a root with no month state is quieter than Overview. (`Sources/VeyrandiUI/DesignSystem/LumenLight.swift`)
- Text on the open page keeps 7:1 at the Increase Contrast strength. LumenAuroraContrastTests checks it. Lower the value when a text color or a stop changes and the test fails. (`Sources/VeyrandiUI/DesignSystem/LumenLight.swift`)
- The system dims the tint of each view below a presentation. LumenCoverProbe uses tintColorDidChange to detect that a sheet, alert, or menu covers the page. (`Sources/VeyrandiUI/DesignSystem/LumenLight.swift`)
- The light of a card makes its shader arguments only while the card draws. A card that is far from the viewport keeps its timeline: a timeline that stops and starts again has a new phase, and the display then shows 60 frames each second in place of 30. (`Sources/VeyrandiUI/DesignSystem/LumenOpticsLight.swift`)
- The page light and each card keep their own `TimelineView`. One observable clock for the page, which one timeline moves, was tried on 2026-12-01. It keeps each loop in one phase and stops the work of a far card, but a change of an observable value outside an update goes through a layout pass of UIKit, which costs as much as the clock saves. (`Sources/VeyrandiUI/DesignSystem/LumenOpticsLight.swift`)

### VeyrandiUI: Lumen list surface

- A part of the section veil that joins a neighbor extends past the row, and the row clips it. The lit edge then runs around the section, not around each row. (`Sources/VeyrandiUI/DesignSystem/LumenListSurface.swift`)
- The system reports the swipe-open state from iOS 27. An earlier system keeps the part of the section shape, with a square end, while the row is open. (`Sources/VeyrandiUI/DesignSystem/LumenListSurface.swift`)

### VeyrandiUI: Lumen surface

- The Lumen card has no shadow, because a shadow shows through a translucent fill. (`Sources/VeyrandiUI/DesignSystem/LumenSurface.swift`)
- A card counts as entered when 15 percent of it shows, so a tall card at a large text size is never left faded on screen. (`Sources/VeyrandiUI/DesignSystem/LumenSurface.swift`)
- The content of a card is one geometry group. SwiftUI draws the views of a scroll content that have no group as one flat list of layers, and a loop that changes one layer of the page makes SwiftUI examine each entry of that list for each frame. On the Overview root, which is not lazy and has each block of the page in that list, this cost 3.5 % of one core for the page light and as much for the hero loop (iPhone 17 Pro Max, 2026-12-01). With the group the content of a card is one entry, and the cost is 0.7 %. The group is around the content and not around the card, so the light of the card, which changes for each frame, is not in the group. A compositing group costs the same, but it changes how the content fades and blends; a geometry group changes only how an animation of the position or the size of the card reaches the content. The [device gates](../design/lumen-elements-integration.md#correction-of-the-page-light-2026-12-01) have the traces. (`Sources/VeyrandiUI/DesignSystem/LumenSurface.swift`)

### VeyrandiUI: Money display

- LumenFigureParts shows the exact value and does not round. (`Sources/VeyrandiUI/DesignSystem/LumenMoneyText.swift`)
- A hidden amount keeps the currency symbol in locale order and shows four bullets with no sign. A negative sign is U+2212, and the sign takes the role of the digits (owner decision 2026-11-22). (`Sources/VeyrandiUI/DesignSystem/LumenMoneyText.swift`)
- An estimate gets a "≈" mark and a no-break space before the parts, in the symbol role. A hidden amount gets no mark. (`Sources/VeyrandiUI/DesignSystem/LumenMoneyText.swift`)
- The Double passed to numericText is an animation hint only. The text stays the exact amount. (`Sources/VeyrandiUI/DesignSystem/LumenMoneyText.swift`)
- The Double passed to the text transition is an animation hint only. The text stays the exact amount. (`Sources/VeyrandiUI/DesignSystem/LumenTripFigure.swift`)

### VeyrandiUI: Reserve

- The math of the reserve is in a file with no view and no platform condition, so a host test reaches it. Its amounts are plotted values and are geometry only. (`Sources/VeyrandiUI/DesignSystem/LumenReserveMath.swift`)
- The count of lit threads is the remaining part of the limit, rounded to the nearest thread. It is one or more while an amount remains, and 23 or less after the first spending, so that the first expense and the last remaining amount each show. The count below the baseline has the same rounding, with one thread at least and eight at most, so the mark has a known largest height. (`Sources/VeyrandiUI/DesignSystem/LumenReserveMath.swift`)
- A thread has the part of the limit at the middle of its row, which agrees with the rounding of the lit count. A thread goes out at the least amount above that part, because an amount of exactly the part rounds to a lit thread. The lowest thread has the whole limit as its part. (`Sources/VeyrandiUI/DesignSystem/LumenReserveMath.swift`)
- The thread edge is a monotone cubic curve through the total of each day, with the harmonic mean of the two rises as the slope at a day. The curve does not go back between two totals, and a day with no spending is level. A plain cubic curve goes above a total after a large day, and a thread would then end two times. The end of a thread is the place where the curve reaches its part, found by 32 halvings inside the day that took the part. (`Sources/VeyrandiUI/DesignSystem/LumenReserveMath.swift`)
- A track ends on the day on which the even pace line takes its part. The line is straight between the ends of two days, so a planned payment takes its threads inside its own day. With no line the even pace is one straight line across the period. (`Sources/VeyrandiUI/DesignSystem/LumenReserveMath.swift`)
- A data change animates two numbers, the total and the limit. `settling(total:limit:)` puts the moving total on the last day, not below the total of the day before, and scales the even pace line with the limit. The view holds no earlier state, and an interrupted change starts from the picture on the screen. A change of an earlier day has no path between two pictures and shows at once. (`Sources/VeyrandiUI/DesignSystem/LumenReserveMath.swift`, `Sources/VeyrandiUI/DesignSystem/LumenReserveMark.swift`)
- The mark has five layers: the glow (dark appearance only), the tracks with the traces and the exact curve, the lit threads, the threads below the baseline, and the running lights. Only the lights are in the hero clock, and their canvas draws off the main thread. The layer of the lit threads has no state and no light, as the band of the hero kit needs. (`Sources/VeyrandiUI/DesignSystem/LumenReserveMark.swift`)
- The threads below the baseline are a canvas of their own with the size of their zone, from the place where the spending passed the limit to today. The ink bleed grows from the leading edge of its layer, so the edge of that layer must be the crossing point. (`Sources/VeyrandiUI/DesignSystem/LumenReserveMark.swift`, `Sources/VeyrandiUI/DesignSystem/LumenReserveScene.swift`)
- The mark holds the ink bleed while the person cannot see it ([ADR 0045](0045-shaders.md)). A probe view reports a cover when a sheet dims its tint or when it has no window, which is the state of a different tab and of a row that the list removed. The cover of the page (`LumenCover`) has only the dim of a sheet or an alert. The hold ends the long duration after the cover goes away, so that the sheet is off the screen before the growth starts. (`Sources/VeyrandiUI/DesignSystem/LumenReserveMark.swift`)
- The lights of the threads below the baseline wait for the same hold. Without it the frames of the UI test showed dots of light on threads that were not there yet. (`Sources/VeyrandiUI/DesignSystem/LumenReserveMark.swift`, `Sources/VeyrandiUI/DesignSystem/LumenReserveScene.swift`)
- The light of a thread below the baseline has the track of the whole lit width, not of its own length. With its own track a short thread is below the least length of a kit light and gets no light. The result is a light that shows on a short thread for a part of each turn only. (`Sources/VeyrandiUI/DesignSystem/LumenReserveScene.swift`)
- The view limits the scaled line to 2.6 pt, and the pitch follows the line from 4 pt to 6 pt. With no limit the 24 threads join at a large text size. (`Sources/VeyrandiUI/DesignSystem/LumenReserveMark.swift`, `Sources/VeyrandiUI/DesignSystem/LumenReserveScene.swift`)
- The dim part after a selected day is an opacity mask on the whole mark, so one view dims each layer and the lights. (`Sources/VeyrandiUI/DesignSystem/LumenReserveMark.swift`)
- With hidden amounts the look has no thread ends and no overspend, so each thread is a track from the first day to its end on the even pace, and the mark shows no amount. (`Sources/VeyrandiUI/DesignSystem/LumenReserveScene.swift`)
- The environment value `lumenReserveStill` stops the clock of the mark for a snapshot test, because the hero kit has no switch for a still form. (`Sources/VeyrandiUI/DesignSystem/LumenReserveMark.swift`)
- Known limit: the Planning root has no light optics, so the band of the hero kit does not show on the reserve. (`Sources/VeyrandiUI/DesignSystem/LumenReserveMark.swift`)
- Known limit: a spent thread has no category color, and a planned payment has no dashed line. NativeBudgetPace gives the spending of a day as one amount and gives no list of planned items. (`Sources/VeyrandiUI/DesignSystem/LumenReserveScene.swift`)

### VeyrandiUI: Right-to-left layout

- The hero current draws left to right and mirrors as one image for a right-to-left reading direction. (`Sources/VeyrandiUI/DesignSystem/LumenHeroFlow.swift`)
- In a right-to-left layout SwiftUI moves a Text with a TextRenderer to the right by the sum of the leading and the trailing display padding. The chip renderer has no horizontal display padding there. The end of the light can then clip at the end of a line in a right-to-left sentence. (`Sources/VeyrandiUI/DesignSystem/LumenChipRenderer.swift`)
- The chip plan takes its direction from the place of the name relative to the glyph, and the renderer finds the runs after the chip by their place, not by their order in the line. The order of the runs of a line is not the reading order in a right-to-left sentence. (`Sources/VeyrandiUI/DesignSystem/LumenChipPlan.swift`, `Sources/VeyrandiUI/DesignSystem/LumenChipRenderer.swift`)

### VeyrandiUI: Sentence chip

- The bead is a solid disc of the category color with a thin rim on the lit side. The lab drew a glass bead: a body gradient, an inner light, a colored edge, a reflection, a copy below the glyph, and a focus spot on the capsule. The owner saw it in the production sentence on 2026-11-29 and said that it looks generated and out of the style of the app. Do not add these layers again. (`Sources/VeyrandiUI/DesignSystem/LumenChipPaint.swift`)
- The light of the chip uses the dark appearance value of the category color in the two appearances: it is lighter than the body and reads as light that went through it. The peak in dark appearance is 0.44, not the 0.60 of the lab, because the white name had 3.3:1 on the lightest dark surface. The values are also in the token source, the token gate checks the contrast, and a host test compares the two copies. (`Sources/VeyrandiUI/DesignSystem/LumenChipPaint.swift`)
- The flat fill of Increase Contrast and Reduce Transparency mixes the colors in the device color space. The token gate composites in sRGB, and the default perceptual mix gives another color than the one that the gate checks. (`Sources/VeyrandiUI/DesignSystem/LumenChipPaint.swift`)
- One value, fill, selects the ground of a chip from the form and the tone, and the open end of the light comes from the same value. A chip with the neutral tone returned the translucent system fill before the form was read, so it stayed translucent with Reduce Transparency. A neutral chip uses the dark value of the Uncategorized color as its lit color, the rule of a category, so the token gate checks the name on its flat fill. (`Sources/VeyrandiUI/DesignSystem/LumenChipPaint.swift`)
- The text renderer of the chip and the bold glyph text are in the design system and not next to SummarySentence. The repository rules permit a blur and a bold weight only there. (`Sources/VeyrandiUI/DesignSystem/LumenChipRenderer.swift`)
- The horizontal display padding of the renderer follows the text size. The end of the light is 0.38 of the text size after the name, so a fixed value of 8 pt clips it at an accessibility text size. (`Sources/VeyrandiUI/DesignSystem/LumenChipRenderer.swift`)
- The front of the cast uses the progress to the power of 1.8. The settle curve starts fast, and a front that follows it passes the chip in the first tenth of a second. (`Sources/VeyrandiUI/DesignSystem/LumenChipPlan.swift`)
- The span of the front is the distance from the bead to the far end of its line, so each letter of a long line changes before the cast ends. (`Sources/VeyrandiUI/DesignSystem/LumenChipRenderer.swift`)
- During a cast the old bead fades in the last part of its turn. The new bead covers it only when the two are at the same place; with another layout, or with a new sentence that has no chip, the old bead would stay complete and then leave in one frame. (`Sources/VeyrandiUI/DesignSystem/LumenChipPaint.swift`)
- On a line after the chip line, the old text fades out before the new text fades in, so two amounts are not at one place. Before the chip, the new words show at once and the old words fade under them, so equal words do not move. (`Sources/VeyrandiUI/DesignSystem/LumenChipPlan.swift`, `Sources/VeyrandiUI/DesignSystem/LumenChipRenderer.swift`)
- The sticker shadow of the trip cover has a radius of 3. The prototype blur is 6 pt, and SwiftUI measures a shadow by its radius, which is half of the blur. (`Sources/VeyrandiUI/DesignSystem/NativeStickerShadow.swift`)

### VeyrandiUI: Spectrum

- The math of the spectrum is in a file with no view and no platform condition, so a host test reaches it. (`Sources/VeyrandiUI/DesignSystem/LumenSpectrumMath.swift`)
- The hidden form gets only the count of the groups and gives each group an equal weight, so its geometry cannot show a share. (`Sources/VeyrandiUI/DesignSystem/LumenSpectrumMath.swift`)
- A touch selects a group only within 22 pt of its threads. A touch in the empty area between the prism and the labels opens no category. (`Sources/VeyrandiUI/DesignSystem/LumenSpectrumMath.swift`)
- The mark has three canvases: the glow, the threads, and the light. Only the light canvas is in the hero clock and draws for each frame; the blur of the glow and the gradients of the threads draw for a data change only. The band is on the thread canvas, so the glow has no band. (`Sources/VeyrandiUI/DesignSystem/LumenSpectrum.swift`)
- Each point of each thread is a part of one animatable vector, so an interrupted period change starts from the places on the screen. The light runs only while the vector is equal to its end value, so no front runs along a thread that moves. (`Sources/VeyrandiUI/DesignSystem/LumenSpectrum.swift`, `Sources/VeyrandiUI/DesignSystem/LumenSpectrumPaint.swift`)
- A thread takes the color of its new group at the start of a period change. The canvas gets one `Color` for each group and resolves it. A color that the view resolved from its environment, for a change of the color over time, had the values of the wrong appearance. (`Sources/VeyrandiUI/DesignSystem/LumenSpectrumPaint.swift`)
- The hold and drag is on the fan only, and the tap is exclusive before it, as on the category strip. A simultaneous gesture on the whole mark stopped a scroll of the page that started on the mark. With the exclusive tap, a swipe that starts on the fan scrolls the page, and a UI test holds this. (`Sources/VeyrandiUI/DesignSystem/LumenSpectrum.swift`, `UITests/NativeAnalyticsRootTests.swift`)
- The fan is hidden from accessibility, and the label of each group is the button. A second element on the fan gave two buttons for one group. Known behavior: the fan takes a tap on its whole area, so a tap on it while a menu is open closes the menu and opens a category. This is the behavior of the platform and the fan has no code against it: on the iOS 27.0 Simulator the tap that closes a menu also operates a system button below it, and the label button of a group opened its category in that state. (`Sources/VeyrandiUI/DesignSystem/LumenSpectrum.swift`)
- The button style of a label only reports its press, so a press fades the other groups and the mark keeps no selection. (`Sources/VeyrandiUI/DesignSystem/LumenSpectrum.swift`)
- The fan draws left to right and mirrors as one image for a right-to-left reading direction. The tap handler mirrors the place of the tap; the hold and drag reads the vertical place only. (`Sources/VeyrandiUI/DesignSystem/LumenSpectrum.swift`)
- A ranked list replaces the fan when a group would rise at 45 degrees or more. A large text size that is not an accessibility size makes the rows that high, and steeper threads come nearer to each other than one pitch. (`Sources/VeyrandiUI/DesignSystem/LumenSpectrum.swift`)
- With hidden amounts at an accessibility text size the mark has no groups. The equal groups would be too steep for the rows of that size, and a ranked list would have no value to show. (`Sources/VeyrandiUI/DesignSystem/LumenSpectrum.swift`)
- The mark limits the scaled thread line to the pitch less 0.5 pt. The pitch of 2.3 pt does not follow the text size, and at an accessibility text size the line was wider than the pitch, so the neutral threads of a state with no group were one solid block. (`Sources/VeyrandiUI/DesignSystem/LumenSpectrum.swift`)
- In a row of the ranked list, the fixed vertical size is outside the frame with the minimum height. Inside it, the rows were on top of each other at an accessibility text size. (`Sources/VeyrandiUI/DesignSystem/LumenSpectrum.swift`)

### VeyrandiUI: SwiftUI animation

- The label entrance is a modifier without the label type, so that type stays out of the animation closure. (`Sources/VeyrandiUI/DesignSystem/LumenCategoryStrip.swift`)
