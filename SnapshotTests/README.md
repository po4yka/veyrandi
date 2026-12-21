# Shell snapshot tests

These seven XCTest cases compare hosted renders of the app shell with reviewed PNG baselines. A hosted render draws no tab bar, sidebar, toolbar items, or glass (see "Evidence limits"), so each case hosts content that the software renderer can draw. `ShellSnapshotContent` is the large title of a root. It has no toolbar, no avatar, and no root content. The avatar is the one place that shows the space, so no hosted image shows it; the root content needs a ledger session, so the installed-app UI tests check it.

| Case | Hosted content | Fixed layout | Scale | Appearance | Dynamic Type | Locale |
| --- | --- | --- | --- | --- | --- | --- |
| `testShellPhoneLight` | Overview root | iPhone 13 Pro portrait | 3 | Light | Large | `en_US_POSIX` |
| `testShellPhoneDark` | Overview root | iPhone 13 Pro portrait | 3 | Dark | Large | `en_US_POSIX` |
| `testShellPhoneAccessibility5` | Overview root | iPhone 13 Pro portrait | 3 | Light | Accessibility 5 (maximum) | `en_US_POSIX` |
| `testShellPhoneRussian` | Planning root | iPhone 13 Pro portrait | 3 | Light | Large | `ru_RU` |
| `testShellPadPortrait` | Overview root | iPad Pro 11 portrait | 2 | Light | Large | `en_US_POSIX` |
| `testShellPadLandscape` | Overview root | iPad Pro 11 landscape | 2 | Light | Large | `en_US_POSIX` |
| `testPrivacyCover` | Direct `PrivacyCover` surface, without a synthetic scene or window | iPhone 13 Pro portrait | 3 | Light | Large | `en_US_POSIX` |

Each case builds a fixed `ShellState` and hosts the content with the environment that `AppShell` gives (the shared `shellEnvironment(_:)` modifier: the state, the Hide amounts value, and the tint), UTC, and no animation. `SnapshotVerification.swift` holds the profile guard, the baseline directory, the recording flag, and the comparison for this file and for `DifferenceCardSnapshotTests`. `testPrivacyCover` compares only the production cover surface with its reviewed image. It does not exercise the scene/window integration, trigger, or native sheet coverage. The duplicate `testPrivacyCoverSheet` and its two identical baselines were retired when the cover moved above native presentation boundaries; a hosted synthetic scene cannot prove that wiring. Installed `ShellPrivacyCoverTests` prove the root and Settings cards and mutation of the sole AppShell integration.

A separate test, `testLargestTextTitleIsReadable`, uses Apple's Vision text recognition on the maximum-text render of the Overview root. It checks that the title "Overview" is readable at that size. Two more tests check the reading order of the recognized text.

`DifferenceCardSnapshotTests` adds nineteen cases for the Difference card of the `add-summary-card` change and the sentence chip. Each renders at its content size at 3x with synthetic
data, `en_GB` or `ru_RU`, UTC, and exact comparison; `docs/testing.md` lists them. One case
uses a right-to-left layout with an Arabic sentence, one case uses the Increase Contrast trait, one case sets Reduce Transparency through the environment value `_accessibilityReduceTransparency`, and one case draws the middle frame of the chip cast.

`LumenSpectrumSnapshotTests` adds fourteen cases for the spectrum, the hero mark of the Analytics root: light and dark appearance, Increase Contrast in the two appearances, an accessibility text size, and each state of its record. Each renders at a width of 350 at 3x with synthetic data. Its baselines exist only in the profile that recorded them.

`GoalMarkSnapshotTests` adds eleven cases for the goal mark of the `replace-goal-ring-with-focus` change. Six cases render the compact mark of the Overview tile at 8, 55, 99, 100, and 112 percent and with hidden amounts; five cases render the lead of the goal page at 92 percent, reached, and with hidden amounts. A hosted render draws no shader, so no case shows the film of the moment "goal reached"; `docs/testing.md` lists the cases.

`DayLineSnapshotTests` adds five cases for the day line, the hero mark of the Transactions root. Each case renders one board of nine synthetic states of `LumenDayLineMark` at a width of 362 at 3x: light, dark, Increase Contrast, the AX3 text size, and a right-to-left layout. One board for each appearance keeps the states of the mark in one reviewed image; `docs/testing.md` lists the states.

`NativeBudgetReserveSnapshotTests` adds five cases for the reserve, the mark of the main budget block of Planning. Each case renders one board of eight states at a width of 370 at 3x: light, dark, Increase Contrast in the two appearances, and the AX3 text size. Three states render the block (`NativeBudgetLeadCard`) and five render the mark with its date axis (`NativeBudgetReserve`); `docs/testing.md` lists the states. The environment value `lumenReserveStill` stops the loop of the mark, so no case shows a running light.

`RecordOriginSnapshotTests` adds five cases for the row of the record detail that names the agent that added a record: light, dark, Russian, a long name, and the long name at the AX3 text size, where the row has no symbol. Each renders the row in a system list at a width of 375 at 3x with a synthetic grant name; the list has the system row surface and not the veil.

The bundle also includes the orb image cases in `ThinkingOrbSnapshotTests` and
`ThinkingOrbSequenceSnapshotTests`. `HemSnapshotTests` adds six cases for the
mark of the net worth history; `docs/testing.md` lists them. The recording verifier owns the complete
shell, card, orb, and element mark inventory; counts must follow that actual case set.

The test target uses Point-Free SnapshotTesting **1.19.7**, exact and test-only.
This was the latest stable release checked on 2026-10-03. Tests call UIKit and
SwiftUI from the main actor. The package supports Swift Testing too; this suite
uses XCTest for image attachments and its UIKit hosting path. See the
[release](https://github.com/pointfreeco/swift-snapshot-testing/releases/tag/1.19.7)
and [package manifest](https://github.com/pointfreeco/swift-snapshot-testing/blob/1.19.7/Package.swift).

## Environment and profiles

Use the snapshot runner documented in the root `README.md`. It must validate
the profile against the selected Xcode build, SDK, iOS runtime build, Simulator
device, and host architecture before it runs the tests.

`VEYRANDI_SNAPSHOT_PROFILE` is required. Baselines are stored under
`SnapshotTests/Baselines/<profile>/`. A missing or invalid profile fails the
test. Profile names accept ASCII letters, digits, dots, underscores, and hyphens,
and start with a letter or digit. Tests select the directory; the runner verifies
the environment that the name represents.

Xcode 27 is the toolchain for both local and hosted validation. Keep iOS 26.5,
iOS 27.0, and iOS 27.2 runtime baselines in separate profiles. An iOS version label alone does not identify a runtime build. Compare
only within the same profile. Do not select the newest installed runtime or
relax image precision to accommodate an environment change. Point-Free warns
that reference and comparison need the same Simulator environment. See the
[snapshot guide](https://github.com/pointfreeco/swift-snapshot-testing#snapshot-anything).

Each case fixes the device layout, safe area, display scale, appearance, content
size, left-to-right layout, locale, and UTC time zone. The SwiftUI
transaction disables animation. Images use exact pixel comparison. The hosted views are
real app views (the root title and the privacy cover surface) and have no invented product data.

## Baseline review

Normal runs use `record: .never`. Missing baselines and changed pixels fail;
tests do not write or update reference images. Only the explicit
`VEYRANDI_RECORD_SNAPSHOTS=1` flag selects `record: .all`.

Use a separate recording run to generate candidates. A manually dispatched CI
recording job can generate candidates for the hosted profile. Download and
inspect every image before committing it. Run the normal comparison again
with recording disabled. CI generates evidence; it does not approve baselines.

SnapshotTesting reports a test failure while recording with `.all`, even when
it writes the images. Keep the candidate files and result bundle from that run.
A recording run does not establish passing regression tests. The source defines
these modes in
[SnapshotTestingConfiguration](https://github.com/pointfreeco/swift-snapshot-testing/blob/1.19.7/Sources/SnapshotTesting/SnapshotTestingConfiguration.swift)
and [AssertSnapshot](https://github.com/pointfreeco/swift-snapshot-testing/blob/1.19.7/Sources/SnapshotTesting/AssertSnapshot.swift).

Inspect text, clipping, spacing, navigation, colors, safe areas, and the large
text case. Review unexpected changes before accepting a candidate. Keep
reference images in Git and failure artifacts outside Git.

## Evidence limits

These are hosted-view renders, not screenshots of a running app. A hosted `AppShell` shows no tab content, a hosted `NavigationStack` shows no glass, no subtitle, and no menu items, and a prominent toolbar button makes the whole image transparent. So no baseline shows the tab bar, the sidebar, the toolbar, the avatar capsule, or glass. The evidence for that chrome comes from screenshots of the running app (task 13.1 of `add-app-navigation-shell`) and from manual checks. The iPad cases
render the root content at tablet sizes on the profile's Simulator; they do not establish the sidebar, iPad
interaction, rotation, or multitasking behavior. The separate `ipad` lane drives the installed app's
native navigation, rotation, and sheets. Actual window resizing and keyboard input need manual checks.
See the change's `evidence.md` for observed results and pending acceptance.

The default image strategy uses the software layer renderer. It does not prove
Metal shaders or all material and visual effects. The alternative
`drawHierarchyInKeyWindow` path needs an application host. Use native app
screenshots for system chrome and effect evidence. See the
[UIViewController strategy](https://github.com/pointfreeco/swift-snapshot-testing/blob/1.19.7/Sources/SnapshotTesting/Snapshotting/UIViewController.swift).

Native XCTest screenshot attachments preserve images for inspection; an
attachment alone does not compare an image with a baseline. See
[Apple attachment guidance](https://developer.apple.com/documentation/xctest/adding-attachments-to-tests-activities-and-issues?language=objc).
