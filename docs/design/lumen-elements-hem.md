# Lumen elements: the hem (2026-11-28, owner decisions 2026-11-29)

This is a dated design record, not a rule. It belongs to [Lumen elements plan](lumen-elements-plan.md): it audits the first prototype of the hem, the hero mark of the Capital root ([2.4](lumen-elements-plan.md#24-capital-the-hem)), and it compares three new variants. The owner looked at the first prototype on 2026-11-28 and asked for a more suitable and more colorful variant. On 2026-11-29 the owner answered the nine questions of this record; [Part 5](#part-5-owner-decisions-2026-11-29) has the answers, and the text of Parts 2 and 4 has the state after them.

## State (2026-11-30)

- **In the app.** The hem is `LumenHem`, the mark of the net worth history on the Capital root and on the net worth page of Overview. [Section 5](spec/05-cash-flow-and-chart-language.md) owns its rule, `openspec/specs/net-worth-hem/spec.md` has its requirements, the [Lumen foundation](overview-visual-foundation.md#components-sourcesveyrandiuidesignsystem) has its values, and [ADR 0019](../adr/0019-design-system.md#veyrandiui-hem) has the reasons of its code. [Part 7](#part-7-the-hem-in-the-app-2026-11-29) has the build and its differences from the lab.
- **Open.** The device gates (the frame time, the cost of a tilt, and the look) have no result. The band of a tilt and the ring of a press do not show, because the two screens of the hem have no light optics. Not checked: a touch in a right-to-left layout and the adjustable action with VoiceOver. A swipe that starts on the mark scrolls the page on the two screens (`NativeCapitalHemTests`). The rule for more than 40 snapshots has no data in the app.
- **History of the lab.** Parts 1 to 6, the Evidence section, and the Limits section describe the lab work of 2026-11-28 and 2026-11-29. A name with `LumenLab`, the gallery pages `hem` and `capital`, and the launch arguments of the Evidence section do not exist in the code. The band limit of 30 % in Parts 4 and 5 is 25 % for each hero bundle since the hero kit (`LumenHeroBand.limit`).

## Question

How does the hem become a curtain of light with the quality of the hero current, and stay an exact chart of the assets, the liabilities, and the net worth at each reviewed snapshot?

## Summary

- **The audit confirms the finding of the plan and gives its causes.** The first prototype is a range chart: 12 hairlines with empty page between them, one ink, the two rays of a snapshot on one vertical with nearly one strength, and a hem that is duller than its rays. Its running light is heavier than the current period part of the line, so it reads as a second current period. Its hidden form shows the ratio of the liabilities to the assets.
- **The new idea: the light is the net worth.** The part of each ray between the zero line and the hem has the mood colors of the root; the part of the assets that a liability offsets, and the liability itself, have no light. The hem is the edge of the light. This is the reading of the hero current.
- **Three variants were compared.** The Sheet fills the lit part between the snapshots with fine threads and keeps each owner decision. The Beams give each snapshot a beam and leave the page between them empty. The Stack puts the owed part on the ray, above the hem, and breaks owner decision 5 on purpose, as a question.
- **Recommendation: the Sheet.** The Beams read as a bar chart. The Stack gives the hero more height and takes the baseline from the debt.
- **Cost.** In the loop no new variant costs more than the first prototype in the Simulator values: about 11 % to 12 % of one core for the Sheet against 12 % to 21 %. The tilt case shows no difference in the noise of the Simulator.
- **The owner answered the nine questions of Part 4 on 2026-11-29.** The Sheet is the hem. Three answers change a rule that another file owns: the earlier periods of the hem take the bright color of the light in dark appearance, a hero thread can have a fall of brightness, two hues, and a glow, and the limit of the highlight band goes from 15 % to a start value of 30 % (25 % since the hero kit). Part 5 has each answer.

## Method and limits

- The audit read the code of the first prototype (`LumenLabHemMark` in `Sources/VeyrandiUI/DesignSystem/LumenLabHem.swift`), the hero current (`LumenHeroFlow.swift`), the Capital lead as built (`NativeCapitalLead.swift`, `NativeNetWorthHistoryChart.swift`, `NativeTrendLineChart.swift`, `NativeCapitalBalanceBar.swift`), [section 5](spec/05-cash-flow-and-chart-language.md), and the Light optics part of the [Lumen foundation](overview-visual-foundation.md). It looked at the device and Simulator screenshots of the first prototype.
- The variants are DEBUG SwiftUI code with synthetic data. They show on the gallery page `-lumen-lab hem`.
- Each image of this record is from the iPhone 17e Simulator, iOS 27, Debug build. No image is from a device. The owner did not look at the variants.
- The in-app meter on the Simulator gives relative values only.

## Part 1. Audit of the first prototype

### 1.1 The picture

The first prototype draws 12 hairlines of 1.4 pt, a polyline of 2 pt, and a zero line. That is a range chart. Finding 4.4.3 of the plan states it, and the code shows the cause.

| A curtain of light needs | The first prototype | What the data permits |
| --- | --- | --- |
| Density: the rays are so near that they make one sheet | 12 rays, about 30 pt apart on a phone. The page between them is empty | One ray is one reviewed snapshot, so the data gives 12 rays. More density can come only from a thread that is clearly not a ray: thinner, weaker, with no end of its own. Such a thread can follow the hem between two complete snapshots, because the trend line of the contract already states that path |
| A fall of brightness along a ray | Each ray has one flat opacity: 50 % above the zero line and 22 % below it | The parts of a ray have different meanings (see 1.2), so a difference of brightness between the parts can be data |
| Color | The ink only. The tint is on the last part of the hem | See 1.3 |
| The hem is the brightest part | The hem is a neutral 2 pt line in the middle of each ray. In dark appearance the rays above it are brighter than it | The net worth is the hero figure of the root, so the hem must be the edge of the light |
| Folds | None | A fold is a change of brightness across the sheet. It is form, not data, so it must have its top at each snapshot and state no value |

Other defects of the picture:

- **The two rays of a snapshot read as one stick.** The assets ray and the liabilities ray are two strokes on one vertical that meet at the zero line. The difference between 50 % and 22 % of the ink on a 1.4 pt line is small, so the eye sees one line through the zero line with the hem across its middle. That is the picture of a mean with its error bar.
- **The part of the assets ray above the hem has no explanation.** Its length is the liabilities. The same amount hangs below the zero line. Nothing in the mark says that the two lengths are one amount.
- **The head is 3.6 pt.** The contract gives the end dot of a trend line 8 pt (`NativeChartStyle.endDotDiameter`).
- **The round caps of the rays go through the zero line** by half of their width.

### 1.2 The reading

- **The net worth.** The hem is correct at each snapshot. On the scale of the mark the assets and the liabilities share the height, so in the growth state the liabilities take 21 % of the height and the hem moves in 37 % of it. The trend of the hero figure is flatter than in the chart of today, which gives the whole height to the net worth.
- **Owned and owed.** The side is a correct cue with no color: owned rises, owed hangs. But the two rays have the same stroke and nearly the same strength, so the cue is weak.
- **The labels.** "Assets" is at the bottom on the leading side and "Liabilities" is at the bottom on the trailing side. Each label is far from its ray, and the Assets label is below the zero line, on the side of the liabilities.
- **The snapshots.** The rays show how many reviews the range has. That part of the idea works.
- **Hidden amounts show a ratio.** The hidden form draws the zero line at its true height. That height is the ratio of the liabilities to the assets, so the hidden form shows a financial fact.

### 1.3 The color

The first prototype has one color, the ink, and the tint on one part of the line. The owner asks for more color. A color in this mark can state only these facts:

| Fact | Color today | Can the mark use it |
| --- | --- | --- |
| The sign of the net worth | The mood of the light of the root (owner decision 16) | Yes. The curtain of the page has the mood colors. A ray of the mark is a ray of that curtain, so it takes the same colors, as the threads of the hero current do. This obeys "a color has a source": the source is the field |
| The current period | The tint on the last part of the hem, with a heavier stroke and a head (the contract) | Yes, on the hem only, as the contract states |
| Owned against owed | None. Assets and liabilities have no color of their own, and the positive and negative colors mean income and overspend | Not with a hue. The grammar of the hero current gives the cue: a thread with light is money that the person keeps, and a thread with no light is money that went out |

Thus the color has one honest place: **the light is the net worth.** The part of a ray between the zero line and the hem is the amount that the person keeps, and it has the mood colors. The other parts have no light.

### 1.4 The motion

- **The running light reads as a part of the line.** It is a part of the hem path with a length of 18 %, hard ends, one flat opacity of 75 %, and a width of 3.5 pt. The current period part of the hem is 2.5 pt. So the running light is heavier and brighter than the current period, in light and dark appearance. In a still frame it is a second, stronger "current period". Finding 4.4.1 states the same for light appearance; the screenshot that the owner saw shows it for dark appearance.
- **It is the only thing that states "light", and it is on the wrong part.** The rays, which are the curtain, never change. The light runs on the one mark that the contract fixes as a line.
- **The highlight band is not visible, and it cannot be.** The band is about 50 pt wide and changes a stroke by 15 % at most. It has two or three hairlines in it at one time. A band needs a dense bundle to show its form.
- **The whole mark draws again 30 times each second.** Only the running light changes. The measured cost was 17 % of one core on the device (plan 4.2).

### 1.5 The states

| State | First prototype | Finding |
| --- | --- | --- |
| One snapshot | One ray in the middle and a head | Correct, but it is one hairline in an empty block of 148 pt |
| Two snapshots | Not in the lab | The contract keeps the two-point comparison below three snapshots. The mark must have a form for two |
| More than 40 snapshots | Not in the lab | The Capital lead reads monthly points (`capital.monthly`), so a range of five years has 60 rays. The plan proposed bins by month; the points are months already |
| Negative net worth | The hem is below the zero line, in the deficit mood | Correct. The hem crosses the liabilities rays as it crosses the assets rays in the other states |
| Incomplete snapshot | Not built | The contract breaks the line. The mark needs a dashed ray and a break |
| Small liabilities | A least length of one stroke width | A ray of 1.4 pt length is a dot |
| Hidden amounts | The zero line at its true height | It shows a ratio (1.2) |
| The range control | Not built | Not built in this record also; the states with 2, 6, 12, and 60 snapshots show the counts |
| Light and dark appearance | The same drawing | In light appearance it is a gray chart. In dark appearance the rays are white lines with no emission |
| Increase Contrast | Heavier strokes, butt caps | No second cue for the liabilities; the plan asked for a square end |
| Reduce Motion | No light | Correct |
| Accessibility text size | The stroke scales; the height is fixed at 148 pt | The plot of today scales its height |
| The scrub | The head moves to the selected snapshot | The owner decision of 2026-11-23 gives a glass marker on the line. The prototype has no marker, and it loses the head of the current period during the scrub |
| VoiceOver | The mark is hidden and has no equivalent | The plan asks for one adjustable element |

### 1.6 Against the hero current

The hero current is the reference of quality. It has 24 threads at a pitch of 2.3 pt, so its threads make one body. Each lit thread has a gradient of the mood colors along its length and a soft glow below it. Its running lights have soft ends, and they run on the threads, not on a line of another kind. The first prototype of the hem has none of these: no body, no color, no glow, and a light with hard ends on the trend line.

## Part 2. The new variants

### 2.1 What each variant has

The three variants are new code. After the owner selected the Sheet on 2026-11-29, the Beams and the Stack left the lab on the owner's word; commit `d3441ec81` has their code, and their images stay in the evidence folder. The text below describes the three as they were compared. They share one geometry (`LumenLabHemLayout` in `LumenLabHemMath.swift`) and one drawing (`LumenLabHemScene` in `LumenLabHemCurtain.swift`), and they differ on one named axis each. The first prototype stays on the page as the variant "First", for the comparison and for the cost baseline.

**The light is the net worth.** This is the idea of the new hem. Each snapshot is one ray with three parts:

| Part of the ray | Extent | Drawing | Meaning |
| --- | --- | --- | --- |
| The lit part | From the zero line to the hem | The two mood colors of the root, as on a thread of the hero current: the first color at 60 % at the zero line, the second color at full strength at the hem. In dark appearance its end at the hem is nearly white, and a soft glow lies below it | The amount that the person keeps: the net worth |
| The part with no light above | From the hem to the top of the assets (from the zero line, when the net worth is negative) | The ink at 52 % in light appearance and 42 % in dark appearance, flat | Assets that a liability offsets |
| The part with no light below | From the zero line down to the liabilities (from the hem, when the net worth is negative) | The same ink | The liability |

- The assets ray is the lit part and the part above it, from the zero line to the top. The liabilities ray hangs from the zero line. Each has its true length on one scale (a host test proves this).
- The two parts with no light always have one length, the smaller of the assets and the liabilities. So the stick above the hem now has an explanation: it has the same stroke and the same length as the stick below the zero line, and the two are one amount.
- The hem is the edge of the light. It is the trend line of the contract: the earlier periods have a 2 pt stroke, and the current period has the tint, a 2.5 pt stroke, and an 8 pt head. In light appearance the earlier periods are neutral. In dark appearance they have the bright color of the light (owner decision 2026-11-29), so the hem is the brightest part of the mark.
- With a negative net worth the lit part hangs from the zero line to the hem in the deficit colors. Then the hem is the lower edge of the light, as the hem of a curtain is.
- This reading is the reading of the hero current: a thread with light is money that the person keeps. A person who knows the Overview root can read the Capital root.

**Each color cue has a cue with no color.** The sign of the net worth: the lit part rises or hangs. Owned against owed: the side of the zero line, and light against no light. With Increase Contrast, the liabilities ray has a square end.

**Only the light moves, and it does not move on the line.** The running light of the owner decision goes along the hem from the oldest snapshot to the newest. It is a soft window, 28 % of the hem wide, with a long tail and a short front. In the window each lit thread gets stronger from its foot to the hem: white in dark appearance (emission), and the full mood color with a heavier stroke in light appearance (the color gets deeper; no part gets darker than the mood color). The hem line itself does not change, so the light cannot read as a second current period. When the window comes to the head, the head flares in dark appearance. Then the light rests for one fifth of the cycle. The speed is the tested speed of the first prototype: one cycle is 5 s at the base speed, 10 s for a range with no change, and 2.5 s at a change of 5 % or more for each snapshot. A range with one snapshot has no light.

**The loop draws nothing again.** The mark is three still layers: the sheet, the same sheet in its "hot" form, and the line. Each layer is drawn one time into a picture (`ImageRenderer`). The loop moves one mask across the hot picture. The highlight band of the tilt is one more mask with the form of `LumenLabBand.gain`: in dark appearance it adds the sheet to itself at the limit in the band, and in light appearance it mixes the page color into the threads at the limit in the band. The limit is 30 % (owner decision 2026-11-29, a start value); the page has a control from 15 % to 50 % while a tilt is on. Thus the change of a thread is the limit at most, the order of the strengths of two threads does not change (a host test of `LumenLabHemBand.strength` states the two operations), and no layer is drawn again for a tilt. With Increase Contrast the layers stay live canvases, because a picture cannot read that setting.

**Other changes for each variant:**

- The Assets label is above the mark and the Liabilities label is below it, on the trailing side, next to the ends of the newest ray.
- The scrub shows the glass marker of the chart of today (`NativeChartValueMarker`) on the hem. The lit part of the selected ray becomes the dotted guide of the marker (owner decision 2026-11-29): dots in the full mood color, with the period of the guide of the other line charts, from the hem to the zero line. Its two parts with no light get a stronger ink, and the other threads go to 45 %. The head of the current period stays.
- An incomplete snapshot is a dashed hairline over the whole height, because its lengths are not known. The hem and the light break there.
- Hidden amounts: tracks of one height at each thread, and a rule at the foot. No hem, no head, no light, no label, and no true zero line, so the mark shows no ratio.
- The height of the mark follows the text size, as the plot of today does.
- VoiceOver gets one adjustable element. Each step moves one snapshot and speaks its three amounts.

### 2.2 The axes

| Variant | Axis | Keeps owner decision 5 | Picture |
| --- | --- | --- | --- |
| Sheet | How a ray is built: a fold of a continuous sheet | Yes | Fine threads at a pitch of 2 pt to 3.2 pt, each on a whole pixel, fill the lit part between two complete snapshots. Each thread ends on the hem. The brightness across the sheet has a fold at each snapshot: the full strength on the ray, and 30 % in the middle between two rays (58 % in light appearance). The ray is the only thread with the heavier stroke and with the parts with no light. The sheet starts at the first ray and stops at the last ray. A range with fewer than three snapshots has rays only |
| Beams | How a ray is built: a beam with nothing between | Yes | Each snapshot is a beam of five threads: the ray, and two weaker threads on each side. The page between two beams is empty |
| Stack | How the owed part is shown: on the ray, not below the zero line | **No** | The sheet of the first variant. The liabilities do not hang below the zero line. The owed amount is only the part of the assets ray with no light, above the hem. The zero line is at the foot of the mark when the net worth is positive |

A thread of the sheet that is not a ray does not look like data: it is thinner than a ray, it is weaker, it has no part above the hem and no part below the zero line, and its end is on the line that the contract already draws between two snapshots. No thread is before the first snapshot, after the last snapshot, or next to an incomplete snapshot, because the line states nothing there.

### 2.3 The states

Each state is in the lab (`-lumen-lab-state`) and has an image for the Sheet in light and dark appearance.

| State | The new variants |
| --- | --- |
| One snapshot (`single`) | One ray in the middle with its two parts with no light and the head. No hem line, no sheet, and no light. The block is nearly empty; the contract shows the two-point comparison below three snapshots, so this form is rare |
| Two snapshots (`pair`) | Two rays and the hem as one current period part in the tint. No sheet, because the contract has no line chart below three snapshots |
| 60 snapshots (`long`) | The rays are 5.7 pt apart, with one thread between two rays. The sheet is denser and the folds are finer. In a range of more than 40 snapshots the parts with no light are 1 pt hairlines (owner decision 2026-11-29), so they do not make a comb. No bins are necessary up to about 170 monthly snapshots on a phone, where each thread is a ray |
| Negative net worth (`negative`) | The lit part hangs in the deficit colors, and the hem is its lower edge. The assets rays above the zero line have no light, because the liabilities offset each of them |
| Incomplete snapshot (`gap`) | A dashed hairline over the whole height; the hem, the sheet, and the light break there |
| Small liabilities (`smallDebt`) | The part with no light has a least length of 3 pt, above the hem and below the zero line. The readout gives the amount |
| Hidden amounts (`hidden`) | Tracks of one height and a rule at the foot; no label; the neutral mood |
| Increase Contrast | Heavier threads, each thread at 60 % or more, no glow, the hem at 3 pt, and a square end on the liabilities ray |
| Reduce Motion | No light and no band. The marker fades in over the reduced duration |
| Accessibility text size | The stroke and the height of the mark grow |
| A right-to-left layout | The mark mirrors; the newest snapshot is on the leading side of that layout |
| The scrub | The glass marker on the hem, the lit part of the selected ray as the dotted guide, the other threads at 45 % (60 % with Increase Contrast), and the three amounts in the figure and the two labels |

The range control, the press and hold, and the hand-off on a scroll were not in the comparison. [Part 6](#part-6-work-after-the-decisions-2026-11-29) has them.

### 2.4 What the images show

These are the findings from the Simulator images. The owner did not look at the variants, so each finding is a claim of this record.

1. **The Sheet reads as a curtain of light in dark appearance.** The lit sheet is one body of the mood colors with its bright edge on the hem, a soft glow, and a fold at each snapshot. The two parts with no light are thin and have no color, so the eye sees the light first and the range sticks second.
2. **The Sheet has color in light appearance, and it is ink.** The sheet is a field of fine threads of the mood colors, from blue at the zero line to a full green at the hem. It does not emit, and it does not look like the gray chart of the first prototype. The folds are weaker than in dark appearance.
3. **The negative state is the strongest picture.** The sheet hangs from the zero line in the deficit colors, and the hem is its lower edge. One look states "below zero".
4. **The Beams read as glowing bars.** Twelve beams with empty page between them are a bar chart with a line. Plan 2.4 names this risk ("the rays must not read as the bars of a flow"). The Beams are honest about the data, and they are not a curtain.
5. **The Stack has more height for the hero.** With no part below the zero line, the scale of the growth state is 26 % larger, so the hem is steeper and the sheet is taller. The mark has one direction. But the debt has no baseline of its own: each owed part starts at the hem, which moves, so the eye cannot compare the debt of two snapshots. In the Sheet each liabilities ray hangs from the zero line, and a person can see that the debt went down from 9,000 to 6,500.
6. **The running light reads as light on the curtain.** In dark appearance the threads in the window go to white, and the hem line does not change; four frames show the window at four places from the oldest snapshot to the newest. In light appearance the threads in the window get the full green and a heavier stroke, so the window is a soft zone of deeper color; the effect is weaker than in dark appearance.
7. **The neutral hem was a gray lid on the light in dark appearance.** The contract draws the earlier periods of the trend line in the neutral color. On the dark page that gray line lay on the brightest part of each thread, so the edge of the light was duller than the light below it. After the answer to question 2 the earlier periods have the bright color of the light in dark appearance; the current period keeps the tint, the heavier stroke, and the head.
8. **The highlight band was hard to see at 15 %.** The Sheet gives the band a dense bundle, so its form can show. In a still frame at a tilt of 0.3 and a limit of 15 % the band was not visible in light appearance and it was faint in dark appearance. After the answer to question 6 the limit is 30 %; the Evidence part has frames at 15 %, 30 %, and 50 %.

## Part 3. Cost

Configuration: iPhone 17e Simulator, iOS 27, Debug build, the growth state, 12 seconds for each run, two runs for each case. Two values come from each run: the CPU share of the app process from the in-app meter (`-lumen-lab-measure 12`), and the CPU time of the render server of the Simulator (`backboardd`) over 10 seconds, read on the host with `ps`. The second value is necessary because the new variants move work from the app to the render server: a mask is composited there, and the in-app meter does not see it.

| Case | App CPU share, two runs, dark | App CPU share, two runs, light | Render server CPU in 10 s, dark | Render server CPU in 10 s, light |
| --- | --- | --- | --- | --- |
| The light of the page only (`-lumen-lab aurora`) | 8.4 %, 9.3 % | 9.2 %, 6.7 % | 0.79 s, 1.29 s | 1.62 s, 1.30 s |
| First prototype | 21.0 %, 12.5 % | 15.7 %, 17.1 % | 1.53 s, 1.93 s | 1.33 s, 1.78 s |
| Sheet | 10.8 %, 10.8 % | 11.9 %, 12.0 % | 1.77 s, 1.76 s | 1.66 s, 1.55 s |
| Beams | 8.3 %, 10.3 % | 12.2 %, 11.3 % | 1.67 s, 1.51 s | 1.59 s, 1.64 s |
| Stack | 10.0 %, 12.6 % | 12.8 %, 12.5 % | 1.68 s, 1.72 s | 1.60 s, 1.58 s |
| Sheet with live canvases in place of pictures (`-lumen-lab-hem-canvas`) | 12.0 %, 12.4 % | Not measured | 1.71 s, 1.79 s | Not measured |

Each case kept 58 to 60 frames each second on the display link of the meter.

What the values state:

- **In the loop, no new variant costs more than the first prototype.** In the app, the Sheet uses 10.8 % to 12.0 % of one core, and the first prototype uses 12.5 % to 21.0 %. The light of the page alone uses 6.7 % to 9.3 %, so the Sheet adds about 2 to 4 points to the page, and the first prototype adds 4 to 12 points. The Beams and the Stack are in the range of the Sheet.
- **The render server does the same work for each variant.** Its time is 1.5 s to 1.9 s in 10 s for the first prototype and for the new variants. The difference between two runs of one case is as large as the difference between two cases.
- **The pictures save little on the Simulator.** The Sheet with live canvases used 12.0 % and 12.4 %, against 10.8 % with pictures. The run with pictures has less work in theory; the measured gain is about one point.
- **The tilt case shows no difference.** With a tilt that changes 60 times each second, a second set of runs gave 20.1 % to 39.8 % for the first prototype and 16.4 % to 40.5 % for the Sheet, with 58 to 60 frames each second for each. Two runs of one case differ by a factor of two, so these values do not show which is cheaper. Plan 4.2 measured the loss of frames of the first prototype on the device; the same trace of the Sheet on the device is necessary.

Limits of these values: four other sessions built and tested on the same Mac during each run, so the noise is large. No run is from the build with the owner decisions of 2026-11-29. Those decisions do not change the loop; they change the band (a limit of 30 %, and the add operation in dark appearance), so the tilt case needs a new measurement. The runs are from the build before the fixes of the review (4.3). Those fixes removed 8 threads of 152 and changed strengths and colors; they did not change the layers or the loop. The values are relative, from a Simulator and a Debug build. They are not device values, and they say nothing about energy or heat. The file `.local-output/hem/measure/host-cpu.txt` has the app CPU time from `ps` as a second reading; it agrees in direction with the meter.

## Part 4. Recommendation and questions for the owner

### 4.1 Recommendation

Use the **Sheet** for the next step: a look by the owner on the device, then a device trace.

- It keeps each owner decision of plan 3.5 and each fixed decision of the hem: the liabilities hang below the zero line, the hem is the trend line of the contract, only the light moves, the light goes from the oldest snapshot to the newest with the speed from the rate of change, a range with one snapshot has no light, the band changes a thread by 15 % at most, the mood reads the sign, and each color cue has a cue with no color.
- It is the only variant that reads as one curtain in each state with three snapshots or more.
- It keeps a baseline for the debt, so the debt of two snapshots can be compared.

Do not use the Beams: they read as a bar chart. Keep the Stack only as the object of question 1.

### 4.2 Questions

The owner answered each question on 2026-11-29. The questions stay here as they were asked; [Part 5](#part-5-owner-decisions-2026-11-29) has the answers.

1. **The liabilities below the zero line (owner decision 5).** The audit does not show that this decision makes the mark worse: the hanging rays give the debt its own baseline. It has a cost: the liabilities take about one fifth of the height in the growth state, the same amount shows two times (above the hem and below the zero line), and the hero line is flatter. The Stack shows the other answer: one direction, a hem that is 26 % steeper, and no baseline for the debt. This record recommends the decision as it is. The owner must see the Sheet and the Stack side by side.
2. **The color of the earlier periods of the hem.** The contract makes them neutral. On the dark page the neutral line is duller than the light below it, so the hem is not the brightest part of the mark (finding 7 of 2.4). Proposal: on a hem, the earlier periods take the bright color of the light; the current period keeps the tint, the heavier stroke, and the head. The lab showed it with a switch when the question was open. This changes the trend-line rule of section 5 for this mark only.
3. **A fall of brightness, two hues, and a glow that are not data.** The grammar permits a fade along a thread only when the fade is data, it makes an ink fill flat, and it gives a glow to a head and to a selected mark only. The lit part of a ray goes from the first mood color at 60 % at the zero line to the second mood color at the hem, and in dark appearance a soft glow lies below the lit sheet. These are form: they make the hem the brightest part. The hero current has each of them (a gradient of the two mood colors along a thread, a soft start, and a glow), and plan 2.1 states that a lit thread can glow in dark appearance. The review of 4.3 reads the two hues in light appearance as a risk: a blue foot and a green top can look like two series. Are these named exceptions for a hero thread, as the highlight band is? The other form is one flat mood color along the lit part.
4. **Threads that are not snapshots.** The Sheet draws about 12 fine threads between two rays. Each ends on the line that the contract already draws between two snapshots, each is thinner and weaker than a ray, and none has a part with no light. If the owner reads them as data, the Beams are the honest form, and they are not a curtain.
5. **The dotted guide of the scrub marker.** The owner decision of 2026-11-23 gives the marker a dotted guide down to the baseline. On the hem the selected ray is on that vertical, and it goes to the zero line at full strength. The variants draw the ray and no dotted guide.
6. **The highlight band at 15 %.** In a still frame the band is not visible in light appearance and it is faint in dark appearance, also on a dense sheet. The limit of owner decision 18 is the cause. Options: accept a band that a person feels more than sees, or raise the limit for the hero bundles after a look on the device.
7. **The hidden form.** Plan 2.4 gives the hidden form the zero line only. The true zero line shows the ratio of the liabilities to the assets, so the variants draw tracks of one height and a rule at the foot. This agrees with "tracks only" of the grammar.
8. **The running light in light appearance.** The color gets deeper in a window; nothing gets darker than the mood color. In a frame the effect is weaker than in dark appearance. Only the owner with the lab open can judge it in motion.

9. **The parts with no light in a long range and with Increase Contrast.** With 60 snapshots the parts with no light are 5.7 pt apart, and they make a comb above the hem and below the zero line. With Increase Contrast they are at 60 % of the ink, so each ray is a strong stick again. The parts are data, and the contrast floor of 3:1 needs their strength. Options: accept the comb, or make the parts above the hem thinner than a ray in a range of more than about 40 snapshots.

### 4.3 The independent review

A separate reviewer (the `design-reviewer` agent) looked at the first set of images and at the code, with the rules of plan 1.3, 2.1, 2.4, and 3.5 and of section 5. It recommended the Sheet. Its findings and their outcomes:

| Finding of the review | Outcome |
| --- | --- |
| Lit threads before the first snapshot, after the last snapshot, and next to an incomplete snapshot draw a net worth that no review states | Fixed. The sheet has no thread outside its rays. One snapshot is one ray |
| The lit part nearly vanished at the zero line in dark appearance (30 % at the foot), so it read as a band at the hem and not as a length from zero | Fixed. The foot is at 60 % |
| The two hues along a thread and the glow below the sheet are not in the grammar | Answered on 2026-11-29: a named exception (Part 5) |
| The Beams read as a bar chart | Agreed. Not recommended |
| The Stack loses the side cue and the baseline of the debt | Agreed. Answered on 2026-11-29: the Sheet (Part 5) |
| The parts with no light make a comb in a long range and with Increase Contrast | Answered on 2026-11-29: hairlines in a long range (Part 5) |
| The hidden form had the labels "Assets" and "Liabilities" with no value | Fixed. The hidden form has no label |
| The hidden form draws tracks; plan 2.4 gives it the zero line only | Answered on 2026-11-29: the tracks stay (Part 5) |
| The running light was hard to see in the frames | Changed. The window makes each thread stronger from its foot, at 75 % or more, with a heavier stroke |
| Two snapshots drew a dense sheet from two values | Fixed. A range with fewer than three snapshots has rays only |
| The parts with no light were below the 3:1 floor: 1.87:1 in light appearance and 2.48:1 in dark appearance at 30 % of the ink, from the pixels of a screenshot | Changed to 52 % and 42 %. From the pixels of the new images: 3.3:1 in light appearance and 3.7:1 in dark appearance |
| The neutral hem is a gray lid on the light in dark appearance | Answered on 2026-11-29: the bright color in dark appearance (Part 5) |

## Part 5. Owner decisions (2026-11-29)

The owner answered the nine questions of 4.2 in the session of this record, from short text options and the Simulator images. The lab code has each answer.

| # | Question | Owner answer | In the lab |
| --- | --- | --- | --- |
| 1 | The liabilities below the zero line | Owner decision 5 stays. The Sheet is the hem | The Sheet is the default variant. The Stack and the Beams are removed from the lab, on the owner's word of the same day. The page has the Sheet and the first prototype |
| 2 | The color of the earlier periods of the hem | **The bright color of the light in dark appearance only.** Light appearance keeps the neutral color. The current period keeps the tint, the heavier stroke, and the head | Built. The switch `-lumen-lab-hem-edge` is gone |
| 3 | The fall of brightness, the two hues, and the glow | **A named exception for a hero thread**, as the highlight band is | No change; the drawing already has them |
| 4 | Threads between two snapshots | Permitted as texture | No change |
| 5 | The dotted guide of the scrub marker | **The ray and the dotted guide are one mark:** the lit part of the selected ray is drawn as the dots of the guide, visible on the dimmed sheet | Built |
| 6 | The highlight band | **Raise the limit for the hero bundles: a start value of 30 %**, with a control from 15 % to 50 % in the lab, for a value from the device | Built. The shared `LumenLabBand.limit` is 30 %, so each hero bundle of the lab has it |
| 7 | The hidden form | Tracks of one height and a rule at the foot, with no label | No change |
| 8 | The running light in light appearance | Keep the deeper color; judge it in motion on the device | No change |
| 9 | The parts with no light in a long range | **Thinner in a range of more than about 40 snapshots.** Increase Contrast keeps the full stroke | Built: 1 pt hairlines from 41 snapshots |

Three answers change a rule that this record does not own. On the owner's word of the same day, this branch wrote them into those files:

| Answer | Rule that changes | Owner of the text |
| --- | --- | --- |
| 2 | The trend-line rule: on the hem in dark appearance the earlier periods are not neutral | Written: [section 5](spec/05-cash-flow-and-chart-language.md), the [decision log](decision-log.md), and plan 2.4 |
| 3 | The thread fade, the flat ink fill, and the glow of the grammar get an exception for a hero thread | Written: plan 1.3 and the decision log. The Lumen foundation takes a rule only when production code has it |
| 6 | Owner decision 18 of plan 3.5 (15 % at most) becomes a start value of 30 % for the hero bundles; the final value needs the device | Written: plan 1.3, 3.5, and 3.7, the decision log, and the shared `LumenLabBand.limit` with its test. The reserve and the spectrum get the same limit |

Answer 5 keeps the owner decision of 2026-11-23: the marker has its dotted guide. On the hem the guide and the selected ray are one mark.

## Part 6. Work after the decisions (2026-11-29)

The owner asked for this work on the same day: write the three rules into their files, remove the first prototype, build the three parts of plan 2.4 that the lab did not have, check three more settings, and merge the branch into `main`.

### 6.1 Main, and the first prototype

- `main` moved 203 commits after the base of the plan branch. It has the light optics prototype (`LumenOptics*.swift`, `-show-light-optics`) and the split of the hero current files. This branch merged `main` first, so that the new parts use the real light and not a copy. Four files had conflicts, each from the plan branch and not from the hem: the launch argument in `App/VeyrandiApp.swift` (the two arguments stay), the sticker shadow of `SummarySentence.swift` (the gem treatment keeps the new shadow helper), the wave switch of the hero current (moved to the split files), and the Xcode project (written from `project.yml` again).
- The first prototype of the hem is removed, on the owner's word. The page "Four loops on one page" shows the Sheet. Commit `2326c9509` has the code of the first prototype, and Part 3 keeps its cost values.

### 6.2 The range control

- **Control.** A native segmented picker with the two ranges of the chart of today: "3 months" and "All". It shows only when the history has more than three snapshots, as the contract offers only covered ranges.
- **Model.** A range is a window on the same snapshots. The layout takes the index of the first snapshot of the range; the scale reads only the snapshots of the range. Host tests cover a range and a change of range.
- **Change of range.** Each ray moves from its place and scale in the old range to its place and scale in the new range, on a spring with no bounce over the Long duration. No ray goes through zero. During the change the layers are live canvases, the running light is off, and the count of the threads between two rays follows the distance between the rays; at the end the still pictures come back. Reduce Motion: the new range at once.
- **Images.** `f-range`: All, three frames of the change (25 %, 50 %, 75 %), and "3 months", in each appearance. The rays spread and the scale changes with no jump at the two ends. In motion the texture between the rays changes its density; this was not seen in motion.

### 6.3 The press and hold

- A press of 350 ms (the Medium duration) on the mark shows the exact amounts in the two labels, with cents, while the finger is down, and plays one soft impact. On a page with the light optics it also sends the touch point to the responses of the light, as a press on an optics card does, so the light starts its ring there.
- **Operated.** AXe held a finger on the mark for four seconds on the page `capital`: three frames during the hold show "Assets 34 600,00 €", and the frame after the release shows "Assets 34 600 €" (`f-capital-hold*`).
- **Not shown: the ring.** In the frames with a held touch (`f-capital-ring03`, `f-capital-ring08`) and in the frames of the real hold, no ring is visible at the mark, in light or dark appearance. The light of the page is weak at the height of the mark, and a ring is a change of that light. The strength of the ring belongs to the light optics prototype. The owner must look at it in motion on the device.

### 6.4 The hand-off on a scroll

- The page `-lumen-lab capital` is the lead on the light optics of `main`: the light, the hem lead, the range control, and three optics cards with sample rows, so that the page scrolls. The scroll offset goes to the responses of the light.
- The lead has the hand-off of the Lumen foundation, with the values of the Overview hero: as it leaves the top, it goes to 0.94 scale, 45 % opacity, a 6 pt blur, and a 28 pt offset. Reduce Motion: opacity only. An accessibility text size: no change.
- **Images.** `f-capital-dark` and `f-capital-light`: the page at rest, at a scroll of 60 pt, and at 150 pt. At 150 pt the lead is blurred and faded behind the bar, and the first card is over it.
- The three values of the hand-off are literals in the Overview hero. The lab has a copy; a shared modifier is the work of the production step.

### 6.5 Three checks

| Check | Result |
| --- | --- |
| Reduce Transparency (`f-rt-*`) | The mark does not change: it is ink and it has no surface. The light behind it is weaker, and the cards of the page `capital` are opaque |
| The cues with no color (`*-gray`: four frames converted to gray) | Owned against owed: the lit part is a dense sheet with a bright edge, and the parts with no light are single thin sticks above the hem and below the zero line. The sign: the sheet rises from the zero line or hangs from it. Each reads in gray, in the two appearances |
| The drag of the scrub (`f-drag*`) | AXe dragged a finger across the mark in three seconds. One frame during the drag shows "review 4 of 12" with the marker and the dotted ray; the frame after the release has no selection |

The color filter of the Simulator does not show in a screenshot, so the gray frames come from a conversion of the color frames.

## Part 7. The hem in the app (2026-11-29)

The hem is production code from the OpenSpec change `build-hem-on-capital-lead`. The lab pages `hem` and `capital` and the lab hem files are removed. Parts 1 to 6 describe the lab work; a name with `LumenLab` in them is a name of that time.

### 7.1 Build steps

| # | Step | Where |
| --- | --- | --- |
| 1 | The rule text: the net worth history shows the hem, and the Capital lead has no balance bar | [Section 5](spec/05-cash-flow-and-chart-language.md), the [decision log](decision-log.md) |
| 2 | The math leaves the DEBUG condition and the lab names: the geometry, the range frame, the light, the speed, the mood, and the nearest snapshot of a touch | `LumenHemMath.swift`, `LumenHemMathTests` |
| 3 | A history row carries the assets and the liabilities of its snapshot | `NativeNetWorthHistory.Row` |
| 4 | The mark: three still canvases (the sheet, the hot sheet, the line), the marker, and the gestures | `LumenHemScene.swift`, `LumenHem.swift` |
| 5 | The kit: `LumenThreadPaint` for the strokes and the colors, `LumenHeroClock` for the loop, `.lumenHeroBand()` on the sheet, `.lumenHeroHandOff()` on the lead | The same files, `NativeCapitalLead.swift` |
| 6 | The plot of the history chart draws the hem; the readout of a selection adds the assets and the liabilities | `NativeNetWorthHistoryChart.swift`, `NativeNetWorthHistoryReadout.swift` |
| 7 | The Capital lead loses the balance bar; the Capital root gives the mood of the net worth to its light | `NativeCapitalLead.swift`, `CapitalRoot.swift` |
| 8 | The lab variant goes: two pages, five files, one test file | `LumenLabGallery.swift` |
| 9 | The checks: host tests, snapshot images, a UI test, AXe | Section 7.4 |

### 7.2 What changed from the lab

- **No cached pictures.** The lab drew each layer into a picture. The band of the kit needs a layer with no state, and the measured gain of the pictures was about one point. Production draws each layer as an equatable canvas, and the loop moves one mask above a still canvas.
- **The paint of the kit.** The thread end is the bright color of the kit: white in dark appearance (the lab mixed 25 % of the mood color into it). A part with no light has the dim value of the kit: 40 % of the ink, and 70 % with Increase Contrast. The glow has the blur and the weight of the kit.
- **The band is 25 %** (`LumenHeroBand.limit`), with no control. The lab control from 15 % to 50 % is gone.
- **No scroll response.** The hem does not read the speed of a scroll. The lead falls back with the position of the scroll.
- **The selection is the selection of the chart.** A tap selects the nearest complete snapshot and a second tap clears it; a press of 0.25 s and a drag scrub, with the selection haptic. The lab press of 350 ms that showed the cents is gone: the readout shows the exact amounts.
- **The range is the range of the history.** The control shows only when the history offers the recent range. The scale reads only the snapshots of the range, and each ray moves on a change.
- **A snapshot with a net worth and unknown sides** (a position with an unknown sign) keeps its lit part and its place on the line. Dashed verticals take the place of the parts with no light, as for an incomplete month; the mark does not make up a split.
- **Hidden amounts** draw the same tracks for each month, so the mark does not show which months are incomplete.
- **Seven points at most.** The capital snapshot gives six earlier month ends and the current day. The rule for more than 40 snapshots and the 60 month state have a host test and a snapshot image, and no data in the app.
- **The mark has one accessibility element.** Its value is the date, the net worth, the assets, and the liabilities of the selected snapshot or of the newest one. The adjustable action moves the selection by one complete snapshot of the range.

### 7.3 What does not show in the app

- **The band of a tilt and the ring of a press.** The hem reads the tilt from the light optics responses and sends the point of a press to them. Only the Overview root in a compact width has the light optics (`RootChrome`), so the Capital root and the net worth page of Overview give no responses: no band and no ring show on the hem. They show when the screen of the hem gives the responses. No snapshot image and no UI test covers the two.
- **The single state.** With fewer than three complete snapshots the app shows the two-point comparison, so the single ray of the lab does not exist in the app.

### 7.4 Gates

The [integration record](lumen-elements-integration.md#6-gates-for-each-element) has the gates. The evidence of gates 1, 2, 3, 6, and 8 is in `openspec/changes/archive/2026-11-30-build-hem-on-capital-lead/evidence.md`. Gates 4, 5, and 7 need the device and are open.

For the device trace: the hem shows only with three or more complete month ends, and the example book (`-native-test-demo`) has two, so it shows the two-point comparison. Launch the app with a new store and a prepared book that has an account opened 220 days before today (`-native-test-store <UUID> -native-test-book <JSON>`; `NativeCapitalHemTests` has such a book, and [testing](../testing.md) describes the prepared books). Open the Capital root and keep the lead on screen. The hem loop is the only hero loop of that root. The states to see are the loop at rest, a change of range between "3 months" and "All", a tap, a press with a drag across the mark, and the scroll hand-off.

## Evidence

This section is the evidence of the lab work (Parts 1 to 6). The lab pages, their launch arguments, and `LumenLabHemMathTests` are gone; [Part 7](#74-gates) names the evidence of the build.

Local only, in `.local-output/hem/` of the worktree `lumen-hem-variant-662e2b`:

| Path | Content |
| --- | --- |
| `shots/` | 80 screenshots from the iPhone 17e Simulator: `<variant>-<state>-<look>.png` for the four variants, the five states of the brief, and the two appearances, with the loop stopped; the Sheet in the states `pair`, `gap`, `smallDebt`, and `long`; four frames of the running light for each appearance (`sheet-run0.15` to `sheet-run0.75`) and one frame of the first prototype (`prototype-run`); the band (`sheet-band`, `prototype-band`); the band at 15 % and at 50 % (`sheet-band15`, `sheet-band50`); a right-to-left layout; Increase Contrast; an accessibility text size; Reduce Motion; the scrub (`sheet-scrub`) |
| `sheets/` | Contact sheets: `matrix-dark`, `matrix-light`, `states-dark`, `states-light`, `run-dark`, `run-light`, `misc`, `final` (11 control frames, `shots/final-*.png`), and the sheets of Part 6: `f-range`, `f-capital-dark`, `f-capital-light`, `f-checks` (`shots/f-*.png`, 52 frames) |
| `measure/`, `measure-sweep/` | The meter files and the `ps` readings of Part 3; `table.py` prints the tables, and `contrast.py` prints the contrast values |
| `host-test.log`, `lint.log`, `build.log` | The check logs |

Launch arguments of this record, after `-lumen-lab hem`: the variant argument `-lumen-lab-hem` is gone with the other variants (`beams` and `stack` exist up to commit `d3441ec81`, the first prototype up to `2326c9509`); `-lumen-lab-range recent|all` sets the range; `-lumen-lab-hem-morph <0 to 1>` holds a change of range from All at one place; on the page `-lumen-lab capital`, `-lumen-lab-scroll <points>` sets the scroll offset and `-lumen-lab-ring <seconds>` holds a touch of that age; `-lumen-lab-state` also takes `pair`, `gap`, `smallDebt`, and `long`; `-lumen-lab-hem-light <0 to 1>` holds the running light at one place of its cycle; `-lumen-lab-hem-band <0.15 to 0.5>` sets the limit of the highlight band; `-lumen-lab-hem-canvas` keeps the layers as live canvases.

Checks:

- `swift test --build-system native --filter 'LumenLabHemMathTests|LumenLabMathTests'`: 18 tests in 2 suites passed, exit 0, on the final code. `LumenLabHemMathTests` has 10 tests: the true lengths on one scale, the equal parts with no light, the threads, an incomplete snapshot, the edge states, the band, the thin parts of a long range, a range, a change of range, and the light. These are the lab tests of that time; the production tests are `LumenHemMathTests` (Part 7).
- `mise exec -- ./tools/lint.sh`: exit 0.
- `xcodebuild build` for the iPhone 17e Simulator: succeeded.
- Operated with AXe: one tap on a snapshot of the Sheet in each appearance. The marker, the selected ray, and the three amounts changed.

## Limits of this evidence

- The owner did not look at a variant. Each statement about how a variant reads is a claim.
- Each image is from the build with the owner decisions of 2026-11-29. No image and no value is from a device. The running light, the band, and the marker transition were not seen in motion; the frames come from a fixed place of the cycle.
- The contrast of the parts with no light comes from the pixels of screenshots (`contrast.py`), not from a gate: 3.7:1 in dark appearance at 42 % of the ink, and 3.3:1 in light appearance at 52 %, in three states each, and the same values in the images of 2026-11-29. At 45 % the value in light appearance was 2.7:1. One capture does not have the brightest part of the light behind each ray.
- A thread of the sheet between two rays is texture, and it is below the 3:1 floor of a graphic mark by design; the ray, the hem, and the head carry the data. The contrast of the lit part of a ray on the light was not measured.
- Dim Flashing Lights and VoiceOver speech were not checked. The spoken value exists in the code; AXe shows the element as adjustable and does not show its text. Part 6 has the checks of Reduce Transparency and of the cues with no color.
- The haptic of the scrub was not checked; a Simulator has none. Part 6 has the drag.
- The square end of the liabilities ray with Increase Contrast was not checked at full size. The limit of the band is a property of its two mask operations; no host test covers it, because the operations are SwiftUI views.
- The cost values have the limits of Part 3.
- The ring of a press and hold is not visible in a frame (Part 6).
- The pictures are drawn again when the size, the appearance, or the data changes. The time of that drawing was not measured.
