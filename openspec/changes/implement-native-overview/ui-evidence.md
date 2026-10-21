# Native Overview evidence

- Reference baseline: `d6726249`, isolated under `.local-output/overview/ui-red-baseline` with the new UI test only. The first iOS 27 runs stopped at initial-store startup and are not credited as behavior red.
- Behavioral red: `build-gate -- mise exec -- xcodebuild -jobs 4 -project Veyrandi.xcodeproj -scheme Veyrandi -configuration Debug -destination 'platform=iOS Simulator,id=2A44BB0B-3B25-4BE9-B4EE-4320EFAAE4E7' -derivedDataPath ../UIRedDerivedData -resultBundlePath ../overview-ui-red-26.xcresult -collect-test-diagnostics never CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= -parallel-testing-enabled NO -only-testing:VeyrandiUITests/NativeOverviewTests/testOverviewChartModeAndCustomizationSurviveRelaunch test`.
- Observed: account setup and durable creation completed, then the assertion at NativeOverviewTests.swift:11 failed because `native.overview.mode` did not exist. The test failed in 29.172 seconds on the dedicated iPhone 17 Pro / iOS 26.5. Result and exported hierarchy are in `.local-output/overview/overview-ui-red-26.xcresult` and `red-26-attachments`. This establishes the missing chart/customization public route, not a green result for the implementation.
- Native chart assets: `test_overview_chart_colors_are_generated_from_the_source` failed with no ChartInk role; after generated source roles were added, `python3 -m unittest tools.tests.test_color_asset_parity tools.tests.test_color_tokens` passed all 33 tests. Source values and contrast floors did not change.

First-launch demonstration red: frozen `d6726249` source with the new UI test only,
`build-gate -- mise exec -- xcodebuild -jobs 4 -project Veyrandi.xcodeproj -scheme Veyrandi -configuration Debug -destination 'platform=iOS Simulator,id=2A44BB0B-3B25-4BE9-B4EE-4320EFAAE4E7' -derivedDataPath ../UIRedDerivedData -resultBundlePath ../overview-demo-red.xcresult -collect-test-diagnostics never CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= -parallel-testing-enabled NO -only-testing:VeyrandiUITests/NativeOverviewTests/testFirstLaunchDemoIsSeparateAndStartOwnDataPersists test`.
Observed: test failed in 22.960 seconds at the first Example data assertion. The native
render showed Currency setup instead of a demonstration. Result: `.local-output/overview/overview-demo-red.xcresult`.

Source copy review C1–C8 read the actual EN/RU keys and sample values. It found misleading New budget/subscription/debt actions, an untranslated Show action, and validation messages that also appeared for storage/CAS failures. Commands now reuse the existing native creation forms; Show has a Russian translation; each context editor distinguishes local validation from retained-input save recovery. `testOptionalBlocksOpenTheirCreationEditors` exercises all three optional block routes and reviewed cancellation. The original native Overview route red is the public boundary evidence; no separate optional-creation red was observed. The new regression is pending execution. Copy-only corrections need no separate arithmetic test. The proposed C7 word budget remains advisory for the explicit current-version action, whose meaning must remain clear. Native layout and render critique remain pending.


## Independent native critique, round 1

Reviewer: the same independent projection worker will review round 2. This round is read-only and scores observed pixels, not the author's rationale. Build: `e54f4dd2`. Design read: how is the selected month going? Difference, income/expense and source drilldowns are the focus. Native chrome, neutral surfaces, a separate labelled example space, and financial source contracts stay fixed.

All paths below are under `/Users/po4yka/.codex/worktrees/native-overview/veyrandi/.local-output/overview/critique/r1/`:

- EN light: `phone-en-light-top.png`, `phone-en-light-chart.png`, `phone-en-light-tiles-top.png`, `phone-en-light-tiles-bottom.png`, `phone-en-light-trip-insight.png`.
- EN dark: `phone-en-dark-top.png`, `phone-en-dark-chart.png`, `phone-en-dark-tiles.png`.
- RU dark AX5: `phone-ru-dark-ax5-top.png`, `phone-ru-dark-ax5-hero.png`, `phone-ru-dark-ax5-summary.png`, `phone-ru-dark-ax5-chart-labels.png`, `phone-ru-dark-ax5-chart.png`, `phone-ru-dark-ax5-hidden-chart.png`.
- Also inspected `phone-en-light-upcoming.png` (actually Assets/Goal/Accounts) and `phone-en-light-categories.png` (actually Accounts/Upcoming and a partial Categories strip). Filenames are not evidence of unseen content.

The four owner CleanShot attachments in the request are the EN light reference. There is no same-state HTML render for RU, dark or AX5. iPad, Reduce Transparency and motion were not provided. The hidden-chart filename shows a hidden Week tile, not the main chart: that tile masks its amount and relative heights, but it does not prove whole-page privacy or the hidden main chart. No pixel contrast measurement or VoiceOver audit was performed by this critique.

| # | Rubric line | Score | Visible evidence and change needed for 5 |
| --- | --- | --- | --- |
| 1 | Main question | 2 | AX5's first viewport is almost all Example banner; shorten support content and bring Difference forward. |
| 2 | Not the category average | 4 | Difference, spending sources and work-hours insight are specific; make supporting blocks equally concise and useful. |
| 3 | Hierarchy | 3 | The hero leads inside its card, but banner, period and a generic warning push it down; group the top more tightly. |
| 4 | Typography | 2 | RU AX5 readout truncates exact totals and chart labels overlap; stack label/value and adapt chart axes. |
| 5 | Color roles | 4 | Neutral surfaces and control tint work in light/dark; connect the positive income dots to the matching readout part. |
| 6 | Rhythm and space | 2 | Assets and Liabilities have large empty regions and tiles are tall; let compact content set the height. |
| 7 | Craft | 2 | avg overlaps EUR60 and the slider has no visible purpose label; separate gutter labels and label day selection. |
| 8 | Native fluency | 4 | Chrome and segmented control are native; custom charts still need AX5 layouts without collisions. Native chrome shape differences are not defects. |
| 9 | Copy | 2 | First-goal ordering and supplied-period wording expose implementation language; use specific financial labels. |
| 10 | Financial clarity | 2 | Exact totals are ellipsized, goal target is unlabelled and the unavailable warning names no affected source; preserve digits and identify the basis. |
| 11 | Motion | Not scored | Stills do not establish state transitions or Reduce Motion behavior. |
| 12 | Setup honesty | 4 | Example data and Start with my data are explicit; retain them in a compact AX5 presentation. No purchase surface is in scope. |

Five highest-value asks:

1. **Blocker, typography/financial meaning:** RU AX5 `phone-ru-dark-ax5-chart-labels.png` shows Spent as `137…` and Income is also abbreviated. Use vertical labels and complete `1 378,22 €` / `3 410,00 €`, without weakening assertions or clamping accessibility text.
2. **Major, chart craft:** `avg` collides with EUR60 in EN light/dark; AX5 axes and dates overlap. Give the labels space or a readable list at AX5. Label the slider `Select day` / `Выбрать день`.
3. **Major, hierarchy and useful recovery:** shrink the Example/header stack while retaining its identity, date and exit. Replace `Some values are unavailable. Open the source to check its basis.` / `Некоторые значения недоступны…` with a scoped, actionable route that identifies the affected value.
4. **Major, compact tiles:** reduce repeated selected-week/month wording and separate delta/label stacks. Label the goal `of €5,000.00`, rather than `Assigned to the first goal`. For the unchanged liability example, `Unchanged since Apr 1, 2026` can replace the separated zero-delta block without changing the value.
5. **Major, insight basis:** group `80 work hours`, label the bar ends `0` and `160 paid hours`, and replace `0.5 of the supplied period's net earnings` with plain wording for the actual entered period. Move `Based on your supplied net earnings and paid hours.` to detail. A monthly phrase is valid only when the entered period is a month.

Additional Minor: Housing and Groceries use a generic tag glyph rather than contextual category glyphs. Author declined this ask until an owner category-glyph preference exists; do not substitute guessed identity. The proposed month-specific insight phrase is also declined for general production copy because work inputs can use a custom noncalendar period. These declines do not authorize hiding the entered period or inventing a monthly basis.

Taste C: realistic exact synthetic names/amounts and no marketing or generated praise. Useful-message and plain-word findings are the quoted warning, `Assigned to the first goal`, `Change from the same days last week`, `0.5 of the supplied period's net earnings`, and `Based on your supplied net earnings and paid hours.` RU AX5 additionally shows poor line breaks and ellipsized financial text. User-entered names such as Housing are not interface-translation defects. Native section D exceptions were respected: no request for gradients, extra glass, press scales, new font families or changed tile structure.

Stop result: **Not done**. Several mandatory lines are below 3, and the required lines 1, 7, 9 and 10 are below 4. Round 2 must assess the fixes on new renders with this same reviewer.

### Manual iPad empty-layout recovery

On the dedicated iPad mini/iPadOS26.5 with the e54f4dd2 native binary and a
synthetic demo namespace, hide all twelve blocks through Customize, then Done.
Observed the explicit all-hidden message and reachable Customize action. Relaunch
kept the empty layout. Reopen Customize, Show Cash flow, Done: Difference and the
cash-flow chart returned with the accepted demo totals. A second relaunch kept
that recovered layout. Native captures: `.local-output/overview/ipad-all-blocks-hidden.png`
and `ipad-recovered-cash-flow.png`. This is interaction evidence for durable empty
layout and recovery, not a render of the later critique corrections.


## Independent native critique: round 2

Same critic as round 1. Read-only visual review; no production code changed. The primary Overview appearance is frozen at the author-provided 295f2899 boundary. The pending replacement-book clock correction and retained-trip-link correction do not affect these initial example renders. Source rationale was not used as visual proof.

## Viewed evidence

Root: `/Users/po4yka/.codex/worktrees/native-overview/veyrandi/.local-output/overview/critique/r2/`.

All 24 root PNG files were inspected:

- `phone-en-light-reduced-top.png`, `-chart.png`, `-tiles.png`, `-assets-goal.png`, `-sections.png`, `-trip-insight.png`.
- `phone-en-dark-normal-top.png`, `-chart.png`, `-flow.png`; `phone-en-dark-reduced-trip-insight.png`.
- `phone-ru-dark-ax5-reduced-top.png`, `-summary.png`, `-readout.png`, `-full-totals.png`, `-chart.png`.
- `phone-ru-dark-ax5-hidden-top.png`, `-cash-flow.png`, `-chart.png`, `-neutral-plot.png`, `-plot-lower.png`. The file ending `hidden-chart` shows the list action and Week tile, not the main plot. The last file shows the actual hidden plot baseline and equal neutral stubs.
- `ipad-en-light-top.png`, `ipad-en-dark-top.png`: native sidebar closed. The supplied iPad capture record identifies its built source as 4132e547897a26f91ca73e0cde8d871e4645df6a; these images are earlier captures, not proof of every later change.
- `motion-frames/normal-004.png`, `-007.png`, `-018.png`, `-020.png`, `-021.png`, `-022.png`, `-023.png`: sampled actual mode transition. Frames 20–23 show Flow, partially revealed Over time columns, full columns, then average/income/outlier annotations. One-frame-per-second sampling does not establish smoothness or exact timing.

Reference: the four supplied CleanShot images in the user request, normal EN light only. No same-state HTML reference exists for dark, RU AX5, hidden mode or iPad because the earlier local-file browser request was denied; no bypass was used. Native chrome shape differences are not findings. The author reports actual system AX confirmation of Reduce Motion/Transparency enabled for reduced captures and disabled for normal captures. The reduced-motion video attempt did not actually change mode and receives no transition credit.

Not inspected: lower iPad tiles/content, narrow or split iPad windows, RU normal-size light, AX5 lower goal/asset/trip/work detail, VoiceOver audio, exact pixel contrast, the unavailable-values destination, and a successful reduced-motion mode transition. Static neutral stubs are evidence of hidden appearance, not of spoken privacy or transition interruption. No new build or test was run for this review.

## Scores

Clean and correct is 3; 4 is a strong shipping result; 5 is reference quality. A gap in observation is not a demonstrated implementation failure.

| # | Criterion | R1 | R2 | Visible evidence and change needed for 5 |
|---|---|---:|---:|---|
| 1 | Main question | 2 | 3 | The EN hero clearly answers the month question, but the AX5 first viewport contains only title, example banner and month. Give the secondary example message less vertical dominance before the financial answer. |
| 2 | Not the category average | 4 | 4 | Neutral ledger summary, exact source-oriented composition and proportional Flow avoid decorative advice. A 5 requires the same deliberate economy at AX5; do not add ornament or invented category glyphs. |
| 3 | Hierarchy | 3 | 3 | Difference leads the EN financial card, but the AX5 Example data banner competes at heading scale. Reduce secondary banner weight and space while preserving the explicit example label and exit. |
| 4 | Typography | 2 | 3 | The previously truncated amounts now read in full, including `1 378,22 €` and `3 410,00 €`; however `период про- / должается` is an awkward forced split and supporting text dominates several AX5 viewports. Use a shorter status phrase and coherent pauses, without reducing the chosen accessibility size. |
| 5 | Color roles | 4 | 4 | Tint remains on actions, income has a dot and label, and Flow categories have names. Both appearances are legible by inspection. A 5 needs the missing measured contrast and lower AX5 state evidence, rather than new color styling. |
| 6 | Rhythm and space | 2 | 3 | Default-size tile groups are much tighter, but the AX5 hidden plot has nearly a viewport of empty canvas above tiny neutral stubs. Bound non-text geometry separately from text growth; keep readable dates and controls. |
| 7 | Craft | 2 | 3 | Full exact values, separated average/axis labels and named selection landed. The excessive empty hidden chart and AX5 word splitting still make the screen feel unfinished. Remove empty geometry and check the resulting full scrolling sequence. |
| 8 | Native fluency | 4 | 4 | Native toolbars, tabs, segmented control and iPad navigation read as Apple UI; reduced transparency remains coherent. A 5 needs narrow-window, keyboard and lower iPad evidence, not a custom chrome redesign. |
| 9 | Copy | 2 | 4 | `of €5,000.00`, `To go`, `Unchanged since Apr 1, 2026`, `Paid hours: 160` and the explicit work period now explain the values. Shorten the AX5 Russian progress phrase and give `Selected week` an actual date range for a more precise result. |
| 10 | Financial clarity | 2 | 4 | Exact Difference, income, expense, goal target, work period and scheduled-payment qualifications are visible; hidden plots contain equal stubs and no amounts. For 5, show the weekly interval in the tile and inspect the unavailable-value route plus spoken hidden output. |
| 11 | Motion | — | 3 (partial evidence) | Sampled frames show a state-triggered calendar reveal followed by annotations and a stable Flow state. Smoothness, interruption and the successful Reduce Motion equivalent remain unobserved. A 5 needs the actual reduced transition and sufficient frame cadence. |
| 12 | Setup honesty | 4 | 4 | `Example data`, its fixed date and `Start with my data` are explicit, with no fabricated paid offer. A 5 needs the corrected replacement-book clock route verified natively; reduce banner dominance without hiding its exit. |

Six of twelve scored lines reach 4; no line reaches 5. Lines 1 and 7 remain below the stop threshold. This is progress from round 1, not a plateau.

## Earlier asks

1. Full AX5 money: **landed** in the inspected totals and summary; no ellipsis remains there. The vertical readout is materially clearer.
2. Chart average/axis overlap and unnamed slider: **landed**. `avg`/`сред.` sits inside the plot away from amount-axis labels; `Select a day` is visible. Exact current-day selected readout was not provided.
3. Example banner and nonactionable warning: **partly landed**. EN banner is compact and the generic warning is now an actionable `Review unavailable values` link. The AX5 banner is still much too dominant. The link destination was not rendered here.
4. Tile whitespace and goal meaning: **landed at normal size**. Goal target is explicitly prefixed `of`, remaining amount says `To go`, and liabilities accurately say unchanged. Equal grid height still leaves some spare Assets/Liabilities space, but no new blocker is asserted from this alone.
5. Work-hour grouping and basis: **landed**. `80 Work hours`, the 0–160 track, `50% of your net pay` and `Sep 1–30, 2026` are readable and logically grouped.

Declined asks remain declined: a distinct category glyph without a stored owner preference; a monthly-pay phrase for inputs that can use custom periods; web-shaped chrome; decorative gradients or financial advice.

## Five highest-value next actions

1. **Major, rhythm/craft, RU AX5 hidden plot:** in `phone-ru-dark-ax5-hidden-plot-lower.png`, most of the card above the baseline is empty. Use a compact bounded neutral plot when hidden, rather than retaining the expanded financial chart canvas. Keep safe dates, equal stubs and the list action. This is wasted non-text space, not a request to shrink accessible text.
2. **Major, hierarchy/main question, RU AX5 first screen:** in `phone-ru-dark-ax5-reduced-top.png`, `Пример данных`, its date and the three-line `Начать со своих данных` pill occupy most of the content viewport before any amount. Present the same label/date/exit with less secondary visual weight and capsule padding. Retain the explicit example identity and visible exit; do not hide them in a menu merely to make the score pass.
3. **Minor, typography/copy, RU AX5 summary:** replace the visibly broken `период про- / должается` with a shorter natural status such as `не завершён`, keeping the separate `Разница · 1–24 сент.` basis. Avoid discretionary hyphenation of this supporting phrase. The full money values must remain unchanged.
4. **Minor, financial clarity, Week/Top spending:** the tiles say `Selected week`, although their €137.97/€90.95 values use only part of September. Add the actual interval, e.g. `Sep 21–24`, so the tile can be read independently. The screenshot alone does not prove the exact interval; derive the displayed interval from its existing projection, not from this suggested example.
5. **Verification gap, motion:** obtain one actual mode change with Reduce Motion enabled, and inspect denser normal transition frames if smoothness is to be claimed. The unsuccessful reduced recording cannot establish the equivalent. Keep the static final privacy state already shown; no animation redesign is requested on this evidence.

## Taste review C and quick tests

- Realistic data: pass for the inspected synthetic ledger; varied exact amounts and explicit Example data. This is synthetic accepted-source evidence, not a person's live finances.
- Plain words: no marketing, praise, exclamation marks or generated slogan observed. `Schedule estimates do not confirm payment.` is formal but specific and defensible; it is not a required rewrite.
- Useful recovery: the action `Review unavailable values` is visible, but its destination and recovery are not part of these renders.
- EN/RU reading: full inspected strings are grammatical apart from awkward Russian line splitting noted above. English user-authored category names in a Russian interface are not a localization defect. No request to translate stored names.
- Word budget: the AX5 banner is visually excessive; that is a hierarchy/layout defect, not a claim that large accessible text itself violates a word limit.
- Squint: the EN financial card lands on Difference. AX5 first viewport lands on Example data; this remains a failure of the primary design read.
- Category: neutral finance, six required tiles and native controls follow DESIGN.md and are not scored down. No invented advice or neon balance hero appears.
- Specificity: exact amounts, period, goal target and work input period explain their place. `Selected week` is the one visible scope phrase that can be more precise.
- Subtraction: the empty hidden chart canvas can be removed without losing meaning. Removing the example label or exit would lose required meaning and is not proposed.
- Stranger: chart selection now has a visible purpose; goal/work values now have units and basis. The trailing unavailable-values link still needs its destination inspected.

Not done.


Round 3 source corrections: bound non-text chart geometry (112 points hidden at accessibility sizes; at most320 with visible values), replace the Russian progress phrase with `период не завершён`, and show the covered weekly interval from the existing projection. At accessibility sizes the labelled example/date becomes a native disclosure with the same exit action inside; the default-size banner remains expanded. This declines a permanently expanded exit at AX5: no accepted owner rule requires it, and the direct native disclosure preserves access without shrinking text. New renders and an actual reduced transition are required before scoring these changes. These are presentation changes; the existing public projection and native behavior red cover their source boundaries, and no arithmetic rule changes.

The AX5 disclosure test initially failed after expansion because its ancestor
accessibility identifier propagated to the actual Start with my data button.
The exported native hierarchy showed both buttons with the disclosure identifier.
The correction removes that ancestor identifier and locates the disclosure by
its unique Example data label child. Exit readiness and collapsed nonexistence
assertions stay unchanged. The same two native methods then passed in
`clock-1/green-2.xcresult`: two tests, zero failures or skips, 124.805 seconds.
This also verifies current-month replacement-book behavior after relaunch.

Two Russian Difference snapshot candidates were recorded after their exact old
comparison failed, separately for `xcode27-ios26.5` and `xcode27-ios27`.
The parent inspected both complete before/candidate pairs. The exact amounts,
category chip, sentence breaks and background stay intact. The caption changes
to `период не завершён` and is darker because the old images had not incorporated
the existing canonical ShellSecondaryLabel correction from main `46f612ad`.
That source was inspected; this is not described as a text-only pixel change.
Normal comparison then passed for both exact methods in the held pipeline,
with zero failures or skips and recording disabled.

Observed iPad visual defect: the actual normal-size portrait render
`critique/r3/ipad-en-light-first-scroll.png` exposed four 160-point columns.
The accepted `Emergency fund` title broke inside its first word, and sparse
content inherited a tall grid row. Regular-width windows now use a 220-point
minimum tile width. Compact-width phones retain their 160-point minimum and
accessibility sizes retain one column. Tile surfaces now follow their own content
height instead of stretching to the tallest neighbor in the native grid row.
No text-size clamp, name rewrite or
financial calculation changes. Scoped formatting/lint and diff check passed;
the corrected native render and subsequent compiler/Simulator checks are pending.

Actual RU AX5 hidden render exposed a hyphen inside `списком` in the days-list
button. Its Russian label is now the shorter result name `Дни списком`; the
English key, destination, action identifier and selected Dynamic Type size stay
unchanged. JSON parsing and diff review passed. Fresh native copy render pending.


## Independent critique — round 3


Same critic as rounds 1 and 2. Read-only review of actual native pixels and extracted motion frames. The main question remains: **How is the selected month going?** Neutral native chrome, six default finance tiles, real accepted sources, and the owner decisions remain fixed. The reference is the four owner-provided English/light CleanShot images; no same-state Russian, dark, or iPad HTML reference was available. A denied local-file HTML render was not bypassed.

## Evidence inspected

All paths below are relative to this report directory. These are the exact files inspected, rather than a claim to have inspected every file in the directory.

| Matrix | Actual files inspected |
| --- | --- |
| Phone EN light | `phone-en-light-top.png` |
| Phone EN dark | `phone-en-dark-top.png`, `phone-en-dark-reduced-chart.png` |
| Phone RU dark AX5, Reduce Motion/Transparency | `phone-ru-dark-ax5-reduced-top.png`, `phone-ru-dark-ax5-reduced-example-expanded.png`, `phone-ru-dark-ax5-reduced-summary.png`, `phone-ru-dark-ax5-reduced-readout.png`, `phone-ru-dark-ax5-reduced-full-totals.png`, `phone-ru-dark-ax5-reduced-chart.png` |
| Phone RU dark AX5, hidden | `phone-ru-dark-ax5-hidden-initial.png`, `phone-ru-dark-ax5-hidden-plot.png`, `phone-ru-dark-ax5-hidden-compact-plot.png` |
| iPad EN light | `ipad-en-light-top.png`, `ipad-en-light-first-scroll.png`, `ipad-en-light-middle.png`, `ipad-en-light-categories.png`, `ipad-en-light-content.png`, `ipad-en-light-insight-detail.png` |
| iPad EN dark | `ipad-en-dark-top.png`, `ipad-en-dark-tiles.png`, `ipad-en-dark-middle.png`, `ipad-en-dark-categories.png`, `ipad-en-dark-content.png` |

This is 23 static PNGs. File names alone were not treated as scroll-position evidence: `hidden-initial` shows tiles, whereas the two later hidden plot captures show the main plot. The iPad sidebar is closed in the inspected primary captures. All lower blocks were observed in both English appearances. The Insight detail was actually opened; editing and keyboard use were not observed.

The immutable iPad/phone bundle is `Veyrandi.app`; the supplied iPad capture record identifies executable SHA256 `a32aadd9556b037b58277ca8812b8f5d81e258daafd18824438cd71ed88dc07c`. Read `phone-evidence.txt` and `ipad-evidence.txt` for device, capture, and input-routing limits. Actual native Settings values were reported and captured as Reduce Motion=1 and Reduce Transparency=1 for the reduced phone state; these were not developer environment substitutes.

### Motion samples inspected

- Successful reduced-mode video: `phone-reduce-motion-mode.mp4`, with native state checks Over time 1 → Flow 1 → Over time 1. Inspected `reduced-dense-first/frame-{001,003,004,005,006,007,008,009,014}.png` from 8.7–9.7 seconds at 15 fps. The old plot remains complete through the pending control state, then the complete Flow appears without staggered bands.
- Actual return window: `reduced-dense-return-actual/frame-{001,004,005,006,007,008,020}.png` from 29.2–30.5 seconds at 15 fps. Frame 006 still shows Flow; frame 007 shows the complete Over time plot, including bars, average, income markers, and outlier annotation. Frames 008 and 020 remain complete. The incorrectly sampled `reduced-dense-return/` directory was not used.
- Normal motion: `normal-motion-frames/frame-{012,013,014,019}.png`, extracted at 5 fps from the earlier round-2 source `295f2899`, whose normal chart motion is stated unchanged. The sequence shows plot axes/future stubs, then calendar-ordered groups of bars, then all bars. This demonstrates staged state change, not full-frame-rate smoothness. Normal/reduced motion equivalence is now observed; interruption and rapid reversal remain untested.

## Stranger read and copy

The selected month, Difference, income, and expense are intelligible without a tutorial. The current exact hero remains the focal point. The smaller sample Disclosure label preserves the example identity while leaving room for the month answer; expanding it reveals the reference date and the explicit Start with my data action.

Two captured Russian strings read poorly as line arrangements rather than as financial concepts: **“Показать дни спис-ком”** and **“Больше всего потра-чено”**. The latter occupies four large-text lines in the Top spending tile. Suggested whole phrases are **“Дни списком”** and **“Основные расходы”**, respectively. The shorter status **“период не завершён”** now reads naturally and no longer splits the earlier long word. “Work hours” with 80, the 0–160 paid-hours scale, 50% net pay, and the explicit actual period now form one understandable group; no unsupported monthly interpretation is requested.

## Scores

Scale: 3 clean and correct, 4 top-studio quality, 5 reference quality. Scores apply to inspected renders, not to pending source corrections.

| # | Line | R2 | R3 | Visible evidence | One change or verification needed for 5 |
| --- | --- | ---: | ---: | --- | --- |
| 1 | Main question | 3 | 4 | EN top makes +€2,031.78 the focal answer; collapsed RU AX5 sample disclosure allows the complete hero into the first viewport. | Verify the same immediate answer in a narrow iPad window and the new binary, with no competing setup content. |
| 2 | Not the category average | 4 | 4 | The month narrative, exact source drill-downs, daily plot, and actual capital/goal tiles have a useful financial structure without invented advice. | Bring the remaining regular-width tile craft to the same standard as the month narrative. |
| 3 | Hierarchy | 3 | 4 | The compact example label sits above the dominant month answer; summary and chart readouts follow it, and expansion is an explicit user action. | Remove the lower iPad tile imbalance so the complete page has the same deliberate hierarchy. |
| 4 | Typography | 3 | 3 | Exact amounts survive AX5 without ellipses, but captured iPad “Emer-gency / fund” and the Russian list/title word breaks remain visible. | Render whole, readable headings and action phrases at the inspected widths and AX5 without font clamping. |
| 5 | Color roles | 4 | 4 | Both appearances use neutral surfaces, control tint, and labeled category/status colors; positive income has a word and marker as well as color. | Add measured contrast evidence and verify the same roles in fresh qualification/recovery states. |
| 6 | Rhythm and space | 3 | 3 | The hidden plot is now compact, but the captured four-column iPad tile grid leaves Liabilities with a large empty area and an uneven second row. | Verify the wider grid minimum and independent content heights in fresh light/dark iPad captures. |
| 7 | Craft | 3 | 3 | Main plot/readout alignment is improved and amounts are complete; the broken Emergency fund heading and sparse liability tile still look unfinished. | Eliminate these concrete tile defects in the rendered binary. |
| 8 | Native fluency | 4 | 4 | Native toolbar, segmented control, Disclosure, list/detail navigation, and iPad chrome form a coherent Apple interface. | Verify resizable-window and keyboard/pointer behavior rather than extrapolating from portrait captures. |
| 9 | Copy | 4 | 4 | The month status, actual Sep 21–24 week range, goal target, and insight basis are specific and factual; no marketing filler was visible. | Replace the two awkward Russian large-text arrangements with short whole phrases and inspect them. |
| 10 | Financial clarity | 4 | 3 | Exact signs/amounts, periods, full readouts, and neutral hidden plot are clear; captured Upcoming individual amounts lack an approximation marker for the supplied target-only variable terms, although the section total is qualified. | Render the new per-row estimate qualification, including its accessible wording, and verify the capital attribution/unavailable state from the updated binary. |
| 11 | Motion | 3 (partial) | 4 | Actual reduced transitions keep the old state complete and switch to the complete equivalent; normal sampled frames show one calendar-ordered chart beat. | Observe full-rate playback, interruption, and rapid mode reversal without losing the final state. |
| 12 | Setup honesty | 4 | 4 | Example identity stays visible; expanded native Disclosure exposes date and direct exit. The separate native Disclosure exit test is reported 2/2 green, distinct from pixel inspection. | Verify the same clear identity and reachable exit in narrow iPad and VoiceOver use. |

Eight of twelve lines are at least 4 (66.7%). No line is below 3. Lines 7 and 10 remain below 4; the 80% threshold is not met. The reduced-motion score improves because the formerly missing actual equivalent is now visible, not because of author intent.

## Earlier asks — outcome

1. **Compact hidden plot: landed.** The compact hidden captures show a short neutral track, safe day endpoints, and no financial axis, average, unequal amount bars, or selected-value readout. Large selected Dynamic Type text is retained.
2. **Compact AX5 example content: landed.** The collapsed native Disclosure gives the month answer space. Expansion shows the exact date and direct exit. A permanently expanded exit is not requested: the accepted owner decision preserves an available native exit without clamping text.
3. **Short whole Russian progress phrase: landed.** “период не завершён” avoids the previous split word.
4. **Actual week interval: landed.** Sep 21–24 is visible rather than an ambiguous “Selected week.”
5. **Actual Reduce Motion state change: landed.** Both successful mode directions and complete reduced final states are now sampled. Full-rate smoothness and interruption are still gaps.

## Five next changes, highest value first

1. **iPad, normal-size finance grid — major, known fix not rendered.** In `ipad-en-light-first-scroll.png` / `ipad-en-dark-tiles.png`, four narrow columns split **“Emergency fund”** inside the word. Verify the prepared minimum-width change to 220 with a fresh binary, in both appearances; keep the six tiles and exact figures.
2. **iPad Liabilities — major craft gap, known fix not rendered.** The same captures leave a large empty vertical space between **€1,920.00**, the liability line, and its unchanged-balance caption. Verify the prepared independent content-height correction so the card does not inherit an unrelated tile's space.
3. **Upcoming row qualification — financial clarity, known fix not rendered.** The supplied sample terms have target amounts with unknown lower/upper bounds. Captured **€9.99**, **€2.99**, and **€23.91** rows need the new approximation qualification and accessible About wording; preserve the actual amounts and separately qualified schedule total. A global qualification does not replace a row's own meaning.
4. **RU AX5 day-list action — minor, known fix not rendered.** Replace captured **“Показать дни спис-ком”** with prepared **“Дни списком”**, then inspect the actual whole phrase at AX5. Do not shrink the text.
5. **RU AX5 Top spending heading — minor new copy/layout defect.** Captured **“Больше всего потра-чено”** breaks the heading across four lines. Use a short whole phrase such as **“Основные расходы”** while retaining the dominant category, ring, and amounts; inspect the resulting title and card height.

These are concrete defects in the supplied captures. The first four have known source corrections, but that is not rendered acceptance. The fifth was accepted by the owner during this review and remains unapplied/unrendered for this score.

## Taste review C/D and limits

The screen passes the squint test on the month answer. Specific financial nouns and dates carry the content; removing decorative copy does not remove meaning. Buttons name their result. No forced advice, invented recommendation, decorative financial figure, or false sample proof was observed. Neutral native chrome, six default tiles, generic category glyphs without an owner glyph preference, and custom work periods are fixed decisions, not reasons to lower scores. No request is made to add category glyph preferences, force a monthly pay phrase, invent scheduled debt payments, or mimic the reference chrome shape.

Known changes after the immutable capture are **not visually verified**: regular-width grid/content-height correction `b6632940`; “Дни списком”; target-only Upcoming row qualification; and the full accepted-movement capital attribution bridge. The latter also needs the fresh real-source recovery/unavailable state, not only the unchanged sample total. Source and package-test correctness do not supply missing pixels.

No VoiceOver speech, numeric contrast measurement, keyboard editing, narrow resizable iPad, Russian AX5 iPad, or reduced-transparency normal-text iPad review is claimed. Later parent attempts to resize the iPad did not actually change its window; that is a manual verification gap, not an observed app defect. Later RU AX5 iPad screenshots were not part of these 23 inspected files. No inference about personal data or live finances is made from the isolated synthetic namespace.

**Not done.**


After the source freeze ended, the Russian Top spending heading was changed to
`Основные расходы`, as accepted in this round. The category, amounts, ring and
Dynamic Type remain unchanged. Fresh native rendering is still pending.


Additional parent observation after round 3: the same frozen r3 app was launched
in Russian at AX5 on the dedicated iPad `2843EAA1-1596-4588-AF0D-B7C308325572`.
The parent inspected `ipad-ru-dark-ax5-top.png`,
`ipad-ru-dark-ax5-week-topspending.png`,
`ipad-ru-dark-ax5-liabilities-assets.png`,
`ipad-ru-dark-ax5-trip-work.png` and
`ipad-ru-dark-ax5-insight-detail.png` under `critique/r3/`.
The native scroll reached the one-column Week, capital, accounts, categories,
trip and work sections; exact amounts and work units remained complete in the
inspected viewports. A 0.2-second native swipe avoids opening the Difference
context menu. The actual work detail opened through its native accessibility
action, with 80 hours, 160 paid hours, 50 percent, its actual period and original
money inputs visible. This adds RU AX5 iPad coverage without re-scoring round 3
or crediting source changes absent from that frozen app.

The iPad OS was already in Windowed Apps mode. Neither of two bounded attempts
to use its visible resize corner actually changed the window size; Device Hub's
resize mode was disabled. No narrow-window success or source defect is claimed.
The visible Edit toolbar button did not expose a target in this manual tool's
native hierarchy; bounded direct taps did not open the editor. Manual iPad
keyboard editing remains unverified. Existing native phone create/edit/relaunch
test results are separate evidence and do not close that manual gap.


Fresh frozen a96a1c3b renders exposed the remaining AX5 tile heading cause:
`critique/r4/phone-ru-dark-ax5-topspending.png` still divides the shorter
`Основные расходы` into four lines, and `phone-ru-dark-ax5-goal.png` breaks
Emergency inside its word. The heading's horizontal icon/title/chevron group
uses most of the text width. At accessibility sizes the heading now places
its icon and chevron above a full-width title; ordinary text keeps its existing
horizontal group. The native link, stable identifier, exact data, hidden-name
behavior and user's Dynamic Type size stay intact. This is an observed visual
red and presentation correction; no arithmetic or persistence rule changes.
The frozen round-4 app does not contain this correction. Fresh compile and
round-5 render remain required; source alone does not close the defect.

The same actual AX5 goal frame also showed `60%` wider than the ring's inner
circle. At accessibility sizes this exact percentage now has its own full-width
text line below the unchanged 100-point ring. Ordinary text retains its centered
percentage. Hidden mode renders neither numeric percentage. This preserves
non-text geometry and readable selected text instead of shrinking the number.
The native display and accessible percentage need fresh render verification.


The parent inspected all 20 complete caption before/candidate pairs, ten per
runtime profile, rather than accepting on test counts. Eighteen have only the
intended canonical secondary caption tone with unchanged values, chips,
line breaks, actions and hidden data. Both `testCardEstimate` candidates are
rejected: Estimate became secondary gray, contrary to DESIGN.md's primary
meaning-changing status rule. No review-ready marker or normal pass was issued.
Only those two original baselines were restored from their preserved before
images. The existing nested hierarchical `.primary` inherited its explicit
secondary parent; the Estimate span now explicitly uses `Color.primary`.
A new bounded gated comparison/record/review/normal-comparison run must verify
both corrected candidates and all thirteen cases per profile. No threshold or
assertion was relaxed, and the 18 inspected candidates are not yet credited as
a normal passing comparison.

Fresh regular iPad `critique/r4/ipad-en-light-tiles.png` confirms three wider
columns and a whole Emergency fund title. It also shows the remaining liability
blank area: an unchanged complete balance series is drawn at the top of a
100-point plot. That constant series now uses 32 points; varying or incomplete
visible histories retain 100 points. Hidden liabilities always use the same
32-point neutral track, independent of the private history. Exact source points,
covered dates and the Unchanged caption stay intact. This is an observed layout
red; the revised layout still needs its fresh native capture.


The semantic accessibility-audit matrix now includes the populated isolated
Overview, its hidden-amount state and the customization sheet, in English and
Russian at the largest text size. These two native regression methods use the
existing enforced element detection, hit region, description and trait audits.
They do not claim VoiceOver speech or numeric contrast measurement. No separate
red is claimed for adding these coverage checks; their installed-app result is
pending the full phone gate. Existing behavior red and financial regressions
remain separate evidence.


## Independent critique — round 4


Same critic as rounds 1–3. Read-only review; only this ignored report is written. The main question remains **How is the selected month going?** Neutral native chrome, six default tiles, actual accepted financial sources, and the owner decisions remain fixed. Comparison reference: the same four owner-provided English/light CleanShot images. No same-state RU, dark, or iPad HTML reference is claimed; the earlier local-file render denial was not bypassed.

## Capture identity and inspected matrix

Immutable source `a96a1c3bd89c34e20b9b171c328e2382214b0180`, bundle `Veyrandi.app`, executable SHA256 `b9bf44cb279ce4d58f16d88fd0b097d6c193ce03025457097adb050f7593a596`. `source-head.txt` and `ipad-evidence.txt` identify the supplied bundle and capture conditions. File names below are relative to this report directory.

| Profile | Exact PNGs inspected |
| --- | --- |
| Phone RU/dark AX5 | `phone-ru-dark-ax5-top.png`, `phone-ru-dark-ax5-chart.png`, `phone-ru-dark-ax5-topspending.png`, `phone-ru-dark-ax5-goal.png` |
| iPad EN/light normal text | `ipad-en-light-top.png`, `ipad-en-light-tiles.png`, `ipad-en-light-upcoming.png`, `ipad-en-light-categories.png`, `ipad-en-light-content.png` |
| iPad EN/dark normal text | `ipad-en-dark-top.png`, `ipad-en-dark-tiles.png`, `ipad-en-dark-upcoming.png`, `ipad-en-dark-categories.png`, `ipad-en-dark-content.png` |
| iPad RU/dark AX5 | `ipad-ru-ax5-dark-top.png`, `ipad-ru-ax5-dark-chart.png`, `ipad-ru-ax5-dark-week.png` |

Seventeen actual PNGs were inspected. The two phone tile PNGs were first viewed in the bounded preview immediately before final R4; they are the same immutable R4 images. The dedicated iPad is iPadOS 26.5, portrait 1488×2266; the normal English profile uses en_US_POSIX and UICTContentSizeCategoryL. Captures show its sidebar closed. All lower blocks are now visible in both normal English appearances. The three additional RU AX5 iPad frames cover the top, totals/chart, and Week, not all lower AX tiles.

Motion score uses the actual normal/reduced samples already inspected and listed in the R3 report. Motion code is stated unchanged. No new R4 playback, full-rate smoothness, interruption, or rapid reversal is claimed. Hidden-mode geometry/privacy evidence likewise remains R3 continuity; there is no fresh R4 hidden PNG in this matrix.

## Stranger read

The English iPad immediately answers the month question with **+€2,031.78**, then states income **€3,410.00**, expense **€1,378.22**, the dated daily average, and exact chart totals. English/light and dark lower blocks use the same financial hierarchy and values. The sample identity and Sep 24 date remain explicit. Russian AX5 iPad keeps the hero, whole summary amounts, and the actual period readable.

Phone AX5 still exposes a layout failure in tile headings. Shortening the copy was insufficient: **“Основные расходы”** renders as **“Основ-/ные / расхо-/ды”** because a large icon and chevron reserve width on the same row. **“Emergency fund”** renders **“Emergen / cy fund”**. These are not requests for smaller type or a font clamp. The goal's **60%** also extends beyond the ring's inner diameter. All exact money in these phone captures remains complete.

## Scores

Scale: 3 clean and correct; 4 top-studio quality; 5 reference quality. Pending source corrections are not credited.

| # | Line | R3 | R4 | Actual evidence | One change or verification needed for 5 |
| --- | --- | ---: | ---: | --- | --- |
| 1 | Main question | 4 | 4 | iPad top focuses on +€2,031.78 and follows it with the actual income/expense answer; phone AX5 retains the full hero beneath the compact sample identity and month. | Verify the same immediate answer in a genuinely narrow iPad window. |
| 2 | Not the category average | 4 | 4 | The dated narrative, actual daily plot, source rows, capital/goal tiles, and work-equivalent basis provide useful specificity without invented advice. | Bring the remaining AX tile craft to the standard of the main narrative. |
| 3 | Hierarchy | 4 | 4 | The dominant hero and ordered supporting sections remain clear; the new three-column iPad layout removes the previous four-column crowding. | Remove the remaining disproportionate Liabilities space and verify the full page rhythm. |
| 4 | Typography | 3 | 3 | Normal iPad Emergency fund is now whole, but phone AX5 still splits two tile headings inside words; 60% is too wide for its ring. | Give AX headings full width and an unconstrained percentage placement, then render those exact states. |
| 5 | Color roles | 4 | 4 | Neutral surfaces, control tint, labeled category colors, and income text/marker equivalents work in both iPad appearances. | Verify the corrected primary Estimate status in fresh state-specific pixels and retain measured contrast evidence separately. |
| 6 | Rhythm and space | 3 | 3 | Three columns now produce a useful tile arrangement, but Liabilities still has a large empty interval below its constant line before “Unchanged since Apr 1, 2026.” | Render the prepared compact constant-line height with caption adjacent to its actual content. |
| 7 | Craft | 3 | 3 | Regular-width word splitting is fixed and amounts remain intact; AX phone title fragmentation and ring-label overflow are still visible. | Eliminate those concrete AX defects without clipping, shrinking, or losing the tile action. |
| 8 | Native fluency | 4 | 4 | Toolbar, tabs, Disclosure, segmented control, list/detail affordances, and native iPad layout remain coherent. | Verify keyboard/pointer and actual resizable-window behavior. |
| 9 | Copy | 4 | 4 | Actual week dates and “период не завершён” remain specific; “Дни списком” is now visibly whole on RU AX5 iPad. “Основные расходы” is plain wording despite its broken phone layout. | Render that phrase as whole readable words on phone AX5. |
| 10 | Financial clarity | 3 | 4 | Both English iPad Upcoming captures now show ≈ on each 9.99/2.99/23.91 row as well as the qualified 36.89 total; dates, exact signs, goal target/to-go, and work basis remain explicit. | Observe accessible spoken qualification and a fresh unavailable/attribution recovery state; do not infer those from the unchanged sample totals. |
| 11 | Motion | 4 | 4 | R3 continuity: actual reduced transitions switch between complete equivalent states; sampled normal motion shows calendar-ordered chart introduction. | Observe full-rate playback plus interruption/rapid reversal; no new R4 motion pass is claimed. |
| 12 | Setup honesty | 4 | 4 | Visible Example data and its date distinguish synthetic data; normal iPad shows Start with my data, and AX native Disclosure exit behavior was observed in the earlier native test. | Verify the same identity and reachable exit with VoiceOver and a narrow iPad window. |

Nine of twelve lines are at least 4 (**75%**, improved from R3's 66.7%). No line is below 3. Line 7 remains below 4, and the 80% threshold is not met. Financial clarity improves because the previously missing individual row qualifications are now actually visible. Typography/rhythm/craft do not improve merely because later fixes exist.

## R3 asks — outcomes

1. **Wider iPad grid / whole Emergency fund: landed at normal text.** Both tile captures have three columns; Emergency fund stays on one line. This does not prove the separate phone AX5 layout, which still breaks the word.
2. **Liabilities empty space: not landed in this binary.** The blank interval remains visible in both appearances. A later 32 pt constant-line correction is pending rendered verification.
3. **Upcoming per-row approximation: landed visually.** Each actual scheduled row now shows ≈ in light and dark. The capture agent also reports fresh runtime About labels; this critic did not hear VoiceOver speech.
4. **Short day-list action: landed on RU AX5 iPad; phone pixels remain incomplete.** `ipad-ru-ax5-dark-week.png` visibly shows “Дни списком” as one whole phrase. The supplied phone chart frame ends before the button label; phone readiness is not inferred from the source or iPad.
5. **Short Top spending title: wording landed, layout not solved.** “Основные расходы” is present, but the shared HStack still causes four lines and splits both words. Fix the layout, not another round of copy substitution.

## Highest-value next actions

There are three confirmed visual defects plus two bounded verification actions. No additional defect is invented to fill a five-item list.

1. **Phone RU AX5 tile headings — major.** `phone-ru-dark-ax5-topspending.png` and `phone-ru-dark-ax5-goal.png`: give the title the full card width, with icon/chevron outside its width budget. Preserve a single understandable tile action and accessible name. Desired reading is whole “Основные” / “расходы” and whole “Emergency” / “fund”, rather than inside-word fragments. The prepared AX-header change is not in these pixels.
2. **Phone RU AX5 goal percentage — major craft/readability defect.** In `phone-ru-dark-ax5-goal.png`, 60% is wider than the ring interior and extends beyond its edges. At accessibility sizes, place the exact percentage outside the ring or supply sufficient geometry; keep the full value and text size. The prepared separate percentage placement is not rendered here.
3. **iPad constant Liabilities chart — remaining rhythm defect.** Both `ipad-en-*-tiles.png` retain the large blank interval between the flat line and “Unchanged since Apr 1, 2026.” Verify the prepared 32 pt treatment in light and dark, with the same true unchanged-balance meaning and actual dates.
4. **Estimate status — required pending state verification, not a newly inspected R4 defect.** Parent separately rejected the two caption Estimate candidates because meaning-changing “Estimate” became secondary gray. Those candidates are outside this 17-PNG score matrix. Capture the prepared primary-label correction in the actual estimate state; do not accept a baseline merely because it was recorded.
5. **Phone RU AX5 day-list action — finish the exact-state check.** Capture “Дни списком” after the chart and verify its whole phrase and reachable action. The iPad rendering now passes; the supplied phone frame does not include the label.

## Taste C/D and scope limits

The main amount wins the squint test. The displayed period, actual category names/amounts, scheduled-payment disclaimer, and exact insight basis pass the specificity/proof tests. No marketing slogan, invented financial advice, decorative precision, or false price/exit was observed. Native chrome shapes, the owner-defined six tiles, generic category glyphs until a real owner preference exists, and custom work periods are not defects; no change to those fixed decisions is requested.

Changes after immutable source a96 are explicitly **not visually accepted here**: full-width AX headings, separate AX goal percentage, 32 pt constant Liabilities chart, and primary Estimate wording from `8c6ea729`. The new capital bridge is present in the updated financial work, but these sample screenshots do not exercise nonreporting movement or missing-basis recovery; no visual claim is made about those states. Package tests and source review are separate evidence.

Remaining gaps: new phone EN/light or normal EN/dark R4 captures, new hidden-state R4 pixels, all lower RU AX5 iPad tiles, actual narrow-window resizing, VoiceOver speech/focus, keyboard editing, measured pixel contrast, full-rate/interrupted motion, and fresh recovery/estimate-state renders. R3 evidence remains useful continuity where code is unchanged; it is not relabeled as newly observed. Earlier bounded OS resize attempts did not change the window and are not an app-resizing failure.

**Not done.**


Both corrected Estimate candidates were then actually inspected in full by the
parent: primary black Estimate is preserved, the rest of the caption is the
canonical secondary tone, and exact values, estimated narrative, chip geometry,
line breaks and background remain unchanged. The parent approved those two
candidates only after this inspection. All thirteen DifferenceCard methods
then passed normal comparison once per profile (26.5 and27), with zero skips,
zero expected failures and exact device/method identity guards. The other
18 reviewed candidate bytes stayed unchanged. Recording was disabled for both
passing commands. Logs and exact summaries are in
`caption-estimate-snapshots/{xcode27-ios26.5,xcode27-ios27}/compared*`.

The RU AX5 hidden native regression now also scrolls to the goal and requires
its supplied name and separate 60-percent text to be absent. This protects the
new full-width percentage at the actual installed-app boundary. That extension
has no separate behavioral red claimed; full-phone execution is pending.


## Independent critique — round 5


Same critic as rounds 1–4. This is the fifth and final scored round. Primary source `8c6ea729` was frozen during review. Only this ignored report is written; no source, test, baseline, or tracked evidence was edited. The main question remains **How is the selected month going?** The owner-defined native chrome, six default tiles, neutral finance language, and accepted-source financial rules remain fixed.

## Evidence and boundaries

Read `phone-evidence.txt` and `ipad-evidence.txt`. R5 uses the immutable `Veyrandi.app` copied from the current native test build. The initial review copy had a stale resource seal; the parent re-signed only this Simulator review copy ad hoc, verified it with strict codesign, then reinstalled and relaunched before these captures. No physical-device or distribution signing is claimed. Bundle inventory is `bundle-sha256.txt`; main executable SHA256 is `7ccc26a2bf92fd47c934709fabc5d9a5c7aab9e7be653df557efec06897b0c4f`, debug dylib SHA256 is `483df924a7c533415622ab535e21fbccfcbfa734fd7959232c5c20e614171952`.

### Exact images inspected

Paths in the first three rows are relative to this report directory.

| Evidence | Images inspected |
| --- | --- |
| Actual phone app, RU/dark AX5 | `phone-ru-dark-ax5-days.png`, `phone-ru-dark-ax5-topspending.png`, `phone-ru-dark-ax5-goal.png` |
| Actual iPad app, EN/light normal text | `ipad-en-light-top.png`, `ipad-en-light-tiles.png`, `ipad-en-light-upcoming.png` |
| Actual iPad app, EN/dark normal text | `ipad-en-dark-tiles.png`, `ipad-en-dark-upcoming.png` |
| Native-hosted SwiftUI Estimate candidate, iOS 26.5 profile | `../../caption-estimate-snapshots/xcode27-ios26.5/testCardEstimate-candidate.png` |
| Native-hosted SwiftUI Estimate candidate, iOS 27 profile | `../../caption-estimate-snapshots/xcode27-ios27/testCardEstimate-candidate.png` |

This is eight actual app PNGs plus two native-hosted SwiftUI component images. The Estimate images are not a live Overview with estimated financial data. Both visibly preserve primary black **Estimate** against the secondary caption. The parent reports normal comparison of all 13 card snapshots on both profiles passed with zero skips after review; this critic did not run those comparisons and does not substitute the reported result for pixel inspection.

Phone: dedicated iOS 27 device, ru_RU, AX5, dark. Native Reduce Motion and Reduce Transparency settings were actually confirmed in R3 and remain enabled; there was no new setting change or motion recording in R5. iPad: dedicated iPadOS 26.5 device, portrait 1488×2266, en_US_POSIX, normal UICTContentSizeCategoryL, sidebar closed. Both use the isolated accepted example data, not personal financial data.

The four owner-provided English/light CleanShot images remain the reference. No same-state RU, dark, or iPad HTML render is claimed. Earlier R4 main/dark/lower-page and R3 normal/reduced motion frames remain explicit continuity evidence where unchanged; they are not relabeled as newly captured R5 states.

## First look and copy

The English iPad still answers the month question first with **+€2,031.78**, supported by actual income, expense, category, and dated chart totals. The phone AX5 sections now read as whole ideas: **“Основные / расходы”**, **“Emergency / fund”**, and **“Дни / списком”**. Their two-line layouts are readable at the requested text size; no word fragment or font clamp remains in these captures. The goal clearly presents funded **3 000,00 €**, target **5 000,00 €**, full **60%**, and remaining **2 000,00 €**. Separating the percentage from the ring preserves both representations without overlap.

The flat Liabilities chart now occupies a compact area before **“Unchanged since Apr 1, 2026”**. It keeps its actual unchanged meaning rather than adding a fabricated payment or trend. Both Upcoming appearances retain the qualified aggregate **≈ €36.89**, qualified individual amounts, dates, and the distinction that schedule estimates do not confirm payment.

No new concrete visual defect was found in these inspected states. The large AX controls and unequal tile content heights are purposeful consequences of readable text and actual content, not reasons to shrink text or force identical card heights.

## Scores

Scale: 3 clean and correct; 4 top-studio quality; 5 reference quality. A 4 does not claim exhaustive device, interaction, privacy, or financial validation.

| # | Line | R4 | R5 | Visible evidence and reason | What would support 5 |
| --- | --- | ---: | ---: | --- | --- |
| 1 | Main question | 4 | 4 | Fresh iPad top retains the dominant month Difference and exact supporting income/expense answer; no new setup element competes with it. | The same immediate answer observed in a genuinely narrow iPad window and more difficult accepted data. |
| 2 | Not the category average | 4 | 4 | Month narrative, actual chart, source sections, and distinct finance tiles retain useful product specificity without invented advice. | Comparable craft and clarity across the remaining difficult-data matrix. |
| 3 | Hierarchy | 4 | 4 | The hero leads; the three-column supporting tile set stays legible, and the compact Liabilities card no longer creates a false visual pause. | Observe the complete final page and adaptive transitions at intermediate window sizes. |
| 4 | Typography | 3 | 4 | Actual phone AX5 titles now use whole words, the day-list action uses whole words, and all inspected exact goal figures remain complete. | Verify the same behavior for unusually long user-supplied names and narrow iPad widths. |
| 5 | Color roles | 4 | 4 | Both iPad themes keep neutral surfaces and labeled category/status colors; both native Estimate images preserve primary meaning-changing status text. | Complete measured contrast and spoken-state evidence for the final binary, beyond these pixels. |
| 6 | Rhythm and space | 3 | 4 | The constant liability line is visibly compact in light and dark, with its caption near the data; different card heights now follow their actual content. | A full final-page adaptive matrix demonstrating the same rhythm in smaller windows. |
| 7 | Craft | 3 | 4 | The two fragmented AX headings, ring-label overflow, and liability dead space are all visibly resolved; no new clipping or overlapping content appears in the supplied states. | Difficult user content and rapid state changes observed without a remaining edge defect. |
| 8 | Native fluency | 4 | 4 | Native toolbar, segmented controls, full-width adaptive title layout, readable action labels, and iPad tile/list sections remain coherent. | Actual keyboard/pointer and resizable-window interaction evidence. |
| 9 | Copy | 4 | 4 | “Дни списком” and “Основные расходы” now read as intended; dates and schedule wording retain specific factual meaning. User-supplied English goal naming correctly remains user content in RU. | Final spoken review and complete long-content localization coverage. |
| 10 | Financial clarity | 4 | 4 | Goal funded/target/remaining/percentage are separately readable; individual scheduled amounts and total remain approximately qualified in both appearances; primary Estimate is preserved in both component images. | Live final-binary recovery/unavailable and hidden-state inspection plus spoken qualification. |
| 11 | Motion | 4 | 4 | Explicit R3 continuity: actual reduced transitions switch between complete equivalent states; sampled normal motion introduces the chart in calendar order. No new R5 playback is claimed. | Full-rate playback, interruption, and rapid reversal observed on the final binary. |
| 12 | Setup honesty | 4 | 4 | Fresh iPad top clearly names Example data, shows Sep 24, and exposes Start with my data. Earlier native AX Disclosure exit evidence remains distinct continuity. | VoiceOver and narrow-window verification of the same identity and exit. |

All twelve lines are **4**: 100% are at least 4, none is below 3, and required lines 1/7/8/9/10/12 are all at least 4. No line is scored 5. The improvement from R4 is supported by the changed pixels for typography, rhythm, and craft; there is no source-only acceptance.

## R4 asks — observed outcomes

1. **Phone AX headings: landed.** Top spending now reads whole **Основные / расходы**. The goal reads whole **Emergency / fund**. Icon/chevron no longer reserve the title's horizontal width. The card still visibly has its navigation affordance.
2. **Phone AX goal percentage: landed.** **60%** has its own full-width line below the ring; it no longer collides with or exceeds the ring interior. Funded, target, and remaining amounts stay intact.
3. **iPad constant Liabilities space: landed.** Both fresh tile images show the compact flatline and adjacent unchanged-balance caption. No invented trend or payment is introduced.
4. **Estimate primary status: landed in native-hosted component images.** Both runtime-profile candidates visibly show black **Estimate** distinct from the secondary caption. This accepts those visible component images, not an unobserved live estimated-data route.
5. **Phone AX day-list phrase: landed.** The fresh phone image shows whole **Дни / списком**, with the selected-day control above it. Pixel readability is observed; activation is covered separately by interaction tests.

## Remaining issues and verification gaps

There is no remaining actionable visual defect in the inspected R5 states. No new implementation request is invented to fill a five-item list. The five useful remaining verification items are:

1. Actual narrow iPad window and keyboard/pointer behavior; earlier OS resize attempts never changed the window, so they prove neither success nor an app failure.
2. New hidden-mode regression for the separately exposed AX goal percentage and supplied name. The expanded native test is pending. Inert manual toolbar attempts are not a privacy pass; the earlier R3 hidden plot is continuity only.
3. VoiceOver speech/focus and actual spoken About qualification. Runtime accessible labels are separate evidence, not listened-to audio.
4. Final-binary unavailable/attribution recovery and live estimated-data states. The two accepted Estimate component candidates and ordinary sample totals do not exercise every financial source gap.
5. Final full-page RU AX5 iPad and full-rate interrupted motion. Earlier partial RU iPad and successful reduced transitions remain useful but bounded evidence.

The parent states the final full check/analyze/phone/iPad pipeline is pending. This visual stop decision does **not** claim those commands passed, does not claim release readiness, and does not close behavioral/privacy evidence that is still pending.

## Taste C/D and stop rule

The month answer wins the squint test. The meaningful words point to actual displayed values, periods, categories, and scheduled sources. No greeting, praise, marketing construction, decorative precision, or invented advice was observed. Removing the fixed sample identity or financial qualifiers would remove useful meaning. Owner-defined native chrome, six tiles, generic category glyphs without an owner preference, and custom work periods remain accepted constraints; no conflicting redesign is requested.

The rubric's visual stop criteria are met on the reviewed set, with explicit continuity and verification gaps above. The five-round budget is reached. Preserve these scores as observed; do not label the result reference quality or a full test pass.

**Done.**


### Portable reviewed render evidence

These three unchanged round5 Simulator captures are included for PR review.
They contain only the isolated synthetic example dataset. Their exact source
binary and capture scope are documented above; no new render or visual score is
claimed by copying them.

| iPad EN light: example entry and daily chart | iPad EN dark: all six tiles | Phone RU dark AX5: goal |
| --- | --- | --- |
| ![Example entry and daily chart](images/ipad-en-light-top.png) | ![Six Overview tiles](images/ipad-en-dark-tiles.png) | ![Goal at the largest text size](images/phone-ru-dark-ax5-goal.png) |


### Follow-up interaction evidence after the final scored round

The later dedicated native run `final-interactions.r6e2zE` passed all four
selected methods once with no skips or failures. It proves native menu and
reorder-handle drag persistence across relaunch, hidden goal-name and percentage
privacy, and populated EN/RU AX5 semantic audits. This closes item2 of the
remaining verification list above for its asserted boundary. It does not add
a sixth scored round or claim spoken VoiceOver, window resizing or full-rate
motion evidence.

A subsequent financial review corrected fractional Flow geometry and zero-weight
bands. Seven unchanged renderer-boundary tests passed after an observed red.
The correction has no new visual score; fresh parent inspection of the sample
charts remains required, separately from the five completed critique rounds.


### Parent chart inspection after the geometry correction

The parent inspected the fresh corrected native shared chart components in
Cash flow detail on iPhone iOS27, English, normal text, dark. Flow shows its
actual bands with the accepted example amounts; daily columns, average and
outlier annotation remain readable. Signed-copy/source details are in the
feature evidence. No additional critic score or device matrix is claimed.

| Corrected pooled Flow | Daily expense |
| --- | --- |
| ![Corrected native Flow](images/phone-en-dark-flow.png) | ![Native daily chart](images/phone-en-dark-daily.png) |

### Parent review of current-design accessibility defaults

These are additional parent render checks, not another scored critique round.
The parent inspected Russian Accessibility XXXL on iPhone iOS26.5 with fresh
isolated synthetic stores. Modes, daily and Upcoming use fbc8ec68; Week uses the
fresh ad611fde compiler build. Mode labels wrap vertically and show a selected
checkmark. The daily outlier remains readable without axis ticks or an average
capsule. Upcoming places its amount below the title/date. Week now shows its
full comparison basis on two lines, preserving the exact amount after an
observed clipped predecessor. The exact native mode selection/relaunch method
also passes in the ten-method run. Spoken VoiceOver and narrow resizable iPad
windows remain outside these captures.

| Vertical mode choices | Quiet daily annotations |
| --- | --- |
| ![Russian AX5 chart modes](images/phone-ru-ax5-modes.png) | ![Russian AX5 daily chart](images/phone-ru-ax5-daily.png) |

| Upcoming amount below description | Full Week comparison basis |
| --- | --- |
| ![Russian AX5 upcoming](images/phone-ru-ax5-upcoming.png) | ![Russian AX5 Week tile](images/phone-ru-ax5-week.png) |

The parent opened the saved work insight and editor in the fresh ad611fde app.
The full supplied-input basis sentence wraps at RU AX5 in the canonical secondary
role. No fixture inputs were edited or saved.

![Russian AX5 supplied work-input basis](images/phone-ru-ax5-work-basis.png)


## Compact-height continuation (2026-10-19)

The owner selected one baseline only when all full-size record text fits; otherwise keep the original stack. DESIGN.md section11 and the root handoff record the decision. These are unchanged original PNG captures, including their orientation metadata, not snapshot baselines or edited mockups. All values are synthetic.

| Actual native state | Observed result | Image |
| --- | --- | --- |
| RU largest text, landscape, submitted30,80 Search | Complete original type, exact amount and full date fit on one baseline; original whole-control viewport checks pass | [Record](images/compact-record-ru-ax5.png) |
| Same accepted record after Hide | The original vertical fallback preserves the date and hidden currency treatment, with no amount, direction or note | [Hidden record](images/compact-record-hidden-ru-ax5.png) |
| RU largest text, landscape, inherited example exit during Search | The complete original exit remains reachable with the exact retained query; native Search and tab controls remain present | [Example exit](images/compact-demo-search-exit-ru-ax5.png) |

Record images come from native157 `testLargestRussianCompactCommandsAndExactHiddenRecord`, which passed its real Filters/Trash activations, exact original record and hidden-value assertions. Their row, command and banner source hashes still match the final candidate. The exit image comes from native162's complete Russian demo method. Native162 passed both complete original English435.519s and Russian-largest737.652s journeys, with exact2/2 inventory, no skips/expected failures, native/wrapper0, all three SDK exports0 and unchanged source. The actual own-data exit and relaunch were exercised. These bounded passes do not replace repository check, fresh analysis, the full phone gate, iPad or manual VoiceOver Audio Graph verification.
