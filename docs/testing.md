# Testing procedure

Veyrandi has four test layers. Select local checks for the changed
boundary and risk. Focused validation can complete a bounded change; broad app
changes, release validation, and normal CI use the complete gate.
Use [the development workflow](development-workflow.md) for OpenSpec scenarios,
TDD, and observed evidence. See [framework research](testing-research.md) for
the source-based selection.

## Layers and coverage

| Lane | Target | Current boundary |
| --- | --- | --- |
| `unit` | Core, Typography, Card, Motion, Application, and Integrations test targets | Shared rules, application behavior, integration contracts, fonts and glyphs, and summary card content through Swift Testing |
| `ui` | `VeyrandiUITests` | Installed app's home screen and visible state |
| `e2e` | `VeyrandiE2ETests` | Launch, background, foreground, termination, and relaunch |
| `snapshot` | `VeyrandiSnapshotTests` | Five HomeView, thirteen Difference card, and eleven processing indicator image comparisons |
| `all` | All nine targets | Complete four-layer Simulator gate; the default |

## Select local checks

| Change | Local acceptance |
| --- | --- |
| Simple wording or links | Review the edited text and links; `git diff --check` |
| Agent guidance, skills, workflow contracts, tooling, or configuration | `./tools/check.sh`; strict spec validation when a contract changes |
| Isolated shared behavior | Relevant regression tests and `./tools/check.sh` |
| One screen's appearance | `./tools/check.sh`, unsigned app build, and inspection of the changed screen; compare affected existing snapshots |
| One app interaction | Repository check, app build, and the relevant UI or e2e lane |
| Shared navigation, persistence, privacy, app graph, or release validation | Repository check, app build, full Simulator gate, and relevant manual checks |

Add `./tools/analyze.sh` for compiler, concurrency, API, module, or build graph
changes. Its fresh test build also supplies compilation evidence; no extra
`build.sh` run is needed when analysis has already built the affected targets.
Reuse a passed check unless new edits or unresolved results require another run.
New snapshot baselines are useful for stable screens with regression risk; they
are not mandatory for every visual edit. Keep existing assertions and normal CI.

For layout changes, inspect the affected screen at normal and one larger text
size. Select other accessibility checks from
[ios-accessibility](../.agents/skills/ios-accessibility/SKILL.md) when relevant.
Small edits do not require all combinations of devices, languages, themes,
palettes, and assistive settings. Expand coverage when a defect or broad change
justifies it. Keep privacy and financial failure checks at the affected boundary.

UI tests check screen contracts. E2e tests check the real application shell
across lifecycle transitions, with bounded state waits and a home assertion
after each foreground transition. Neither layer covers a future financial
journey, data persistence, banking connection, or AI provider yet.

Screenshot tests render the real shared HomeView in a SwiftUI hosting controller.
They check appearance independently of app process tests. The tablet sizes are
render configurations on the fixed phone Simulator, not installed iPad app
interaction. Mac and Watch runtime acceptance remain future work.

## Run tests

Install the versions in `.mise.toml`, use the selected Xcode, and inspect the
Simulator inventory. Set the exact UDID of a dedicated iPhone 17 with iOS
27.0, build `24A434`. The registered local iOS 26.5 profile is also available.
Keep personal and unrelated Simulators out of this lane.

```sh
xcrun simctl list devices available
xcrun simctl list runtimes
export VEYRANDI_SIMULATOR_ID='<dedicated-simulator-udid>'
./tools/check.sh
./tools/build.sh
./tools/test-ios.sh
```

`./tools/check.sh` runs the package tests with code coverage and compares the line
coverage of the files under `Sources/` with the floor in `config/coverage-floor.json`.
The report merges the profiles of every test bundle. The check fails when a module
directory under `Sources/` has no file in the report. Raise the floor in the same
change when new tests raise the coverage. Never lower it to make a change pass; add
the missing tests instead. A fix to the measurement scope, such as a module that the
report did not measure, records the new measured value with per-module evidence.

`test-ios.sh` accepts one optional argument: `all`, `unit`, `ui`, `e2e`, or
`snapshot`. With no argument it runs `all`. Unknown lanes fail before a build
or device action. A focused pass proves its tested boundary; full app acceptance
and normal CI still require the complete gate.

```sh
./tools/test-ios.sh unit
./tools/test-ios.sh ui
./tools/test-ios.sh e2e
./tools/test-ios.sh snapshot
./tools/test-ios.sh all
```

`swift test` is the fast host lane for shared unit behavior. It does not prove
iOS app execution. Simulator commands build with code signing disabled; no
paid Apple Developer membership is needed.

Use separate synthetic state for each test. Use Swift Testing assertions for
unit tests and XCTest assertions for app and screenshot tests. Keep test APIs
out of production sources. Use accessibility identifiers and bounded condition
waits for UI actions; do not use fixed sleeps to hide a timing problem.

Keychain round trips run only in `swift test` on macOS. Each round-trip test
creates a temporary file Keychain with a random password and deletes it. The
internal macOS `FXKeychainCredentials` initializer that takes this Keychain is
the one test seam in production sources: without it, a test cannot route the
store away from the Keychain of the host user. The tests then
pass without a usable login Keychain, as on the CI runner, and never write to
the Keychain of the host user. The unsigned Simulator test host has no Keychain
entitlement, so only the credential tests that do not call the Keychain run there.

## Screenshot profiles

SnapshotTesting 1.19.6 is an exact, test-only dependency. Images use exact pixel
comparison. Each baseline profile binds all of these values:

| Profile component | Local iOS 26.5 runtime | Local and hosted current runtime |
| --- | --- | --- |
| Profile name | `xcode27-ios26.5` | `xcode27-ios27` |
| Xcode build | `27A266a` | `27A266a` |
| iOS Simulator SDK | `27.0` | `27.0` |
| Simulator runtime | iOS `26.5` / `23F77` | iOS `27.0` / `24A434` |
| Device type | iPhone 17 Pro | iPhone 17 |
| Host architecture | ARM64 | ARM64 |

Both profiles use Xcode 27. Earlier toolchain profiles are retired. The graph
retains locked CustomDump 1.7.0 and XCTestDynamicOverlay 1.11.0. These test helper
packages and InlineSnapshotTesting are not linked into the app or image test target.

Use `SnapshotTests/Baselines/<profile>/` for each profile. An unsupported toolchain,
SDK, runtime build, device type, or architecture fails before comparison.
Do not choose a newer runtime or another device as a fallback.

Five render contracts cover phone light, phone dark, phone at the largest
accessibility text category (`.accessibility5`), tablet portrait, and tablet
landscape. Phone renders use the iPhone 13 Pro view configuration at 3x; tablet
renders use the iPad Pro 11-inch view configuration at 2x. These dimensions do
not change the required host Simulator for the selected profile. Each render fixes view
dimensions, theme, and content size category. Locale is `en_US_POSIX`;
time zone is UTC. These images establish the shell's visual references, not
acceptance of future screens.
An additional rendered-image test uses Apple Vision to check that the full
empty-state title remains readable at the maximum text size.

Thirteen Difference card contracts render the card, the summary sentence, and the
hero figure at their content size with synthetic data, at 3x on the profile device,
in `en_GB` or `ru_RU`, UTC, and the large or AX3 text size: Values (English and
Russian), the long category name at 335 and 400 pt, AX3, Estimate, Incomplete,
Error, hidden mode, the page card in the dark appearance, Uncategorized, an
account chip in a sentence, and a wide hero at AX3.

Normal test runs use recording mode `.never`. The runner checks for all reference
files before invoking Xcode. A missing reference or changed
image must fail without accepting a baseline. UI screenshot attachments help
diagnose failures; attachments alone are not image comparison.

## Record and review candidates

Recording is an explicit maintenance action. Run it only when establishing a
new profile or accepting an intended, reviewed visual change:

```sh
./tools/record-snapshots.sh
```

The command generates candidates for its exact profile. Recording can report
assertion failures while producing images; it is not a regression pass.
The recording command disables verbose system diagnosis for these intentional
failures. It retains the result bundle, assertion inventory, logs, and images.
Normal comparison runs retain the default failure diagnostics.
Do not use recording to fix an unexplained mismatch.

For the hosted profile, run the `Apple CI` workflow manually with
`record_snapshots` enabled. It
generates candidates and artifacts; it does not commit, approve, or publish
references. A normal pull request or push runs comparison mode.

1. Inspect every candidate image. Check text, clipping,
   spacing, light/dark appearance, large text, and both tablet dimensions.
2. Compare intentional changes with the specification and existing references.
3. Accept only the reviewed profile images through the normal Git workflow.
4. Run `./tools/test-ios.sh snapshot` in comparison mode for that profile.
5. Run the relevant local checks. Use the complete gate for full app validation.

Keep baseline changes separate from unexplained rendering drift. A toolchain
update needs its own profile review. Do not overwrite another profile's images
to make the current environment pass.

## Results and handoff

Local commands save logs, `.xcresult` bundles, and snapshot diagnostics under
`.local-output/`. CI retains result and diagnostic artifacts for seven days.
Inspect failed output before rerunning; do not replace failures with skipped
tests or approved recording output.

Report the command, result, and material coverage limits briefly. Add the
destination or rendering profile when it affects the result. Behavior and workflow
contract changes keep this report in `evidence.md`; simple documentation edits
can use the handoff. Report candidate generation,
baseline inspection, comparison, and hosted execution as separate observations.
Report remote CI success only after inspecting that run at the intended commit.

Add financial feature tests from authorized scenarios as those features arrive.
Use public rule boundaries, numeric edge cases, storage failures, and synthetic
data. Until the first confirmed App Store publication, use fresh stores rather
than migrations or compatibility tests for earlier unreleased schemas.

## Calculation foundation coverage

Core tests exercise exact fractions, signed quantization, unit mismatches, outward
interval bounds, error-bearing root evaluations and bounded solver failures. Unified
execution tests cover common read identities, selected dates, dependency coverage,
typed arithmetic, strict and partial missing data, immutable snapshots and stale
query membership. Context tests resolve snapshots produced by actual execution.
These are synthetic fixtures at public Core boundaries. They do not prove database
isolation, cloud authorization or feature-specific report behavior. See the
[numerical contract](numerical-contracts.md), [calculation foundation](calculation-foundation.md)
and [analytic contract](numerical-analytics.md).

## Financial engine coverage

Core tests exercise atomic value commands, correction and replay, transfer recovery,
opening anchors, alternate-date activity, recurrence expansion and local clocks,
obligation coverage, forecast replacement and funding backing. Cross-engine tests
check ledger-derived balances, linked lifecycle review and common-read freshness.
These tests use immutable synthetic values. They do not prove durable transaction
rollback, saved-store restart or live financial screen interaction. See the
[financial engines](financial-engines.md) and their OpenSpec evidence.

The complete-financial-calculations evidence maps worked vectors and failure
boundaries to planning, capital, analytics, reports and life tools. Record
calculation tests check full read freshness, retained inputs, exact values,
missing coverage, native actual caps, lifecycle and explicit quantization.
Executed snapshot tests cover the exact projection boundary. They do not claim
that the generic executor replays all internal record-kernel operations.

## Processing indicator coverage

`VeyrandiMotionTests` checks deterministic frame output and playback through the
renderer and lifecycle model boundaries. The app UI tests open the DEBUG gallery
with `-show-thinking-orbs` and check status replacement and cancellation.
`ThinkingOrbLifecycleTests` compares screenshots of a gallery row: an active orb
draws new frames, a paused orb keeps its frame through the background, and motion
resumes after play, foreground, and scrolling back. A pixel counts as changed only
above 16 levels, which excludes rasterization noise. Normal launch retains Home.
`ThinkingOrbReduceMotionTests` changes the real Simulator setting through Settings,
checks a fixed representative frame and usable Cancel, then checks resumed motion.
It reads and restores the original setting through native XCUIAutomation controls.
`./tools/verify-release.sh` builds the unsigned Release app and fails if it contains
the gallery type or its launch argument; CI runs it for each change.

Orb snapshots show all nine patterns at both sizes in light and dark appearance,
and in light appearance with Increase Contrast. Four additional sequence sheets
cover light and dark appearance with normal and increased contrast. Each sheet
uses the production `OrbDrawing` renderer at the native 20 and 64 pt sizes. It
samples six fixed elapsed times for each pattern. Solving samples show turns,
reverse moves, and the solved rest. Shaping samples show each shape hold and each
morph. The labels show the elapsed time for each size because the size profiles
use different timing. These comparisons check rendering across selected phases;
they do not establish continuous motion or frame delivery.
Status snapshots cover English and Russian at accessibility text size. They use
`isActive: false` to select the same initial frame without a test-only clock
in the production view. Motion itself needs live Simulator inspection; still
images do not establish pause/resume, VoiceOver speech, or device energy use.
