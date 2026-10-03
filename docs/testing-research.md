# Testing framework research

Research date: 2026-10-03. Scope: unit, UI, end-to-end (e2e), and screenshot
checks for the current Cost Of Live shell. This research supports the
`add-layered-testing` specification. Execution evidence belongs in the change's
`evidence.md`; framework selection is not proof that tests passed.

## Selected frameworks

| Layer | Choice | Reason and boundary |
| --- | --- | --- |
| Unit | Bundled Swift Testing | Native Swift assertions, parameterized cases, async tests, and isolated rule checks |
| UI | XCTest and XCUIAutomation | Control the installed app and check visible elements and interactions |
| E2e | XCTest and XCUIAutomation | Exercise the complete app shell across process and lifecycle transitions |
| Screenshot | Point-Free SnapshotTesting 1.19.6 with XCTest | Compare fixed HomeView renders with reviewed images and save differences |

Apple recommends Swift Testing for tests that call Swift code directly, including
unit and integration tests. UI automation and performance APIs still require
XCTest, including in the current WWDC26 guidance. Separate UI and e2e targets
make their coverage and results explicit; they do not require different engines.
[Apple: Adding tests](https://developer.apple.com/documentation/xcode/adding-tests-to-your-xcode-project),
[Apple: Migrate to Swift Testing](https://developer.apple.com/videos/play/wwdc2026/267/).

Swift Testing is included in Swift 6.0+ toolchains and Xcode 16+. Its maintainers
recommend the built-in copy. A separate package adds compilation costs and can
cause integration or runtime problems when mixed with the built-in library.
Use `import Testing` only in test code. Keep the project's tools 6.2 and Swift 6
language baseline; no `swift-testing` package dependency is needed.
[Swift Testing distributions](https://github.com/swiftlang/swift-testing/blob/main/Documentation/Distributions.md).

Swift Testing runs tests in parallel by default. Give each test its own state,
temporary files, and synthetic data. Await asynchronous work and keep UI state
on `MainActor`. A serialized suite does not exclude unrelated suites running
in parallel. Do not depend on execution order.
[Apple: Parallelization](https://developer.apple.com/documentation/Testing/Parallelization).

Do not mix XCTest assertions into Swift Testing tests for this project. Xcode
27 adds interoperability, but older package tools versions can use Limited mode,
which reports an XCTest failure inside a Swift Testing test as a warning. The
Xcode 26.6 and 27 lanes should use their own assertion APIs without relying on
that new behavior. [Apple: Interoperability](https://developer.apple.com/videos/play/wwdc2026/267/).

## Image comparison decision

Use SnapshotTesting **exactly 1.19.6**, linked only to the screenshot test target.
The upstream supports configured view/controller image strategies, trait
collections, and image differences. It warns that reference and comparison
runs must use the same Simulator. Native `XCUIScreenshot` captures and XCTest
attachments remain useful diagnostics, but capture alone is not a regression
assertion. [SnapshotTesting usage](https://github.com/pointfreeco/swift-snapshot-testing),
[Apple: Screenshot PNG data](https://developer.apple.com/documentation/xcuiautomation/xcuiscreenshot/pngrepresentation?changes=l_8&language=objc).

Version 1.19.6 includes an upstream fix for a perceptual comparison crash on
macOS 27. The project uses exact pixel comparison rather than perceptual
tolerance; the version pin also makes the test dependency reproducible.
[SnapshotTesting 1.19.6 release](https://github.com/pointfreeco/swift-snapshot-testing/releases/tag/1.19.6).

The project's stricter recording policy is deliberate: normal comparisons use
`.never`; missing references fail without creating approved baselines. Explicit
recording creates candidates for inspection. Hosted and local toolchain images
need separate profiles; a candidate recording run does not count as a passed
comparison. See [the testing procedure](testing.md).

## Alternatives considered

| Alternative | Upstream capability or requirement | Decision for this shell |
| --- | --- | --- |
| Maestro | Separate CLI; Java 17+ | Native XCTest already covers the requested Apple app flows. Another runtime adds setup without a current requirement. |
| Appium | Server, client sessions, and separately installed platform drivers | No current cross-platform automation or remote device requirement justifies this extra service and driver graph. |
| Uber iOSSnapshotTestCase | UIView/CALayer reference image comparison | A second image framework duplicates the selected strategy and adds another baseline workflow. |
| Prefire | Generates snapshot tests from previews through plugins | Five explicit render contracts do not need a generator or another build plugin. |

These are project decisions, not claims that the alternatives are defective.
Sources: [Maestro CLI requirements](https://docs.maestro.dev/maestro-cli/how-to-install-maestro-cli),
[Appium installation and drivers](https://appium.io/docs/en/latest/quickstart/install/),
[Uber snapshot project](https://github.com/uber/ios-snapshot-test-case),
[Prefire setup](https://github.com/BarredEwe/Prefire/blob/main/README.md).

## Reference project and platform limits

The local `cartory-ios` reference uses Swift Testing alongside XCTest, native
app lifecycle tests, and separate snapshot/UI golden lanes. Its verification
matrix distinguishes compilation, app execution, image comparison, and system
delivery. Reuse these evidence boundaries. Its private engine inputs, design
catalogue, and provisioned test profiles are not requirements here.

Portable unit tests can run on the Mac host. Simulator checks validate the iOS
graph separately. XCTest with XCUIAutomation is the native UI tool; the local
WatchOS SDK also exposes its application proxy. Mac and Watch app targets and
their runtime lanes still need implementation before this project can claim
support. [Apple: XCUIAutomation](https://developer.apple.com/documentation/xcuiautomation).

The app has no financial flow, ledger, persistence, or external AI service yet.
Shell lifecycle tests cannot establish those behaviors. Tablet-sized renders
cannot establish iPad interaction. Add integration tests at real adapter
boundaries when those adapters exist; no empty integration target is added now.

The pre-release data policy in `AGENTS.md` takes priority over general research
or skill advice about migrations and compatibility. Use fresh test stores;
do not add migration coverage for unreleased schemas.
