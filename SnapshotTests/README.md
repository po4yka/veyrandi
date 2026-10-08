# Home snapshot tests

These five XCTest cases compare `HomeView` renders with reviewed PNG baselines:

| Case | Fixed layout | Scale | Appearance | Dynamic Type |
| --- | --- | --- | --- | --- |
| iPhone light | iPhone 13 Pro portrait | 3 | Light | Large |
| iPhone dark | iPhone 13 Pro portrait | 3 | Dark | Large |
| iPhone large text | iPhone 13 Pro portrait | 3 | Light | Accessibility 5 (maximum) |
| iPad portrait | iPad Pro 11 portrait | 2 | Light | Large |
| iPad landscape | iPad Pro 11 landscape | 2 | Light | Large |

A sixth test uses Apple's Vision text recognition on the maximum-text render.
It checks that the full empty-state title is readable instead of truncated.

`DifferenceCardSnapshotTests` adds thirteen cases for the Difference card of the
`add-summary-card` change. Each renders at its content size at 3x with synthetic
data, `en_GB` or `ru_RU`, UTC, and exact comparison; `docs/testing.md` lists them.

The test target uses Point-Free SnapshotTesting **1.19.6**, exact and test-only.
This was the latest stable release checked on 2026-10-03. Tests call UIKit and
SwiftUI from the main actor. The package supports Swift Testing too; this suite
uses XCTest for image attachments and its UIKit hosting path. See the
[release](https://github.com/pointfreeco/swift-snapshot-testing/releases/tag/1.19.6)
and [package manifest](https://github.com/pointfreeco/swift-snapshot-testing/blob/1.19.6/Package.swift).

## Environment and profiles

Use the snapshot runner documented in the root `README.md`. It must validate
the profile against the selected Xcode build, SDK, iOS runtime build, Simulator
device, and host architecture before it runs the tests.

`VEYRANDI_SNAPSHOT_PROFILE` is required. Baselines are stored under
`SnapshotTests/Baselines/<profile>/`. A missing or invalid profile fails the
test. Profile names accept ASCII letters, digits, dots, underscores, and hyphens,
and start with a letter or digit. Tests select the directory; the runner verifies
the environment that the name represents.

Xcode 27 is the toolchain for both local and hosted validation. Keep iOS 26.5
and iOS 27 runtime baselines in separate profiles. An iOS version label alone does not identify a runtime build. Compare
only within the same profile. Do not select the newest installed runtime or
relax image precision to accommodate an environment change. Point-Free warns
that reference and comparison need the same Simulator environment. See the
[snapshot guide](https://github.com/pointfreeco/swift-snapshot-testing#snapshot-anything).

Each case fixes the device layout, safe area, display scale, appearance, content
size, left-to-right layout, `en_US_POSIX` locale, and UTC time zone. The SwiftUI
transaction disables animation. Images use exact pixel comparison. The view is
the real app view and has no invented product data.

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
[SnapshotTestingConfiguration](https://github.com/pointfreeco/swift-snapshot-testing/blob/1.19.6/Sources/SnapshotTesting/SnapshotTestingConfiguration.swift)
and [AssertSnapshot](https://github.com/pointfreeco/swift-snapshot-testing/blob/1.19.6/Sources/SnapshotTesting/AssertSnapshot.swift).

Inspect text, clipping, spacing, navigation, colors, safe areas, and the large
text case. Review unexpected changes before accepting a candidate. Keep
reference images in Git and failure artifacts outside Git.

## Evidence limits

These are hosted-view renders, not screenshots of a running app. The iPad cases
render tablet layouts on the profile's Simulator; they do not establish iPad
interaction, rotation, or multitasking behavior. UI and end-to-end tests cover
those flows separately.

The default image strategy uses the software layer renderer. It does not prove
Metal shaders or all material and visual effects. The alternative
`drawHierarchyInKeyWindow` path needs an application host. Use native app
screenshots for system chrome and effect evidence. See the
[UIViewController strategy](https://github.com/pointfreeco/swift-snapshot-testing/blob/1.19.6/Sources/SnapshotTesting/Snapshotting/UIViewController.swift).

Native XCTest screenshot attachments preserve images for inspection; an
attachment alone does not compare an image with a baseline. See
[Apple attachment guidance](https://developer.apple.com/documentation/xctest/adding-attachments-to-tests-activities-and-issues?language=objc).
