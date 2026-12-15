# Lumen elements: integration into the app (2026-11-29)

Status: a dated record and a proposal, not a rule. It follows the [Lumen elements plan](lumen-elements-plan.md) and the five element records. The owner asked for it on 2026-11-29, together with the merge of the element branches into `main`. Nothing of this record is built: each element is still DEBUG code in the Lumen lab.

## Question

The lab has a selected form for five elements. How do these forms become production screens, in which order, with which shared code, and what must be decided first?

## 1. What is on main after the merge

This section is the state of 2026-11-29, before the integration. On 2026-11-30 the lab has 11 files with about 1,950 lines: the pages of the spectrum, the hem, the goal, and the day line left it with their production marks. [Section 10](#10-state-of-the-integration-2026-11-30) has the state after the integration.

The lab is `Sources/VeyrandiUI/DesignSystem/LumenLab*.swift`: 29 files with about 5,800 lines, each in a DEBUG condition, with 44 host tests in 5 suites. The app opens it with the `-lumen-lab` argument.

| Element | Place in the app | Selected form | Record | State of the decisions |
| --- | --- | --- | --- | --- |
| The reserve | The lead of the Planning root | Wedge, with the thread edge and a pitch of 4 pt | [reserve](lumen-elements-reserve.md) | Each question has an owner answer. The motion of a data change is not designed |
| The spectrum | The lead of the Analytics root | Form A, the prism fan, with the soft thread treatment | [spectrum](lumen-elements-spectrum.md) | Nine owner answers. The record has nine build steps |
| The hem | The lead of the Capital root | The Sheet | [hem](lumen-elements-hem.md) | Built on 2026-11-29 (change `build-hem-on-capital-lead`). Gates 4, 5, and 7 are open |
| The sentence chip | The summary sentence of each root that has one | The bead with the light trail (look J) and a cast of 0.45 s on a category change | [chip](lumen-elements-chip.md) | The direction is accepted. About eleven points are open, and no dated decision names the final look |
| The goal mark | The goal tile of Overview, the goal page | Focus: 24 threads through a lens to one target point, with one pass of 1.5 s | [goal](lumen-elements-goal.md) | The form is selected. The mark is not a ring, and sections 4 and 10 require a ring. The compact form for a tile and a widget is not decided |
| The day line | The lead of the Transactions root | Fringe, selected on 2026-11-29; in the app with the change `add-transactions-day-line` | [The day line record](lumen-elements-dayline.md) | A tap filters the list, and the line is static |
| The current | The lead of the Overview root | Built in production | [plan R8](lumen-elements-plan.md#r8-the-hero-current) | The slow wave waits for the owner. It is the most expensive loop |

Also in the tree, from another line of work: the light optics field (`LumenOptics*.swift`, about 1,000 lines, gallery argument `-show-light-optics`) with its own tilt filter and device motion read (its scroll response was removed on 2026-11-29: the light stays in place while its page scrolls).

## 2. Principles

1. **Lab code is the evidence, not the product.** A production element is new code in `Sources/VeyrandiUI/DesignSystem`. It takes two things from the lab: the math types that have host tests, and the measured values. It does not take the lab pages, the presets, the launch arguments, or a drawing type that a record calls throwaway.
2. **One element, one bounded change.** Each element changes the contract of a root, so each gets one change as the [development workflow](../development-workflow.md) states: the rule text of the sections first, then the code and the spec update in one commit, then the evidence. The change replaces the old mark in the same change. The app keeps no second path and no switch between the old mark and the new mark.
3. **The shared code comes first.** Four elements are thread bundles. Today each has its own band, its own loop clock, and its own paint. A production element must not copy them a fifth time.
4. **The lab gets smaller with each element.** When an element ships, its lab variant goes in the same change. One lab page stays for it: the production component with the synthetic presets, for a review and for a measurement.
5. **A device trace is a gate.** The plan measured that a hitch table alone does not show a lost frame. Each element has the gate values of [section 6](#6-gates-for-each-element) before it replaces a production mark.
6. **The heroes do not wait for the light.** A hero is ink on the open page. It needs the light optics only for three inputs: the tilt, the mood of the root, and the glow layer. Each has a value today, so the two lines of work go in parallel.

## 3. Shared work before the first element

| # | Work | Why | Size |
| --- | --- | --- | --- |
| S1 | **One highlight band.** One production type draws the band as one composited gradient above a thread layer, with no redraw of the canvas | The lab has four band types (the first kit, the reserve, the fan, the hem). The first one lost one third of the frames. The spectrum record found the composited form; no device trace confirms it | M |
| S2 | **One band limit.** One constant with one owner value | Three values exist: 30 % as the shared start value (the hem, in the decision log), 25 % for the reserve, and 15 % on the threads with a band on the glow layer for the spectrum. See [section 7](#7-conflicts-between-the-records) | S, after a look on the device |
| S3 | **One tilt source.** The heroes read the tilt from the light optics responses | The tree has two reads of the device attitude: `App/NativeLightOpticsMotion.swift` of the light optics and the DEBUG read of the lab in `App/VeyrandiApp.swift`. The Tilt effects switch of Settings must stop one source | S |
| S4 | **One loop clock.** One type owns the stop conditions of a hero loop: on screen, scene active, Reduce Motion, Low Power Mode, and the thermal state | The current, the first kit, and each element have a copy. The thermal state is only in the lab copy | S |
| S5 | **One thread kit.** The stroke set, the head, the running light for the two appearances, and the mood colors of a thread | The paint of the reserve, the fan, the hem, and the goal are four files with the same idea. The running light in light appearance needs one answer, and each record gave its own | M |
| S6 | **One hand-off modifier.** The fall of a hero when it leaves the top of the screen | The three values are literals in the Overview hero, and the hem lab has a copy | S |
| S7 | **The mood of a root from its hero.** `LumenRootBackdrop` takes the state of the hero of its root | Owner decision 7 of the plan. Planning has three states by the pace; Capital reads the sign of the net worth | S for each root, with its element |
| S8 | **The thread split in a shared place.** `LumenHeroThreads.split` moves out of its iOS file, with a parameter for the least count | The spectrum, the reserve, and the goal need it in host tests | S |

S1, S3, S4, S5, and S6 are one change with no visible effect: the current is their first user, so its picture must stay equal, pixel for pixel, in the snapshot tests. This change is also the place to make the current cheaper: it costs 23 % to 26 % of one core, about two times the cost of the reserve prototype.

## 4. The elements

The paths of this table are below `Sources/VeyrandiUI/`.

| Order | Element | Production files that change | Data that it reads | What is not there today |
| --- | --- | --- | --- | --- |
| 0 | The color of the data spans | The branch `fix/sentence-data-span-color` (commit `669b007e1`), not merged | None | Nothing. It is ready and it is the first step of the chip record |
| 1 | The reserve | `Planning/NativeBudgetLeadCard.swift`, `NativeBudgetPacePlot.swift`, `NativeBudgetPaceChart.swift`, `NativeBudgetBar.swift` | `NativeBudgetPace` of `VeyrandiApplication`. The even pace that knows the planned payments gives the end of each track | The motion of a data change (a save, a Cover); the ink bleed in clear frames; the spoken value of the adjustable element (AXe shows "nan") |
| 2 | The spectrum | `Analytics/NativeAnalyticsLead.swift`; the grouping that the category strip and the Flow bands also use | The four largest categories and Other of the report, from one shared grouping | The ranked list for an accessibility text size; the period change; the incomplete total; a negative category; Increase Contrast |
| 3 | The hem | `Capital/NativeCapitalLead.swift`, `Overview/NativeNetWorthHistoryChart.swift`; `Overview/NativeCapitalBalanceBar.swift` leaves the lead | The monthly points of the capital snapshot (`capital.monthly`), with assets and liabilities for each point | The build steps; the ring of the press and hold; a long range on a device |
| 4 | The chip | `DesignSystem/SummarySentence.swift`, `Marks/NativeEntityMark.swift`, `DesignSystem/LumenSurface.swift` (the badge and the wash), the token source for the peak values | None new | The final look; the forms for Increase Contrast and Reduce Transparency; the mirror of the light; the cast between two layouts |
| 5 | The goal mark | `DesignSystem/LumenTileRing.swift`, `Overview/NativeOverviewTileChart.swift` (its one caller), the goal page | The funded share and the target of a goal | The compact form; the rule text of sections 4 and 10; the film color; the mood of a goal page |
| 6 | The day line | `Destinations/TransactionsRoot.swift` and its period row | The daily totals that the Over time chart has | An audit and a second round, as the other four heroes had |

Reasons for the order:

- **The reserve is first.** Each of its questions has an answer, its data type exists, and it replaces two marks with one. It is the best test of the shared kit.
- **The spectrum is second.** Its record has the most complete build steps, and its grouping work also corrects the agreement of three marks.
- **The hem is third.** It has the most new rules (they are in the decision log), and it needs the series of snapshots with its range control.
- **The chip is fourth,** although it is small. It is on each root that has a sentence, so an error shows on each root, and its final look is not dated.
- **The goal mark is fifth.** The selected form breaks a contract (a ring), and the place that a person sees most often, the Overview tile, has no form.
- **Step 0 can go at once.** It is a correction of `main`, not a part of the design work.

## 5. Dependencies

| Element | Needs the shared work | Needs the light optics | Needs an owner answer first |
| --- | --- | --- | --- |
| The reserve | S1 to S7 | The tilt (S3); the surplus and deficit colors of the mood palette | S2 |
| The spectrum | S1 to S5, S8 | The tilt; the glow layer for the band in dark appearance | S2 |
| The hem | S1 to S7 | The tilt; the mood colors; the bright color of the light for the earlier periods | S2 |
| The chip | None of S1 to S8 | The light vector for the rim and the trail; the veil, because a sentence in a card is on a veil | The final look, and the tilt question of section 7 |
| The goal mark | S4, S5, S8 | The colors of the light for the film, if the owner selects them; the fringe of the veil edge | The contract of the ring, the compact form, the film color |
| The day line | S5 | None | An audit |

The light optics change of the Overview root can land before, between, or after these elements. The only hard order is S3: the tilt source must be the one of the light optics before an element reads a tilt in production.

## 6. Gates for each element

An element replaces a production mark only when each line holds:

1. The host tests of its math pass, and the math types are not in a DEBUG condition.
2. Snapshot images exist for each state of its record in light and dark appearance, with Increase Contrast, and at an accessibility text size.
3. A UI test operates its scrub or its selection, and VoiceOver speaks its value.
4. A trace on the iPhone 17 Pro Max with the Animation Hitches template shows 58 or more displayed frames each second with the loop, and the same with a tilt that changes 60 times each second. The plan measured 39 to 41 for the first band.
5. Its loop costs no more of one core than the first reserve prototype did: 12.5 %. The current costs 23 % to 26 % today and has the same target.
6. One hero loop is on a screen. The plan measured three loops at about one third of one core; that is a proposal of the plan, not an owner decision.
7. The owner saw it on the device in motion. Each selected form was selected from Simulator images or from one look; no form has a device trace.
8. The lab variant of the element is removed in the same change.

## 7. Conflicts between the records

The five sessions worked at the same time. The merge showed these points; each needs one answer before the build.

1. **The highlight band has three limits.** The plan had 15 % (decision 18). The reserve record selected 25 % with a control from 15 % to 40 %. The hem record raised the shared start value to 30 % "for each hero bundle" and wrote it into the decision log. The spectrum record keeps 15 % on the threads and adds a band on the glow layer in dark appearance. On the merged tree the shared constant is 30 %, the reserve keeps 25 %, and the spectrum follows the shared constant. The merge also broke one reserve test for this reason; commit `9bac2abf6` corrected it.
2. **The tilt of the gem.** Plan decision 1 keeps the tilt of 6 degrees. The chip record replaces it for the chip with a round gem that has no tilt, and it has no dated owner sentence for that change.
3. **The goal mark is not a ring.** Section 4 names "a progress ring", section 10 names "the ring fills", and plan decisions 11 and 22 name "the goal ring". Focus is a bundle of threads with a target point.
4. **The plan record has two authors now.** The hem session wrote decisions 25 to 31 into the plan, the decision log, and section 5. The decisions of the reserve, the spectrum, the chip, and the goal are only in their own records, and the decision log does not have them.
5. **The file length limit of `main` is lower than the one of the lab branch.** One lab file was over it after the merge; commit `d8dfa8bca` split it.

## 8. Questions for the owner

1. **The band limit.** One value for each hero bundle, from one look at the reserve, the spectrum, and the hem on the device. Or a value for each mark, which this record does not recommend.
2. **The order.** Reserve, spectrum, hem, chip, goal, day line, with the shared work first. Or the chip first, because it is on the first screen.
3. **The gem.** Round with no tilt in the chip, as the chip record has it, and the tilt only on a trip cover?
4. **The goal mark.** Does Focus replace the ring in the Overview tile also, or does a compact place keep a ring?
5. **The decision log.** Who writes the decisions of the four records into it? The log has one owner session, and that session did not see these decisions.
6. **One loop on a screen.** Is this proposal a rule?

## 9. Owner answers (2026-11-29)

The owner answered four questions of section 8 on 2026-11-29, each from a list of options.

| Question | Answer |
| --- | --- |
| 1. The band limit | **25 % for each hero bundle.** One value. It replaces the 30 % of the hem record, the 15 % of plan decision 18, and the separate value of the spectrum. The session of the shared kit writes the constant and corrects the decision log and section 5 |
| 3. The gem | **Round, with no tilt, in the chip.** The tilt of 6 degrees stays only on a trip cover. This replaces plan decision 1 for the chip |
| 4. The goal mark | **Show compact variants first.** The goal session draws two or three compact forms of Focus for the Overview tile and the owner selects one before the tile changes. The large form goes into the app with no more questions |
| 6. One loop on a screen | **It is a rule.** Only the hero of a root moves in a loop. Each other mark moves only as the result of an event |

Question 2 (the order) has no answer and needs none: the chip, the day line, and the compact goal forms do not need the shared kit, so they start at the same time as the kit. The reserve, the spectrum, the hem, and the large goal form start when the kit is on `main`. Question 5 (the decision log) follows the [design guide](AGENTS.md): each element change adds its own dated entries to the log.

Step 0, the color of the data spans, is merged (commit `c2147fa5f`). The shared work S1 to S8 is merged also: the hero kit (`LumenHero*.swift`, `LumenThreadPaint.swift`) with the current as its first user. The kit reads the tilt with `moment(at:)` of the light optics responses.

The chip, element 4, is merged on 2026-11-30 (change `replace-sentence-chip-with-light-bead`, archived): a solid disc of the category color with a thin rim of light, round, with no tilt. Gates 1, 2, 3, 6, and 8 hold on the merged tree. Gates 4, 5, and 7 are open: no device trace, no loop cost on a device, and no look of the owner on the device. The owner did not answer yet if the solid disc agrees with the style.

## 10. State of the integration (2026-11-30)

Sections 3 to 5 are the plan of 2026-11-29. This section is the state in `main`. Each element record has the built form and its rules. Three statements of the plan did not hold: the goal mark replaced `LumenTileRing` with `LumenTileGoal`; the day line had its audit and its second round before the build; and the spectrum has no glow layer of its own for the band, because the kit draws the band in dark appearance.

| Element | In `main` | Built form | Open |
| --- | --- | --- | --- |
| Shared work S1 to S8 | Yes | The hero kit, `LumenHero*.swift` and `LumenThreadPaint.swift`; the current is its first user | The kit limits that [the Lumen foundation](overview-visual-foundation.md) lists |
| The chip | Yes | A solid disc of the category color with a thin rim of light and a cast on a change | Gates 4, 5, 7; the owner answer if the solid disc agrees with the style |
| The spectrum | Yes | The hero of the Analytics root, `LumenSpectrum`, on one shared grouping | Gates 4, 5, 7; the period change and the hold and drag have no test |
| The hem | Yes | `LumenHem`, the one mark of the net worth history on the Capital root and on the net worth page of Overview | Gates 4, 5, 7 |
| The goal mark | Yes | Focus: `LumenTileGoal` (Strip, with no loop) in the goal tile of Overview in place of `LumenTileRing`; the large mark and the film of the moment on the goal page | Gates 4, 5, 7 |
| The day line | Yes | Fringe below the period row of the Transactions root; a tap on a day filters the list; no loop | Gate 7; the rules that the owner did not confirm, which the day line record lists |
| The reserve | Yes | Wedge: `NativeBudgetReserve` on `LumenReserveScene` in the budget lead of the Planning root, with the thread edge, a light on the overspend, and a day selection | Gates 4, 5, 7; one task of the change `add-planning-reserve-hero`; the parts that the reserve record lists as not verified in the app |

Corrections after the first merge, in `main` from 2026-11-30: a hero loop stops below a sheet together with the light (the kit); four defects of the sentence chip, with two more snapshot cases; a UI test that a swipe which starts on the hem scrolls the Capital root; a limit on the thread line of the spectrum, so that the threads stay separate at an accessibility text size, with one more snapshot case and a UI test that a swipe which starts on the fan scrolls the Analytics root.

Facts of the merge that bind the next element:

- **The band of a tilt shows only on the Overview root.** `lumenOpticsResponses` is in the environment only below the optics page of Overview, so `.lumenHeroBand(across:)` draws no band on the Analytics, Capital, Planning, and Transactions roots. S3 is done for the read of the tilt; the source on each other root is not built.
- **One inventory of snapshot cases.** `tools/verify_recording.py` has one set for each element in `ELEMENT_CASES`, and `tools/tests/test_recording_result.py` counts each set. An element that adds snapshot cases adds its set to the two files.
- **A mark that takes a tap on its whole area.** With a menu open, the accessibility tree gives no control of the root. A UI test that dismisses a menu with a tap outside calls `recordShellMenuOrigin(in:)` before it opens the menu, and a mark that is hidden from accessibility and takes a tap has its identifier in `tappableFrames` of `UITests/ShellMenuDismissal.swift`.
- **A documented test command has its filters.** `tools/tests/test_harness_consistency.py` runs the argument check of `tools/test-ios.sh` on each documented command, so a record that names a lane with no test class fails the tool tests.
- **No element ran on a device.** Gates 4, 5, and 7 are open for each element.

## 11. Device gates (2026-12-01)

The first run of the elements on the iPhone 17 Pro Max: iOS 27.2, an optimized Debug build of `main` with the launch arguments of [the test guide](../testing.md#physical-device), the device at rest on a table, thermal state Nominal in each trace. Each trace is 12 seconds with the Animation Hitches template. The cost is the processor time of the app as a part of one core. With the hero loop and the page light stopped, the app uses 0.1 %.

| Root and its hero | The two loops | The hero loop only | The page light only | Frames each second, hitches |
| --- | --- | --- | --- | --- |
| Overview, the current | 40.9 % | 23.6 % and 27.5 % | 21.6 % | 30; 0 and 1 |
| Analytics, the spectrum | 13.0 % | 5.6 % | 6.7 % | 34 to 60; 0 |
| Capital, the hem (a prepared book with seven months) | 14.4 % | 6.2 % | 7.0 % (example book) | 33 to 60; 0 |
| Planning, no reserve on screen | 6.8 % | No loop | 7.3 % | 30; 0 |

State of the gates:

| Element | Gate 4 | Gate 5 (12.5 % at most) | Gate 7 |
| --- | --- | --- | --- |
| The current | No hitch at 30 frames each second | **Not met: about 25 %; 16 % to 17 % after the first correction below and 13.0 % after the second** | Open |
| The spectrum | No hitch | Met: 5.6 % | Open |
| The hem | No hitch | Met: 6.2 % | Open |
| The reserve | Not measured | Not measured | Open |
| The chip, the goal tile, the day line | No loop at rest | No loop at rest | Open |

Findings:

- **Gate 4 does not agree with the built loops.** A hero loop and the light draw 30 frames each second by design (`LumenHeroClock.frame`, `LumenOpticsLight.frame`), so a screen at rest shows 30 frames, not 58. The value that these traces can give is the count of hitches, and it is 0 or 1. The part of the gate with a tilt that changes 60 times each second was not measured: the device did not move.
- **The Overview root makes each loop four times more expensive.** The drawing code of the current is 3 % to 4 % of one core, as on each other root. The other 20 % is SwiftUI: each frame of the loop changes one display list, and SwiftUI builds the display list of each parent again up to the root. A trace with the SwiftUI template shows about 18 opacity effects and 23 combiners that update for each frame. The Overview page is one stack that is not lazy, with each block of 3,600 points of page in the tree. The Analytics, Capital, and Planning roots are lists, and the same loops cost 6 % to 7 % there.
- **The page light of the Overview root costs 21.6 %** for the same reason, and each card there has its own loop that runs also when the card is not on screen.
- **Two loops can show 60 frames each second.** The hero loop and the light each draw 30 frames, and their timelines do not start together. On the Analytics and the Capital root the display then shows up to 60 different frames each second, so the render work is two times the work of one shared clock.
- **The reserve was not measured.** A prepared book gives a budget with no limit, and the lead of the Planning root then shows no reserve. A budget with a limit needs taps, which `devicectl` cannot do.
- **Not measured:** each motion that an event starts (the cast of the chip, the film of the goal, the ink bleed of the reserve), a scroll of the Analytics, Capital, and Planning roots, and a Release build.

### Correction of the current (2026-12-01)

A call tree of the main thread, from the same traces, gives the cause of the cost of the current. With the hero loop only, the main thread uses 23.7 % of one core: 11.3 % in the attribute graph (`AG::Subgraph::update` and `AG::Graph::propagate_dirty`), 4.0 % in the drawing code, and 3.2 % in the display list. The second finding above gave the display list as the cause; that was the smaller part. The closure of the timeline held the Canvas with its height and its highlight band. A layout value that the closure makes is new for each frame, so each frame marked the layout of the page above it as changed, and SwiftUI examined that layout again.

The hero loop only, on the Overview root, with each structure:

| Structure of the loop of the current | Cost |
| --- | --- |
| The height and the band in the closure (before the correction) | 28.0 % |
| The band in the closure, the height outside | 23.8 % |
| The height in the closure, no band | 23.4 % |
| The Canvas only in the closure, no band | 15.5 % |
| The band around the timeline, with one loop time for the band copy | 23.9 % |
| The clock in a `GeometryReader` with the height outside (the correction) | 16.2 % to 17.3 % |

The size of a `GeometryReader` does not come from its content, so the change of each frame stops there. The band stays as it was.

| Overview root, after the correction | Cost | Frames each second |
| --- | --- | --- |
| The hero loop only | 16.2 % to 17.3 % (was 23.6 % to 28.0 %) | 30 |
| The page light only | 21.1 % (no change) | 30 |
| The two loops, timelines in phase | 30.4 % to 32.2 % (was 40.9 %) | 30 |
| The two loops, timelines not in phase | 34.2 % to 37.3 % (46.1 % with the structure of row 5 of the table above, which costs as much as the structure before the correction) | 60 |

Gate 5 stays not met for the current: 16 % to 17 % against 12.5 %. What stays is the drawing of the threads (4 % on the main thread and about 5 % on the render threads) and the display list of the page (3.4 %). With the light on and the timelines in phase, the hero loop adds 9 to 11 points to the cost of the page.

Tried and not kept:

- **A timeline schedule on one fixed grid for each loop.** The display showed 33 to 43 frames each second with the two loops, and the cost did not go down.
- **A restart of each timeline when one loop starts.** In one of three launches the two loops were not in phase. The times of two `TimelineView` loops drift: in one trace the display went from 60 to 37 frames each second with no event.
- **A stop of the loop of a card that is not on screen.** The page light went from 21.0 % to 18.5 %, but the light alone then showed 60 frames each second, because a card that starts again has a new phase.

Not changed: the phase of the two loops and the drawing cost of the current. The phase is by chance for each launch and is worth 4 to 6 points on the Overview root. The next record changes the cost of the page light and lowers the cost of the hero loop again.

### Correction of the page light (2026-12-01)

A new call tree of the main thread with the light only (16.8 % and 19.3 % on the main thread, 19.9 % and 22.7 % for the app) has three parts of almost the same size: the attribute graph 6.0 %, the draw of the shader layers in the app (`RBLayer`) 5.2 % to 5.8 %, and the pass of the display list (`DisplayList.ViewUpdater`) 3.5 % to 3.9 %. At rest at the top of the page one card is on the screen.

| The light of the Overview root, the hero loop stopped | Cost | Display list pass |
| --- | --- | --- |
| As built | 19.9 % to 23.0 % (four traces) | 3.5 % to 3.9 % |
| The page light only, each card with no light | 11.3 % | 0.3 % |
| The cards only, no page light | 17.5 % | 3.5 % |

- **The cause is the display list of the scroll content.** SwiftUI draws the views of the scroll content that have no group as one flat list of layers. The light of one card changes in each frame, and SwiftUI then examines each entry of that list. The Overview page is not lazy, so the list has the content of each block of the page. The page light alone does not have this cost, because it is not in the scroll content. This is also the "display list of the page" in the cost of the current above.
- **The correction: the content of a card is one geometry group** (`LumenCardModifier`). The content of a card is then one entry of the list. The group is around the content and not around the card, so the light of the card is not in it. The pass of the display list is 0.7 % to 0.8 %.
- **The light of a card that does not draw makes no shader arguments.** Before, a card that is far from the viewport made the arguments of its two shaders in each frame.
- **The picture is the same.** With a fixed pattern and the two loops stopped, 0.02 % of the samples of a capture of the top of the page and 0.04 % of a capture at an offset of 1,500 points differ by more than 2 levels between the old and the new app on the device. `ShellSnapshotTests` (11 tests) and `NativeOverviewTests/testOverviewChartModeAndCustomizationSurviveRelaunch` pass.

Each value is a trace of 12 seconds at rest in a nominal thermal state, iPhone 17 Pro Max, optimized Debug build. "Old" is `main` before the correction, in a build that also has the temporary launch arguments of this work, not set.

| Overview root | Old | New |
| --- | --- | --- |
| The page light only, 30 frames each second | 19.9 %, 20.8 %, 22.7 %, 23.0 % | 17.2 %; 17.7 % and 17.9 % with the group only |
| The page light only, 60 frames each second | 24.2 % | 22.0 % |
| The hero loop only | 16.4 %, 16.8 % | 13.0 % with the group only |
| The two loops, 30 frames each second | 30.5 %, 31.0 %, 31.1 % | 27.7 % |
| The two loops, 60 frames each second | 34.7 % | 30.1 %; 29.0 % and 30.8 % with the group only |
| A scroll of the full page in 26 seconds, 60 frames each second | 44.1 %, 10 hitches, GPU 6.4 ms | 43.1 %, 1 hitch, GPU 6.3 ms |

The values "with the group only" are from that build with the temporary launch argument for the group, so they and the old values have the same binary. Each other new value is from the build of the correction. The scroll is the automatic scroll of [the test guide](../testing.md#physical-device) with a travel of 3400 points; the GPU value is the median time of a frame.

A second pair of scroll traces is not a comparison: the device was warm from the series. The new app had 38 hitches in a fair thermal state (the old app had 39 and 74 in that state on the same day, in the record of the open cases of the Overview light in the [light optics research](light-optics-research.md)), and the old app had 4 in a serious state, in which the light stops.

Gate 5 for the current: 13.0 % against 12.5 %, in one trace.

Findings:

- **The light alone can show 60 frames each second.** The page light and the cards have separate timelines of 30 frames each second. The cards are made after the page, so their timelines do not start with the timeline of the page light. In three of nine traces of the light only (the old and the new app) the display showed 60 frames each second for a part or for the whole of the trace; this costs 4 to 5 points. In one trace the frames went from 60 to 30 with no event. The next record corrects this.
- **Not measured:** the animation of a card that changes its size (a change of the chart mode) was not compared in a video, because a geometry group changes how such an animation reaches the content; the UI test of that change passes. Dark appearance, a Release build, and each other root were not traced with the correction. A second trace of the hero loop only with the correction did not record: the recorder of Instruments did not find the app process in 17 of 57 recordings of this work.
- **The draw of the shader layers is 5 % to 6 % and did not change.** In light appearance the page light has two layers (the tint and the bright cores), and a card has two (the pane and its bright line). Each layer that changes is drawn on the main thread, about 0.5 ms for each frame of a layer.

Tried and not kept:

- **One observable clock for the page light and each card, which one timeline moves, with no clock read in a card that is more than 240 points from the viewport.** The attribute graph went from 6.0 % to 3.9 %, and eight traces of the light only showed 30 frames each second, but the last two seconds of one trace. But a change of an observable value outside an update makes UIKit lay out the hosting view (`_updateContentOverlayInsetsFromParentIfNecessary` of the navigation controller), which cost 2.0 %. The light cost 20.7 %, 20.7 %, and 21.1 %, the same as before, and the page light alone 13.4 % in place of 11.3 %.
- **A geometry group around each block of the page** in place of the content of a card: 20.1 % against 18.4 % in the same build, because the content of the card on the screen stays in the list that the light of that card changes.
- **A compositing group around the content of a card:** 18.1 %, the same as the geometry group. Not used, because it changes how the content fades and blends.
- **Fewer rows in the profile table.** The table is 0.7 % of one core. Its 513 rows go 512 points past each side of the screen, because the reflection of a tilt reads the light up to 450 points to a side. The other session changes the tilt, so the table is not changed.

Options that need a decision of the owner, because they change the look or the structure:

- **A lower frame rate of the light.** The cost of the light goes with its frames, so 20 frames each second is about two thirds of the cost. This is an estimate; it was not measured.
- **One clock for the light and each hero loop.** The owner selected it on 2026-12-01; the next record has the result.
- **One layer for the page light and the light of each card,** drawn by the page. It removes the timelines of the cards and the separate shader layers of a card. It is a new structure of the card surface; it was not built and not measured.

### One clock for each page (2026-12-01)

The owner selected one clock for the light and each hero loop. A page has one `LumenClock`: one `TimelineView` of 30 frames each second moves it, and the optics light, each card, and each hero loop of the page read its date. The plain light of the Analytics, Capital, Planning, and Transactions roots draws in the timeline that moves the clock. A card that is more than 240 points from the viewport does not read the clock. No shader changed, and the picture of a frame is the same: only the time at which each loop draws changes.

Each value is a trace of 12 seconds at rest in a nominal thermal state, iPhone 17 Pro Max, optimized Debug build, the example book in a separate test store. "Before" is `main` with the correction of the page light above.

| Root | Before | One clock | Frames each second with one clock |
| --- | --- | --- | --- |
| Overview, the two loops | 27.7 % | 27.5 %, 27.7 % | 30 |
| Overview, the light only | 17.2 % to 19.0 % (earlier series) | 18.0 %, 18.1 % | 30 |
| Overview, the hero only | 14.0 % | 14.6 % | 30 |
| Analytics | 10.6 % at 30 frames; 13.1 % at 60 frames (earlier series) | 11.1 % | 30, the first 2 seconds 39 to 47 |
| Capital | 7.3 % | 7.4 % | 30 |
| Planning | 7.0 % | 7.1 %, 7.5 % | 30 |

- **The phase is fixed.** Each of the 9 traces with one clock had 30 frames each second, except the first 2 seconds of one Analytics trace. Before, about one launch of three showed up to 60 frames each second for a part of the trace: on that day a trace of the two loops on Overview (34.7 %), one of the light only (24.2 %), and one of the Analytics root (13.1 %).
- **The cost at 30 frames each second did not change.** The gain is the cost of the second phase in the launches that had it: 4 to 6 points on Overview and about 2 points on Analytics.
- **The hero alone moves the page clock** when the page light stops (the probe `-overview-probe-stop light`), so that trace has the cost of an observable value with a reader: 14.6 % against 14.0 %. In the app the light and a hero stop for the same conditions.

Tried and not kept:

- **Each loop as a reader of the clock, also the plain light.** The Planning root then cost 9.3 % and 9.4 % in place of 7.5 %: a change of an observable value with a reader goes through a layout pass of UIKit (`layoutSublayersOfLayer`, about 2 %). The plain light now draws in the timeline that moves the clock, so a root with no hero has no reader.
- **The optics tint of the page as the timeline that moves the clock.** The light and the two loops cost the same, but the display showed 31 to 37 frames each second in some seconds.

Not measured: the clock in dark appearance, in a Release build, on the Transactions root, and with a scroll.

## Limits of this evidence

- No element ran in production code. Each size in this record is an estimate.
- The summaries of the five records came from a read of each record by a helper agent with a limit of tool calls. The goal and the hem records have no build steps, so their rows in section 4 are the proposal of this record.
- The production data types of section 4 were found by name in the code. No adapter was written, so a missing value (for example the assets of each monthly point) is possible.
- The merged tree was checked with the lint, the 44 host tests, a Simulator build, and one screenshot of each lab page. No snapshot test, no UI test, and no device trace ran on it.
