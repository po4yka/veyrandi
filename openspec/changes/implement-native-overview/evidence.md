# Evidence

The implementation is published in draft PR https://github.com/po4yka/veyrandi/pull/12.
Acceptance is in progress. The change is not complete or ready to merge.

Latest local status (2026-10-15, 22:46 UTC): the two exact clock/AX5 exit tests
passed together with zero skips, the two exact native trip/work edit and relaunch
methods passed, and the focused content/registry/restore/Russian group passed
19 cases. Three independent native critique rounds have been completed with the
same critic; round 3 remains Not done pending fresh renders of its known source
corrections. The financial attribution and variable-charge regressions have
observed behavioral red and source fixes; their final green is pending.
The latest complete check stopped at an existing HTML mockup VM timeout before
Swift ran. One sequential validation-8 command is now waiting for the shared
build gate to run focused regressions, a fresh build, reviewed caption snapshot
comparisons, complete check, complete semantic analysis, full phone and iPad.
Earlier queued/pending statements below are historical; companion evidence
files contain the subsequent results. Hosted CI is excluded by the owner.

## Observed checks

- Public projection tests observed behavioral red, then the initial category and snapshot cases passed. The expanded projection/sample regression command is still waiting for the machine build gate. See `overview-projection-evidence.md`.
- Content/store/domain tests observed behavioral red, then 15 tests passed; five session/context cases also passed. The combined archive/recovery regression red is recorded. Its final green command is still waiting for the gate. See `ancillary-evidence.md`.
- Two native tests observed behavior red on the frozen reference: the accepted account setup reached Overview without a chart mode, and a fresh store showed setup without the Example data banner. See `ui-evidence.md`.
- `mise exec -- ./tools/lint.sh` passed after the final removal-confirmation formatting correction.
- Generated color parity, component crosswalk, project and skill checks passed during implementation. Strict OpenSpec validation passed. These checks do not prove native interaction or appearance.

- Local Security equivalents passed: `actionlint`, strict offline `zizmor`, `gitleaks git` (1,619 commits; no leaks), and `node tools/audit-npm.mjs` (no unaccepted High/Critical findings under the existing owner-approved exception). Logs: `.local-output/overview/security-{workflow,secrets,dependencies}.log`.

## Compiler integration and first native execution

The final build reached Swift compilation twice and failed on member-import visibility.
The first diagnostic named `NativeOverviewCashFlowDetail` and `VeyrandiCore`; the second
named `NativeFirstLaunchView` and `VeyrandiPersistence`. The owning imports are now explicit.
The first-launch optional action also has an explicit closure type after the compiler failed
to produce a diagnostic for the view expression. These are compiler failures, not behavioral
red tests. The next `build-gate -- mise exec -- ./tools/build.sh` completed successfully
on the corrected source (production head `413f9af1`).

Overview secondary text, chart axes, and the example-date caption now use the existing
`ShellSecondaryLabel` asset. No palette value or contrast threshold changed. The complete
`mise exec -- ./tools/lint.sh` command passed after this correction. Native contrast
measurement and layout inspection remain pending.

The first current-source native run passed
`NativeFinancialCaptionContrastTests/testOverviewRegularCaptionsMeetLightContrastFloor`
on the dedicated iPhone 17 Pro / iOS 26.5 in 37.563 seconds. Three demonstration cases
then failed because the example could not be opened. The remaining run was interrupted
after the shared cause was established; it is not a passing suite. The log is
`.local-output/overview/overview-demo-seed-failure.log`.

On the dedicated iOS 27 phone, the same failure was observed in a fresh isolated store.
LLDB at the first-launch catch reported `DomainValidationError.invalidValue("timezone")`.
The sample used `Etc/UTC`, which is outside Core's canonical zone set on this runtime.
The sample now uses `UTC`. Its subscription recurrence also started before its anchor;
its effective start now equals the first scheduled date. Core validation is unchanged.
The existing public dataset case asserts accepted subscription sources and their EUR 36.89
sum. The corrected public dataset test passed; recovery of the partially seeded synthetic
store in the app is pending.
The failure render is `.local-output/overview/demo-failure.png`.

Two additional native regressions exercise trip creation, edit, exact budget, stable accepted
source links, work-input editing, exact 36 hours and relaunch. They passed scoped lint and
formatting only. No separate behavioral red was observed for those added regression cases.

`build-gate -- mise exec -- swift test --jobs 4 --experimental-maximum-parallelization-width 4 --filter NativeOverview`
passed 24 tests in five Application suites after correcting an invalid deletion fixture.
The first execution failed while constructing a partially deleted event; it is not credited
as behavioral red. The test now uses the ordinary accepted trash command so all financial
children receive the correct lifecycle. The archived-effect, unavailable-total and stable-link
assertions are unchanged. Logs: `.local-output/overview/v5-public-{1,2}.log`.

## Pending acceptance

The first final unsigned build and the first final targeted UI command each timed out after 3,600 seconds while waiting for `build-gate`; neither reached compilation. Both were requeued with `BUILD_GATE_TIMEOUT=0`. The focused worker commands also reached that wait limit. Duplicate waiting commands were then cancelled before compilation and consolidated into one sequential top-level gated build, Overview UI, repository, analysis, phone and iPad pipeline. It runs every package case once through `check.sh`. No test pass is inferred from a queue or compiler failure.

Run the following from the feature worktree, through the shared gate:

```sh
BUILD_GATE_TIMEOUT=0 build-gate -- mise exec -- ./tools/build.sh
BUILD_GATE_TIMEOUT=0 build-gate -- mise exec -- ./tools/check.sh
BUILD_GATE_TIMEOUT=0 build-gate -- mise exec -- ./tools/analyze.sh
VEYRANDI_SIMULATOR_ID=2A44BB0B-3B25-4BE9-B4EE-4320EFAAE4E7 BUILD_GATE_TIMEOUT=0 build-gate -- mise exec -- ./tools/test-ios.sh all
VEYRANDI_SIMULATOR_ID=2843EAA1-1596-4588-AF0D-B7C308325572 BUILD_GATE_TIMEOUT=0 build-gate -- mise exec -- ./tools/test-ios.sh ipad
```

List the dedicated Simulators before installation or testing. Do not run two commands against the same Simulator or derived-data directory concurrently. Inspect the actual native loaded, incomplete, hidden, English/Russian, both appearance, AX5, iPad, Reduce Motion and Reduce Transparency states. Complete two independent render critique rounds with the same critic and the native copy taste review. Three native critique rounds have now been completed; the latest is Not done. Fresh corrected-binary renders and the final complete validation remain pending. See `ui-evidence.md`.

Apple CI run 38778196948 started on the published source. Security run 38778196381 failed all three jobs before starting. The connector returned missing log blobs; the authenticated GitHub run page states that recent account payments failed or the spending limit must be increased. This hosted-runner account restriction requires owner action in Billing & plans. No payment, limit, workflow guard or security setting was changed, and no hosted security pass is claimed.

The owner explicitly excluded hosted CI from readiness. Continue local validation; the billing restriction is recorded only as a historical diagnostic, not as a prerequisite for this request.

## Native acceptance and visual correction (2026-10-15)

The gated v5 third native run completed with **10 passed, 1 failed, 0 skipped**
(`overview-v5-3.xcresult`). Passing cases cover first-launch isolation and personal
handoff, demo authentication isolation, replacement-book persistence, EN/RU AX5
privacy, customization/mode relaunch, owner creation routes, populated tile/source
routes, accepted Difference source editing and work-input editing/relaunch.
The trip creation case failed at the first Link existing records action: its
52-point row crossed the decimal keyboard boundary (target y539.33–591.33;
keyboard starts y583; protected viewport ends y579). The exported failure render
and geometry confirm that the row is partly covered while the numeric field has focus. The correction adds
an explicit localized Done action to the focused native field. The UI helper
requires that action and keyboard disappearance; it does not weaken visibility
or accepted-link assertions. The corrected case remains pending a new native run.
Xcode spent about ten minutes collecting Simulator diagnostics after the tests;
that delay is not an extra successful test run.

Round 1 of the independent native critique is recorded in `ui-evidence.md`.
Its findings require full exact readouts at AX sizes, separated chart annotations,
a visible day-selection label, a compact labeled demo header, clearer tile and
work-equivalent copy, and actionable qualified-value recovery. Corrections have
passed scoped formatting/lint; a new build and round 2 renders are pending.
The root warning now opens affected flow/capital/goal sources and currency/rate
settings. Capital recovery also opens actual asset and liability owners.

The review also found that goal progress did not consume configured exchange
rates. A public regression now covers recovery from a missing rate to exact
EUR9.20 funded/EUR90.80 needed (USD10 assignment at0.92), retaining the missing
rate case and excluding future rates. Its red run is queued behind other
machine-wide heavy-build slots. No result is claimed before execution.
Hosted CI is excluded from acceptance at the owner's explicit request.

## Observed v6 local results

The held-gate v6 pipeline built the combined source successfully with
`./tools/build.sh` (unsigned Simulator, 20:50:49–20:52:19 UTC). It then ran
the two exact native content methods with a signed dedicated iPhone26.5 target:
`testTripCreationEditingAndAcceptedLinksSurviveRelaunch` and
`testWorkInsightEditedInputsAndCalculatedHoursSurviveRelaunch`. Both passed,
zero failures and zero skips. The result verifier also required both exact
method identities once. Result: `.local-output/overview/validation-6.xHGIIL/content-1.xcresult`.
This resolves the earlier keyboard-covered Link action failure.

The result also records two runtime geometry warnings during native navigation
and keyboard dismissal. No negative/nonfinite formula was identified in the
owned trip field, cover or tile source. They remain diagnostic gaps, not passing
geometry evidence. The SDK27 compiler closure-environment warning was corrected
by passing the actual customization presentation binding; fresh full semantic
analysis must verify that source.

The first `check.sh` attempt stopped before Python or package execution because
this worktree lacked its pinned mockup-browser cache. The supported
`python3 tools/mockup_browser.py install` installed and verified browser
155.0.8059.79; the same complete check was retried. No guard, assertion or source
was relaxed. Hosted CI remains excluded by the owner's instruction.


## Current financial green and rejected caption candidates

Validation 8 passed all 17 financial regression tests in two suites, including
the actual earlier six-issue red cases. The previously timed-out HTML test also
passed alone without changes in 5.823 seconds. A fresh unsigned build of the
financial and copy corrections passed at 22:47:14 UTC.

Normal DifferenceCard comparison then reproduced exactly 10 mismatches and
3 passes per runtime profile. The parent viewed all 20 complete before/candidate
pairs. Eighteen show only the intended canonical caption tone; two Estimate
candidates violate the primary status-color rule and were rejected. No approval
marker was issued. The parent stopped only its own paused helper; validation 8
exited 143 before complete check, analysis or full Simulator lanes.

Validation 9 acquired the same machine gate normally and passed its fresh
unsigned build at 22:57:23 UTC. It will compare and record only the corrected
Estimate candidates in both profiles, require actual parent image review, and
normally compare all thirteen DifferenceCard cases per profile before the full
check/analysis/phone/iPad phases. AX heading/goal text and constant-liability
layout corrections also have actual visual red; their fresh render and final
unsigned build remain pending. See `ui-evidence.md` for exact scope and images.
Hosted CI remains excluded from readiness by the owner's explicit instruction.


## Final visual and privacy reviews

The same independent critic completed five scored native render rounds. Round 5
inspected eight fresh app frames and two native-hosted Estimate frames. All
12 scores are 4, with all remaining observed typography, ring-label and constant
liability-spacing defects resolved. The visual rubric is Done; this is not a
full test or release-readiness result. Exact image scope, continuity and manual
gaps remain in `ui-evidence.md`.

An independent read-only privacy review found no actionable issue in demo
owner/space isolation, persisted trips/work inputs, archive remapping and owned
cleanup, hidden names/amounts/percentages/geometry, or new local settings. No new
network transmission, data logging, production dependency or permission was
found. `plutil -lint App/PrivacyInfo.xcprivacy` passed in that review; existing
UserDefaults declarations cover the new local preferences. This source review
does not claim physical-device, VoiceOver or lock-state execution.

Normal recording-disabled DifferenceCard comparison passed all 13 exact methods
once on each dedicated runtime profile after parent inspection and correction
of the rejected Estimate candidates. Zero skips or expected failures. The final
full check/analyze/phone/iPad run is still pending in validation9; hosted CI is
excluded. Native menu and reorder-handle coverage is being added to close the
explicit customization movement verification task before the broad phone lane.


## Complete repository check and remaining native checks

Validation9 `check.sh` passed on the combined source at 23:17:48 UTC: 2,819
tooling/mockup tests, all 2,714 Swift package tests, and production line coverage
94.02% (38,811/41,281; floor93.08%). No assertion, timeout or coverage threshold
was relaxed. The earlier mockup VM timeout is not an outstanding failure.
Full-inventory semantic analysis started with 1,433 first-party Swift files in
four groups; its completion and full phone/iPad acceptance remain pending.

A new native customization method drives the actual List reorder handle after
Move to top, checks a distinct final cell order, saves, relaunches the same
isolated store and checks that order again. Source formatting and strict lint
pass. A separate four-method native run is queued through the machine gate for
this method, the expanded hidden-goal check and two populated-state semantic
audits. No runtime result is claimed for these new assertions before execution.


## Final combined production source review

An independent read-only review against `origin/main` found no new actionable
correctness issue in Overview source publishing and scope reset, native routes,
customization Cancel/Done and stale-save handling, trip/work revision capture,
retained unavailable links, accepted Entry receipt then durable link, isolated
example ownership/clock or archive remapping. No production code was changed by
this review. Retained-context Entry UI and injected UI storage/CAS failures
remain public-boundary test evidence; no new end-to-end native fault-injection
run is claimed. Native movement, full analysis and full Simulator acceptance
were still pending at review time.


## Native movement, hidden-goal privacy and populated audits green

A separate top-level machine-gated run completed on dedicated iPhone17Pro
iOS26.5 `81B0F673-FE71-4713-8524-80752AD089D9` at 23:38:44 UTC. Its four exact
methods each passed once, with zero failures, skips or expected failures:

- `NativeOverviewTests/testCustomizationMenuAndNativeDragPersistOrder()`:
  Move to top changed the actual List cell order, a real native reorder-handle
  drag produced a different order, and Done plus process relaunch preserved it.
- `NativeOverviewTests/testDemoRussianLargestTextAndHiddenAmounts()`:
  the AX5 example exit remains reachable; the hidden goal exposes neither the
  supplied goal name nor its 60percent progress label.
- `ShellAccessibilityTests/testPopulatedOverviewAndCustomizationPassTheAudit()`
  and `testRussianPopulatedOverviewAndCustomizationPassTheAuditAtTheLargestTextSize()`:
  visible Overview, hidden Overview and customization pass the existing four
  semantic audit types. No audit type was waived. This does not claim spoken
  VoiceOver or a whole-screen contrast/clipping audit.

Result `.local-output/overview/final-interactions.r6e2zE/attempt-1.xcresult`;
summary and exact test-tree verification both passed. XCTest reports129.025s.
The result summary has no runtime warnings; the log has no Invalid frame
warning in these four flows. Earlier navigation/keyboard geometry warnings
remain separately bounded diagnostic evidence. Full inventory analysis and the
full phone/iPad gates remain pending.


## Semantic import corrections

The first full-inventory semantic run reported `unused_import` at line1 of
`NativeOverviewArchiveRemapping.swift` and `NativeOverviewCapitalSources.swift`.
Both imported Foundation without using it. The imports were removed; behavior,
financial rules and tests are unchanged. Scoped formatting/strict lint pass;
TDD is not applicable to this import-only correction.

The parent stopped only this run's four-group analyzer after observing those
errors, so the failed first run is explicitly incomplete and is not green
evidence for the remaining inventory. The existing gate retains its slot for a
fresh complete analysis after the actual source fix; no rule, selection, result
verifier or expectation is changed. Native/UI behavior results above remain
applicable; the full Simulator lane will also compile the corrected source.


A bounded independent import review also identified three extracted UI files
whose imports have no direct symbol use: `VeyrandiApplication` in
`NativeOverviewCurrencySheet`, Foundation in `NativeOverviewFlowChart`, and
`VeyrandiCore` in `NativeOverviewEntryContext`. The last file reads the
Application-owned `NativeOverviewTripDefinition.name`; it uses no Core member.
Those three imports were removed before the second full analyzer reaches UI.
Formatting/strict lint pass. The full semantic and subsequent installed-app
build must still confirm them; no semantic green is claimed from source review.


## Early native import diagnostic

A separate top-level machine-gated diagnostic analyzed all50 changed App/UI
Swift files in four groups. All50 completed with zero violations; the existing
analysis verifier accepted the exact50-file selection and raw logs. Output:
`.local-output/overview/ui-import-diagnostic.PLu7F3`. This diagnostic reuses the
complete first-run compiler argument log; it does not claim a new final-source
compiler build and does not replace the complete second analysis. It confirms
the three extracted UI import corrections without waiting for unrelated Core
files. No production or analyzer rule changed.


## Fractional chart-weight review finding and invalidated validation

A final independent financial-display review found a real P2 counterexample:
income EUR0.02, two separately categorized USD0.01 expenses at0.5 EUR/USD,
and exact EUR0.01 Difference. The old renderer rounded each exact EUR0.005
category to EUR0.00 before geometric conversion, yielding Flow weights
[0,0,0.01] and a400point income bar inside the200point track. Exact visible
amounts were not changed, but quantitative encoding was wrong. The change's
scenarios/design now require unrounded geometric input and a behavioral red at
that shared renderer boundary; strict OpenSpec validation passed before edits.

The parent stopped only its own second analyzer and paused validation9 pipeline
so it would not validate superseded code. That second full run observed no new
semantic violation before cancellation, but is incomplete and is not green.
The pipeline's EXIT trap wrote `pipeline exit=0` after TERM; the authoritative
exec result is143. Both raw records are preserved and no success is inferred.
The passed repository check, exact native interactions and normal snapshots
remain bounded pre-correction results. A fresh final repository/native run and
full unscoped analysis must cover the corrected frozen source and new tests.


## Fractional geometry regression: observed red and green

The same machine-gated command, `swift test --jobs 4 -Xswiftc
-warnings-as-errors --filter OverviewChartGeometryTests`, first compiled and
ran seven tests with twelve behavioral issues. These included a400point
income source in a200point track and lost EUR0.005 category weights. This was
a behavioral red, not a missing-symbol or compilation failure.

After the correction, the same seven unchanged tests passed with zero issues.
Raw local logs are `.local-output/overview/geometry/{red,green,run}.log`.
The renderer now normalizes exact conserved Flow values before converting
them to finite binary geometry. Tests cover fractional and signed quantities,
shortfall, true zero category indices, mismatched currencies, negative expense
inputs, missing/inconsistent bases, large canonical rational components and
unrepresentable absolute values. Financial labels retain exact money formatting.
A true zero target has no allocation band even if its readable node has a
minimum marker height. Fresh full local gates and native sample chart inspection
remain pending; no final-source integration success is claimed here.


The independent final math review of the frozen correction found no actionable
issue. It checked exact normalization, currency/sign/conservation rejection,
finite conversion, true zero bands and the readable Flow fallback. This was
a source/log review; the reviewer did not claim native visual observation.


## Fresh native geometry integration inspection

After the observed red/green and final math review, the parent installed a copy
of the fresh completed unsigned test build from `static-analysis.FXsQEF`. The
copy was ad hoc signed for the dedicated local Simulator and passed strict
signature verification before installation. The analysis output was not changed.
Source is875afbdc (production correction5391f486); signed bundle hashes and
namespace/capture details are in `.local-output/overview/geometry/native/`.

The parent viewed both actual native shared Overview charts in Cash flow detail
on the dedicated iPhone iOS27, EN, normal text, dark. Flow renders its real bands
with income3410, five expense groups totaling1378.22 and Difference2031.78; it
does not fall back to a list. The daily chart retains About57.43, the702 outlier
annotation, actual day order and readable totals. No new clipping or band overflow
is visible in these states. These are isolated synthetic examples, not live data.
Portable unchanged PNGs: [Flow](images/phone-en-dark-flow.png) and
[daily chart](images/phone-en-dark-daily.png). This closes task3.5; it is parent
integration inspection after the correction, not a sixth scored critique round.
Full local repository/native gates and unscoped semantic analysis remain running.


## Full-phone reveal fixture regression

The final-source repository check passed:2819 tooling tests,2721 Swift package
tests and94.02percent production line coverage (38862/41332; floor93.08).
The full phone lane then exposed a real fixture regression at
`NativeAccountRowIdentityTests/testHiddenSecondEURAccountOpensDistinctContextAndRevealsItsOriginalBalance`,
line16. The exact account existed and was hittable, but the shared reveal helper
alternated full-page swipes past the target and failed its full-frame-above-tab-bar
assertion. The parent interrupted only its own full-phone xcodebuild after that
observed failure. The interrupted lane is not passing evidence.

The helper now uses the measured edge overflow for a slow bounded drag once the
row exists, while retaining coarse search for an unrealized row. The viewport,
all existence/hittability/full-frame assertions and the16-attempt limit stay
unchanged. Failure attachments include measured frames, hierarchy and screenshot.
Scoped format/strict lint/diff checks pass. The same native regression must still
turn green in the fresh full-phone run; no retry is credited without that fix.
The initial full-analysis test build predates this test-only helper correction;
the fresh native test build compiles it, and the ongoing full semantic inventory
will read its corrected source. Production code, module membership and compiler argument structure are unchanged.


## Coverage floor ratchet

The completed full package run measures38862/41332 production lines,94.02percent.
As required by `docs/testing.md`, the tracked floor is raised from93.08 to94.02
without changing measurement scope or assertions. The existing coverage verifier
accepts the preserved merged report against the new floor. Per-module covered/total
lines: Application6519/6808, Core20505/21291, Integrations1552/1847,
Persistence6057/6426, UI4229/4960. No module is omitted.
TDD does not apply to this stricter configuration-only ratchet. A fresh complete
repository check will cover the final reveal helper and the raised floor.


The first measured-drag implementation exposed an additional actual red at
`NativeAccountLabelPrivacyTests/testHiddenSameCurrencyEntryChoicesKeepDistinctAccountsAndOriginalSelection`,
line9, in full-phone attempt2. Large235.9/139.7point drags advanced the target;
then identical10point drags failed to activate scrolling for its remaining
6point overflow. The helper now uses a44point minimum gesture while keeping
the35percent viewport cap,16-attempt bound and every original visibility
assertion. Failure messages also carry the actual frame history. Scoped format
and strict lint pass. Attempt2 was interrupted after the observed failure and
is not passing evidence. Attempt3 must confirm both exact account regressions
and complete the full phone gate. This is an actual source correction, not an
unchanged rerun or a relaxed expectation.


## Full semantic inventory import finding

The complete unscoped analysis reported one actual `unused_import` in
`NativeOverviewStore.swift` line1: Foundation was imported without any direct
Foundation symbol use. The import is removed; public state/store contracts and
behavior are unchanged. Scoped format and strict lint pass. TDD does not apply
to this import-only correction. The current full run is allowed to finish its
remaining inventory so any further findings are retained. Its old diagnostic
remains a real failure; a fresh complete unscoped run is required after the
actual source correction. No analyzer rule, expected-file list or scope is
changed to make the result pass.


Phone attempt3 exposed the remaining gesture-targeting defect: Add account
was reached, but the later52point account row stayed at y1593 for all16 slow
center drags of235.9points. The new frame diagnostics establish that those
large gestures did not move the root. The chart installs a long-press/drag
selection gesture at the center; interception is the source-based explanation,
not a directly observed gesture-recognizer trace. The helper now drags inside
the root's8point leading gutter, outside its20point padded interactive cards.
The distance limits and all original visibility assertions stay unchanged.
Full hierarchy is now included in failure messages as well as attachments.
The parent will run the two exact failing account methods first, with complete
xcresult verification, before restarting the complete repository/phone/iPad
gates. No interrupted full run is counted as a pass.


## Scrolled account modal: observed production red

The focused run `account-position.R5YVAP/attempt-1` reaches Add account with
the unchanged full-frame assertion, then the account form never appears. Its
log reports an unreceived app-idle notification. The parent captured the actual
Simulator frame and a3second sample of its own synthetic-data app process:
`account-add-hang.png` and `app-hang-sample.txt` in that local run directory.
The sampled main thread continuously processes SwiftUI/AttributeGraph updates,
not a blocking store call. The screen input and task identity use retained
dates and a stored read; setup has no presentation-time I/O.

The narrow source-based cause is the account sheet host/state inside the lazy
Accounts block. The internal framework feedback edge is not proved by a sample.
The change's additional-account scenario and stable-root design were strictly
validated before production edits. Presentation state and the same NativeSetupView
now belong to the stable Overview root; Accounts only requests the sheet through
a closure. Scope, row identity, cutoff and financial save logic are unchanged.
The two exact account methods must confirm the correction; task3.2 is reopened
until that working native creation route is verified. No wait, expectation or
financial behavior is relaxed.


## Privacy return at a retained scroll position: observed red

The complete focused attempt2 (`account-position.R5YVAP`) passed
NativeAccountLabelPrivacyTests/testHiddenSameCurrencyEntryChoicesKeepDistinctAccountsAndOriginalSelection
in101.535seconds. NativeAccountRowIdentityTests/testHiddenSecondEURAccountOpensDistinctContextAndRevealsItsOriginalBalance
then timed out after Hide amounts and Close Settings; xcodebuild exited65.
Its complete xcresult, hidden-close-hang.png and hidden-hang-sample.txt are
retained locally. The sample repeatedly measures lazy estimates and scroll
anchor adjustments. Two independent read-only investigations found no repeated
privacy-state writer. The lazy dashboard currently emits one tile grid and five
empty entries from six ForEach items. This structural cause remains a hypothesis
until the unchanged native regression passes. The section-start correction is
specified before production edits. Task3.4 is reopened pending verification.


The be2b6d27 section-start correction was compiled in focused attempt3. The
first exact method passed102.830seconds. The second again stopped after Close
Settings (idle notification absent at128.52seconds). Captured
section-start-close-hang.png and section-start-hang-sample.txt from its own
synthetic-data Simulator app. Constant arity is retained as a structural fix,
but is not credited as resolving the hang. Next specified correction removes
nested lazy estimates only from the bounded tile group; assertions stay fixed.


Focused b2d9e9c8 attempt1 (`account-position.bAGOK0`) again passed the first
exact method101.926seconds; the second stopped at Close Settings with no idle
notification at127.27seconds. This is not a green result. The bounded tile
Layout alone does not resolve the observed root lazy-layout loop. The next
specified edit separates finite section composition from unlimited lazy row
collections. No source financial data, hidden-value rule or test timeout changes.


## Retained-position privacy regression: observed green

On5005c49f, `build-gate -- mise exec -- bash
.local-output/overview/account-position.sh` completed the same two exact account
methods in `account-position.bAGOK0/attempt-2.xcresult`:2passed,0failed,
0skipped,0expected failures. Label privacy passed105.753seconds; row identity
passed129.358seconds, including both privacy toggles, the second account detail,
original balances and relaunch. The complete xcresult verifier confirmed exactly
these two methods. The root section/row separation resolves the observed hang;
the framework's internal feedback edge remains unproved. The run retains one
Invalid frame dimension runtime warning during the entry account chooser
screenshot, not a zero-warning claim.

The same held gate then started a fresh complete `check.sh`, full phone `all`
and iPad pipeline at02:50:22UTC in `validation-10-primary.YSBz2R`. These broader
results remain pending. No interrupted prior run is counted as passing.

Parent integration inspection used the freshly compiled/installed5005c49f app
on the same dedicated phone after focused XCTest completed and before the full
Simulator lane. Launched the accepted example with isolated UUID
3D03E740-3240-45EF-8F13-6898F60C86D7. Inspected the actual daily chart and tile
rows, then invoked the existing accessible Hide amounts action. Values, category
shares, goal/trip/work names and chart geometry disappeared from the accessibility
tree; native rows remained responsive with no overlap. Current visible/hidden
raw Simulator frames are committed below. Manual app stopped before the next
Simulator lane. An initial manual non-UUID namespace was correctly rejected;
that invocation is not credited as a successful example launch.

![Current visible native tile layout](images/phone-layout-visible.png)
![Current hidden native tile layout](images/phone-layout-hidden.png)


Fresh complete check attempt1 at5005c49f failed the existing host card render
oracle: eleven thrown Vision e5rtError13 failures creating a precompiled compute
operation (ten named render fixtures plus narrow/wide layout). All2819tooling
tests passed first. The same oracle passed in the previous full check; there is
no observed card assertion mismatch. The exact accelerator failure cause is not
proved. Specify advertised CPU devices for this host pixel/OCR test to remove
implicit accelerator selection as a test prerequisite. Preserve every rendered
image, recognition language and assertion. No retry is credited without this
actual harness correction. Source/API reference:
https://developer.apple.com/documentation/vision/vnrequest/setcomputedevice(_:for:).


Parent installed the same current signed app on dedicated iPad26.5
2843EAA1-1596-4588-AF0D-B7C308325572 after listing Simulators, with isolated
example UUID3B47B747-64D5-4CC8-B41E-9DDD06AEF45A. Closed the actual overlay
sidebar before scrolling. The current raw frame shows all six tiles in three
columns with complete content, top-aligned cells and no overlapping rows.
The initial swipe blocked by the sidebar is not counted as successful navigation.
Stopped this manual app before automated iPad acceptance. The independent final
section/row diff review found no actionable defect; large-owner runtime scaling
was not measured.

![Current native iPad tile layout](images/ipad-layout-current.png)


The explicit CPU experiment did not resolve host OCR: complete check attempt2
again produced the same eleven e5rtError13 failures. No success is credited to
that source change; remove it to retain the original oracle. Diagnostics then
found3.8GiB available on the nearly full data volume. Removed only this task's
obsolete DerivedData/HostBuild directories from CASGff, Rmaayk and FXsQEF, plus
CaptionDerivedData, ClockDerivedData and UIRedDerivedData. Preserved all logs,
xcresults, screenshots, current analysis and AcceptanceDerivedData. Available
space rose to19GiB before the current compiler consumed more space. Disk pressure
is an observed environment issue; its relation to the Vision failure remains a
hypothesis until the unchanged oracle passes. Stopped the failed primary pipeline
only while it waited idle for correction (exit130), freeing its legitimate gate
slot for focused OCR and the independent complete phone/iPad pipeline.


## Final source analysis and resource recovery

Full unscoped analysis attempt2 completed successfully at03:16:06UTC:
all1435Swiftfiles verified, zero semantic violations. Its source/build logs are
in `static-analysis.cnjJ8j`; compiler output remains available. A supplemental
fresh unsigned iOS test build plus host build and analysis of the six files
changed since b64a8f2c completed at03:22:29UTC in
`final-analysis-update.HmOwM4` / `static-analysis.Kr3etm`. This supplements the
full inventory run; it does not replace or narrow it.

After freeing this task's obsolete compiler outputs, the original unmodified
host oracle passed: `build-gate -- mise exec -- swift test --jobs 4
--experimental-maximum-parallelization-width 4 --enable-code-coverage
-Xswiftc -Xllvm -Xswiftc -instrprof-atomic-counter-update-all
-Xswiftc -warnings-as-errors --filter VeyrandiCardTests`.
Observed68tests in17suites passed54.714seconds, including all ten named pixel
fixtures and the narrow/wide rendering test. Raw output is retained locally at
`overview/ocr-resource-check.log`. This establishes recovery after the resource
correction without an OCR-code or assertion change; it does not establish the
meaning of Apple's internal error code13.

A fresh complete repository check started03:24:43UTC in
`final-check-12.jFVvRG`. Independent complete phone/iPad pipeline started03:21:04UTC
in `validation-11-native.wFityf`; phone module tests completed and UI tests are
in progress. Dedicated iPad was shut down after the manual inspection to free
resources; the later automated iPad destination will boot normally. Neither
pending pipeline is credited as passing.


The full phone run exposed two fixture positioning failures in
NativeAnalysisContrastTests. English fails complete-frame containment atline114;
Russian AX5 fails account-row existence atline113. Both occur in createAccount,
before opening Analysis or measuring contrast. That fixture calls its form-only
show helper, whose scroll-container lookup supports CollectionView and cannot
position the longer Overview ScrollView. Reuse revealNativeOverview for that
single account-row preparation call. Preserve the exact EUR100.25 assertion,
all later real-image contrast checks and the4.5:1floor. These two actual failures
are the red boundary; they are not color regressions or a passing full run.


## Fresh complete repository check

`build-gate -- mise exec -- bash .local-output/overview/final-check-12.sh`
completed at03:34:17UTC with exit0 in `final-check-12.jFVvRG`:
2819tooling tests,2721Swift package tests and94.02% production line coverage
(38862/41332), meeting the tracked94.02% floor. All68host card tests passed
with the original unchanged OCR oracle. The check source was e008003b; the
later change0dee35a2 changes only one UI-test account-positioning call.
That file passed formatting, strict scoped lint and diff checks and compiled
in the repeated full native lane. No production or package source changed
after this complete repository check.

Phone attempt1 in `validation-11-native.wFityf` was stopped after the two
observed fixture failures so the one-call correction could run. SIGINT did not
finish the owned xcodebuild process; SIGTERM followed. Its xcresult is incomplete
and is not passing evidence. The actual assertion log and stop record remain
in `phone-1-observed-failures.log` and `phone-1-stop.txt`. Attempt2 started
at03:36:11UTC on0dee35a2 with the same full `all` lane and unchanged assertions.

In that repeated full lane, the exact English Analysis contrast method passed
73.466seconds and the Russian largest-text method passed187.011seconds. Both
reached all original native pixel measurements with the unchanged4.5:1floor.
The one-call account-row preparation correction resolves the observed fixture
failures; the rest of the full lane remains pending. Additional account creation
passed69.794seconds and ambiguous same-currency selection passed61.604seconds.


## Account assertions after restore and relaunch

The same full phone attempt2 observed an actual red in
NativeBackupTests/testBeforeSaveRestorePreparationCanDiscardItsOriginal:
line410 account.waitForExistence failed after the original restore preparation
was discarded and the app relaunched. The original restore assertions completed;
the test then read a lazy Overview account row without navigating to Accounts.
Its observed raw assertion log is retained as `phone-2-observed-failures.log`.
The long hidden-local-books/export-scope method separately passed257.042seconds.

A read-only call-site audit found the same direct account-read assumption after
Overview selection, restoration or relaunch in existing financial and lifecycle
fixtures. Reuse revealNativeOverview at those positive read boundaries. Preserve
every original amount, owner label, acceptance, restore and lifecycle assertion,
timeout and negative empty-registry assertion. Mixed investment/debt helpers now
require an explicit root so Capital reads retain their existing navigation.
The passing ambiguous-account fixture is unchanged. This correction changes only
test navigation; it does not change financial data or production behavior.
All affected files passed formatting, strict scoped lint and diff checks.
The exact observed restore method must pass before repeating the full lane.

Attempt2 was deliberately interrupted for this source correction. This time
SIGINT completed the owned xcodebuild command and preserved a readable SDK result:
`tests-all-20261016T033613Z-48706.xcresult`. Its summary is Failed:2708passed,
2failed (the actual restore assertion and the subsequently canceled method),
1skipped. The enclosing idle correction wait was then stopped with exit130 to
release the machine gate. This is not a complete passing lane.

The actual SDK tree identifies the skipped method as
NativeOnDeviceAnalysisTests/realSyntheticAccountsProduceGroundedDurableHistory().
It is the runtime-disabled optional qualification, not a mandatory model test.
The repository already has a narrowly specified correction in committed source
2ee503cd: register that attribute only under the explicit compiler condition,
keep its entire real method/helper compiled, and retain the strict zero-skip
verifier and all mandatory analysis cases. Cherry-picked that seven-file change
asf5b35ddb; no other unpublished Main work was brought into this branch.
Its earlier independent evidence remains attributed to its own source snapshot;
it does not establish final Overview acceptance. Both strict changes validate.
Fresh composed repository, compiler and native checks must verify this branch.


## Fresh composed checks and restore regression

After the legitimate machine gate became available, the bounded sequential
pipeline started on1a1a71d8 at05:02:20UTC in `validation-13-native.SIZf76`.
The gate's documented unbounded wait was used; slot count, locks and resource
limits were not changed. Explicit Cargo/CMake and actual Swift/Xcode jobs remain4.

- Complete `./tools/check.sh` passed at05:11:57UTC:2819tooling tests in177workers,
  zero failed workers/import errors;2720Swift tests, zero skipped tests;94.02%
  production coverage (38862/41332), meeting94.02%. The original68card tests passed
  5.829seconds. All source, strict-specification and formatting/lint gates passed.
- Actual `swift test list --skip-build` discovery includes the Overview sample
  method and Integration tests but omits the optional real-model method.
  The raw normal list and stderr are retained in that run directory.
- `./tools/analyze.sh --changed-since 776741fb` passed at05:16:00UTC:
  all23changed Swift files across4groups, zero violations; fresh unsigned test
  and host compiler evidence covers all1435first-party Swift files. This is the
  final-source supplement to the earlier complete1435-file semantic pass.
- The exact observed restore method passed129.783seconds. Complete
  `restore-regression-20261016T051600Z.xcresult` and its SDK tree verify exactly
  NativeBackupTests/testBeforeSaveRestorePreparationCanDiscardItsOriginal(),
  1passed,0failed/skipped/expected failures. Original restore and account-value
  assertions remain unchanged. The full normal phone lane started05:18:42UTC;
  full phone and later iPad results remain pending.

Count clarification: the earlier check's reported2721Swift tests included one
runtime-disabled optional qualification (its raw log explicitly says skipped).
It was a successful command, not2721executed positive tests or zero-skip native
acceptance. The current2720count contains the same mandatory cases, with the
optional method unregistered in normal discovery. No mandatory test was removed
and the native result verifier remains strict.

## Current full-phone failures under investigation

The fresh full phone lane has not passed. Its eight Swift Testing bundles passed
2693 cases before the UI layer. The original failed-restore regression also
passed in this full lane (127.629 seconds), and both account privacy/identity
checks passed.

- `NativeBackupTests/testHiddenRestoreMasksFinancialSourceAndDestinationNames()`
  failed after the Hide amounts tap: the switch did not read `1`. The query had
  resolved an actual Switch, so a wrong element type is not established. An
  additional attachment records its frame and screen before the tap in a focused
  diagnostic. That diagnostic waits for the real machine gate and uses a second
  dedicated phone with separate DerivedData. No switch assertion or timeout was
  changed. The full run uses the earlier compiled test without this attachment.
- `NativeBudgetTests/testCustomBudgetCanBeCreatedCorrectedAndReopened()` failed
  when Signed rollover was absent after tapping Rollover. Its actual AX tree
  records Rollover at y798.3–832.6 and pinned Save at y766–824; the Rollover
  center was inside Save. The tap reached the Saved screen. A fixture correction
  must reveal the full Rollover control above Save before its single tap, within
  the original four-scroll bound. Original saved values and relaunch checks must
  remain unchanged.

The full lane continues to collect results. These failures are not passes, and
the separate focused diagnostic does not replace full Simulator acceptance.

The same full lane then exposed
`NativeCorrectionRecoveryTests/testKeepEditingFailedRecordContextThenDiscardDoesNotReviveTheOldIntent()`
at its initial Save readiness assertion (32.967 seconds), before any correction
or recovery action. After typing the initial12.50, the Save readiness predicate
repeatedly reached the keyboard-clearance check without satisfying it. The test
now uses the existing `native.entry.inputDone` action and asserts keyboard
dismissal with the same timeout before the original Save. All later correction,
discard and relaunch assertions remain unchanged. Formatting, strict scoped lint
and diff checks passed; native verification is pending. The single queued
focused invocation now includes the three observed failing methods, with exact
named-case and zero-skip validation on green.

## Published Main integration and current accessibility defaults

Fetched published Main0f48c20a and merged it as e94d266c. This includes the
published color, native test, mockup and design corrections; it does not import
unpublished work from the original checkout. Only two binary Russian card
references conflicted. Both complete Head/Main pairs were inspected on the
registered profiles. Main's image says `период продолжается`; this branch's
reviewed image says `период не завершён`, matching the merged string catalog.
Retained the two reviewed branch references and all other Main changes. A new
normal comparison must verify the composed source; the merge is not a pass.

The current design adds explicit AX defaults. The existing native chart-mode
test is extended with a separate real AX5 interaction and relaunch case before
production changes. Its expected red is pending. The scoped design/specification
and task3.6 describe vertical native mode choices, omitted chart axes/average
capsule, smaller outlier callouts, Upcoming amounts below text and truthful own
manual-input copy. Automatic job sources and shared membership remain outside
this Overview implementation.

The old compiled full lane continues at1a1a71d8. It also exposed
`NativeInvestmentMetadataTests/testReviewedAssetDetailsRetainPricedHoldingAndCashAfterRelaunch()`
(254.288 seconds): after reopening the holding, the final Edit tap did not expose
the metadata name field. All earlier value and persistence checks passed. The
existing bounded positioning and original assertions are preserved; an added
diagnostic records Edit geometry and the screen immediately before that tap.
No production cause or fix is claimed before inspecting the focused result.

### Complete interrupted SDK result and measured targets

SIGINT completed the owned xcodebuild run and preserved readable
`tests-all-20261016T051843Z-96198.xcresult`. The complete partial result is Failed:
2753 total,2743 passed,10 failed,0 skipped/expected failures. Nine failures are
actual assertions; one InvestmentOpening method was canceled by the stop.
The earlier live-tail report named four known failures, but the complete SDK
result also contains five NativeEntry initial-input failures. No snapshot or
end-to-end completion is claimed. The idle correction wait was stopped with
exit130 to release the real machine gate.

All five NativeEntry methods fail at their initial12.50 operation, before their
named hidden-edit, repeat, unreadable-draft or prepared-discard feature. Three
fail the keyboard-clearance readiness predicate; two tap Save while input is
active and never reach Saved. The latter two logs do not prove financial save
activation or a production persistence failure. A file-local helper now uses the
existing input Done action and unchanged keyboard-disappearance timeout only
at these five initial preparations. The original keyboard capture, every saved
value/assertion, second prefilled save and later hidden replacement are retained.

Actual exported attachments establish both remaining positioning causes:

- Hide amounts Switch frame: y99–151; Settings navigation: y78–132. The chosen
  normalized tap was at y125, inside navigation. The existing six-scroll bound
  now requires the full switch below Settings navigation before its single tap.
- Reopened asset Edit: y8.7–60.7; Investment holding navigation: y62–116. The
  actual screenshot confirms that Edit is above the visible content. The existing
  four-scroll bound now chooses the direction from the target position and
  requires its full frame between navigation and the tab bar before tapping.

Original Switch value and all metadata/financial assertions remain unchanged.
These fixture corrections pass strict scoped format/lint and diff checks; their
native green is pending. The next real-gate pipeline selects exactly these nine
failed methods and the new AX mode regression. It distinguishes expected AX red
from green, requires ten exact passed methods without skips on green, then runs
the fresh composed repository, compiler, full phone and iPad checks.

### Native14 focused preparation results

After a real gate slot became available at07:55:12UTC, Native14 began on clean
a62ccbfd in `validation-14-native.p41k0j`, using the separate owned phone81B0F673.
Production AX presentation remains unchanged while the new test seeks red.
The focused run already passes the original hidden restore (148.823 seconds),
custom budget (96.860), correction recovery (71.246), hidden edit (59.990),
manual expense (48.774) and repeat recent (67.787) methods with their original
financial and persistence assertions.

Two initial-input corrections exposed later fixture boundaries:

- Known failed prepared discard reaches the original No unfinished changes
  assertion, then fails Overview reveal (145.662 seconds). The actual AX tree
  still contains foreground Unfinished changes and underlying Settings. The
  attempted underlying Close and Overview tab have hit points{-1,-1}. The root
  Reviews list is a separate native sheet without Close; interactive dismissal
  is enabled. The fixture now performs one native header pull-down, asserts that
  Reviews disappears, then closes the actual Settings sheet and asserts its
  disappearance before retaining all original Overview and500.00 assertions.
- Unreadable drafts reaches Saved and the complete warning/Retry/manual-disabled
  assertions, then cannot find Recent (70.987 seconds). Recent reads accepted
  ledger data independently of draft-read failure; the extra warning precedes
  it in a lazy native List at a medium detent. The fixture now scrolls that List
  at most four times before retaining the exact Recent exists/disabled checks.
  Missing rows still fail and record AX/pixels. Offscreen positioning remains
  a hypothesis until the native green run; no production read failure is claimed.

Both corrections pass strict scoped format/lint and diff checks. Their native
green and the new AX red remain pending at this point.

### Current design AX red observed and production slice

The complete exact focused SDK result is Failed:10 total,7 passed,3 failed,
0 skipped/expected failures/cancellations; xcodebuild65. The new
`testLargestTextVerticalChartModesSelectAndSurviveRelaunch()` fails the exact
assertion that AX text sizes must replace the segmented control with vertical
native choices. The strict expected-red verifier and artifact export passed at
08:14:26UTC. This is the required observed red, not a passing gate. The seven
regressions include reopened investment metadata, whose full-frame correction
preserves the original asset and500.00 cash checks. The other two failures are
the deeper fixture boundaries recorded above and corrected in96eb3f8c.

Only after this red, the native production slice adds vertical selected-trait
mode buttons at accessibility sizes, omits AX chart axes and the average capsule
while retaining its rule, and scales AX outlier labels at about half body size.
Ordinary chart controls and fonts are unchanged. Upcoming uses the vertical
amount arrangement only at AX sizes. Work input footer/page copy uses the same
truthful own supplied-input basis; the footer uses the canonical secondary role.
No financial calculation, stored schema or source owner changes.

Parent reviewed the combined scoped diff. Strict scoped format/lint and catalog
checks passed; the same exact ten methods must now pass on composed source.
Native green and final render inspection remain pending.

### Parent AX5 render follow-up during Native14

The parent installed the already built fbc8ec68 Simulator app on the separate
inactive dedicated phone 2A44BB0B-3B25-4BE9-B4EE-4320EFAAE4E7, with a fresh
synthetic store, Russian and Accessibility XXXL. The focused run continues on
81B0F673-FE71-4713-8524-80752AD089D9; manual input does not target that device.
The parent inspected actual pixels of the vertical chart choices and the daily
chart: full mode labels wrap, the selected checkmark is visible, the outlier
amount and break remain readable, and AX axes and average capsule are absent.
Raw PNGs are under `.local-output/overview/final-layout/phone-ru-ax5-current-*`.

The same actual render exposes a clipped Week comparison basis: the full catalog
copy is `к тем же дням прошлой недели`, but pixels show `к тем же дням...` above
the unchanged exact -47.51 result. The delta caption now preserves its wrapped
intrinsic height with `fixedSize(horizontal: false, vertical: true)`. The helper
moves to the existing private extension to retain the strict type-length limit.
No amount, comparison basis, font, source or calculation changes. Strict scoped
format and SwiftLint pass. This presentation correction uses the observed pixels
as its red; its fresh build and after-render remain pending. Native14 focused
results retain their fbc8ec68 attribution; subsequent fresh checks cover this fix.

### Native14 focused green and fresh repository/compiler gates

The exact ten-method green run completed on fbc8ec68 at08:37:42UTC:
10 passed,0 failed,0 skipped,0 expected failures. The SDK summary/tree and all
attachments were exported and validated. The new AX5 mode method passes in
44.557 seconds; all nine earlier regressions now pass, including the two deeper
entry boundaries. No original financial assertions or time bounds were removed.

The complete repository gate on ad611fde passed08:37:42–08:49:55UTC:
2,894 tooling tests in181 workers,0 failed workers/import errors;
2,720 Swift package tests,0 skips. The unchanged host render oracle passes
all68 cases in7.219 seconds. Production line coverage is94.02%
(38,862/41,332), meeting the94.02% tracked floor. Actual compiled normal test
discovery retains Overview/Integration and omits the optional real-model method.

Supplemental semantic analysis on the same source passed08:49:55–08:55:25UTC:
all22 changed Swift files in4 groups,0 violations, with fresh unsigned test/host
compiler evidence for the complete1,435-file inventory. Logs are under
`.local-output/static-analysis.V0YMXa`. This supplements the previously recorded
full1,435-file semantic pass; it does not rename a narrow pass as a full one.

The parent installed this fresh ad611fde app on the now idle dedicated81B0F673
phone and inspected the RU AX5 Week tile. The complete comparison basis wraps
to two lines above the unchanged -47.51 amount, with no ellipsis. The after
capture and earlier reviewed AX modes/daily/Upcoming captures are committed in
the feature images directory. This closes the observed caption-render defect.
The full phone lane started at08:55:25UTC on2A44BB0B; its completion and the
following iPad lane remain pending. Hosted CI is not used.

The parent also opened the saved80-hour work insight and its real editor in the
fresh ad611fde app, then inspected the supplied-input footer at RU AX5. Its full
basis sentence wraps and uses the canonical secondary role. Capture:
`images/phone-ru-ax5-work-basis.png`. No inputs were edited or saved. This closes
task3.6 together with the exact native green and the chart/Upcoming renders.

### Native14 full-phone contrast red, not a passing full gate

The complete phone attempt ran08:55:25–10:28:10UTC on ad611fde and was stopped
after an actual Overview caption failure. The finalized SDK result is Failed:
2,748 total,2,746 passed,2 failed,0 skipped/expected failures. One failure is
the actual `NativeFinancialCaptionContrastTests/testOverviewRegularCaptionsMeetLightContrastFloor()`
ratio1.0622289185 against4.5; the other is canceled
`NativeGoalTests/testGoalTargetCanBeCreatedCorrectedAndReopenedWithoutChangingCash()`.
All8 Swift Testing bundles (2,693 cases) and53 XCTest methods passed. No full
phone, snapshot, E2E or iPad acceptance is credited from this interrupted run.

The failure belongs specifically to `Overview balance-date footer`; Difference
and account ISO captions passed immediately before it. Capital/Debt contrast
also passed. The footer uses the same canonical ShellSecondaryLabel role as the
passing ISO. Parent inspected the exported footer PNG and the39-second native
screen-recording frame: the footer is complete in the middle of the screen,
away from navigation/tab chrome. This rejects the initial occlusion hypothesis.
The adjacent archived AX snapshots contain only the app root, not leaf frames.

The original footer crop contains a nonuniform near-white background; the
current histogram oracle selects a near-white background shade as foreground.
The footer glyph colors also differ from the passing ISO crop, so neither
darkening the source nor weakening the4.5 assertion is justified yet. The next
diagnostic captures the original footer pixels first, then a full native frame
and geometry before testing those same cached original pixels. It will separate
capture/crop behavior from actual rendered color. This is diagnostic work, not
a root-cause fix or green evidence.

Actual summary/tree and all attachments are preserved under
`.local-output/overview/validation-14-native.p41k0j/phone-partial-*`.
Xcode's post-interruption simctl diagnostics finalized after its10-minute limit.
The now idle controller was then stopped130 to release the real machine gate.
Native15 must first observe the diagnostic red, then pass the exact contrast
pair after a justified correction before fresh composed acceptance.

### Matched caption diagnostics and corrected Native14 attribution

Native15 on e5383386 ran the exact Overview/Capital contrast pair on dedicated
81B0F673-FE71-4713-8524-80752AD089D9 (iOS26.5):2 passed,0 failed/skipped,
83.970s. The expected-red controller stopped1 rather than credit a fix from an
unexpected green. All matched artifacts are under
`.local-output/overview/validation-15-native.8mBnN3/focused-red-contrast-20261016T104045Z-*`.
The472x43 footer is byte-identical to the full screenshot at x60,y539. Its
frame is y179.6667...194; the original4.5 oracle passes without a color change.

The earlier Native14 attribution above used the39-second video frame, before
its last swipe finished. That conclusion is withdrawn. Parent and a separate
read-only agent inspected the42-second frame: the failed472x42 crop matches
video x60,y344 (mean absolute RGB difference1.88 due to video encoding), or
y114.67...128.67 points at scale3. The actual navigation bar ends at116.
The crop lies in the native glass/shadow transition. The old window.inset100
fixture wrongly accepted that frame. Simple screenshot resampling is not the
supported explanation.

The contrast fixture now uses actual navigation/tab bounds with44-point
clearance, retains16 bounded positioning attempts, uses controlled120-point
scrolls once the target exists, and strictly requires the whole frame inside
that viewport. The original text, color,4.5 floor and flat-glyph oracle remain.
Fresh green on the original dedicated2A44 device is still required.

Parallel review commit867b84d1 was found on the PR branch and preserved by merge
e5383386. Follow-up review found empty-example setup exit, pending notification
teardown, initial-layout editing and repeated link-rebase boundaries. Their
explicit scenarios were added and passed strict OpenSpec validation. Direct
view fixes for draft initialization and repeated-link baselines have no separate
fault-injected native red; existing store CAS tests are not credited for those
view transitions. Empty-example native and pending-notification public reds
are queued through the real machine gate.

### Pending example notification teardown: observed public behavioral red

On local8c31ca44 plus the initial extraction, the exact command
`CARGO_BUILD_JOBS=4 CMAKE_BUILD_PARALLEL_LEVEL=4 BUILD_GATE_TIMEOUT=0 build-gate -- mise exec -- swift test --jobs 4 -Xswiftc -warnings-as-errors --filter NativeNotificationServiceTests/retirementRemovesTheLastInFlightReplacementAndRejectsFurtherChanges`
compiled successfully (202.69s), then ran exactly1 test. It failed in0.005s
with only the expected `await center.pending == nil` assertion: a replacement
accepted after retirement began remained pending. This is an observed behavior
failure, not a missing-API compiler error. The initial public `retire()` kept the
existing immediate-removal semantics so the actual concurrent defect remained
observable. Its read-only retirement state and a controlled center acknowledgement
order the test without retrying the operation. Log:
`.local-output/overview/notification-retirement-red.log` (exit1).

The service drain, final cleanup and App handoff integration remain pending;
this red is not credited as passing acceptance. The new native view recovery
fixtures wrap the actual isolated store, fail/delay a read or interleave real
CAS writes. The two editor fixes were temporarily reversed only to their exact
867b84d1 implementations, with byte-preserved fixed versions, for an observed
negative run before restoring and verifying them. No published history was
rewritten, and no unrelated source was replaced.


### Example notification teardown: focused green

The same public race test now passes after the service revokes new operations,
drains its accepted operation, and removes the final owned request. The exact
command was:
`CARGO_BUILD_JOBS=4 CMAKE_BUILD_PARALLEL_LEVEL=4 BUILD_GATE_TIMEOUT=0 build-gate -- mise exec -- swift test --jobs 4 -Xswiftc -warnings-as-errors --filter 'NativeNotificationServiceTests|NativeNotificationRetryBoundaryTests'`.
The real machine gate acquired a slot on 2026-10-16. Compilation passed in
26.57 seconds. Both executed bundles passed: 7 service tests and 2 session
boundary tests, with no failures. The suite covers an in-flight replacement,
idle retirement, failed cleanup with explicit retry, rejection of subsequent
service changes, and unchanged durable preferences and permission state.
Log: `.local-output/overview/notification-retirement-green.log` (exit 0).
This establishes the service/session lifecycle contract. App handoff and the
empty-example native exit remain pending the separate installed-app run.


### Installed recovery counterexamples and goal-ring red

The dedicated iPhone 17 Pro on iOS 26.5 (2A44BB0B-3B25-4BE9-B4EE-4320EFAAE4E7)
ran five exact methods from local efc6d128 plus the recorded source status.
The actual xcodebuild invocation is saved in
`.local-output/overview/run-caption-review-red.sh`; the result prefix is
`.local-output/overview/caption-review-red-20261016T122355Z`.
The SDK reports 5 executed, 5 failed, 0 skipped and 0 expected failures.
Three are the intended application counterexamples:
- Customization Add was enabled before its accepted arrangement was loaded.
- The first explicit trip conflict review lost the concurrently accepted link
  (actual switch 0, required 1). This fails before the second-review boundary;
  no second-review success is claimed.
- A mounted empty replacement example book had no example label or exit.
The other two failures occurred in ShellSystemAppearance initialization before
any contrast measurement. They do not establish a caption contrast failure or
pass. The actual Settings route and diagnostic attachments are retained.
The exact two original editor files were restored from their byte-preserved
fixed versions after these observed behavioral failures.

Within the same real gate, `swift test --jobs 4 -Xswiftc -warnings-as-errors
--filter OverviewChartGeometryTests` compiled successfully in 1.31 seconds.
The 12-test suite failed with 11 issues in 3 new test methods: unfinished arcs
had insufficient gap, a tiny arc was drawn, and invalid diameters retained
progress. Existing geometry tests and ordinary/reached-goal controls passed.
For the actual compact 99 percent ring, the centerline gap was only
2.7646015351590205 points instead of at least 20. The unchanged clamp was
extracted into the same helper used by the renderer before this test ran.
Log: `caption-review-red-20261016T122355Z-goal-geometry-red.log`.
The subsequent fix limits only renderer geometry, hides zero/tiny foreground
arcs, and preserves exact financial text and accessibility values. Its green
and the near-complete native render remain pending.


The iOS 26.5 failure attachments show Settings has no root Appearance route;
its actual hierarchy identifies Developer as `com.apple.settings.developer`.
The installed Apple DeveloperSettings bundle declares the Simulator's native
Dark Appearance switch. ShellSystemAppearance now uses that real control when
present, reads its exact value, and restores it. The iOS 27 Appearance route
still reads and restores Light/Dark and Automatic. No fake device property,
contrast threshold change, or test skip was introduced. Source formatting,
root-discovered strict SwiftLint, strict spec validation, generated-project
verification, and `git diff --check` pass. Native acceptance remains pending.

The App handoff now awaits retirement of every mounted example reminder
session and final namespace-owned cleanup before it persists the personal
choice. Empty first-account setup retains the example banner. Cleanup errors
keep the example and expose explicit retry. Late old-root mount callbacks
stay disabled after a successful handoff. Read-only privacy review found no
additional defect; it does not replace installed-app validation.


Native16 geometry GREEN passed all 12 tests with no issues (0.004 seconds).
The following six-method native build stopped before execution: Swift required
`ShellSystemAppearance.readState` to remain explicitly private because its
return type is private. The access modifier was corrected; no behavior test
result is claimed from this compiler failure. The next focused attempt uses
the same selectors and unchanged assertions.


### Native16 focused recovery results and near-complete render

Focused attempt 2 on f1a1c569 executed all six exact SDK methods on the same
2A44 iOS 26.5 phone: 5 passed, 1 failed, 0 skipped and 0 expected failures.
Both unchanged contrast-floor tests passed through actual Settings. The trip
scenario passed both real CAS conflicts, preserved the concurrent link during
first review and the user's unlink during second review, then saved and
verified the unlink after a real relaunch (160.744 seconds). Empty replacement
example setup retained its exit and persisted the personal path after relaunch
(55.495 seconds). The target-edit case passed in 62.028 seconds.

The parent inspected the actual full native captures
`images/phone-goal-near-complete.png` and
`images/phone-goal-near-complete-owner.png`. The normal goal editor saved target
EUR 3001 while funded remained EUR 3000 and needed EUR 1. Overview shows 99%
with an open ring and a visible track gap, clear of native chrome. No financial
fixture shortcut or screenshot comparison is claimed by these captures.

The one remaining failure was the customization fixture's search for the upper
Cash flow row after scrolling to the lower Hidden section. The initial
Add/Done guards, completion of the controlled read, accepted hide, relaunch,
and restored Show week assertion all passed. The helper always swiped toward
the bottom when a lazily offscreen element did not exist. This aggregate run
is not credited as passing; the same financial/visibility assertions remain
required in the corrected-order next attempt. Prefix:
`.local-output/overview/validation-16-native.A6CPp1/focused-green-20261016T123925Z`.


### Native16 exact six-method GREEN

Focused attempt 3 on 85e53c6d completed successfully on the dedicated 2A44
phone (iOS 26.5). xcodebuild exited 0; the exported SDK summary and exact test
tree report 6 Passed, 0 failures, 0 skips, 0 expected failures and no canceled
case. The pipeline verified the six exact method identifiers, not only a
count. This includes both original 4.5 contrast-floor tests, delayed initial
arrangement recovery with durable edits, the native near-complete goal edit,
both trip conflict reviews plus accepted unlink after relaunch, and exit from
empty replacement example setup with personal choice after relaunch.
The only fixture change since attempt 2 checks the upper saved Cash flow row
before the lower Hidden Week row; all assertions and bounds are unchanged.
Prefix: `.local-output/overview/validation-16-native.A6CPp1/focused-green-20261016T124926Z`.
The fresh repository gate started next. Full phone/iPad and complete current
semantic acceptance remain pending; this focused pass does not replace them.

## Past quotes, liability opening side and uncounted trip links

Review of PR 12 found three Application figures that went unavailable or understated on
ordinary data. `OverviewFigureSemanticsTests` was added first. Observed red with
`swift test --filter OverviewFigureSemanticsTests`: 4 tests, 7 issues.
`pastProviderQuoteIsFreshAtTheEndOfItsOwnDay` had no 31 August asset value and no month
change, because a provider quote with a 3-day limit was judged at 24 September.
`liabilityChangeIgnoresAccountsOpenedAfterItsBasis` had no change, because a checking
account opened after the card made the opening side unknown.
`liabilityChangeCountsOnlyCurrentLiabilityOwners` reported -100 instead of 0, because a card
repaid into an asset still entered the opening side. `tripNamesLinkedRecordsThatTheReportLeavesOut`
had no uncounted set for a later-dated and an excluded linked record. Control assertions
for current net worth and liability totals passed.

The query now carries an explicit time zone; a past cutoff judges quote age at the end of
its own day. The liability opening side sums only the current owners. The trip projection
names linked records that the report leaves out, and the card and detail state that they
are not counted. The test query helper now ends on the last day of the month. Observed
green with `swift test --filter "Overview|NativeGoal"`: 36 Swift Testing tests in 9
suites, 15 in 8 suites and 12 XCTest tests passed, including all 4 new tests. Strict
OpenSpec validation passed.

The same pass fixed a SwiftLint brace error in AddSheet from review commit 867b84d1; the
NativeAppView body-length error was resolved upstream in the meantime. Before rebasing onto
2adf2277, `./tools/build.sh` passed. `./tools/check.sh` passed specs,
workflow audits, secret scan, 2,894 tooling tests in 181 workers, project, skills, color,
privacy and lint checks, and the package run with warnings as errors: 2,725 Swift tests, 0
failures. The owner stopped it while the coverage export step waited about an hour for a
build-gate slot, so the coverage floor was not checked in this pass.


### Native16 interruption and preserved integration

Native16's repository check was interrupted with its command tree during the
interactive turn interruption. Its six-method native GREEN remains observed,
but the later check has no terminal result and is not a full gate pass. The
remaining gates were requeued through the real machine-wide build gate in a
detached Native17 runner. The owner explicitly requested continued waiting.
The earlier iPad destination no longer appeared in the current Simulator
inventory; the runner now uses a new task-owned iOS 26.5 iPad Pro 13-inch
Simulator, 7C1D4F45-0CB7-4418-B163-02CCA9FEAF50. A manual wide portrait launch
was observed; attempts to obtain a narrow window did not establish acceptance.

The published feature branch advanced to f0dcac91 and main to 7883a5fc during
the queue. Both were preserved in merge 627d0ea4 before remaining validation.
Independent money review found that f0dcac91's current-owner-only liability
comparison contradicts the displayed aggregate: EUR 600 owed followed by
EUR 500 owed and EUR 50 overpayment must show EUR -100, not EUR 0. This
supersedes the earlier section's acceptance of the current-owner-only
expectation. Public counterexamples and the corrected specification were
prepared first; production remains unchanged until observed behavioral RED.
Strict validation of the updated change passed. No hosted CI acceptance is
requested or used.


### Native17 aggregate liability RED to GREEN

The real machine-wide gate started Native17 at 2026-10-16 18:18:49 UTC after
continued waiting. On 627d0ea4 plus the reviewed test/spec changes, the command
`swift test --jobs 4 -Xswiftc -warnings-as-errors --filter OverviewFigureSemanticsTests`
compiled successfully in 50.46 seconds, then executed six methods. Four liability
methods failed with six expectation issues; the quote and trip controls passed.
The failures showed the lost EUR -100 reduction, missing all-overpaid comparison,
lost EUR -50 historical-overdraft reduction and Sep 1 rather than the first
complete Sep 10 balance basis. The exact-zero full-repayment parameter remained
a passing control. This is behavioral RED, not a compile failure.

Only then the runner applied the independently reviewed, hash-guarded candidate.
The identical command compiled in 5.68 seconds and passed all six methods,
including both full-repayment parameters, with no issues (0.021 seconds). The
comparison uses the first complete account/debt balance basis, sums all historical
liabilities from the cutoff's deduplicated capital capture, and leaves missing
required signs or conversions unavailable. Known positive positions contribute
zero owed; overpayments remain assets. Independent money review found no
remaining issue in this bounded calculation. Logs and the exact source diff are
in `.local-output/overview/validation-17-native.fLEYGx/`, named
`liability-red.log`, `liability-green-1.log` and `liability-applied.diff`.
The full repository gate started next and remains a separate acceptance result.


### Native17 repository and complete semantic GREEN

`./tools/check.sh` completed with exit 0 at 2026-10-16 18:34:45 UTC under
the held machine-wide gate. It passed all 112 spec items, 2959 tooling tests
in 185 workers (zero failed workers/import errors), generated-project checks,
format/lint/privacy/color/security checks and 2754 Swift Testing methods across
eight actual bundles. Production line coverage is 94.06% (39127/41600), above
the unchanged 94.02% floor. Normal compiled discovery contains Overview and
Integration tests; the optional real-model qualification is absent. The check
started on 627d0ea4 with the exact production/test diff subsequently committed
as 5aea9e77; no production/test source changed during the gate.

`./tools/analyze.sh` then completed with exit 0 at 19:24:54 UTC on 5aea9e77.
This was the full inventory, not a changed-file selection: fresh unsigned
iOS build-for-testing compiler evidence covers all 1446 first-party Swift
files; semantic analysis uses the real SDK for 1435 iOS and 11 host files.
All eight analysis groups report zero violations. The final line confirms
`Unsigned test build and Swift semantic analysis passed.` Logs are
`validation-17-native.fLEYGx/check-1.log`, `analysis-1.log` and
`.local-output/static-analysis.kBjUm5/`. Full installed-app phone/iPad
acceptance is separate and was still running when this result was recorded.


### Native17 first full phone attempt: one unsupported fixture assumption

On 5aea9e77, the full phone action reached 2746 SDK-reported cases: 2744 passed,
one actual test failed and one test was canceled; zero skips/expected failures.
The actual failure is
`NativeAppearanceTests/testSystemDriverRestoresAutomaticScheduleAfterDeviceRotation`:
line 16 requires an Automatic switch on the observed iOS 26.5 Developer page,
which only exposes Dark Appearance. The other three appearance methods passed.
The parent stopped only the verified owned xcodebuild after this known defect;
Xcode collected diagnostics and finalized the result at 20:02:32 UTC. The
canceled backup case is not a behavioral failure or a passing case. No full
phone, end-to-end or snapshot acceptance is credited from this attempt.
Bundle: `.local-output/tests-all-20261016T192456Z-37007.xcresult`.

The fixture now checks all state exposed by the actual native route. It retains
the entire Automatic schedule cycle on a route with that real control. On the
Developer route it requires the real named switch and verifies Light 0, Dark 1,
captured Dark, requested rotation, Light 0 and restored Dark 1, with no invented
schedule. A fresh read-only driver opens the route after the restoring helper
terminates Settings, before exact restoration readback. The outer original state
and portrait cleanup remain. No skip, longer wait, relaxed assertion, SDK
appearance write or product-mode override was added. The shared driver and
production app are unchanged. The revised specification passed strict validation
before the test change. Same full phone action retry is required for GREEN.

## Native17 complete phone result and external integration

On 2026-10-16 the genuine machine gate admitted Native17 at 18:18:49 UTC. The full source check passed: 2,959 tooling tests, 2,754 Swift Testing methods, and 94.06 percent production line coverage (39,127/41,600), above the unchanged 94.02 floor. Full fresh compiler and semantic analysis passed for all 1,446 files (1,435 iOS and 11 host), with zero violations. These checks cover the production composition committed as 5aea9e77; the corrected appearance fixture is separate.

The second `VEYRANDI_SIMULATOR_ID=2A44BB0B-3B25-4BE9-B4EE-4320EFAAE4E7 VEYRANDI_DERIVED_DATA=$PWD/.local-output/overview/AcceptanceDerivedData ./tools/test-ios.sh all` ran on 60315fb0 from 20:03:36 to 23:25:44 UTC. Actual SDK summary: 2,934 methods, 2,907 passed, 27 failed, zero skips and expected failures. All 15 NativeOverview/NativeOverviewRecovery methods and all four NativeAppearance methods passed; both original financial-caption contrast methods passed. The full action is RED. This does not replace its 27 failure outcomes with the passing subset.

The exact bundle is `.local-output/tests-all-20261016T200338Z-48963.xcresult`. Summary, full SDK tree and all 27 failed-method exports are retained under `.local-output/overview/validation-17-native.fLEYGx/phone-2-*`.

Confirmed follow-up boundaries:

- The default zero Daily average is a bare money accessibility element. Actual issue screenshot DC21C109 and full screenshot 8AFEF709 identify that value. Group only its existing localized role and unchanged value; keep selected-day identity.
- Accounts are lazy below the chart and tiles. NativeLock, ShellOrientation and the two ShellToolbar accepted-content assertions must reveal the actual row before preserving their original exact privacy, identity and amount checks.
- Overview More intentionally has two working commands. The fixture must require privacy first and customization second, with one privacy command on other roots.
- Both notification exports show the visible named Settings form at (0,62,402,812), while the collection-container hittability lookup returns no viewport. Use the named form geometry; preserve target hittability, complete frame, original tap point, limits and exact system results.
- Three entry fixtures stop before Save at a keyboard-readiness failure: the enabled/hittable button ends at y584 and the keyboard begins at y583. The Transactions correction retains focused 20.00 and never reaches Saved. Use the existing native Done workflow, require keyboard absence, and retain readiness plus one Save. This fixture correction does not prove that the underlying keyboard overlap is repaired.
- Backup's late native snapshot still contains foreground File View after Original is tapped. Its restore field is covered, not offscreen. The speculative viewport candidate was rejected; importer selection remains unresolved.
- Opening exports retain correct review facts but do not prove whether Save ran. Keep the production footer candidate unapplied until an exact native diagnostic distinguishes offscreen known failure from a missed command.

Main's audit commit 8af94995 already records Budget contrast and space-menu activation as unresolved. The other rotation, Settings/Data, chooser and sheet-audit failures remain explicit current limits; they are not all claimed to be pre-existing. No audit issue was filtered, threshold reduced or failed method skipped. A blind third complete phone action is not useful while these unchanged red boundaries remain.

Metadata-only GitHub inspection found PR12 already merged externally at 18:51:34 UTC as c36c8ee0, with feature head 5aea9e77. This session did not merge it. The later 60315fb0 appearance correction and reviewed acceptance fixes continue on `fix/overview-native-acceptance`, preserving current Main. Hosted CI is excluded by the owner's instruction.

## Native18 opening-feedback behavioral red

A separate genuine gated run on the same dedicated phone observed the original retained-opening method after one ready Save. Before any scrolling, the exact failure was not visible. Bounded traversal of the original Form then exposed the real Changes were not saved message and Review again action; that known-failure assertion passed. The sole SDK failure was the requirement that the outcome was initially visible. Xcode exited 65 at 23:34:59 UTC; one method failed, no skip or expected failure. This proves offscreen known failure rather than a missing command.

Artifacts: `.local-output/overview/validation-18-native.fVpTWS/opening-diagnostic.xcresult`, exact SDK summary/tree and exported attachments. Parent inspected actual before B0968469 and after 90D2A952 PNGs. The after AX F6AF11BA places error at y596, recovery at y648 and Save at y766. Only after this red and prior strict spec validation is the same message/recovery moved next to the pinned action. The final regression retains immediate visibility plus original/corrected exact values and durable one-review recovery; an added AX5 case checks actual full action frames. GREEN remains pending.


The first Native18 three-method opening run on 00e3f9e3 passed the original happy correction (158.107s) and the retained-failure/relaunch method (188.061s). Immediate normal-size feedback, exact amounts and durable recovery are GREEN. The new AX5 case failed before opening the editor: its Capital tab was selected, the large cash row occupied y314–583, balance date ended at700, and Personal debts extended below845. The lazy holding row was not yet created. Final AX38D7E86D confirms the viewport. Add the existing bounded native reach before the unchanged holding wait/count/tap; do not change footer, text size, financial values or visibility oracles. The same three methods must run again after that actual fixture fix; AX5 feedback remains unqualified until it reaches the editor.


The paired `images/opening-failure-before.png` and `images/opening-failure-after.png` retain the actual normal-size native capture before the fix and the immediate known-failure capture from the passing retained-review method on00e3f9e3. The after capture shows the unchanged failure and Review again directly above Save. These are synthetic data and observed normal-size evidence; they do not claim AX5 qualification.


The second opening run on41bb82bb again passed both original normal-size methods. AX5 now reached the editor, but its quantity tap synthesized at(201,838.5) activated the pinned Review instead of the field. The final AX contains a prepared retained review and no quantity field; no scripted Review had run. The sole failure is the unchanged keyboard-presence assertion. Preserve that red and the incomplete recording attachment as incomplete evidence. Replace only the field preparation with at most four measured Form drags that require the complete TextField below the actual navigation bar and above the pinned Review before one standard field tap. Keep keyboard, Select All, exact12/0.0001 inputs and immediate-result geometry assertions unchanged. Production fields are already vertical and are not changed.


The next AX5 run on3d76d981 reached the correctly focused quantity field and passed keyboard presence. Its native edit menu displayed Select plus a real Forward button; Select All was on the next menu page. Parent inspected actual94-second pixels and final A9C5B9F0 AX: value10, focused field(32,245.7,338,65), Forward(205,329.7,76.3,76.3). Both original normal methods again passed. The fixture now taps that real Forward once only when Select is visible and Select All is absent, then preserves the original Select All wait/tap and exact inputs. No keyboard shortcut, deletion shortcut, command retry, text-size change or production edit applies. The recorded native runtime frame warning remains a separate unresolved warning.


Native18 ended RED at 2026-10-17 00:17:34 UTC. Both normal opening methods passed again. The AX5 Forward tap succeeded, but the expanded native menu exposes Select All as a Button, not a MenuItem. Final AX DC7EB808 and independently viewed actual98-second pixels show the complete Select and Select All buttons; the field remains focused with10. The fixture now selects that observed Button only after the real Forward expansion. The ordinary MenuItem route, one native selection, exact inputs and all outcome assertions remain. This is a selector correction based on the actual artifact, with GREEN still required.


## Native19 current source and opening acceptance

The genuine gate admitted 1c9b49b3 at 00:24:50 UTC. All three installed opening methods passed: immediate AX5 failure visibility (135.425 s), exact happy correction/relaunch (158.880 s), and retained original/corrected recovery (209.023 s). No failures, skips or expected failures. Parent and independent reviewer inspected AB3AFE85 PNG and 3067D5F1 hierarchy: failure at y398–523.3, recovery at 535.3–610.6, Save at 622.7–824, all below navigation in the 402x874 window. Original full-frame, action-size, hittability, exact-cost and persistence assertions passed. Three runtime frame warnings remain separate.

`./tools/check.sh` passed 2,959 tooling tests in 185 workers and 2,754 Swift methods in 8 bundles. Production coverage was 94.06 percent (39127/41600), above the unchanged 94.02 floor. `./tools/analyze.sh --changed-since 5aea9e77` passed fresh compiler evidence for all 1,446 files and 13 changed iOS semantic inputs with zero violations. Native17 remains the full 1,446-file semantic baseline. Required `./tools/build.sh` passed. Artifacts: `.local-output/overview/overview-ipad-followup.LyvZeB/`.

The subsequent two-method iPad AX5 action was RED at 00:54:44 UTC: 0 passed / 2 failed, no skips. Actual before PNGs 5147159F (RU) and 8496E772 (EN Flow) show a floating sidebar and dimmed Overview. The first content tap dismissed that overlay; final AX retains collapsed banner/selected Over time. Two independent inspections confirmed this fixture precondition. Explicit sidebar dismissal and disappearance precede the unchanged single content action, including after relaunch. Demo exit, hidden amounts, full frames, selected mode and durable relaunch oracles remain. Native20 supplies the later GREEN.

The unedited Native19 AX5 failure PNG is retained as `images/opening-failure-after-ax5.png`. Parent and independent UI reviewer inspected it. It qualifies the installed iPhone AX5 recovery boundary; it does not claim spoken VoiceOver or iPad recovery acceptance.

## Native20 composed acceptance and one remaining iPad fixture precondition

On f3d97c8a, the two exact iPad Overview AX5 methods passed with zero skips or expected failures. Parent and independent reviewer inspected the expanded Russian demo exit and hidden hero; the complete exit is visible and shown sums are masked. Flow selection and persistence passed the original native assertions; no separate post-Flow iPad render is credited.

Current `./tools/check.sh` passed 2,959 tooling tests and 2,754 Swift methods with 94.06 percent production coverage, unchanged 94.02 floor. `./tools/analyze.sh --changed-since 1c9b49b3` passed fresh compiler evidence for all 1,446 files and the one new changed-file semantic check. The earlier Native19 13-file analysis and unsigned app build cover the unchanged production composition.

The exact 19-method affected-phone action finished at 01:35:15 UTC: 18 passed, one failed, zero skips/expected failures. Both contrast methods, hidden populated accounts/transactions, three Overview methods, all four entry/correction methods, four accessibility audits, both privacy menus and both localized accepted-root checks passed. The only failure is the unchanged supported-pose capture oracle: after Landscape Left is set, the actual screen remains .up, 402x874 points. Its cause is unproved; no Simulator or plist cause is asserted. Six runtime warnings remain separate.

Fresh separate EN and RU iPhone17Pro/iOS26.5 devices passed their original notification first-grant methods at 01:41:25 and 01:47:07 UTC. Each exact SDK summary/tree contains one pass, zero failures/skips/expected failures/runtime warnings. Actual Allow, authorized state, pending readback, explicit Recheck, relaunch and disable completed. Independent review inspected original prompt and healthy pending PNGs (EN 64F30E6C/AE0DCFED and RU AF765F58/8A51C340). Pending 8:00 PM / 20:00 and UTC are visible. System alerts are English; this is not Russian system-language, notification delivery or spoken VoiceOver evidence.

The complete standard `./tools/test-ios.sh ipad` action finalized at 02:14:22 UTC: 10 methods, 8 passed, 2 failed, zero skips/expected failures. All seven Add-ink, empty-state and adaptive-root methods passed, including real iPad rotation and largest Russian chrome/sheets; the English raster chooser also passed. The two failures are the Orientation account traversal and Russian Manual OCR reading an extra bullet. Ten existing view-update runtime warnings remain recorded. The full action remains RED.

Parent and independent reviewer inspected actual Orientation failure CB55ACFD PNG and C167A60C hierarchy: the floating native sidebar is open, the root is dimmed, and all 16 coarse scroll attempts leave the lazy account absent. Move the already-qualified exact sidebar precondition to shared XCTestCase support and call it before Orientation's account reveal. Preserve the original pose metadata, window, account count/name and cleanup assertions. No global scroll/timing, OCR filtering or production change is added. Three affected installed iPad methods and current source/compiler checks must pass before this correction earns acceptance. Artifacts are `.local-output/overview/validation-20-native.wkCUyP/`.


## Native21 final fixture GREEN and Native22 compiler result

Native21 admitted a84f7d5543b86f00ad5404116f803489dccddbd3 at 02:19:42 UTC. The exact three-method installed iPad action passed at 02:22:36: Russian AX5 demo/hidden values, AX5 mode/persistence, and Orientation's four supported device poses with full account identity/count and canonical portrait cleanup. SDK summary/tree: 3 passed, 0 failed/skipped/expected failures. Three existing view-update warnings remain separate. Parent inspected actual landscape-before-cleanup 92C6ED40 and portrait/account ACA7995F PNGs. Artifacts: `.local-output/overview/native21-overview-ipad.psfu65/`.

The later `./tools/check.sh` is RED. All 2,959 tooling tests, skill integrity for all 44 skills, formatting and seven Swift bundles passed. The Card bundle's two render methods reported 11 issues: Vision threw `.e5rtError("e5rt_execution_stream_operation_create_precompiled_compute_operation_with_options call failed", 13)`. This is an actual SDK execution error, not a mismatched amount or accepted image comparison. Its cause is not established; no source workaround, disabled assertion or OCR character filter was added. The last complete successful source/coverage gate remains Native20, with 2,754 Swift methods and 94.06 percent coverage.

Native22 ran a separate genuine gate. `./tools/analyze.sh --changed-since f3d97c8a` passed at 02:47:30 UTC: fresh compiler evidence covers all 1,446 files; all 3 final changed semantic inputs have zero violations. Its guard confirms zero bytes of production/App/package-test/manifest delta from the successful Native20 composition. A single unmodified `swift test --jobs 4 --experimental-maximum-parallelization-width 4 --enable-code-coverage -Xswiftc -Xllvm -Xswiftc -instrprof-atomic-counter-update-all -Xswiftc -warnings-as-errors --filter VeyrandiCardTests` diagnostic then reproduced the same SDK error: 68 methods, two render methods failed with 11 issues; exit 1 at 02:48:48. It does not clear the original check failure. Logs: `.local-output/overview/validation-21-native.AmJqjg/current-check.log` and `.local-output/overview/validation-22-native.ItAp8E/`.

The component crosswalk now names the real demo, section, source-route, trip and work owners. Detail and exact-list rows each point to their own declaration. Its existing declaration test passes. Only the real reference-file hash and containing skill-tree hash changed in the lock; local provenance is unchanged. All44 skills pass integrity validation. Final delivery after a84f7d55 changes only this reference/lock and acceptance documentation.

### Remaining acceptance limits

Task 4.1 stays open. Native17's full phone result remains 2,907 passed/27 failed. Native20's affected phone action is 18/19; the remaining Landscape Left capture stays portrait, with unproved cause. The full iPad result remains 8/10; Native21 independently qualifies the corrected Orientation fixture, while Russian Manual OCR still reads a keyboard glyph as a leading bullet. Parent/independent review of the original full chooser and crop confirms that the complete word is visible. The original phrase oracle remains. Other Native17 failures, including Budget contrast, space-menu activation, backup importer and Settings/sheet cases, have not all been requalified. Runtime warnings and unobserved narrow-window/VoiceOver/motion boundaries remain as recorded above. Hosted CI is excluded by the owner.

Exact remaining checks, after their observed failure boundaries are resolved:

- Repository gate: `BUILD_GATE_TIMEOUT=0 build-gate -- mise exec -- ./tools/check.sh`.
- Full dedicated phone: `VEYRANDI_SIMULATOR_ID=2A44BB0B-3B25-4BE9-B4EE-4320EFAAE4E7 BUILD_GATE_TIMEOUT=0 build-gate -- mise exec -- ./tools/test-ios.sh all`.
- Standard dedicated iPad: `VEYRANDI_SIMULATOR_ID=7C1D4F45-0CB7-4418-B163-02CCA9FEAF50 BUILD_GATE_TIMEOUT=0 build-gate -- mise exec -- ./tools/test-ios.sh ipad`.

PR12 was merged externally as c36c8ee0. This session did not merge it. Follow-up PR13 remains draft and contains the reviewed fixes, original native recovery images, current crosswalk, and explicit local results. Full acceptance is not claimed.
