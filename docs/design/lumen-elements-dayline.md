# Lumen elements: the day line (2026-11-29)

Status: a dated design record and a proposal, not a rule. It audits the first prototype of the day line, the hero mark of the Transactions root, it records four new variants, and it records the owner selection of 2026-11-29: [Fringe](#owner-selection-2026-11-29). The variants were DEBUG prototypes with synthetic data. Fringe is in the Transactions root since the change `add-transactions-day-line` of 2026-11-29 (in `main` since 2026-11-30), and the lab page and its code are removed; [Part 6](#part-6-the-production-build-2026-11-29) has the production build, [6.3](#63-rules-of-the-built-mark-that-the-owner-did-not-confirm) has the rules of the built mark that the owner did not confirm, and [6.5](#65-what-stays-open) has the open points. Parts 1 to 5 keep the text of the round, so they name lab code that is in the commits `e8ca98450` and `8b065d52f` and not in the tree. [The Lumen elements plan](lumen-elements-plan.md) owns the shared grammar, the owner decisions, and the first prototype; this record does not change it. [The integration plan](lumen-elements-integration.md) owns the order of the production work. [DESIGN.md](../../DESIGN.md) owns each rule that this record quotes.

## Question

The reserve, the spectrum, the hem, and the current each had an audit and a second round of variants. The day line had the first prototype only. Does the first prototype agree with the system, and which form of the day line agrees with it, keeps the exact reading, and is the index of the list below it?

## Method and limits

- Read: `LumenLabDayLine.swift`, `LumenLabKit.swift`, `LumenLabMath.swift`, the Transactions root as built (`TransactionsRoot.swift`, `TransactionsRoot+Results.swift`, `NativeTransactionsPeriodRow.swift`, `NativeTransactionSummary.swift`), the daily totals of the Over time chart (`NativeOverviewDay`, `NativeOverviewDailyChart.swift`), the Over time rules of [section 5](spec/05-cash-flow-and-chart-language.md), sections 2.1, 2.2, and 4.4 of the plan, and [the reserve record](lumen-elements-reserve.md) as the model of this record.
- Looked at: the device screenshots of the first prototype in `.local-output/lumen-lab/shots/` of the plan worktree (iPhone 17 Pro Max, light and dark appearance), and the new Simulator screenshots that [Evidence](#part-3-evidence) lists.
- References: eight screens of seven finance apps in AppLlama, viewed on 2026-11-29. [Sources](#sources) has the list.
- Each new image is from the iPhone 18 Pro Max Simulator in a Debug build. No variant was seen on a device. The owner looked at six contact sheets of these images and not at the lab.
- The fixed owner decisions of this element are in [2.7](#27-the-fixed-decisions). Each variant keeps them, with the changes that the table names. Two of them were points for the owner: the loop and the response to a tap.

## Summary

1. The first prototype is a small column chart on a hairline. The subject of the mark, the thread of the period, is its weakest stroke, and the mark has less ink than one row of the list below it.
2. Its reading has four defects. One large day makes each other day a dot; a selected day has no readout; a tap scrolls the mark off the screen; and the hidden form and the empty form show nothing of the days.
3. Four new variants are in the lab: Fringe, Pulse, Course, and Loom. They differ in structure, and each has six states, a selection with a readout, a filter of the list, a hidden form, and the mirror for right to left.
4. This record recommended Fringe with the filter and with no loop. The owner selected these three on 2026-11-29.
5. The math of the variants is in types that host tests reach, with 12 tests. No frame time was measured: the selected form is static.
6. The production work needs four answers that the lab does not give. [Part 5](#part-5-the-production-work) has them, and [Part 6](#part-6-the-production-build-2026-11-29) has the answers of the production build.

## Part 1. Audit of the first prototype

### 1.1 What it is

The first prototype is a column chart with a height of 44 pt. A hairline goes across the page. Each day with spending is a straight ink tick of 1.4 pt below the hairline, and each day with income is a stem of 10 pt with a head above it. Today is a filled slot. The page is 400 pt wide on the largest phone, so one day of a month has 13 pt.

| Property | The hero current | The first prototype of the day line |
| --- | --- | --- |
| The stroke that states the subject | A thread: a curve with a gradient, an end, and a fade | A hairline at the guide opacity, the weakest stroke of the system |
| Thread path | Curves that gather and part | Straight vertical ticks at a fixed pitch |
| Color | The income color, the mood colors, and the color of the category that took the money | One ink color at 70 %; the positive color on the income stems; the tint on a selected day |
| Emission in dark appearance | A blurred copy of the lit threads | A shadow on each head only |
| The light of the root | The threads have the mood colors of the page | The lab page is neutral in each state; the mark has no color from the mood |
| Weight on the page | The largest element of the lead | Less ink than one row of the list below it |

The plan states the picture as "one thread across the page is the period". The prototype draws that thread as a guide hairline, so the subject of the mark is the least visible part of it. The grammar permits a gradient that is data, a glow in dark appearance, a head, and the mood of the root for a hero thread. The prototype uses the head only. In the device screenshots a person sees a row of small scratches above a list of large cards.

### 1.2 The reading

The mark must answer one question before a scroll: where is the weight of the period. It must then be the index of the list.

1. **One linear scale to the largest day.** The reach of a tick is 24 pt. In the sample the largest day is 71 EUR and a day of 8 EUR is a tick of 2.7 pt. With one day of 940 EUR each other day is 1.8 pt or less, and the mark shows one tick and a row of dots. The Over time chart had this defect with the salary day, and the owner decision of 2026-10-11 gave it a rule: when the largest day is more than twice the next largest day, the scale fits the next largest day and the largest column has a break and its amount. The prototype does not have that rule.
2. **The income is a flag, and the plan states an amount.** Each income stem has 10 pt. A salary of 2,400 EUR and a refund of 5 EUR are the same mark. This agrees with the income dot of the Over time chart, but the plan states the picture as "the amount that came in".
3. **The mark does not state the difference.** The mood of the Transactions root is the difference of the period. The mark has no part that shows it, and the lab page keeps the neutral light for each state.
4. **A day has no name.** The mark has no date, no week, and no weekday. A person cannot find "the 12th" or "the last weekend" in it. The only place with a name is today.
5. **The slot of today is the largest shape.** It is a filled rectangle of 13 pt by 44 pt, taller than each tick. It states the least.
6. **A day with no records and a day in the future differ by 2 pt.** A future day is a stub of 2 pt. A past day with no records is nothing. In the first days of a month the mark is three ticks and 27 stubs.
7. **The mark is a second copy of the Over time chart.** The plan says so: "It is the Over time chart in one line, with the same data". Each other hero states a relation that no other mark of its root states. The day line states the relation of a chart that the Overview root has, with less precision.

### 1.3 The periods

The Transactions root shows one month at rest. A search or a filter can give a result set of a few days or of some years.

- The prototype gives each day one slot, with no limit. At 365 days a slot is 1.1 pt and a tick is 1.4 pt, so the ticks join in one block. The lab gives the first prototype the same week slots as the new variants, so the images compare the form and not this defect.
- At three days a slot is 133 pt, and the slot of today is a filled block of 133 pt by 44 pt.
- A month with no records is the hairline and the slot of today. The hero of the root is then one line of 1 pt, and the root has no action in it.

### 1.4 Selection and the list

- **A tap target of 13 pt.** One day is 13 pt wide. The smallest target of the platform is 44 pt. A tap selects a day near the finger, not the day that the person wants. The drag corrects this, and the mark gives no cue that a drag exists.
- **A selection has no readout.** The selected tick takes the tint and a head. The date and the two amounts are nowhere. The summary row above the mark does not change.
- **Each slot can be selected.** A day in the future and a day with no records take the selection, and the list has no row for them, so the scroll does nothing. The plan requires a selection haptic "for each day with records".
- **The scroll removes the mark.** A tap moves the list to the day, and the mark leaves the screen with the lead (finding 7 of section 4.4 of the plan). The index works one time for each scroll to the top.
- **The lens is not built.** The plan requires the scrub lens of section 10 on a drag.

### 1.5 Motion

The prototype is static, as the plan decided on 2026-11-28 ("a person opens this root many times a day"). The owner answer of 2026-11-29 in the integration plan lets the hero of a root move in a loop when the motion is data. The prototype has no motion that the audit can judge. With Reduce Motion the form is the same drawing, which is correct.

### 1.6 States

| State | Finding |
| --- | --- |
| A usual month | The form reads as a small column chart. See 1.2 |
| One very large day | One tick and a row of dots. See 1.2, point 1 |
| The first days of a month | Three ticks at the start edge and 27 stubs. The lead is almost empty |
| A long period | No grouping; the ticks join. See 1.3 |
| No records | The hairline and the slot of today. No text and no action |
| Hidden amounts | The hairline and the slot of today. The days with records are not shown, although the list below shows each record with a masked amount. The plan says that a tap on a day still scrolls; the person cannot see which day has a row |
| Incomplete | Not built |
| Selection | The tint and a head; no readout. See 1.4 |
| Light and dark appearance | Ink ticks on the light, pale ticks on the dark. The mood does not reach the mark |
| Increase Contrast | Heavier ticks and a baseline of 2 pt. Correct |
| Right to left | The mark and the scrub mirror. Correct |
| VoiceOver | One static text, "Days of September". The plan requires one adjustable element that speaks the date and the two amounts of each day with records |

### 1.7 Against the four other heroes

On the merged tree the reserve is the wedge of 24 threads with the colors of the pace state, the spectrum is a fan of threads in the category colors, the hem is a curtain of threads with a lit edge, and the current is a bundle that parts. Each of them is a bundle with a free outline, a color with a source, and one loop. The day line is the only hero with no bundle, no color from the data, no curve, and no motion. On the page "Four loops on one page" it would be the one mark that a person reads as a chart axis.

The difference is in part correct. The Transactions root is a tool that a person opens many times a day, and its lead must not push the first record below the first screen. The audit keeps the low height and the quiet rest state. It does not keep the hairline, the linear scale, the selection with no readout, or the ink with no source.

### 1.8 Cost

One `Canvas` with 30 strokes and no loop. It is the cheapest hero. The daily totals exist: the result set of the root has the days with their totals, and the Over time chart has `NativeOverviewDay`. The scroll link needs a section identity for each day in the `List` of the root.

### 1.9 What is correct and stays

- One mark for the days of the period, with the spending below a line and the income above it ("gains rise, losses hang").
- The low height: the mark is a lead of a list, not a chart block.
- A day after today is not data, and nothing extrapolates.
- The scrub and its mirror for right to left.
- The static rest state as the default, until the owner selects a loop.

### 1.10 The references

The reference set is eight screens of seven finance apps. [Sources](#sources) has the list.

- **The index of the days is a calendar.** One app has a month calendar as the lead of its transactions root. A day cell shows the amount in and the amount out, a summary row below the calendar shows Income, Expense, and Balance, and a tap on a day shows the records of that day below the calendar. The mark stays on the screen, because the tap filters the list and does not scroll it.
- **A line of the period with a scrub.** One app has a line for the days of the month. A drag shows a callout with the date and the amounts, and the days after today are a dashed line.
- **The defect of the linear scale is in the set.** One app has a line chart of the days in which one day is a spike and each other day is on the zero line. It is the picture of the first prototype with one large day.
- **The other five screens** show a bar for each month, two bars for income and spending, or a donut. They have no mark for the days.

No screen of the set has one mark that states the weight of each day and is also the index of the list. The nearest answer of the category is the calendar with a filter. The set has eight screens; it does not show that no product has such a mark.

## Part 2. The variants

The lab page `-lumen-lab dayLine` has a native picker with five entries: the first prototype and four new variants. The argument `-lumen-lab-variant` takes `prototype`, `fringe`, `pulse`, `course`, or `loom`. The state picker has six states (`-lumen-lab-state usual`, `largeDay`, `over`, `firstDays`, `long`, `empty`), and the hidden switch stays. The argument `-lumen-lab-board` shows the six states of one variant on one screen, `-lumen-lab-day <slot>` starts with a selected day, `-lumen-lab-tap scroll` selects the scroll response, `-lumen-lab-rtl` mirrors the mark, and `-lumen-lab-day-loop` starts the running light.

The four variants differ in structure. Each one answers a different finding of the audit first.

| Variant | Structure | The finding that it answers first |
| --- | --- | --- |
| Fringe | One thread is the period. The spending of each day hangs from it as a strand; the income rises as a stem | The hairline, the scale, and the ink with no source (1.1 and 1.2, point 1). It keeps the geometry of the first prototype |
| Pulse | One continuous thread goes through each day. Spending bends it down, income bends it up | The stroke: the thread itself is the data, not an axis (1.1) |
| Course | One thread whose height is the difference of the period to that day; a row of ticks is the index | The relation: it states what no other mark of the app states (1.2, points 3 and 7) |
| Loom | One thread for each week; a knot is a day, and its area is the spending | The names of the days: the weekday and the week (1.2, point 4), and the tap target (1.4) |

### 2.1 What each new variant has

- **Slots.** A period of 62 days or less has one slot for each day. A longer period groups its days: seven days for each slot to 434 days, 28 days to 1,736 days, and after that the smallest group that keeps 62 slots or less. The lab year has 53 week slots. A production build must take the slots from calendar weeks and months; the lab counts days.
- **The scale rule of Over time.** When the largest slot is more than twice the next largest slot, the scale fits the next largest slot. The largest slot reaches the end of the scale with a break mark, and its amount is below the mark. A positive amount has a length of 12 % of the reach at least, so a small day is visible. The income has its own scale with the same rule. Course and Loom do not need the rule: Course shows a sum, and Loom shows an area.
- **A color has a source.** A strand, a bend, or a knot goes from ink to the color of the category that took the largest part of that slot. The income is the positive color. With Increase Contrast each mark is ink.
- **The period thread.** The thread has its light from the first day to the end of today, and after today it is a track. A head in the tint is at the end of today. A period in the past has no head. The filled slot of today is removed.
- **Selection.** A tap or a drag selects the nearest slot with records to date. A slot in the future or with no records cannot take the selection. The other slots go to the track opacity, and the selected slot gets a head. A tap on the selected slot removes the selection. The drag has the scrub lens of section 10 and one haptic for each new slot.
- **Readout.** The lead has one caption and three figures: Income, Expense, and Difference of the period. With a selection the caption is the date, and the three figures are those of the slot. The row does not change its height.
- **The response to a tap.** The lab has two responses. "Filter": the list shows the records of the selected slot only, with one button that removes the filter, and the mark stays on the screen. The Transactions root has this filter today (the day token of the calendar). "Scroll": the list moves to the slot, as the plan states, and the mark leaves the screen.
- **Hidden amounts.** The period thread, the head of today, and one equal small mark for each slot with records. No length, no area, no color, and no light. The presence of a record is not an amount: the list below shows each record with a masked amount.
- **No records.** The thread is a track with the head of today, the lead says "No records in September", and one action adds a record.
- **Loop.** One light can run along the thread from the first day to today, in about eight seconds. It shows the direction of the time of the data. It stops with Reduce Motion, with a selection, in the hidden state, and under each stop condition of the current. After the owner selection the light is off by default; the switch "Running light" of the lab page starts it. With no light the form is static, as the plan decided.
- **VoiceOver.** One adjustable element. With no selection it speaks the period and its two amounts. A step back goes to the latest slot with records, and each step moves one slot with records and speaks its date and its two amounts.
- **Right to left.** The mark mirrors, and a touch maps to the mirrored slot.
- **No highlight band.** The day line has no bundle, so a tilt changes nothing, as the plan decided.

### 2.2 Fringe

- **Picture.** One thread across the page is the period. From it the spending of each slot hangs as a strand, and the income rises as a stem with a head. The form is the fringe of a cloth, which agrees with the hem and the curtain of the other roots.
- **What changes from the first prototype.** The hairline becomes a thread with its light to today. A strand has a gradient from ink to the color of its largest category. The scale has the break rule. The slot of today becomes a head at the end of the thread. The hidden form shows the slots with records.
- **Reading.** The length of a strand is the spending of the day on the scale of the period. The longest strand is the heaviest day. The color at the end of a strand says where the money went.
- **Loop.** The light runs along the thread, and each strand gets stronger while the light is above it.
- **Height.** 64 pt: 15 pt above the thread for the income and 40 pt below it for the spending.
- **Limit.** It is still a column chart with better paint. It answers the findings of the paint and the scale, and it does not answer finding 7 of 1.2: it is the Over time chart in one line.

### 2.3 Pulse

- **Picture.** One continuous thread goes through each day of the period. A day with spending bends the thread down and back; a day with income bends it up. A day with the two has the income bend in its first half. A day with no records is a flat part.
- **Reading.** The depth of a bend is the spending of the day, on the same scale as Fringe, with the same break rule. The eye reads the rhythm of the period: the flat weeks, the dense weeks, and the one deep day.
- **Why it is in the set.** It is the only variant in which the thread is the data. Each other variant has a thread as an axis and marks on it.
- **Loop.** The light runs along the bends from the first day to today.
- **Height.** 64 pt: 17 pt above the thread and 38 pt below it.
- **Limit.** A wave of bends reads as a sound wave or a heart trace. That picture has a meaning of its own (a signal in time), and money is not a signal. At 53 or 62 slots a bend is 6.5 pt to 7.5 pt wide, and the bends read as teeth.

### 2.4 Course

- **Picture.** One thread starts at the zero line on the first day. Each income lifts it and each spending lowers it, so its height at a day is the difference of the period to the end of that day. Above the zero line the period has a surplus to that day; below it, a deficit ("gains rise, losses hang"). The thread has the colors of the mood of the root, and a head at today. A row of short ticks at the foot of the mark shows the slots with records; it is the index.
- **Reading.** The end of the thread is the Difference figure of the lead, and its side of the zero line is the mood of the light. The path shows how the difference came: the salary lifts the thread in one step, and the days lower it.
- **Why it is in the set.** It is the only variant that states a relation that no other mark of the app states. The current of the Overview root states the difference as a share; the Over time chart states the days. Course states the difference through the days.
- **Scale.** The thread shows a sum, so one large day is one large step and no break rule is necessary.
- **Loop.** The light runs along the thread to its head.
- **Height.** 72 pt: 50 pt for the thread and 16 pt for the ticks.
- **Limit.** It does not show the spending of one day; a small day is a small step that the eye cannot measure. The ticks state "a record exists" and no amount. With the salary on the first day the thread is a step up and a slow slope, in each month. A month with the salary on its last days shows a deficit for most of its days, which is correct and can alarm.

### 2.5 Loom

- **Picture.** A month is a small calendar of threads: one thread for each week, and seven columns for the weekdays, with one letter above each column. A day with spending is a knot on its thread. The area of the knot is the spending, and its color is the largest category of the day. A day with income has a ring in the positive color. The thread of a week has its light to today.
- **Reading.** The weekday pattern is visible: the weekend knots, the day of the rent. A day has a place that a person knows from each calendar.
- **Scale.** The area of a knot follows the amount, so the diameter follows its square root. One large day does not make the other days small, and no break rule is necessary.
- **Touch.** A day is a cell of 57 pt by 16 pt. The width passes the 44 pt target; the height does not.
- **Long periods.** A period of more than six weeks has one thread with one knot for each slot.
- **Loop.** The light runs along the weeks in reading order.
- **Height.** 16 pt for each week: 84 pt for a month of five weeks and 100 pt for a month of six weeks, plus the row of weekday letters.
- **Limit.** It is the tallest variant, and it is a calendar: the category default of the reference set, and the root has a calendar in a sheet today. An area is a weaker cue of an amount than a length.

### 2.6 The first prototype in the lab

The entry First draws the first prototype with no change in its drawing. The lab gives it the slots of the selected state, so a year shows 53 ticks and not 365.

### 2.7 The fixed decisions

Each variant keeps these decisions of the plan (section 2.2, owner decisions of 2026-11-28).

| Decision | Status in each variant |
| --- | --- |
| The Transactions root has a hero mark for the days of the period | Kept |
| The spending of a day is below the line and the income is above it, and the side is the cue with no color | Kept in Fringe, Pulse, and Course. Loom states the kind with a filled knot and a ring, because a week thread has no room for two sides |
| The mark is ink at rest, with the tint on a selection | Changed in each new variant: the color of a category or of the mood is on the mark, because the grammar says that a color has a source. With Increase Contrast the mark is ink |
| No highlight band and no response to a tilt | Kept |
| A day after today is a ghost stub; today has a quiet slot | Changed: the future is the track of the period thread, and today is a head |
| A tap on a day scrolls the list to that day | Changed by the owner selection: a tap filters the list. The lab kept the scroll as the second response; the production build has no scroll response |
| The mark is static, with no loop | Kept by the owner selection. The answer of 2026-11-29 in the integration plan permits one loop for the hero of a root; the lab has the light behind a switch |
| The summary row of the lead: Income, Expense, Difference | Kept. With a selection the row shows the three figures of the slot |

## Part 3. Evidence

Each file is local and is not in Git. The folder is `.local-output/dayline/` of the worktree `lumen-dayline-variant-2d2601`.

### 3.1 Images

| File | Shows |
| --- | --- |
| `sheets/forms.png` | The five forms with the lead, a usual month, light and dark appearance |
| `sheets/states-light.png`, `sheets/states-dark.png` | The six states of each new variant on one board |
| `sheets/first-states.png` | The six states of the first prototype, light and dark appearance |
| `sheets/touch.png` | For each new variant: a selected day in light and dark appearance, the hidden form, the mirror for right to left with a selected day, and one frame of the running light in dark appearance |
| `sheets/extra.png` | One frame of the running light in light appearance (Fringe and Course), Fringe with one large day, and Fringe with no records |
| `sheets/heroes.png` | The current, the reserve, the spectrum, and the hem of the merged tree next to Fringe and Course, light and dark appearance |
| `sheets/final.png` | The lab after the owner selection: Fringe with no light in light and dark appearance, with Increase Contrast, and at the text size `accessibility-extra-large` |
| `sheets/operated-fringe.png` | Fringe after a tap and after a drag that AXe made on the Simulator |
| `audit/first-plan-evidence.png` | The first prototype on the iPhone 17 Pro Max, from the evidence of the plan |
| `refs/refs-sheet.png` | The eight reference screens |
| `shots/` | The 76 source screenshots |

The loop frames are from the build before the owner selection, in which the light ran by default. The drawing of the light did not change after that build.

### 3.2 What the images show

1. **The first prototype.** With one large day the mark is one tick and a row of dots, as 1.2 states. In the first days it is two ticks and the slot of today. With no records it is a line and the slot.
2. **Fringe.** The weight of each day reads in each state. With one large day the other strands keep their lengths, the large strand has the break mark, and "940 €" is below it. The year is 53 strands and 13 income stems; it is dense and it reads. In the first days the mark is two strands and a long track, which states that the month is at its start.
3. **Pulse.** The form reads as a sound wave. In the year it is a row of teeth, and the eye cannot find one slot.
4. **Course.** The thread is the heaviest stroke of the five forms. In a usual month it is one step and a flat line, so it says little. In the month over the income it is the clearest form: the thread goes below the zero line in the deficit color.
5. **Loom.** The weekday pattern reads. With one large day each other knot is a small dot: a knot is visible, and two small knots cannot be compared. The claim of 2.5 that no break rule is necessary is thus only half correct. The year is one row of knots of almost one size, the weakest state of the set.
6. **Against the other heroes.** The four other heroes are dense bundles of threads with a free outline. Fringe is the lightest mark of the six, and Course is one line. The day line is the quiet hero in each form; no variant is a bundle.
7. **Selection.** The lead shows the date and the three figures of the day with no change of its height. The other strands go to 22 % of the ink; in light appearance they are faint and visible.
8. **Hidden amounts.** Equal marks for the days with records, and masked figures.
9. **Right to left.** The mark, the lead, and the weekday letters mirror.
10. **The running light.** In dark appearance it is a white part of the thread, and the strands near it are brighter. In light appearance it is a darker part of the thread and it is faint, as finding 1 of section 4.4 of the plan states for each loop on a light page.
11. **Increase Contrast.** Fringe is ink only, with heavier strands and stems, and each day stays separate.
12. **Accessibility text size.** At `accessibility-extra-large` the strands are heavier, because the stroke follows the text size, and the mark keeps its height. The three figures of the lab lead do not fit in one row: the word Difference breaks. The lead of the root has its own layout for this size, so the defect is of the lab lead.
13. **No records.** The lab has a gap of about 44 pt between the track and the action, because the mark keeps its full height. A production build must give the empty form a lower height.

### 3.3 Operated

AXe operated Fringe on the Simulator. A tap at the place of 17 September selected that day: the lead showed "17 Sep" with an expense of 71 EUR, and the list showed the one row of that day with the button that removes the filter. A drag from the 3rd day to the 24th day ended with 24 September selected. A tap at the border of two slots selected the slot before the border. The drag of Loom, the scrub lens, the haptic, the scroll response, and the VoiceOver steps were not operated.

### 3.4 Cost

No frame time and no CPU share were measured. The selected form is static: one `Canvas` with one stroke for each slot with records, 62 strokes at most, and it draws again only when the data or the selection changes. The lab mark is in the clock of the lab kit, which draws 30 times each second while the switch "Loops" of the page is on; a production build of the static form must have no clock.

### 3.5 Checks

| Check | Revision | Result |
| --- | --- | --- |
| `build-gate -- mise exec -- swift test --build-system native --jobs 4 --filter LumenLabDayMathTests` | `e8ca98450` | 12 tests in 1 suite passed, exit 0. Log: `host-test-2.log` |
| `xcodebuild build`, scheme `Veyrandi`, Debug, iPhone 18 Pro Max Simulator | `e8ca98450` with the stroke weight of the next commit | `BUILD SUCCEEDED`, exit 0. Log: `build-3.log`. The images of the round are from this build |
| The same build command | `8b065d52f` | `BUILD SUCCEEDED`, exit 0. Log: `build-4.log`. The images of `sheets/final.png` are from this build |
| `mise exec -- ./tools/lint.sh` | `8b065d52f` | Exit 0. Log: `lint-2.log` |
| `python3 -m unittest tools.tests.test_repository_rules` | This record | 7 tests, OK |

[Not verified](#not-verified) has the checks that did not run.

## Part 4. Recommendation

This record recommended Fringe, the filter, and no loop, before the owner looked at the sheets.

- **Fringe**, because it is the only variant that keeps the exact reading of one day, is the index of the list, and stays at 64 pt. It answers each finding of the audit but finding 7 of 1.2: it is still the Over time chart in one line. That is acceptable on this root: the Transactions root has no other chart, and the lead of a tool must be read in one look.
- **Not Pulse**: the wave has a meaning of its own, and it fails in a long period.
- **Not Course** as the lead: it is the best picture of the difference, and it does not show a day. It is a candidate for a different place, for example the Difference card of the Overview root. This record does not propose that change.
- **Not Loom**: it is the best index, and it is the tallest form, and the root has a calendar in a sheet today.
- **The filter**, because the mark stays on the screen, the root has the day filter today, and the nearest reference does the same.
- **No loop**, because the light shows only that time goes forward, the owner reason of 2026-11-28 stands ("a person opens this root many times a day"), and the light is faint on a light page.

## Owner selection (2026-11-29)

The owner looked at the sheets `forms.png`, `states-light.png`, `states-dark.png`, `touch.png`, `heroes.png`, and `first-states.png` in the session of this record, and answered three questions with options.

| Question | Options | Answer |
| --- | --- | --- |
| The form of the day line | Fringe (recommended), Course, Loom, Pulse | **Fringe** |
| The response to a tap on a day | Filter (recommended), Scroll | **Filter**: the list shows the records of that day, and the mark stays on the screen |
| The rest state | Static (recommended), Running light | **Static**: no loop |

The answer on the tap changes one decision of section 2.2 of the plan ("A tap on a day scrolls the list to that day"). The answer on the rest state keeps the decision of 2026-11-28. Section 2.2 of the plan and the [decision log](decision-log.md) have the three answers since the production build.

After the answers the lab started with Fringe, the filter, and no light. The other variants, the scroll response, and the light stayed in the lab as the record of the round, until the production build removed the lab page.

## Part 5. The production work

At the end of the lab round the selected form was not in the production app. This part lists what the production build needed, as the round wrote it. [Part 6](#part-6-the-production-build-2026-11-29) has what the build did with each point.

- **Place.** The lead of `TransactionsRoot`, below the period row and above the record count and the totals of `NativeTransactionSummary`. The mark needs the thread kit of the shared hero kit for its stroke.
- **Data.** The days of the result set with their totals (`NativeTransactionResults.days`), for the month at rest and for the result of a search or a filter. The slots must be calendar days, weeks, and months, not counts of days.
- **The filter.** The day filter of the root exists (the day token of `NativeTransactionQuery`, with its text "No records on this day"). A tap on a day sets it, and a second tap or the token removes it. A slot of a week or a month needs a date range filter.
- **Readout.** The lab changes three plain figures. The root has the tiles of `NativeTransactionSummary`; with the filter the tiles show the totals of the filtered day with no new code, because they read the result set.

Four points have no answer in the lab:

1. **More than one currency.** The totals of the root have one line for each currency. The mark needs one unit for its lengths. The Over time chart uses the reporting currency; the day line can do the same, and it must say so.
2. **The time unit.** With the life time unit the totals show time, not money. The mark must follow the unit of the totals or stay in money.
3. **Incomplete days.** The plan requires a dashed part for the days with no total. The lab has no incomplete state.
4. **The height of the empty form** (point 13 of 3.2).

## Part 6. The production build (2026-11-29)

The change `add-transactions-day-line` puts Fringe into the Transactions root. Its requirements are in the `app-shell` spec (`docs/specs/app-shell.md`); this part states what the build took from the lab and what it changed.

### 6.1 What is built

- **Place.** A row of the list below the period row and above the filter tokens, the record count, and the summary tiles. The period row is the row of the compact root header, with the display unit switch at its trailing end. Search hides the line with the period row.
- **Data.** The rows of the report that the Over time chart uses, in the reporting currency (`NativeFinancialReport`), for the records that the query of the root returns. With a category filter the line has only the rows of that category. The line has its own load with a key that has no day filter, so a tap does not load it again. A book with no reporting currency shows no line. [ADR 0024](../adr/0024-finance.md#veyrandiui-transactions-day-line-data), [ADR 0020](../adr/0020-destinations.md#veyrandiui-transactions-day-line), and [ADR 0019](../adr/0019-design-system.md#veyrandiui-day-line) have the reasons of the code.
- **Period.** The selected month, or the date range of the filters when the range has two ends. A period of more than 62 days has one slot for each calendar week with the first weekday of the locale. A period of more than 366 days, a date range with one open end, and the Draft, Planned, and Dated after today states show no line.
- **Selection.** A tap selects the nearest day with records and sets the day filter. A second tap removes it. A tap on a week sets the date range of the filters to that week.
- **Drawing.** One static `Canvas` on `LumenThreadPaint` of the shared hero kit, with no clock, no band, and no response to a tilt. The values of the lab stay; the [Lumen foundation](overview-visual-foundation.md#components-sourcesveyrandiuidesignsystem) has them as the day line values.

### 6.2 The four open points of Part 5

| Point | Answer of the build |
| --- | --- |
| More than one currency | The lengths are in the reporting currency, as in the Over time chart. An amount that came from a conversion has "≈" in the caption of a large day and "About" in the spoken value |
| The life-time unit | The lengths stay in money, because a length is a share of the period. The caption of a large day and the spoken amounts are absent while the unit is time |
| Incomplete days | A slot that has a record with no rate has no strand and no stem; the thread across it is dashed, and its spoken value is "Incomplete" |
| The height of the empty form | 24 pt: the track and the head of today, above the text "No records in" with the month |

### 6.3 Rules of the built mark that the owner did not confirm

The owner selected the form, the response to a tap on a day, and the rest state. The production build made each rule of this table with no owner answer, because the lab round did not ask the question. Each is the behavior of the app and a requirement of the `app-shell` contract. None is an owner decision, and the decision log does not have them. An owner answer can change each of them.

| Rule of the built mark | Reason of the build | Alternative that the owner did not see |
| --- | --- | --- |
| A drag does not scrub the days. The scrub lens of the lab is not used | Each step of a scrub changes the day filter and loads the list again, and the list has its own vertical and row gestures | A scrub that shows a readout and sets the filter only when the finger lifts |
| A period of more than 62 days shows one slot for each calendar week, with the first weekday of the locale | In a longer period a day slot is narrower than about 6 pt on a compact width, and a person cannot tap one day | Day slots in each period; calendar months for a period of more than about 6 months |
| A tap on a week sets the date range of the filters to that week. The range that the person set before is not kept, and no second tap brings it back | The query has one date range and no filter for a week | A week filter that is apart from the date range and that a second tap removes |
| While the display unit is time, the lengths stay in money. The amount of a large day and the spoken amounts are absent | A length is a share of the largest slot of the period, so the unit does not change the picture; an amount in money does not agree with the time unit of the tiles, so the line gives no amount | Amounts as time in the caption and in the spoken value |
| No line in Search, in the Draft, Planned, and Dated after today states, for a period of more than 366 days, and for a date range with one open end | Search has no period row. The report has only recorded rows and a limit of 366 days. A range with one open end has no last day | An empty thread with a text in place of no line |
| The lengths use the reporting currency while the summary tiles show each currency | One unit is necessary for the lengths, and the Over time chart uses the reporting currency | No alternative was built |
| The light of the Transactions root does not take the difference of the period (the mood, S7 of the integration plan) | The task of this element limited the kit to S5 | The mood of the root from the difference of the selected period |

### 6.4 Tests and what the device look must show

The math and the data of a day have host tests (`LumenDayLineMathTests`, `NativeTransactionDayLineDataTests`). Five snapshot contracts render one board of nine states in light and dark appearance, with Increase Contrast, at the AX3 text size, and right to left (`DayLineSnapshotTests`). One UI test taps a day, reads the spoken value and the Day token, and removes the filter (`NativeTransactionDayLineTests`). The `evidence.md` of the change has each command and its result. In the example book the UI test read "19 days with records" at rest and "Wed, Sep 2, 1 record, Expense 25.00 euros, Income 0.00 euros" for a selected day. AXe shows "nan" for the same element, so AXe is not the evidence of the spoken value; [testing](../testing.md#inspect-the-running-app) has this limit of AXe. The recording verifier has the five snapshot contracts as `DAY_LINE_CASES` in `tools/verify_recording.py`. The debug gallery (`LumenLabGallery.swift`) has no day line page.

No build ran on a device. For the look of the owner (gate 7 of the integration plan), open the Transactions root of a book with records in the selected month, in light and dark appearance. The line has no loop, so gates 4 and 5 (the trace with a loop, the cost of a loop) do not apply; a trace of a scroll of the root with the line on the screen is sufficient. The states to look at: the month at rest, a tap on a day and a second tap, a month with one large day, and Hide amounts.

### 6.5 What stays open

- The owner answer on each rule of [6.3](#63-rules-of-the-built-mark-that-the-owner-did-not-confirm).
- The look of the owner at the built mark on a device (gate 7 of the integration plan) and the scroll trace of the root with the line on the screen.
- A VoiceOver pass of the adjustable element on a device.
- The contrast of a strand that ends in a category color, on the light of the root.

## Not verified

The first item is for the production build. Each other item is for the lab round, and it stays as the round wrote it.

- The production build ran only on the Simulator, with the example book: no device, no VoiceOver, no frame time. The tap on a week, the adjustable action, Search, the life-time unit, and a record with no rate were not operated in the app; the first three have host tests of their logic.
- No variant ran on a device. Each image is from the Simulator.
- The owner selected from contact sheets, not from the lab on a device or in motion.
- No frame time, CPU share, or energy was measured.
- Increase Contrast and one accessibility text size were captured for Fringe only. Reduce Transparency was not captured; the mark has no transparent surface.
- The host tests ran on the commit before the owner selection. The change after it is one switch for the light and the stroke weight; it has no math.
- Reduce Motion was not set on the Simulator. The static form is the form with no light, which the images show; the code stops the light with Reduce Motion through the clock of the lab kit.
- VoiceOver did not run. The adjustable action and the spoken values are in the code, and the step logic has a host test.
- The scrub lens and the haptic were not observed. The scroll response was not operated in this round.
- The drag and the tap were operated on Fringe only.
- The contrast of a strand that ends in a category color, on the light of each mood, was not measured.
- The lab counts days for a slot and uses one synthetic currency.

## Sources

- Code of the round (removed from the tree with the production build): `LumenLabDayLine.swift`, `LumenLabDayMath.swift`, `LumenLabDayPaint.swift`, `LumenLabDayForms.swift`, `LumenLabDayHero.swift`, and `LumenLabGallery.swift` in `Sources/VeyrandiUI/DesignSystem/`; `Tests/VeyrandiMotionTests/LumenLabDayMathTests.swift`; the files that Method names, at commit `4183ed447`. Code of the production build: `LumenDayLineMath.swift` and `LumenDayLineMark.swift` in `Sources/VeyrandiUI/DesignSystem/`, `NativeTransactionDayLine.swift` in `Sources/VeyrandiUI/Finance/`, and `NativeTransactionDayLineRow.swift` and `TransactionsRoot+DayLine.swift` in `Sources/VeyrandiUI/Destinations/`.
- [The Lumen elements plan](lumen-elements-plan.md), sections 2.1, 2.2, 4.1, and 4.4; [the integration plan](lumen-elements-integration.md), sections 4, 6, and 9; [the reserve record](lumen-elements-reserve.md).
- [DESIGN.md](../../DESIGN.md) section 1; sections [5](spec/05-cash-flow-and-chart-language.md), [9](spec/09-visual-system.md), and [10](spec/10-motion-and-feedback.md).
- AppLlama, screens by reference (app id and screen id), viewed on 2026-11-29: `1525179720/oth_qbsdt` (the month calendar of a transactions root), `936422955/oth_rb8tn` (the line of the month with a scrub), `1525179720/oth_o7uuh` (the line with one spike), `486312413/oth_evk2m`, `471112395/oth_wa746`, `6751181747/oth_e0z7p`, `471713959/oth_wte2o`, `1434284824/oth_kt7o1`.
