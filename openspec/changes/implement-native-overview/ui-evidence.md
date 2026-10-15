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
