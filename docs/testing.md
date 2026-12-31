# Testing procedure

Veyrandi has four test layers. Select local checks for the changed
boundary and risk. Focused validation can complete a bounded change, including
its merge; release validation uses the full Simulator gate.
The local full Simulator gate is `./tools/test-ios.sh --full all` on a
dedicated supported Simulator: all thirteen test targets with snapshot comparison.
The nightly and manual CI runs compile the same complete target inventory and run the
complete unit and snapshot lanes. The XCUITest lanes (the eight class-atomic UI
batches, e2e and the seventeen-case iPad lane) run only on the owner's Mac, because a
3-core hosted runner is about four times slower there and loses cases on waits. The hosted final gate requires the exact passed leaves of
each hosted lane; a local final verification still requires all twelve lanes and the
exact UI union. See
[CI execution and cache rules](ci.md#compiled-plan-and-receipts).
It does not include `./tools/check.sh`, `./tools/build.sh`, or
`./tools/analyze.sh`; the selection table below lists those separately.
Use [the development workflow](development-workflow.md) for spec scenarios,
implementation, and observed evidence. See [framework research](testing-research.md)
for the source-based selection.

## Test value

Before adding or extending a test, name the concrete behavior or regression and
check whether existing coverage already protects it. Reuse adequate coverage;
otherwise prefer extending the relevant test. A changed file, function, or branch
alone does not justify another test. This rule also applies to temporary
assertions and smoke scripts, including tests suggested by skills.

Use test-first work when it helps expose an uncovered behavior or regression,
or when requested. For a bug, reproduce the failure when practical before the
fix. It is not a prerequisite for every edit. Refactors, documentation, and
trivial wiring can use adequate existing coverage and selected checks without
new tests, temporary assertions, or an artificial red/green cycle.

- Check application or public tool results against literal contract values or an
  independent worked example. Do not derive the expected answer with the same
  production function, algorithm, or mapping that produces the actual answer.
- Use test doubles at necessary external or failure boundaries. Exercise the real
  application/service behavior; a stub returning its configured result is not
  evidence for that behavior. Retain separate integration evidence where needed.
- Prefer observable results over exact source spelling, helper names, call order,
  or file layout. Keep source checks when the structure is itself an explicit
  architecture or security contract, not an incidental implementation choice.
- Keep fixtures and scaffolding proportional. Do not add production abstractions
  solely to test trivial wiring. Before removing a test or assertion, identify
  retained coverage for its useful behavior, including failure and boundary cases.

## Time, calendar, time zone, and locale

A package test does not wait for real time. To make two calls overlap, the test
holds one call in a gate of its test double. It starts the other call with
`Task.immediate` from a helper whose parameter is `isolated` to the actor under
test. The call runs on the actor up to its first suspension before the helper
returns. A gate waits on an `AsyncStream`, which ends when the task is
cancelled. The test has a `.timeLimit`, so a gate signal that does not come
fails the test. A wait on a task value or on a continuation in product code does
not end on cancellation. The `time-in-test` lint of `deslop-please` finds a
sleep or a read of the real clock in a test. A product timeout in Integrations
takes an `IntegrationDeadline`, and a test passes an `IntegrationDeadlineFixture`
that expires only when the test calls `expire()`. A real timer, such as a
`URLSession` timeout, cannot time out a test on a busy machine.

A test fixes each calendar, time zone, and locale that its expected value
depends on: `Calendar(identifier: .gregorian)` with a set `timeZone`, a
`TimeZone` from an identifier, and a `Locale` from an identifier. A
`FinancialDate` is Gregorian, so a test builds it with a Gregorian calendar,
never with `Calendar.current`. A test reads a current setting only when it
checks that the product reads the same setting. To find a test that depends on
the machine, run the package tests in other settings and compare the failures
with a normal run:

```bash
TZ=Pacific/Kiritimati swift test
TZ=America/Los_Angeles swift test
```

For the region, run a test bundle through
`swiftpm-testing-helper` with `-AppleLocale th_TH` or `-AppleLocale ar_SA`; these
regions use the Buddhist and the Islamic calendar.

## Simulator signing

Installed-app test lanes use local ad hoc signing (`CODE_SIGN_IDENTITY=-`) and
clear `DEVELOPMENT_TEAM`. The Simulator host needs its application identifier
for device-only Keychain storage. This does not require an Apple account,
certificate or provisioning profile. The unsigned build remains a compilation
check; it cannot verify Keychain access or retained encrypted delivery.

## Layers and coverage

| Lane | Target | Current boundary |
| --- | --- | --- |
| `unit` | Core, Typography, Card, Shell, Motion, Application, Integrations, Persistence, App, and Widget test targets | Shared rules, application behavior, integration contracts, fonts and glyphs, summary card content, processing indicator frames, the shell model and catalog, the system surface publisher in the app (`VeyrandiAppTests`, hosted by the app), and the rendered widget views (`VeyrandiWidgetTests`, which compiles the widget sources) through Swift Testing |
| `ui` | `VeyrandiUITests` without the `large-text` cases | Installed native setup and journey fixtures, accepted shell destinations, toolbar and menus, Manual chooser and Settings, Search and analysis context, Hide amounts, Russian strings and semantic accessibility audits; the processing indicator gallery behind `-show-thinking-orbs` |
| `large-text` | Selected `VeyrandiUITests` cases | Each UI test whose own body launches the largest text size (`ShellLaunch.largestText`, `largestText: true`, or `largest: true`). The owner decision of 2026-11-28 gives these tests a lower priority: run this lane on the owner's request or for release validation, and run a single test of it by name when a change affects it |
| `ipad` | Selected `VeyrandiUITests` cases | Seventeen installed-app cases on a dedicated iPad: three adaptive scenarios, four workspace scenarios (record panes, Trash in the pane, readable columns, Overview block columns), four native Add ink checks, four complete rendered-text checks for the Manual chooser and current empty-result/budget phrases at the largest text size, one canonical Portrait-cleanup check after all four supported iPad poses, and one check that opens the country list from the life-time form |
| `e2e` | `VeyrandiE2ETests` | Real first-account setup, background/resume, process relaunch with the saved account, scene-local privacy state, and actual app-switcher images |
| `snapshot` | `VeyrandiSnapshotTests` | Eight fixed hosted shell renders (the root title and the privacy cover), the Vision title check and two reading-order tests, and image comparisons of the Difference card (19), the processing indicator (11), the spectrum (14), the goal mark (11), the hem (6), the day line (5), the budget reserve (5), and the record origin row (5); these do not render the installed account or transaction roots |
| `all` | All thirteen targets | The full Simulator gate across the four layers; it needs `--full` |

## Select local checks

Finish related edits for a behavior slice before validation. Choose checks from
its affected behavior and inputs, not from the number of edited files.

| Change | Local acceptance |
| --- | --- |
| Wording, instructions, or links | Review text/links and `git diff --check`; `python3 tools/check-specs.py` for changed workflow contracts |
| Skills, agent hooks, or tooling | Affected command regression tests and the relevant validators, such as skill integrity, `tools/check-specs.py`, plist lint, or workflow syntax/security checks |
| Isolated shared Swift behavior or tests | Relevant package regression tests and lint/format for affected Swift files; compile the actual platform when its APIs or conditional code require it |
| A business rule, command outcome, or capture result | Reproduce it with `swift run veyrandi` in a local book ([veyrandi-cli](../.agents/skills/veyrandi-cli/SKILL.md)), then keep the behavior with a package test; the CLI run is evidence for the report, not the regression check |
| One screen or app interaction | Affected UI, e2e, or snapshot checks and observed flow/layout; the test action includes its build |
| Broad impact across navigation, persistence, privacy, or graph; release validation | Full repository check, full Simulator gate, and relevant manual/build checks |

Use the full repository check when coverage scope, dependencies, toolchain,
build configuration, quality budgets, or broad impact require it. The full native
gate runs nightly in CI; a merge does not wait for it or for any CI run. For merge
acceptance, run only the checks this table selects for the changed behavior, and
run native tests by name: `tools/test-ios.sh ui VeyrandiUITests/Class[/method] ...`
(also `unit`, `e2e`, `snapshot`). Do not build a custom full-suite gate before a
merge. A pull request compiles only `VeyrandiCore`, so build the affected app with
`./tools/build.sh` or the Mac scheme before a merge of any other Swift change
([CI decision 6](ci.md#merge-gate)). Fix what the `main` and nightly runs report. A control-flow or diagnostic change to a tool can use its
command-boundary regression tests without compiling unrelated application code.
Select semantic analysis when changed semantic rules, concurrency/lifetime
behavior, compiler diagnostics, or module/build graph changes need compiler-log
evidence; see [code quality](code-quality.md#semantic-analysis). For a change that
removes, moves or renames Swift code or changes an import, run
`./tools/analyze.sh --changed-since origin/main` before the push: no pull request
check finds an unused import ([CI decision 7](ci.md#merge-gate)). It takes about
9 minutes on the owner's Mac.

Reuse a successful check while its relevant source, tests, configuration,
dependencies, toolchain, and environment remain unchanged. An unrelated document
edit does not invalidate a Swift result. After a failure, inspect its diagnostic,
fix the relevant cause, and rerun that check; expand only for changed impact,
new evidence, or a required gate. Stop when the selected acceptance is satisfied.
No result ledger or automatic cache is needed.

`test-ios.sh` uses `xcodebuild test`, which builds its products. Analysis also
supplies compilation evidence. Run `build.sh` only for a compilation-only or
manual-inspection need not already met by the selected action. Reuse ordinary
build products; do not clean DerivedData or SwiftPM scratch data routinely.
Clean only for an observed stale-artifact problem or a gate that requires fresh
compiler logs. Do not erase unrelated data.

Start UI checks with the affected screen and a representative configuration.
Add devices, orientations, languages, appearance, text sizes, or assistive settings
when the changed behavior, an observed defect, or a required gate needs them.
New snapshot baselines are not mandatory for every visual edit; preserve existing
comparison assertions and normal CI.

For layout changes, inspect the affected screen at normal and one larger text
size. Select other accessibility checks from
[ios-accessibility](../.agents/skills/ios-accessibility/SKILL.md) when relevant.
Small edits do not require all combinations of devices, languages, themes,
palettes, and assistive settings. Expand coverage when a defect or broad change
justifies it. Keep privacy and financial failure checks at the affected boundary.

UI tests check screen contracts. E2e tests check the real application shell
across lifecycle transitions, with bounded state waits and a shell assertion
after each foreground transition: the open page and the Hide amounts state stay
after a resume, and a relaunch starts on Overview with amounts still hidden. The UI target also contains native financial, recovery and analysis journey fixtures.
A recorded result proves its named cases, not the whole native inventory. Live financial
providers, configured cloud services and eligible on-device models need their own
positive evidence. The `ipad` lane drives a dedicated iPad. Its seventeen cases also run in the normal phone `ui` and `all` gates without skips. The ink and title cases check actual light and dark device appearance; each rendered-text case checks portrait and landscape. The cleanup case returns the dedicated destination to canonical Portrait after four supported iPad poses or three phone poses. Rotating fixtures start and finish in Portrait; they do not preserve an unobservable original Unknown/upside-down physical pose.

Screenshot tests render the earlier shell-reference component in a SwiftUI hosting
controller and the PrivacyCover visual. That empty-state reference is not the current
installed native account or transaction root. They check
appearance independently of app process tests. Scene/window integration over roots
and native sheets is proved by installed-app app-switcher tests. The software renderer of a hosted
render draws no `AppShell` content, tab bar, sidebar, toolbar items, or glass. So
these images prove content, text wrapping, the tint, and the cover, and they do not
prove the system chrome. The chrome evidence comes from screenshots of the running
app in the e2e lane and from manual checks. The tablet sizes are render
configurations on the fixed phone Simulator. They do not prove the sidebar or
installed iPad app interaction, and are separate from the installed-app `ipad` lane.

## Mac ledger

Build the `VeyrandiMac` scheme on a Mac desktop. Run both test groups with the
Mac runner. Give each run a new results folder. The
[window tests](../MacUITests/MacLedgerWindowTests.swift) use isolated books. They check
expense entry, invalid amounts, two windows, the privacy cover, a draft after window
closure and relaunch, and account setup after the sync panel closes.
A Debug build with a test book opens its first window at 1180 × 760 points, or at the
size in `VEYRANDI_MAC_TEST_WINDOW_SIZE` (for example `760x600`), because macOS keeps
the last window frame across launches. Use it to test a narrow window, because a drag from a UI test
does not resize the window. For dark mode, set Dark in the Appearance setting of the
test book; the `-AppleInterfaceStyle` launch argument has no effect.

```sh
build-gate -- xcodebuild -project Veyrandi.xcodeproj -scheme VeyrandiMac \
  -destination 'platform=macOS' -jobs 4 -derivedDataPath .local-output/mac-local \
  VEYRANDI_MAC_WIDGET_ENTITLEMENTS=config/MacWidgetLocal.entitlements \
  VEYRANDI_MAC_ENTITLEMENTS=config/MacLocal.entitlements DEVELOPMENT_TEAM= CODE_SIGN_IDENTITY=- \
  build-for-testing
build-gate -- python3 tools/test-mac.py \
  .local-output/mac-local/Build/Products/VeyrandiMac_*.xctestrun \
  --results .local-output/mac-tests
```

[PersonalBookRoundTripTests](../Tests/VeyrandiIntegrationsTests/Sync/PersonalBookRoundTripTests.swift)
use two disk stores, production encryption and an in-memory transport. With either peer as
the origin, each expense arrived once after offline entry, replay and reopening the stores.
Run this check with `build-gate -- swift test --jobs 4 --filter PersonalBookRoundTripTests`.

[NativeSyncSecondProcessTests](../Tests/VeyrandiIntegrationsTests/Sync/NativeSyncSecondProcessTests.swift)
opens a second handle on the store files of one device, as the agent process does. The
sync engine of the first handle sent the expense that the second handle committed.

[MacAgentAccessTests](../MacUITests/MacAgentAccessTests.swift) type digits only, because
a UI test that types Latin letters under a different keyboard layout sends Command
shortcuts. The runner runs this group with a private test configuration.
A direct test action skips the grant tests to protect the token.

The runner starts the app in agent mode outside the test sandbox. It reads each
grant from a temporary owner-only FIFO. For the edit grant it adds an expense.
One grant proposes three additions and two removals of one expense. The test
checks the privacy cover, saves an expense in the window, rejects
one proposal, approves an addition and one removal, sees the other removal as
outdated, revokes the grant with proposals waiting, and reads Transactions. A
separate test starts with an empty book. Its grant proposes the first account, a
EUR unit and an opening balance of 15.00. The runner adds an unreadable proposal
to that test book. The test checks that Review hides the pending change and
its actions. After the runner removes the unreadable file, the test uses Retry,
approves the proposal, checks the balance in Overview and revokes the grant. One more
test starts the app with `VEYRANDI_MAC_TEST_SECOND_BOOK`, which adds a second book to
the test store of a Debug build. It makes a grant in one book and selects the other book
in the sync panel. The runner then reads and adds through the grant: the overview and the
search hold the account and the records of the book of the grant, while the window shows
the other book, and the window hides the book. The runner also checks the amounts of
the search. The runner confirms through a second FIFO. The test then selects the
first book again and sees the expense of the agent. The runner checks
that the app refuses each revoked grant. The window tests keep their result bundle.
The runner enumerates the compiled tests and checks the exact passed cases for each run. It requires each private handoff once.
The grant tests use a temporary result bundle because XCTest can attach a
view hierarchy on failure. The runner saves only the test status and counts
in `grants.json` and deletes the temporary bundle. The handoff line holds the
book identifier and the FIFO path. To read the token in a shell client, use
`IFS= read -r VEYRANDI_AGENT_TOKEN < "$fifo"` and export the variable.

[MacHistoryReviewTests](../MacUITests/MacHistoryReviewTests.swift) run in the same
private group. For the grants of two tests the runner stages a synthetic history import
of two sources and four rows, submits it, and checks that one more stage call returns a
conflict. One test checks the import review and the privacy cover, excludes the message
source, changes an inferred category, approves, and reads Transactions. The other test
reads the review in Russian and rejects the import. For the third test the runner stages
600 rows in two calls. The app adds one part of 500 rows because
`VEYRANDI_MAC_TEST_PART_LIMIT=1`, the test relaunches the app without the limit,
continues the addition, and removes the import. After each decision the runner reads
the state of the import and the records through the grant, and confirms through the
handoff FIFO.

[MacHistorySetupTests](../MacUITests/MacHistorySetupTests.swift) also run in the private
group, because one test shows a token. One test opens the history import offer of a new
book, checks the disclosure, makes the propose grant, checks the connect command and the
request for the agent, and revokes the grant. The other test adds an expense and checks
that the window shows no offer and that the Review page keeps the entry.

Live Mac–iPhone delivery through iCloud remains unverified.
For a live check, sign both apps for
the same CloudKit environment and use a test Apple Account. Create a EUR 500 account on
one device, enable sync and join on the other. Enter EUR 12.50 on Mac and EUR 8.25 on
iPhone while disconnected. Reconnect, sync both twice and reopen. Check for exactly two
expenses on each device and a EUR 479.25 balance. Keep recovery kits out of test artifacts.
Watch runtime acceptance remains future work.

## Run tests

Install the versions in `.mise.toml`, use the selected Xcode, and inspect the
Simulator inventory. Set the exact UDID of a dedicated iPhone 17 with iOS
27.0, build `24A434`, using Xcode 27.2 (`27B52`) and SDK 27.2.
The registered Xcode 27.0 profiles remain available with their original toolchain.
Duo display and pose acceptance uses a separate iPhone Duo with iOS 27.1
(`24A94425`). That runtime supports only Duo; keep reference phone and iPad tests
on their exact iOS 27.0 runtime. The snapshot lane is the exception: its current profile
and the hosted runner use iOS 27.2 (`24B8117`). [ci.md](ci.md#environment-and-dependency-locks) gives the reason.
Keep personal and unrelated Simulators out of this lane. For example, for the
UI classes that cover a change:

```sh
xcrun simctl list devices available
xcrun simctl list runtimes
./tools/test-ios.sh ui VeyrandiUITests/<Class>
```

Set the UDID one time in the ignored `.mise.local.toml` of the main checkout; the
worktrees under `.claude/worktrees/` use it too:

```toml
[env]
VEYRANDI_SIMULATOR_ID = "<dedicated-simulator-udid>"
```

Agent shells and hooks often do not activate mise, so they do not load this
value. When `VEYRANDI_SIMULATOR_ID` is not set, `tools/test-ios.sh` and
`tools/record-snapshots.sh` read it from `mise env`. A value in the shell has
priority, for example `VEYRANDI_SIMULATOR_ID=<udid>` for the separate Duo or iPad
Simulator. mise reads the configuration of each parent folder, so the worktrees
under `.claude/worktrees/` use the file of the main checkout.

A run that takes more than a few minutes goes to the background: start it as a
background command of the client and continue when the client reports that it
ended. The script prints its log path first; read the log or its
`-summary.json` after the end. Do not poll with `sleep`: the clients block it,
and a fixed wait either ends before the run or wastes time after it.

The complete local `ui` and `large-text` lanes are each one command with one build. Xcode runs their test
classes on four clones of the dedicated Simulator. A filtered run and every other
lane use the dedicated Simulator alone. `VEYRANDI_TEST_WORKERS` (1 to 8) sets
another count for these two lanes, for example 1 to reproduce a failure on one
device. CI does not use this script and keeps one worker. Each clone is a copy of
the dedicated Simulator when the run starts, so it has the staged fixtures. A test
that changes a system setting or the orientation changes only its own clone.

Four is the measured default on the reference Mac (14 cores, 48 GB) while other
sessions also run builds and Simulators. On 2026-11-27, three and four clones
passed every Shell class test except one, and eight clones failed 63 of 104 tests
at a load average near 850. A clone can give no VoiceOver speech, so
`ShellSheetTests/testAddAndSettingsCloseRetainOriginAndReturnVoiceOverFocusWhenAvailable`
can fail on a clone. Run it again on the dedicated Simulator alone before you report
a failure of it in a complete run.

The `ui` and `all` lanes first run `tools/stage-ui-fixtures.py`. It boots the
dedicated Simulator, copies the synthetic files of `tools/ui-test-fixtures/` into
its On My iPhone storage, and adds the synthetic receipt to its photo library one
time. The file and photo capture tests open them with the system pickers.
`tools/ci-ios.py` runs the same step on the fresh device of each UI batch.

### Physical device

A physical iPhone needs a paid Apple Developer Program team. Put its Team ID in the ignored `config/Local.xcconfig` (copy `config/Local.xcconfig.example`). `config/Signing.xcconfig` applies to every target of the project, so the app, its extensions, and the test bundles use the same team. With `-allowProvisioningUpdates`, Xcode registers the device and creates the identifiers, the App Group, the iCloud container, and the development profiles. Enable Developer Mode on the device, and find its identifier with `xcrun devicectl list devices`.

```sh
xcodebuild -project Veyrandi.xcodeproj -scheme Veyrandi -destination "platform=iOS,id=<device-udid>" \
  -derivedDataPath .local-output/device-dd -allowProvisioningUpdates build
xcrun devicectl device install app --device <device-udid> .local-output/device-dd/Build/Products/Debug-iphoneos/Veyrandi.app
xcrun devicectl device process launch --device <device-udid> --terminate-existing dev.po4yka.veyrandi
```

To run tests on the device, use the same `xcodebuild` arguments with `-only-testing:VeyrandiUITests/<Class>` and `test`. `tools/test-ios.sh` does not support a physical device: it signs ad hoc and stages fixtures for the Simulator only, so tests that need the staged files or photo fail on a device.

To capture the screen of the device, launch the app and save a PNG in `.local-output/`:

```sh
xcrun devicectl list devices
xcrun devicectl device capture screenshot --device <device-udid> --destination "$PWD/.local-output/<name>.png"
```

`devicectl` launches the app and captures the screen; it does not tap, scroll, or change the appearance. A device interaction session of the Xcode MCP server with no workspace offered Simulators only on 2026-11-28. To reach another screen or state on the device, run a UI test on it, or ask the owner to set the state. The motion of the light is visible in captures some seconds apart. For the light and the veil the owner allows the connected iPhone 17 Pro Max ([agent guide](../AGENTS.md#apple-and-data-boundaries)).

The light optics prototype is a gallery in a Debug build. Launch it with `-show-light-optics`; `devicectl` needs `--` before the arguments of the app:

```sh
xcrun devicectl device process launch --device <device-udid> --terminate-existing dev.po4yka.veyrandi -- -show-light-optics -light-optics-variant 2 -light-optics-dark 1
```

| Argument | Value |
| --- | --- |
| `-light-optics-variant` | `0` the current light and veil, `1` the light optics (the default) |
| `-light-optics-edge`, `-light-optics-decay`, `-light-optics-rays` | The form of the light: the softness of its lower edge, the decay above that edge, and the part of the rays (0 to 1). They replace the built-in values for one launch |
| `-light-optics-mood` | `0` surplus, `1` deficit, `2` neutral |
| `-light-optics-lines` | `1` uses the aurora line colors |
| `-light-optics-dark` | `1` forces dark appearance |
| `-light-optics-day` | The light in light appearance: `0` clean, `1` paper, `2` bright (a color brighter than white), `3` both (the default, the owner's selection) |
| `-light-optics-scroll` | The scroll offset in points at launch |
| `-light-optics-bare` | `1` hides the selector |
| `-light-optics-strength` | The strength of the light. A value above 1 makes the light stronger under a soft limit; the default is 5 in light appearance (the owner's selection) and 1 in dark appearance |
| `-light-optics-haze`, `-light-optics-level`, `-light-optics-grain`, `-light-optics-even` | The aurora form: the part of the soft glow of the sky in the light (0 to 0.6), the level of the lower edge of the first band in parts of the reach, the contrast of the ray texture, and the part of a band that has no bright and dim areas along it |
| `-light-optics-glow` | The glow of the light: a value above 1 moves the light to the alpha that its colors permit, under a soft limit. The default is 3 in dark appearance and 1 in light appearance; the gallery has a slider for it in dark appearance |
| `-light-optics-lift`, `-light-optics-stops` | The bright color of light appearance: its part of white (0 to 1) and its exposure in stops. The gallery has a slider for each, and for the strength and the rays |
| `-light-optics-seed` | A number that fixes the pattern of the light, for captures that you compare |
| `-light-optics-tilt` | `0` turns off the response to the tilt of the device |
| `-light-optics-tilt-x`, `-light-optics-tilt-y` | A fixed tilt in radians, in place of the motion sensor, for a capture; for example `0.15` |
| `-light-optics-touch-x`, `-light-optics-touch-y`, `-light-optics-touch-age` | A fixed touch at a point of the screen and its age in seconds, for a capture of the ring and the lens |
| `-light-optics-autoscroll` | `1` scrolls the page down and up without a hand, for a trace during a scroll |

A launch stops the app that is open on the device, so make sure that no person and no other session uses the device. Each launch has a new pattern of the light.

The Overview root of a Debug build scrolls without a hand with two arguments. Use them for a trace of a scroll of the real root: the gallery has few cards and a short page, and on 2026-11-30 it did not show a cost that the Overview root had.

| Argument | Value |
| --- | --- |
| `-overview-probe-travel` | The length of the scroll in points. The page goes from the top to this offset and back; `3400` is the full page of the example book on the iPhone 17 Pro Max |
| `-overview-probe-period` | The time of one travel down and up in seconds; the default is `24` |
| `-overview-probe-offset` | A fixed scroll offset in points, 3 seconds after launch, for a capture. It has no effect with `-overview-probe-travel` |
| `-overview-probe-root` | The root that the app opens: `overview`, `transactions`, `planning`, `capital`, or `analytics`. `devicectl` cannot tap, so this is the way to a root on a device |
| `-overview-probe-stop` | `hero`, `light`, or `hero,light`: stops the hero loop, the page light with its cards, or the two. The difference between two traces is the cost of one loop |
| `-overview-probe-scheme` | `dark`: the app in dark appearance through an override of the root view. `devicectl` cannot change the appearance of a device. The system setting does not change |
| `-overview-probe-slow` | A factor for the time of a mood change of the light, for example `8`. With it a capture each second shows the steps of the cross-fade of the page and of the cards, also on a host with a high load |
| `-overview-probe-tilt` | A fixed tilt to a side in radians, for example `0.3`, in place of the motion sensor, which a Simulator does not have. It holds only while the tilt response runs, so the stop conditions and the Tilt and touch effects switch of Settings remove it. The limit of the response is `0.5`. `0` reads no sensor and draws no band: use it for a trace of a device with no tilt response, because a device on a table moves the band for some seconds after a launch |
| `-overview-probe-tilt-period` | The time in seconds of one swing of the tilt of `-overview-probe-tilt` from one side to the other, for example `3`. The band of the hero then moves in each frame, for a trace of its cost |

To measure the cost of a loop, build the Debug configuration with optimization (`SWIFT_OPTIMIZATION_LEVEL=-O SWIFT_COMPILATION_MODE=wholemodule`), because a Release build has no launch arguments and a plain Debug build gives a wrong time of the main thread. Record 12 seconds at rest with the Animation Hitches template and divide the sample weight of the app in the `time-profile` table by the time of the trace. With `hero,light` the app at rest uses 0.1 % of one core, so each other value is the cost of the loops. A prepared book shows a mark that the example book does not have: `-native-test-store <UUID> -native-test-book <JSON>` works on a device also and makes a separate store.

The offset of the page is a function of the clock (`NativeOverviewScrollProbe`), so the start date of a trace gives the place on the page for each frame. Each `xctrace` recording leaves a raw `instruments*.ktrace` file of 3 to 11 GB in the temporary folder of the user (`getconf DARWIN_USER_TEMP_DIR`); delete it when no recorder runs. Run one recorder at a time.

### Inspect the running app

AXe (pinned in `.mise.toml`, guided by the
[axe skill](../.agents/skills/axe/SKILL.md)) lets an agent read the accessibility
tree, operate controls, set display settings, and capture screenshots or video of
the installed app. Use it to bring the app to a state for a design comparison, an
accessibility inspection, or motion evidence:

```sh
axe describe-ui --agent --view navigation --udid "$VEYRANDI_SIMULATOR_ID"
axe settings set --udid "$VEYRANDI_SIMULATOR_ID" --text-size accessibility-large
axe screenshot --udid "$VEYRANDI_SIMULATOR_ID" --output .local-output/axe/state.png
```

For custom motion, follow the [frame review](../.agents/skills/ios-motion-review/references/review-method.md#frame-review)
on both Simulator sizes at each iteration. Keep videos and frame sheets in
`.local-output/`. Use synthetic books only.

Use only the dedicated Simulator, and do not run `axe agent`, which sends the
screen to external model services. Run `axe remote` only on the user's explicit
request: it streams the Simulator to the user's device and can use an external
relay. Restore each setting that you change. AXe
results do not replace a test: tests, lanes, and CI use XCTest, and an AXe
observation proves only the state that it captured.

AXe cannot read the text value of an adjustable element on the Simulator. The
Simulator gives an element with the adjustable trait to the Mac accessibility
interface as a slider (`AXSlider`) with a number, so `axe describe-ui` shows the
value `nan` for it. The day line of the Transactions root and the reserve of the
Planning root are such elements. A
UI test reads the text value (`XCUIElement.value`), and a VoiceOver pass on a
device hears it; use one of them as the evidence of a spoken value.

`./tools/check.sh` runs in three phases. First it checks the pinned tool versions.
Then it starts all source checks at the same time, each with its own log in
`.local-output/check/`, and waits for all of them. If a check fails, it prints the
name and the log of each failed check and stops before the package tests. Last, it
runs the package tests and the coverage floor. The graphics LFS check
trusts Git's stat-based comparison of the working files with the index.

`./tools/check.sh` uses four compilation jobs and a Swift Testing parallelization
width of four. It retains concurrency within each test and runs every package test.
It runs the package tests with code coverage and compares the line
coverage of the files under `Sources/` with the floor in `config/coverage-floor.json`.
The report merges the profiles of every test bundle. The check fails when a module
directory under `Sources/` has no file in the report. Raise the floor in the same
change when new tests raise the coverage. Never lower it to make a change pass; add
the missing tests instead. A fix to the measurement scope, such as a module that the
report did not measure, records the new measured value with per-module evidence.
`excludedFiles` in the same file names the platform adapters that package tests
cannot run because they need a live Apple service (CloudKit, StoreKit, user
notifications, on-device models, device authentication). Exclude only such an
adapter, by its exact path under `Sources/`; the check fails when a listed file does
not exist. Do not exclude a file to make a change pass, and keep financial logic
out of these adapters so that the floor still measures it.
No floor measures the code under `App`, `Widgets` and `Share`. Only
`VeyrandiAppTests` launches the app as its test host; the app then shows an empty
window instead of the first-launch flow; its app delegate still runs. The XCUITest lanes that run the app are local only
(owner decision, 2026-12-03). Put financial and other testable logic in `Sources/`, where the package
floor measures it.

`./tools/check.sh` runs the Python tool tests with `tools/run-python-tests.py`.
It runs batches of test IDs in at most eight parallel worker processes, or fewer
on a host with fewer CPUs. A failed test, an
import error, or a worker without a result fails the command and names the test
or module. For one module, run
`python3 -m unittest discover -s tools/tests -p 'test_name.py'`.

`test-ios.sh` runs targeted tests by default. After `unit`, `ui`, `large-text`, `e2e`, or
`snapshot`, give one or more `Target/Class[/method]` filters (Swift Testing names end with `()`);
each filter must name a target and a class of that lane. A complete lane needs `--full <lane>`,
where the lane is `all`, `unit`, `ui`, `large-text`, `ipad`, `e2e`, or `snapshot`; `--full` takes
no filters. Give `--full` only when the owner asks or for release validation. The `ipad` lane
rejects a phone before it builds. It runs the seventeen adaptive, workspace, country-list, rendered-text/ink, and
Portrait-cleanup cases in the existing UI target. A missing lane, a lane without filters or
`--full`, and an unknown lane fail before a build or device action. A focused pass proves its tested boundary. Release
acceptance requires the full Simulator gate; the nightly CI run verifies its complete compiled
inventory in bounded children. `VEYRANDI_DERIVED_DATA` selects the local build
directory; the default is `.local-output/DerivedData`. The native exit
sidecar is written before SDK export, so an unreadable bundle does not erase
the actual xcodebuild exit. The CI native group makes one fresh signed build.
Native children then reuse its immutable signed products with
`test-without-building`; the local script is unchanged.

`VEYRANDI_TEST_OUTPUT_ROOT` selects the local test artifact directory. It defaults
to `.local-output` in the repository. Result bundles, summaries, test trees, native exit
evidence, SDK exports, snapshot differences, and unique per-run command logs stay under this directory.
The runner prints the log path before native execution. Set this variable to a
directory on a volume with enough free space for a full run. Paths with spaces
are supported. This setting does not change DerivedData, the selected tests, or
strict result acceptance. Concurrent runs still need distinct DerivedData and
dedicated Simulators.

On the reference Mac, a host tool deletes each top-level entry of `.local-output`
when no file in it changed for 60 minutes and no file in it is open. A long UI
run does not change DerivedData after the build, and a run that waits for the
shared build slot can look idle. For a run that can take more than an hour, set
`VEYRANDI_DERIVED_DATA` and `VEYRANDI_TEST_OUTPUT_ROOT` to a directory outside
`.local-output`, for example under `~/Library/Caches`.

```sh
./tools/test-ios.sh unit VeyrandiCoreTests/<Suite>
./tools/test-ios.sh ui VeyrandiUITests/<Class>/<testMethod>
./tools/test-ios.sh e2e VeyrandiE2ETests/<Class>
./tools/test-ios.sh snapshot VeyrandiSnapshotTests/<Class>
./tools/test-ios.sh --full ipad
./tools/test-ios.sh --full all
```

`swift test` is the fast host lane for shared unit behavior. It does not prove
iOS app execution. Compilation-only Simulator builds remain unsigned. Installed-app
lanes use the local ad hoc signing settings described above; no paid Apple
Developer membership is needed.

A test class that expects Russian interface text needs the compiled String
Catalog. `NativeNetWorthHistoryStringsTests` and `NativeNetWorthHistoryTrendTests`
are such classes. They pass in the package test command of `./tools/check.sh`,
which CI runs in its source phase, and in the `unit` lane. They fail only in a
host run that was built with `swift test --build-system native`: that build
compiles no String Catalog. It is a local form for a Mac where the package build
stops at `CompileMetalFile`, and it is not a lane. On such a Mac run the two
classes in the `unit` lane:
`./tools/test-ios.sh unit VeyrandiShellTests/NativeNetWorthHistoryStringsTests VeyrandiShellTests/NativeNetWorthHistoryTrendTests`.

`./tools/test-storekit.sh` runs the real StoreKit 2 calls against the local
`Tests/VeyrandiStoreKitTests/VeyrandiLocal.storekit` file. The tests need an app
host, so the `VeyrandiStoreKit` scheme has its own hosted target. Run it when
`Sources/VeyrandiIntegrations/Access/` changes. It is not part of `test-ios.sh`
or CI, and it needs no App Store account, signing team, or network.

### Real on-device analysis capability lane

The account-analysis model test uses the actual FoundationModels adapter, a fresh
SwiftData ledger, and a fresh durable analysis history store. It uses synthetic
account facts and performs no financial write, external provider call, or Private
Cloud Compute request. Run it only on a host with an available on-device English
model. This lane does not enable Apple Intelligence, install model assets, or
change host settings.

```sh
build-gate -- mise exec -- swift test --jobs 4 \
  -Xswiftc -DVEYRANDI_RUN_ON_DEVICE_ANALYSIS --filter NativeOnDeviceAnalysisTests
```

The explicit compiler condition registers actual generation. The complete method
compiles in normal builds without registering a disabled test. An unavailable model fails
this selected test; it does not turn that failure into a skipped positive result.
Normal package and hosted CI checks omit this hardware-dependent test unless the
lane is explicitly enabled. Mandatory account-analysis tests cover unavailable
and unsupported model states, consent, access, source freshness, cancellation,
invalid output, and history transaction failure with controlled service seams.
A disabled capability test proves no model generation. Record a non-skipped real
run separately from host rules, Simulator UI, and physical-device acceptance.

Use separate synthetic state for each test. Use Swift Testing assertions for
unit tests and XCTest assertions for app and screenshot tests. Keep test APIs
out of production sources. Use accessibility identifiers and bounded condition
waits for UI actions; do not use fixed sleeps to hide a timing problem.

### Start a UI test in a prepared book

A UI test starts in the state that it checks. It does not build that state
through the interface first. `launchPreparedShell` in
`UITests/ShellPreparedBook.swift` launches the app with an isolated store and a
prepared book, and waits for Overview:

```swift
let app = launchPreparedShell(
    NativeTestBook(currency: "EUR")
        .account("Everyday", opening: "1200")
        .category("Groceries")
        .expense("12.50", account: "Everyday", category: "Groceries"),
    ShellLaunch.english)
```

`NativeTestBook` (`App/NativeTestBook.swift`, DEBUG only, compiled into the app
and the UI test bundle) names the reporting currency, accounts, categories,
expenses and incomes (dated a number of days before today), goals, and debts.
The app reads it from the `-native-test-book` launch argument together with
`-native-test-store`. On the first open of that empty isolated store,
`App/NativeTestBookSeeding.swift` writes the book through the application
commands (account setup, catalog, entry, goal, and debt preparation) into the
real store, then opens it. A relaunch with the same store opens the saved book
and writes nothing. Pass `store:` to relaunch the same book.
`ShellPreparedBookTests` checks the mechanism.

`launchAcceptedShell` is the prepared book `NativeTestBook.shellFixture`: one
EUR account, "Shell fixture account", with a zero opening balance (owner
decision of 2026-11-26, `docs/design/decision-log.md`). A test that checks a
setup flow itself keeps that flow in the interface: the first-run setup,
account creation, and keyboard behavior. `NativeSetupTests` checks the
first-account screen, and the e2e bundle uses `launchSetUpShell`, which does
the real first-account setup. To request a new
part of a prepared book, add one item to `NativeTestBook`, write it with the
application command that the screen uses, and extend `ShellPreparedBookTests`.

An isolated store opens the first setup directly, and with `-native-test-demo` it
opens the example with the fixed date 24 September 2026. Neither shows the welcome
of a fresh installation. To test the welcome, add `-native-test-welcome` (DEBUG
only) to `-native-test-store`: the app then takes the same path as a fresh
installation, also with the current date for the example. `NativeWelcomeTests`
checks the two choices, the relaunch, and the exit from the example.

### Reveal an element that is out of view

The shared reveal helpers use one policy: `revealNativeOverview` and
`revealLazyRow` (`UITests/ShellUITestSupport.swift`,
`UITests/ShellUITestWaits.swift`), and `revealRootMoreItem`
(`UITests/ShellRootHeaderTestSupport.swift`).

- Move far while the target is absent or lies fully below the visible area.
  The Overview moves 65% of its visible height at fast velocity with a 0.1 s
  hold that stops the fling. A target below the visible area cannot pass the
  top in one such move.
- The More menu is the exception: it moves less than one row on each drag. Each
  drag starts and ends inside the first row, at the place where that row was
  when the menu opened. Longer drags from other rows closed the menu at the
  largest text size, and in landscape the menu shows only two or three rows.
- Move precisely for the last step, by the distance that the target lies
  outside the visible area.
- Look for the target after each move. When a screenshot of the window does
  not change, the list is at its end: `revealNativeOverview` stops, and
  `revealLazyRow` turns back and keeps the last direction for that element.
- Read the target once for each pass, with a snapshot, not with separate
  queries for existence, frame, and hit point.
- Drag only inside the container that scrolls. Before each More menu drag, the
  helper checks that the menu is open and fails when it is closed, so a drag
  never scrolls the root list behind the menu.

### Dismiss a menu with a tap outside

`dismissShellMenu` (`UITests/ShellMenuDismissal.swift`) closes a native menu
with one tap outside its popup and fails when that tap opens a sheet, a page, or
another menu. It selects a place that no control covers.

- Call `recordShellMenuOrigin(in:)` before the tap that opens the menu.
  `openShellMoreMenu` does this for the More menu; a test that opens another
  menu, such as the period menu of a root, calls it first. With a menu open, the
  accessibility tree gives no control of the root, so the helper can avoid only
  the controls that it recorded before.
- A view that takes a tap on its whole area and is hidden from accessibility is
  not in the recorded controls. Give that view an identifier and add the
  identifier to `marks` in `tappableFrames`. The spectrum of the Analytics root
  (`native.analytics.spectrum`) is such a view: a tap on its fan while a menu is
  open closes the menu and opens the records of a category. The reserve of the
  Planning root (`native.planning.lead.reserve`) is in `marks` also: it is an
  adjustable element that takes a tap on its whole area, and a tap selects a day.

Shell identifiers have the form `shell.<area>.<element>` and do not depend on the
language. The system exposes the tab identifiers to XCUITest late or not at all,
so a UI test finds a tab by its position and label and does not assert the tab
identifier. The e2e bundle compiles `UITests/ShellUITestSupport.swift`, so both
bundles launch the app, find a tab, and wait for an element in the same way. It finds a system-owned control, such as the sheet Close control or
the search Cancel control, by its label without regard to case, because the
label differs between iOS runtimes. A Russian UI test launches with
`-AppleLanguages (ru) -AppleLocale ru_RU` and needs the Russian declaration of
the app bundle in `App/InfoPlist.xcstrings`.

The accessibility audit test (`ShellAccessibilityTests`) runs `performAccessibilityAudit`
with the element detection, hit region, element description, and trait types on the roots,
the sheets, and the menus. It runs the sheets and menus at the default text size, at the
largest accessibility size, and in Russian at the largest size. It does not enforce the
contrast, Dynamic Type, and clipped-text types on every screen: on the shell they report
only text that the system draws (toolbar items, the Settings form, and the empty-state
view). The Add sheet checks complete Manual action and current-space text bounds at the largest size
(`ShellSheetTests`). The longest empty roots reach each complete phrase separately
inside the unobscured content viewport (`ShellEmptyStateTests`), using native scrolling
only when that scroll surface exists. Fitting native content without a ScrollView uses
window/chrome viewport geometry and no drag gestures; the same complete-phrase OCR applies.
**Contrast on the veil.** On a page that uses the veil, a contrast UI test does not run the
system contrast audit: on a translucent surface the audit reports text whose contrast is
sufficient. The test calls `NativeExactValuePixels.assertVeilTextContrast`, which measures
each visible text of the content from its own pixels, one line at a time, with the floor of
4.5:1 (`ShellPixelContrast.inkRatio`: the core of the glyphs against the median of the line).
A text with no readable line fails, and a failure names the text and its ratio. In a
button, a line with no letter and no digit is not a text: Vision can read the chevron of a
row as a line of its own. The floor is not lowered, and the measurement runs on the real
veil, not with Reduce Transparency.
The system audit stays for the other audit types and for a page with no veil
(owner decision of 2026-11-25, `docs/design/decision-log.md`). Vision can leave out the
space after a comma on the veil, so an OCR comparison uses `ShellTextReading.commaSpacing`;
each other character and space stays in the comparison.

Vision checks semantic completeness of the actual titles and descriptions in English
and Russian, in both device appearances and orientations. Exact canonical AX labels,
full element-capture geometry, opaque appearance checks and native crops remain required.
Root OCR intersects its title region with the actual visible viewport on the capture grid;
blank AX leading outside that viewport is allowed only when the entire phrase is read in
the visible ROI. An empty ROI, missing line or ellipsis still fails. The original PNG and
its orientation remain unchanged. AX alone can expose complete text while the pixels have
an ellipsis. The test-only reading
helper permits Unicode lowercase and a single line-end ASCII hyphen followed by a raw
lowercase continuation on a geometrically separate line. It never receives the expected
phrase. Same-row fragments and ambiguous row geometry prevent hyphen joining. Word-internal
or double hyphens remain; an ambiguous wrapped lexical hyphen cannot match a canonical
hyphenated phrase. Ellipsis, omitted syllables or words, diacritics and confusable letters
are not repaired. Raw OCR strings and boxes remain
attached. `ShellTextReadingTests` checks these pure boundaries; it does not prove native
rendering. `ShellAddInkTests` checks the actual button ink in both appearances.
The clipped-text audit is not used for the sheet: it reports
the English message while the whole text is visible.
The audit does not replace VoiceOver speech, the reading order by ear, or the focus return
after a sheet, which need a person with VoiceOver.

Keychain round trips run only in `swift test` on macOS. Each round-trip test
creates a temporary file Keychain with a random password and deletes it. The
internal macOS `FXKeychainCredentials` initializer that takes this Keychain is
the one test seam in production sources: without it, a test cannot route the
store away from the Keychain of the host user. The tests then
pass without a usable login Keychain, as on the CI runner, and never write to
the Keychain of the host user. The unsigned Simulator test host has no Keychain
entitlement, so only the credential tests that do not call the Keychain run there.

## Opt-in live AI checks

`Tests/VeyrandiIntegrationsTests/Live/NativeAILiveTests.swift` runs real models.
Normal runs skip it. The checks use synthetic spending facts and apply the app
validation to the answer.

- Apple model: set `VEYRANDI_LIVE_ON_DEVICE=1` on a Mac where Apple
  Intelligence is on and its model is downloaded. A model that is not ready
  fails the check with its reason.
- Cloud model: set `VEYRANDI_LIVE_AI_PROVIDER` (`openai`, `anthropic`, or
  `openrouter`), `VEYRANDI_LIVE_AI_MODEL`, and `VEYRANDI_LIVE_AI_KEY`. The check
  sends synthetic identifiers to that provider and counts tokens where the
  provider can, which costs a small amount. Use your own key in your own shell;
  agents do not enter keys.

The file compiles only with `-DVEYRANDI_LIVE_AI`, because normal lanes reject
skipped tests. Run either with
`swift test -Xswiftc -DVEYRANDI_LIVE_AI --filter NativeAILiveTests`.

## Screenshot profiles

SnapshotTesting 1.19.7 is an exact, test-only dependency. Images use exact pixel
comparison on the owner's Mac. On a GitHub-hosted runner the CI sets
`VEYRANDI_HOSTED_RENDERER=1`, and the comparison accepts a pixel whose perceptual
difference is within 2 percent (`reviewedPerceptualPrecision` 0.98): the virtual GPU
there varies a few anti-aliased pixels by up to 3 of 255 between runs (run 46805384320).
Each baseline profile binds all of these values:

| Profile component | Prior local runtime | Prior current runtime | Prior hosted runtime | Current runtime |
| --- | --- | --- | --- | --- |
| Profile name | `xcode27-ios26.5` | `xcode27-ios27` | `xcode27.1-ios27.0` | `xcode27.2-ios27.2` |
| Xcode build | `27A266a` | `27A266a` | `27B52` | `27B52` |
| iOS Simulator SDK | `27.0` | `27.0` | `27.2` | `27.2` |
| Simulator runtime | iOS `26.5` / `23F77` | iOS `27.0` / `24A434` | iOS `27.0` / `24A434` | iOS `27.2` / `24B8117` |
| Device type | iPhone 17 Pro | iPhone 17 | iPhone 17 | iPhone 17 |
| Host architecture | ARM64 | ARM64 | ARM64 | ARM64 |

Each profile requires its exact toolchain. Existing profiles and image references
remain separate from the Xcode 27.2 profile. The graph
retains locked CustomDump 1.7.3 and XCTestDynamicOverlay 1.13.1. These test helper
packages and InlineSnapshotTesting are not linked into the app or image test target.

Use `SnapshotTests/Baselines/<profile>/` for each profile. An unsupported toolchain,
SDK, runtime build, device type, or architecture fails before comparison.
Do not choose a newer runtime or another device as a fallback.

For PR13, the owner explicitly accepted `xcode27.1-ios27.0` on 2026-10-22 for
final phone acceptance: Xcode 27A9275, SDK 27.1 and the unchanged
iOS 27.0/24A434/iPhone 17/ARM64 destination. Use the separate references from
main in normal comparison mode. This replaces the earlier Xcode 27 selection;
preserve its profiles and earlier iOS 26.5 failures as separate unresolved
evidence. A current-profile pass does not resolve their cause.
The Xcode 27.2 upgrade later rebound the same profile name to Xcode `27B52` and
SDK 27.2, as the table above shows. The name stays `xcode27.1-ios27.0` so that the
baseline folder does not change; Xcode 27A9275 and SDK 27.1 now fail the profile check.
On 2026-12-21 the owner moved the current profile to `xcode27.2-ios27.2`, with the same
toolchain and device type and the iOS 27.2 runtime. Record new references only for it.

Seven render contracts cover phone light, phone dark, phone at the largest
accessibility text category (`.accessibility5`), phone in
Russian, phone in a right-to-left layout, tablet portrait, and tablet landscape. One more render contract shows the
PrivacyCover view directly. It checks its visual surface only. The installed-app
root and Settings app-switcher tests prove the scene cover above native presentation
boundaries; a hosted view does not prove that integration. Phone renders use the iPhone 13 Pro
view configuration at 3x; tablet renders use the iPad Pro 11-inch view configuration
at 2x. These dimensions do not change the required host Simulator for the selected
profile. Each render fixes view dimensions, theme, and content size category. Locale
is `en_US_POSIX`, except the Russian render (`ru_RU`); time zone is UTC. The layout
direction is left to right, except the right-to-left render. These images
establish the references of the shell content, not of the tab bar, the toolbar, or
glass, and not acceptance of future screens. An additional rendered-image test uses
Apple Vision to check that the full Overview empty-state title remains readable at
the maximum text size.

Nineteen Difference card contracts render the card, the summary sentence, and the
hero figure at their content size with synthetic data, at 3x on the profile device,
in `en_GB` or `ru_RU`, UTC, and the large or AX3 text size: Values (English and
Russian), the long category name at 335 and 400 pt, AX3, Estimate, Incomplete,
Error, hidden mode, the page card in the dark appearance, Uncategorized, an
account chip in a sentence, and a wide hero at AX3. Six more show the chip of a
sentence: Values in the dark appearance, a category chip alone at AX3, an Arabic
sentence in a right-to-left layout, a category chip with Increase Contrast, a
category chip and an account chip with Reduce Transparency, and the middle frame
of the chip cast. No trait of a hosted render sets Reduce Transparency, so that
case sets the environment value `_accessibilityReduceTransparency`. The cast case
draws `ChipCastPair` at half of its progress, so it has no wait; no UI test plays
the cast, because the accessibility tree holds only the new sentence.

Six hem contracts (`HemSnapshotTests`) render the mark of the net worth history,
`LumenHem`, with synthetic snapshots and no loop, at 3x and a width of 335 pt. Each
image has ten states in one column: growth, slow growth, negative, from negative to
positive, an incomplete month, a net worth with unknown sides, 60 months, the range
of 3 months, a selection, and hidden amounts. The six images are light, dark,
Increase Contrast in light and in dark appearance, the AX3 text size, and a
right-to-left layout. A hosted render has no light optics responses, so no image
shows the band of a tilt. The state of 60 months is the only check of the rule for
more than 40 snapshots: the app gives the hem seven snapshots at most.

`NativeCapitalHemTests` operates the hem on the Capital root: a tap, a second tap,
Clear selection, and a press with a drag to the oldest and to the newest snapshot. It
reads the spoken value of the mark, because AXe prints `nan` for the value of each
adjustable element. A second test starts a swipe on the mark, on the Capital root
and on the net worth page of Overview, and asserts that the page scrolled and that
no snapshot is selected. The hem shows only with three or more complete month ends. The
example book (`-native-test-demo`) has six, from 31 March to 31 August. The
test prepares a book with an account that opened 220 days before today
(`openedDaysAgo:`), which gives six complete month ends.

Eleven goal mark contracts (`GoalMarkSnapshotTests`) render the goal mark at its
content size with synthetic shares, at 3x on the profile device. The compact mark
of the Overview tile (8, 55, 99, 100, and 112 percent, and hidden mode) has six
renders: light, dark, Increase Contrast, AX3, right-to-left, and the Sage palette.
The lead of the goal page (92 percent, reached, and hidden mode) has five renders:
light, dark, Increase Contrast, AX3, and right-to-left. No render shows the film of
the moment "goal reached", because a hosted render draws no shader.
[Goal mark coverage](#goal-mark-coverage) lists the other tests of the mark.

Five day line contracts (`DayLineSnapshotTests`) render one board of nine synthetic
states (a usual month, one large day, expense above the income, the first days, one
year in weeks, no records, a selected day, hidden amounts, and two days with no rate)
at 362 pt and 3x: light, dark, Increase Contrast, the AX3 text size, and a
right-to-left layout. A board renders the mark (`LumenDayLineMark`) and not the
Transactions root, so no image shows the period row, the tokens, or the tiles. The
host suites `LumenDayLineMathTests` and `NativeTransactionDayLineDataTests` cover the
slots, the scale, the selection steps, and the totals of a day from a test book. The
UI test `NativeTransactionDayLineTests` taps a day in the example book and checks the
Day token, the summary of the day, and that the line stays at its place.

Five reserve contracts (`NativeBudgetReserveSnapshotTests`) render one board of
eight states at 370 pt and 3x: light, dark, Increase Contrast in light and in dark
appearance, and the AX3 text size. Three states render the main budget block
(`NativeBudgetLeadCard`): within the limit and slower than the even pace, ahead of
the even pace, and over the limit. Five states render the mark with its date axis
(`NativeBudgetReserve`): a planned payment, the first day, the last day, a selected
day, and hidden amounts. The budgets come from `NativeBudgetPreviewFixture`, and the
environment value `lumenReserveStill` stops the loop, so no image shows a running
light. No board has a right-to-left layout.
[Reserve coverage](#reserve-coverage) lists the other tests of the mark.

Five record origin contracts (`RecordOriginSnapshotTests`) render the row of the
record detail that names the agent that added a record, in a system list at
375 pt and 3x with a synthetic grant name: light, dark, Russian, a long name, and
the long name at the AX3 text size. A name that does not fit on the line of its
label goes below the label and wraps. The label has the `terminal` symbol, and no
symbol at the AX3 text size. The list has the system row surface and
not the veil; no hosted image shows the record detail with a ledger session.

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
references. The nightly and manual runs use comparison mode.

1. Inspect every candidate image. Check text, clipping,
   spacing, light/dark appearance, large text, and both tablet dimensions.
2. Compare intentional changes with the specification and existing references.
3. Accept only the reviewed profile images through the normal Git workflow.
4. Run `./tools/test-ios.sh snapshot VeyrandiSnapshotTests/<Class>` in comparison mode for the
   recorded classes of that profile.
5. Run the relevant local checks. Use the full Simulator gate for full app validation.

Keep baseline changes separate from unexplained rendering drift. A toolchain
update needs its own profile review. Do not overwrite another profile's images
to make the current environment pass.

## Results and handoff

Local commands save logs, `.xcresult` bundles, and snapshot diagnostics under
`.local-output/`. CI retains result and diagnostic artifacts for seven days.
Inspect failed output before rerunning; do not replace failures with skipped
tests or approved recording output.

Report the command, result, and material coverage limits briefly. Add the
destination or rendering profile when it affects the result. Put this report in the
handoff or in the pull request. Report candidate generation, baseline inspection, comparison, and hosted execution as separate observations.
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
[financial engines](financial-engines.md) and the evidence in Git history.

The complete-financial-calculations evidence maps worked vectors and failure
boundaries to planning, capital, analytics, reports and life tools. Record
calculation tests check full read freshness, retained inputs, exact values,
missing coverage, native actual caps, lifecycle and explicit quantization.
Executed snapshot tests cover the exact projection boundary. They do not claim
that the generic executor replays all internal record-kernel operations.

## Processing indicator coverage

`VeyrandiUI` provides `ThinkingOrb` and `ThinkingOrbStatusRow`. The caller supplies a
pattern, a localized status, the active state, and an optional cancellation action.
The component does no work and reports no progress percentage. It has a 20-point
inline size and a 64-point regular size. A covered workflow must set `isActive` to
false. The gallery is in Debug builds only and holds synthetic examples.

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
the gallery type or its launch argument, or if its icon is not the primary icon. CI runs it in the nightly run and on a manual
dispatch, not for each change.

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

## Lumen hero kit coverage

`LumenHeroKitTests` in `VeyrandiMotionTests` is a host suite for the math of
`LumenHeroMath.swift`: the one band limit, the composited band profile against
the band strength in the two appearances, the thread split with and with no
least count, the lit thread count, the running light, the loop time at a
change of speed,
and the loop time when a cover comes and goes. `LumenLoopTests` in
`VeyrandiShellTests` checks each combination of the six stop conditions that
the page light and a hero loop share, and the thermal states
that stop a loop. `LumenHeroThreadsTests` checks the threads of the current. The
two files are iOS only, so they run in the `unit` lane. The snapshot cases of
`DifferenceCardSnapshotTests` and `ShellSnapshotTests` compare the current that
the kit draws.

To see a loop stop for the thermal state, set the thermal pressure level of the
Simulator: `xcrun simctl spawn <id> notifyutil -s com.apple.system.thermalpressurelevel 30`,
then `notifyutil -p` with the same name. The app gets a serious thermal state
and its notification. The level `0` with one more post puts the nominal state
back; put it back after the check, because the level stays for each app of that
Simulator. A physical device has no such command.

Low Power Mode has the same method with the name
`com.apple.system.lowpowermode` and the values `1` and `0`. The status bar of
the Simulator shows the yellow battery, and the app gets
`NSProcessInfoPowerStateDidChange`.

No test covers the band layer, the tilt value, the loop gate as a view, or the
hand-off. Inspect the band in the DEBUG lab on the Simulator:
`-lumen-lab current -lumen-lab-tilt 0.6` holds a tilt, and `-lumen-lab-light`
or `-lumen-lab-dark` sets the appearance.
On the Overview root, `-overview-probe-tilt 0.3` holds a tilt: the hero threads
and each card then show the band ([physical device](#physical-device) has the
argument).
Inspect the cover on the Simulator with the example book
(`-native-test-store <new UUID> -native-test-demo`): open Add on the Overview
root. The sheet has a medium height, so the current stays in view above it.
Two screen captures one second apart are equal while the sheet is open and
differ before it opens and after it closes. Then play the moment of the goal
([Goal mark coverage](#goal-mark-coverage)): its film must pass after the
assignment sheet closes, because the goal mark reads the loop gate in a task.
A still image does not establish the other stop conditions, the frame rate, or
the cost; these need the device.

## Goal mark coverage

`LumenGoalMathTests` in `VeyrandiMotionTests` is a host suite for the math of
`LumenGoalMath.swift`: the gap before the target for the page shape and the tile
shape, the lens that gathers the threads with no crossing, a goal at 99 percent
that stays open, the entrance of the tile, the close of the mark, and the front,
the film, and the caustic of the moment "goal reached", which leave no value after
the pass. `GoalMarkSnapshotTests` compares the still mark
([Screenshot profiles](#screenshot-profiles)). `NativeGoalMarkTests` in the `ui`
lane prepares a book with one goal and checks the spoken value of the mark
`native.goal.mark` on the goal page: the percent below the target and "Reached" at
the target.

No test covers the trigger of the moment, its one play for each funding, its forms
for Reduce Motion, Dim Flashing Lights, Increase Contrast, and Low Power Mode, or
its absence with hidden amounts. Inspect the moment on a Simulator with the example
book (`-native-test-store <new UUID> -native-test-demo`): open Planning, the goal
"Emergency fund" (60 percent), Set aside, the source "Not set aside", the
amount 2000, Save, and Done. The page scrolls to the mark and plays the moment one
time. The frame rate and the cost of the film pass need the device.

## Spectrum coverage

`LumenSpectrumMathTests` in `VeyrandiMotionTests` is a host suite for
`LumenSpectrumMath.swift`, which has no platform condition: the thread counts
with one thread at least for a small category, the curve of a thread, the pitch
between threads, the row where each thread ends, the reach of a touch, the slope
limit on a phone, the hidden form that has one geometry for each set of
amounts, the state from the amounts, the track of a front of light, and the
groups and whole percents of
`NativeOverviewProjection.chartCategoriesIfAvailable`.
`LumenSpectrumSnapshotTests` compares fourteen images of the mark with synthetic
data: light and dark appearance, Increase Contrast in the two appearances, an
accessibility text size, one category, a dominant category, a small tail, hidden
amounts in the two appearances and at an accessibility text size, an incomplete
total, a negative category, and an empty period. `NativeAnalyticsRootTests` has two UI tests on the example book. One
reads the spoken value of each group, checks that the whole percents add up to
100, and opens the records of a category from a label. The other starts a swipe
on the fan and fails when the root does not scroll or when a page opens.

No test covers the period change, the hold and drag, a tap on a group of the
fan, a right-to-left layout, or the front of light. Inspect the mark in the DEBUG lab on the Simulator:
`-lumen-lab spectrum -lumen-lab-state <data set>` with `sample`, `one`,
`dominant`, `even`, `tail`, `negative`, `incomplete`, or `empty`; add `hidden`
to the data set with a hyphen for hidden amounts. The frame rate and the cost of
the loop need the device.

`LumenGatherMathTests` checks the threads of the gather mark of a category, its
flat form, and the reach of a touch. `NativeCategoryHistoryTests` checks the
usual level, also in work time, the same days, the parts, and the envelope. One
UI test in `NativeAnalyticsRootTests` selects a day on the page. No test covers
the hold and drag, the adjustable action, hidden amounts on the page, the
records that a selected day keeps, the page of one payee, the action Retry, a
right-to-left layout, or the image of the mark.

## Reserve coverage

`LumenReserveTests` in `VeyrandiMotionTests` is a host suite for
`LumenReserveMath.swift`, which has no platform condition: the count of lit
threads, the threads below the baseline, the thread edge through each day total,
the end of each thread inside the day that took its part, the track ends with no
even pace line and with a planned payment, and the two values that a data change
animates. `NativeShaderPlanTests` in `VeyrandiShellTests` checks that a timed run
waits while its view is covered, and `NativeBudgetLeadCardTests` checks the
figures and the texts of the main budget block. The two are iOS only, so they
run in the `unit` lane. `NativeBudgetReserveSnapshotTests` compares the still mark
([Screenshot profiles](#screenshot-profiles)).

`NativeCardSystemTests` has three UI tests of the block. The example book
(`-native-test-demo`) has one budget with a limit of 400 EUR and three envelopes
(250, 120, and 30 EUR), and its date is 24 September 2026, so the Planning root
shows the reserve with 24 of 30 days and no preparation. The spending of the book
is above that limit, so the reserve is over its limit at rest. The block shows the
first active budget: a budget that a test adds does not change it.
`testPlanningLeadStatesTheFirstBudget` reads the sentence of the block.
`testPlanningReserveSelectsADayAndStatesItsValue` reads the label and the spoken
value of `native.planning.lead.reserve`, taps the first day, checks that the value
and the main figure state that day, and taps again to clear the selection.
`testAnExpenseOverTheLimitGrowsTheReserveAfterTheSheetCloses` raises the first
envelope to 1 250 EUR, which makes the limit 1 400 EUR, saves an expense of 2 000 EUR from the entry sheet, and keeps 14 screen
captures from the tap that closes the sheet. The test asserts only the spoken
values before and after the save. Export the captures and look at them to see
that the threads below the baseline grow after the sheet is away:
`xcrun xcresulttool export attachments --path <result bundle> --output-path <folder>`.

```sh
./tools/test-ios.sh ui VeyrandiUITests/NativeCardSystemTests/testPlanningReserveSelectsADayAndStatesItsValue VeyrandiUITests/NativeCardSystemTests/testAnExpenseOverTheLimitGrowsTheReserveAfterTheSheetCloses
```

No test covers the scrub by a press and a drag, the adjustable action, the
settle of a data change, the hand-off of the block, or a right-to-left layout.
AXe gives no evidence of the spoken value: it shows `nan` for the value of an
adjustable element ([Inspect the running app](#inspect-the-running-app)). A
synthetic reserve with no ledger is on the DEBUG lab page `-lumen-lab loops`.
The Planning root has no light optics, so the band of a tilt does not show on
the reserve in the app. The frame rate and the cost of the loop need the device.

## Checks

[Rules and their checks](rules.md) maps the rules of this document to these checks:
[`test-api-in-production`](rules.md#source-rules), [`xctest-in-unit-tests`](rules.md#source-rules), [`swift-testing-in-ui-tests`](rules.md#source-rules), [`fixed-sleep`](rules.md#source-rules), [`debug-only-file`](rules.md#source-rules), [`gate-scripts`](rules.md#repository-rules).
