# Proposal

## Why

The installed app opens a placeholder screen. DESIGN.md fixes five root destinations, a native tab bar on iPhone, a native sidebar on iPad, a shared toolbar, and a visible privacy action. No feature screen can be reached, tested, or reviewed in the installed app until a shell hosts it. The newest root-screens mockup and its handoff define the chrome. This change turns that chrome into native structure before any financial screen exists. Each later feature then adds one route or one root and does not change the shell core.

## What Changes

Owner decisions of 2026-10-08 (binding for this change):

- D1 Scope: the shell, the chrome, and display privacy are one change. The change has five destinations, one container for the iPhone tab bar and the iPad sidebar, and one typed navigation stack for each destination. It has a root toolbar with a leading space avatar, a context item, a More menu, and a labeled Add button. It has a Settings sheet host, an Add sheet host, Search on Transactions, and an Ask AI page that is pushed in the Analytics stack. It has an app-wide Hide amounts setting and a cover for the app switcher.
- D1 refusal-only surfaces: the Add sheet content, the Ask AI page, and the Search results show an honest "not available yet" state. These three surfaces are `refusal-only`. They do not close F-001, J-001, F-162, or F-013.
- D2 Settings and spaces: the leading avatar (the space monogram) opens the Settings sheet on every root. A space menu at the title and subtitle position lists the active space with a checkmark and a Settings command. Space switching, New space, and Join are not shown, because spaces do not persist yet. No disabled placeholder replaces them. One in-memory space exists. The App composition supplies it.
- D3 Hide amounts: one app-wide flag lives in memory and resets on relaunch. The SwiftUI environment carries it. When amounts are hidden and the scene is not active, an opaque cover shows the app name only. The flag uses no `UserDefaults` and no `AppStorage`, so `PrivacyInfo.xcprivacy` does not change.
- D4 Not in this change: a controls kit (lead sheet, section header, row shell, chips), persistence, first-launch setup, and space create, switch, or join. Also out of scope are app lock and Face ID, entry forms, Customize Overview, and appearance pickers. Widgets, intents, keyboard shortcuts, detail pages other than Ask AI, and financial values or fixtures on any root are out of scope too.

Changes:

- Add the `app-shell` contract. It covers the `RootDestination` identities with English and Russian titles, the container for iPhone and iPad, and independent navigation state for each destination. It covers the shared toolbar and menus, the Add, Settings, and Ask AI hosts, Search on Transactions, and honest empty roots. It covers the app-wide Hide amounts setting, the privacy cover, accessibility labels and identifiers, and the tint and glass rules.
- Add shell code to `Sources/VeyrandiUI` in the folders `Shell`, `Chrome`, `Destinations`, `Sheets`, and `Privacy`. Add a tint color set in `Resources/Colors.xcassets`. `App/VeyrandiApp.swift` becomes a thin composition root. It creates the shell state with the in-memory space and shows `AppShell`.
- **BREAKING** Delete `HomeView`, its two catalog strings, its tests, and its ten image baselines. The pre-release policy forbids a compatibility copy.
- Add the Swift Testing target `VeyrandiShellTests`. Rewrite `UITests/LaunchTests.swift` and `E2ETests/AppLifecycleTests.swift` for the shell. Replace `SnapshotTests/HomeSnapshotTests.swift` with shell snapshot tests. Update the recording case set and its counts in `tools/verify_recording.py` and its test.
- Write a Russian launch test first. If system-owned strings stay English, declare Russian for the application bundle.
- Modify the requirements of `test-validation`, `development-workflow`, and `typography` that name the home screen.
- Record owner decisions D2 and D3 in DESIGN.md, and the D3 cover scope in the F-077 document.

## Capabilities

### New Capabilities

- `app-shell`: the native app shell. It covers the root destinations, the adaptive container, and per-destination navigation state. It covers the root toolbar and menus, the Add, Settings, and Ask AI hosts, and Search on Transactions. It also covers honest empty roots, the Hide amounts setting, the privacy cover, shell strings, accessibility, tint, and glass.

### Modified Capabilities

- `test-validation`: "Real shell lifecycle coverage", "Reviewed image comparisons", "Readable empty state at maximum text size", and "Identifier-based bounded shell assertions" name the home screen. They now name the app shell. "Evidence and coverage limits" keeps its text, because its word "shell" now means the app shell.
- `development-workflow`: "Shell strings use the package catalog" now names the shell destinations and chrome instead of the home screen.
- `typography`: "Local Geist content" and "Semantic text scaling" name the home screen. They now name the shell titles and empty states.

## Impact

- New code in `Sources/VeyrandiUI` (pure model and iOS-only views), one color set, and 24 new catalog entries with English and Russian values. No new production module and no new dependency.
- New test target `VeyrandiShellTests` in `Package.swift`, `project.yml`, the scheme, `tools/test-ios.sh`, and `docs/testing.md`. Changed UI, E2E, and snapshot tests. Deleted `HomeView` baselines. New shell baselines for the profiles `xcode27-ios26.5` and `xcode27-ios27`. The tracked Xcode project is regenerated.
- Changed tooling: `tools/verify_recording.py`, `tools/tests/test_recording_result.py`, `tools/test-swift-lsp.mjs`, and `config/coverage-floor.json` (only if the measured coverage rises).
- Updated documents: `DESIGN.md`, `docs/features/experience/f-077-private-display-lock.md`, `docs/testing.md`, `docs/testing-research.md`, `README.md`, `SnapshotTests/README.md`, `docs/architecture.md`, `docs/architecture/application-structure.md`, and `docs/architecture/module-contracts.md`.
- No new dependency, data, permission, or entitlement. The privacy manifest and the Info.plist usage keys do not change. The application bundle may declare Russian as a localization if the first Russian launch test needs it.
- `refusal-only`: the Add sheet content, the Ask AI page, and the Search results only refuse. They are labeled `refusal-only`. They never close F-001, J-001, F-162, F-013, or any other feature item. The follow-up work for each stays open.
- Out of scope: everything in D4, the lock cover with authentication, any persistence of shell state, space switching, multiple windows, and the macOS and watchOS chrome. The privacy cover and the Hide amounts state do not claim to complete F-077.
- Review follow-up: add installed-app regression checks for one scene/window privacy cover over roots and native sheets, an explicit iPad UI lane, and deterministic accessibility focus requests after sheet dismissal. Inspect native toolbar ink after the Harbor change. Hosted image tests still do not prove system chrome; running-app checks provide that evidence. VoiceOver speech and observed VoiceOver focus require a physical device and remain unverified when only Simulator is available.

The follow-up also sizes the CI semantic-analysis and job time limits from the observed full 713-file run. It keeps all checks and the four analysis groups.

All six repository Xcode entrypoints explicitly limit compiler workers to four. Command-routing red/green verifies the actual arguments without compiling source or changing native test assertions. This correction preserves the machine-wide gate and does not claim to resolve Simulator appearance delivery.

Coverage failure diagnostics preserve the existing combined seven-bundle JSON before verification and include it in the always-run CI artifact upload. The verifier prints exact production line counts. The floor and coverage algorithm remain unchanged; this evidence boundary does not claim to resolve the hosted missing-line deficit.

Rotating fixtures normalize their dedicated Simulator to Portrait before work and return to canonical Portrait after work. A native cleanup regression covers the observed Unknown boundary after four iPad or three phone poses. The speculative original-pose mapper is removed because actual upside-down pixels can carry up metadata. Original Unknown/upside-down physical-pose preservation is outside this fixture promise; app rendering, OCR, color and real appearance assertions remain unchanged.

Concurrent shared coverage uses SDK-verified atomic profile counters in test builds. Repeated full-suite checks retain all cases, worker limits, and the floor while checking exact counts and impossible counter underflow. This instrumentation correction changes no financial source or native rendering and adds no tests to raise a percentage.

A separate deterministic integration regression covers pre-existing invalid HTTP completion before continuation registration. It asserts the existing typed failure instead of depending on late cancellation callbacks. It changes no production behavior and does not resolve the remaining derived coverage-mapping diagnostic.

Normal Simulator commands verify actual xcresult counts before reporting success. The dedicated iPad lane also requires its ten known passed cases. Empty, skipped, or incomplete successful Xcode commands fail validation, with unique JSON sidecars retained for diagnosis. Recording keeps its separate expected-failure boundary.

Apple CI initializes only its newly booted owned phone with one live CLI Dark→Light cycle and retains actual Settings screenshots before terminating Settings. Strict application canvas tests remain the delivery oracle. A separate fifty-minute phone capacity accommodates the observed unfinished full flow without changing cases, assertions or diagnostics. The preflight is an experiment until exact-head native acceptance; it does not erase the previous five mode failures.

The observed largest-English phone landscape root initially hides part of its description below the viewport and behind the tab bar. Its existing ContentUnavailableView already exposes a native ScrollView. Installed regressions will first prove whether native scrolling can reach each complete target inside the unobscured viewport, retaining centered fitting content, navigation and every existing text size. A production correction is needed only if that public reachability test fails; no nested scroll wrapper is assumed. Separate native Russian line hyphenation and OCR case recognition failures remain diagnosis; this slice will not alter their oracle or the localized phrases.

The follow-up also corrects native toolbar packing on smaller iPads: move More beside the avatar at regular width, remove the fixed spacer, and keep Context and Add at the trailing edge. Compact width keeps More at the trailing edge. Transactions keeps one custom Search trigger and places the native searchable field in the navigation drawer. This uses one API path for iOS 26 and 27 and preserves sidebar adaptation.

Normal Apple CI also runs the dedicated 11-inch iPad lane after the full phone gate so the regular-width toolbar regression is protected in automation. Both devices belong to the same validation job and use the fixed iOS 27 runtime; recording remains separate.

Active Search has one native cancellation control in place of the root toolbar. The shell supplies its native Close action with `shell.search.close` only when the horizontal size class is regular and the device interface idiom is iPad. This is the regular tablet container whose native search field supplies no cancellation control. During Search, compact iPad windows and all iPhones have empty app toolbar content and use their sole native field cancellation control. The shell retains avoidHidingContent to keep the regular-iPad Close visible. The automatic-presentation candidate was rejected because it hid that Close on the iPad. Cancellation dismisses the native interface, clears its query, and returns to the Transactions root with the system English and Russian labels. Installed regression checks require exactly one cancellation Button at both widths and repeated search on both supported runtimes; wide-phone landscape remains required. There is no runtime-version branch, UIKit search-control manipulation, or new dependency. The combined container policy remains a candidate until these checks pass.

The privacy correction uses one AppShell-owned scene/window integration above all native sheet presentation boundaries. It replaces the separate sheet cover without dismissing or recreating sheets. The whole application card stays opaque and uniform outside its app name, including while Settings is open. The renderer and its observers belong only to the connected window; cleanup restores its prior accessibility state. Trigger, immediate appearance, fade removal, and Reduce Motion remain unchanged. Removing the sole root integration must fail both installed privacy regressions, and restoring it must make both pass. No redundant cover is kept for the previous two-call mutation test.

Hosted privacy coverage renders the existing PrivacyCover surface directly. The duplicate hosted SheetScaffold privacy case and its two identical reference PNGs are retired: a synthetic scene phase cannot prove the new native window boundary. Existing direct-cover baselines remain unchanged; installed E2E owns native root/sheet coverage and sole-root mutation. Recording inventories must follow the actual shell, card, and orb case set.


The rendered-text oracle will compare semantic completeness while retaining exact canonical AX labels and full native pixel captures. Only Unicode lowercase and independently observed line-end hyphen continuation are equivalent. The pure test-support normalizer has no expected phrase and preserves ellipsis, missing text, other punctuation and confusables. This corrects the observed Vision case error and legitimate native wrapping without changing app strings, typography, language correction, geometry or appearance checks.


Native scroll-limit evidence shows blank AX leading can extend behind chrome while every title glyph remains visible. The root regression therefore verifies the complete canonical phrase inside the visible Vision ROI, retaining the full original element capture and geometry. The original PNG orientation, semantic completeness, appearance, opacity and missing-text rejection remain unchanged; no image engine or source padding is introduced.


The actual PR merge checkout completed 1,591 Python checks in 9 minutes 44 seconds before its ten-minute source-check limit interrupted newly started Swift compilation. The source step will allow fifteen minutes for the unchanged complete command. This is capacity for the current checkout, not a coverage or app behavior correction; every assertion, worker limit, measurement and other CI budget remains unchanged.

Preserve compact test evidence before the full SDK artifact upload. The de2d7846 upload reached its five-minute limit after transferring 243 MB and created no artifact. Keep the full upload contents, action and retention unchanged, add a separate always-run compact upload, and export original PNG/TXT attachments by exact failed SDK test identities. Print bounded actual failure metadata to the console when normal-result verification fails. No application behavior, assertion, selection or time budget changes.

After a second completed test run hit the same full-upload five-minute cut, allocate ten minutes only to that full transfer. Preserve all gates, files and conditions; successful Source/native results remain distinct from the failed overall artifact receipt until normal CI finishes.

Bound the integrated parallel Python source-check runner to four workers and reject empty discovery. Preserve all discovered test IDs, batching and failure/import-error/missing-worker-result handling; this gates the same complete Source and native validation flow without changing app behavior.

## App shell spec notes

Synced on 2026-11-02: the app-shell requirements of this change were copied into `openspec/specs/app-shell/spec.md` before this change was complete, so that later changes can modify them. They are now MODIFIED requirements with the same text.

Placement supersession (2026-10-16): Only the placement clauses and placement-specific scenario wording of “Active space is visible”, “Root toolbar”, and “Space menu” in the app-shell delta are superseded by the complete MODIFIED requirements in [fix-native-root-header-composition](../fix-native-root-header-composition/specs/app-shell/spec.md), following the owner-approved native header decision in DESIGN.md. Other clauses and scenarios remain unchanged. The earlier placement wording is retained for historical context.
