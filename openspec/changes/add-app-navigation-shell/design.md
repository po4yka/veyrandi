# Design

## Context

See proposal.md and specs/app-shell/spec.md. The app opens `HomeView` through `App/VeyrandiApp.swift`. `VeyrandiUI` holds `HomeView`, `VeyrandiTypography`, and the summary card. `VeyrandiUI` depends on `VeyrandiCore` only. The deployment floor is iOS 26.0 with Swift 6 strict concurrency. Local builds use Xcode 27.0 and the iOS 27 SDK.

Facts checked locally on 2026-10-08. A "probe" is a compile probe from the research reports in `.local-output/research/app-shell/`. Those reports are not tracked in Git. Task 2.6 repeats the compile check with real code and records the result in `evidence.md`.

- Toolchain: `xcodebuild -version` reports Xcode 27.0, build 27A266a. The SDK interface files of SwiftUI and SwiftUICore contain `Tab(value:role:content:label:)`, `tabViewSidebarHeader`, `defaultAdaptableTabBarPlacement`, `ToolbarItemPlacement.largeSubtitle` and `.subtitle`, and `ToolbarSpacer`. They also contain `ButtonRole.close`, `navigationSubtitle(Text)`, `searchable(text:isPresented:placement:prompt:)`, `searchToolbarBehavior(.minimize)` (iOS 26.0), `TabContent.accessibilityIdentifier`, and `@Entry`. `ScenePhase` is `Sendable`.
- A probe compiled the tab, navigation, toolbar, sheet, search, scene-phase, and environment APIs of this design at the iOS 26.0 floor. It used `-warnings-as-errors` and no `#available`. `Tab(role: .prominent)`, `defaultTabBarPlacement`, `topBarPinnedTrailing`, and `ToolbarOverflowMenu` need iOS 27. The design uses none of them. APIs of iOS 27.1 are not in the installed SDK.
- `TabView` without a `selection:` binding cannot hold `Tab(value:)`. `TabView(selection:)` with a plain content closure, and `.tabItem`, are soft-deprecated and are not used. `NavigationPath` is not `Sendable`. A typed `[Route]` array is `Sendable` when `Route` is, and tests can read it.
- `swift test` compiles `VeyrandiUI` for macOS 26. Toolbar placements such as `topBarLeading` and `largeSubtitle`, `.sidebarAdaptable`, and `navigationBarTitleDisplayMode` are not available there.
- `Package.swift` sets no default isolation, so package code is nonisolated by default. `project.yml` sets warnings as errors. SwiftLint is strict. The file limit is 400 lines, the type limit is 200, the function limit is 50, and the closure limit is 40. Types may nest one level. Suppressions and deferred-work comments are not allowed. Identifiers need three or more characters.
- Coverage: `config/coverage-floor.json` holds 96.45. The last measurement is 96.46. The margin is 0.01 points. `tools/verify-coverage.py` counts only files under `Sources/`. Task 7.4 measured the report: it covers one test binary and holds sources of `VeyrandiCore` and `VeyrandiApplication` only, so no file of `VeyrandiUI` counts in the percentage. The exact value is 96.4557 (18 397 of 19 073 lines), and the printed 96.46 is its rounded form.
- The host app declares only `en` (`knownRegions = (Base, en)`). No launched-app test uses Russian. `VeyrandiTypography.localizationBundle` is used only by `HomeView` and its tests. `Localizer` (internal, in `SummaryCard/`) resolves a `String` for a locale from the package catalog.
- The privacy manifest declares no tracking, no collected data, and no accessed API types. The Info.plist has no usage description.
- Symbol availability, read from `name_availability.plist` of CoreGlyphs: the mockup symbol for Capital, `building.classical.columns`, needs iOS 27.0. The app floor is iOS 26.0, and the owner keeps an iOS 26.5 snapshot profile. The other four tab symbols need iOS 13 or 14. `building.columns` needs iOS 14.0.
- Tint: DESIGN.md section 9 records the owner decision of 2026-10-08 that Harbor is the default palette, with the tint #1F6F7F in the light appearance and #4FB0BF in the dark appearance. The design index lists the dark ink #062A30 on the dark tint. The branch started with Lagoon deep #4358D8 and a provisional dark #667CFF, and moved to Harbor when main (eb6a1874) was merged (decision 14). The change rebuild-color-system replaces fixed hex values with the default palette of the color token source `docs/design/color-tokens.json`.
- `tools/verify_recording.py` expects `len(CASES) + 1` tests and one passed test. The snapshot bundle at the start of this change has 21 tests: 13 card images, 5 Home images, and 3 tests that pass in record mode (`testLargestTextTitleIsReadable` and two `testRecognizedText...` helper tests). The script already rejects a recording at the start of this change.
- The mockup (`docs/design/mockups/root-screens.html` and its handoff; both are committed at the base commit, and main has changed them since) has five tabs with the symbols used below. It has a global pushed-page slot that a tab change drops. Its eye glyph never changes with the state. Its Ask AI page has an in-content back button. The shell does not copy these three defects. The mockup shows no iPad layout.

Task 2.6 ran the runtime spike on the dedicated Simulators (iPhone iOS 27.0, iPhone iOS 26.5, and iPad iOS 27.0). Its results are in decision 20 and in `evidence.md`, and the decisions below carry the amendments that they required. The look of Liquid Glass and the time of the cover against the system snapshot still need the manual checks of group 16.

## Goals / Non-Goals

**Goals:**

- One container, one pure navigation model, and one shared toolbar that every later feature screen uses without a change to the shell core.
- Every scenario of the spec is proved at the lowest layer that can observe it. Decision logic lives in pure types that Swift Testing covers fully.
- No drop of the coverage floor, no new dependency, and no new permission.

**Non-Goals:**

- Persistence or restoration of shell state. The route types are `Codable`, so a later `SceneStorage` mirror is a small change.
- A reset policy for a space change. Spaces cannot change yet. The change that adds switching defines the reset.
- Tab re-tap behavior and tab bar minimizing. They use native behavior and are not specified.
- A typed list of More commands. One command exists. The first feature that adds a second command adds the list.
- Multiple windows. The app declares one scene: `App/Info.plist` (the `INFOPLIST_FILE` of the app target, merged with the generated keys) holds the scene manifest with `UIApplicationSupportsMultipleScenes` set to `false`, and the built Info.plist shows `false`, so an iPad offers one window of the app (Split View and Slide Over still work). The generated manifest (`INFOPLIST_KEY_UIApplicationSceneManifest_Generation`) always writes `true` and reads no setting for this key: the build setting `INFOPLIST_KEY_UIApplicationSupportsMultipleScenes` left the built plist at `true`, so the file is needed. Before this fix, the manifest allowed several scenes that would share one shell state. A later change that enables multiple windows creates the selection, the stacks, and the sheet for each scene. The Hide amounts flag stays app-wide.
- A controls kit, `TabSection`, tab customization, a bottom accessory, an Add zoom transition, iPad keyboard shortcuts, the macOS chrome, and every API of iOS 27.

## Decisions

### 1. Placement and files

All shell code lives in `Sources/VeyrandiUI`. `App/VeyrandiApp.swift` creates the shell state with the in-memory space and shows `AppShell`. No new production module and no new dependency are added, because `AGENTS.md` allows a module only for a current use case. Folders and files:

| Folder | Files | Content |
| --- | --- | --- |
| `Shell/` | `RootDestination.swift`, `ShellRoute.swift`, `ShellState.swift`, `ShellSpace.swift`, `ShellTint.swift`, `AppShell.swift`, `DestinationStack.swift`, `ShellRouteView.swift` | Pure model; the tint asset name; the container; the stack of one destination; the route switch |
| `Chrome/` | `RootChrome.swift`, `RootToolbar.swift`, `SpaceAvatarButton.swift`, `SpaceMonogram.swift`, `SpaceMenu.swift`, `MoreMenu.swift`, `ContextItem.swift`, `AddButton.swift`, `ShellText.swift` | One modifier that adds title, subtitle, and toolbar to a root; its parts (`SpaceMonogram` is the disc of the avatar and of the sidebar header; the avatar button fills it with the tint, and the header, which is not a control, fills it with the neutral secondary fill, because the tint marks controls and selection only); the text helper |
| `Destinations/` | `OverviewRoot.swift`, `TransactionsRoot.swift`, `PlanningRoot.swift`, `CapitalRoot.swift`, `AnalyticsRoot.swift`, `RootEmptyState.swift`, `AskAIPage.swift` | Five root views, their shared empty state, and the Ask AI page |
| `Sheets/` | `SheetScaffold.swift`, `AddSheet.swift`, `SettingsSheet.swift` | The shared sheet frame and the two sheets |
| `Privacy/` | `AmountsHidden.swift`, `PrivacyCoverPolicy.swift`, `PrivacyCover.swift` | The environment key, the pure policy, the cover view and its modifier |
| `Resources/` | `Colors.xcassets` with the color set `ShellTint` | The tint |

Every view file is inside `#if os(iOS)` (decision 15). Each file stays far below the lint budgets.

### 2. Pure model

All types below are `Sendable` value types except `ShellState`. They compile on iOS and macOS. Public values follow the existing style: hand-written `public init`, `Hashable`, and short `///` comments. The architecture contract fixes them as `public`, because `ShellState` exposes them. Narrowing them is an open question.

```swift
public enum RootDestination: String, CaseIterable, Hashable, Codable, Sendable {
    case overview, transactions, planning, capital, analytics
    public var titleKey: String                      // English catalog key, for example "Overview"
    public var symbolName: String
    public var accessibilityIdentifier: String       // "shell.tab." + rawValue
    public var contextCommand: ContextCommand
}
public enum ContextCommand: Hashable, Sendable { case amounts, search, askAI }
public enum AnalyticsRoute: Hashable, Codable, Sendable { case askAI }
public enum ShellRoute: Hashable, Codable, Sendable {
    case analytics(AnalyticsRoute)
    public var destination: RootDestination { get }  // home destination of the route
}
public enum ShellSheet: String, Identifiable, Hashable, Sendable { case add, settings }
public struct ShellSpace: Hashable, Sendable {
    public let name: String
    public var monogram: String { get }              // first Character of name, no case change; "" for ""
    public static func personal(locale: Locale) -> ShellSpace
}
enum ShellTint { static let assetName = "ShellTint" }
```

The values of the destinations are fixed by the spec and the mockup, with one change for Capital:

| Destination | English / Russian title | SF Symbol | Identifier | Context command |
| --- | --- | --- | --- | --- |
| `overview` | Overview / Обзор | `square.grid.2x2` | `shell.tab.overview` | `amounts` |
| `transactions` | Transactions / Операции | `list.bullet.rectangle` | `shell.tab.transactions` | `search` |
| `planning` | Planning / Планирование | `calendar.badge.clock` | `shell.tab.planning` | `amounts` |
| `capital` | Capital / Капитал | `building.columns` | `shell.tab.capital` | `amounts` |
| `analytics` | Analytics / Аналитика | `chart.bar.xaxis` | `shell.tab.analytics` | `askAI` |

The mockup draws `building.classical.columns` for Capital. That name needs iOS 27.0, so on the iOS 26 floor the tab icon would be blank, and the iOS 26.5 snapshot profile would record the blank icon. The design uses `building.columns` (iOS 14.0). The evidence notes the deviation from the mockup.

The mockup draws a filled symbol for the selected tab only. The system tab bar does not do this: it draws the fill variant of every tab symbol that has one (the grid, the list, and the building), selected or not, and it shows the selection with the tint and a highlight capsule (decision 20). The shell does not choose symbol variants. `ContextCommand` has internal members that the chrome and the tests read: `titleKey(amountsHidden:)`, `symbolName(amountsHidden:)`, and `accessibilityIdentifier`.

| Command | Title (en) | Symbol | Identifier |
| --- | --- | --- | --- |
| `amounts`, amounts shown | Hide amounts | `eye.slash` | `shell.toolbar.amounts` |
| `amounts`, amounts hidden | Show amounts | `eye` | `shell.toolbar.amounts` |
| `search` | Search | `magnifyingglass` | `shell.toolbar.search` |
| `askAI` | Ask AI | `sparkles` | `shell.toolbar.askAI` |

A symbol shows the action that the next activation performs, as the mockup More item does. The toolbar item follows the same rule, so it does not repeat the mockup defect of a fixed glyph. The `search` item is a custom toolbar item with this identifier: it sets the presentation state of the native search field of Transactions (decision 8).

The model has no `title(locale:)` function. The views read `titleKey` through `Text(LocalizedStringKey(titleKey), bundle:)`. A function that resolves a title would exist only for tests, and it would test another lookup path than the one that ships. `ShellCatalogTests` checks every key through `Localizer`. The Russian UI tests check the path that ships.

`ShellSpace.personal(locale:)` is the one in-memory space. The App composition calls it, so the default name "Personal" or "Личное" comes from the package catalog and not from a string in the app target. A later change that persists spaces removes it. `ShellSpace` is a presentation value and not the Core `Space` entity, because spaces do not persist yet.

### 3. State ownership and concurrency

```swift
@MainActor @Observable
public final class ShellState {
    public var selection: RootDestination
    public private(set) var paths: [RootDestination: [ShellRoute]]
    public var sheet: ShellSheet?
    public private(set) var amountsHidden: Bool
    public let space: ShellSpace
    public init(space: ShellSpace)                    // Overview selected, no stack, no sheet, amounts shown
    public func path(for destination: RootDestination) -> [ShellRoute]
    public func setPath(_ path: [ShellRoute], for destination: RootDestination)
    public func open(_ route: ShellRoute)
    public func present(_ sheet: ShellSheet)
    public func setAmountsHidden(_ hidden: Bool)
    public func toggleAmounts()
}
extension EnvironmentValues { @Entry public var amountsHidden: Bool = false }
```

- `open(_:)` sets `selection` to `route.destination` and appends the route to that stack unless the same route is already on top. It changes no other stack and does not dismiss a sheet.
- `setPath(_:for:)` replaces one stack. It is the `NavigationStack` binding setter. It keeps only the routes whose `destination` is the given destination. A `NavigationLink(value:)` of another destination would otherwise show its page inside the wrong tab. Selecting a destination never writes a path.
- Note (2026-10-17, change adopt-typed-shell-routes): every page pushed inside a destination stack is a `ShellRoute`, including the Overview drill-downs, the Planning, Capital and Analytics details, and the pages that several roots reach. `present(_:from:)` records the presenting control and the top route, so the focus return works from a pushed page too. Per-destination presentation state (the Overview month and the Transactions query, filters, search presentation and selection) lives in `ShellState`.
- A typed array replaces `NavigationPath`. `NavigationPath` is not `Sendable`, tests cannot read it, and its codable form fails when one element is not `Codable`. Routes carry stable identifiers only and never a copied record.
- `setAmountsHidden(_:)` is the one writer of `amountsHidden`. `toggleAmounts()` calls it with the opposite value. The Settings switch uses a `Binding` whose setter calls `setAmountsHidden`. A setter that toggled would flip the state when SwiftUI sets the current value again. A later feature that must clear a numeric search or a typed amount when amounts hide attaches that work to `setAmountsHidden`.
- `space` is a `let`. The change that adds space switching makes it a `var` and adds the reset policy.
- State lives in the model and not in the views. The system can rebuild the tab content on a size-class change, and the selection and every stack survive.
- `VeyrandiApp` owns the state with `@State`. `AppShell` takes it in `init` and injects it with `.environment(state)`. Leaf views read `@Environment(ShellState.self)` and the plain `\.amountsHidden` value.
- Default isolation is nonisolated. `ShellState` is explicitly `@MainActor`. Pure types and `PrivacyCoverPolicy` functions are `nonisolated`. The change has no `Task`, no timer, no `@unchecked Sendable`, and no `nonisolated(unsafe)`.

Alternatives: one router object for each destination (more objects, and a cross-destination push has to coordinate them). One `DestinationPaths` struct (the dictionary is simpler and `Codable` for free). A `UserDefaults` flag for Hide amounts (it needs a privacy manifest entry, and decision D3 excludes it).

### 4. One container

`AppShell` is a `TabView(selection:)` with five `Tab(value:)` items built with `ForEach(RootDestination.allCases)`. It uses `.tabViewStyle(.sidebarAdaptable)` and `.defaultAdaptableTabBarPlacement(.sidebar)`. `tabViewSidebarHeader` shows the monogram and the space name. Each tab holds one `NavigationStack`. The root holds one `sheet(item:)`. The modifier order puts `.environment` and `.tint` outside `.sheet`, because an environment value reaches only the descendants of its modifier.

```
VeyrandiApp  (@State ShellState)
  AppShell
    TabView(selection: state.selection)  .sidebarAdaptable
      Tab(value: destination) x 5  -> DestinationStack
        NavigationStack(path: state.paths[destination])
          root view  (+ first scrollable space header; rootChrome: title, toolbar)
          navigationDestination(for: ShellRoute.self) -> ShellRouteView -> AskAIPage
    sheet(item: state.sheet) -> SheetScaffold -> AddSheet | SettingsSheet
    privacyCover(state: state) -> owned scene/window renderer above native sheets
```

- The tab label uses the closure form: `Label { Text(LocalizedStringKey(titleKey), bundle:) } icon: { Image(systemName:) }`. A convenience initializer such as `Tab("Overview", systemImage:)` resolves its key in the main bundle and is not used.
- `TabContent.accessibilityIdentifier` sets the tab identifier. The spike shows that it reaches the iPhone tab bar button and the iPad sidebar row on iOS 27.0. On iOS 26.5 the iPhone tab bar buttons expose no identifier at launch, for the `Tab` modifier, for an identifier on the label, for the title form of `Tab`, and for the `tabBarOnly` style alike. The identifier appears only after the first search activation in the same process. The shell sets the identifier in every case. Tests find a tab by position and label on every runtime, and the identifier is proved at the model layer (decision 20).
- On iPhone the system shows a bottom tab bar. On iPad it shows the sidebar by default, and the person can switch to the top bar. The shell never swaps `TabView` and `NavigationSplitView` on a size class, because a swap destroys identity and state.
- Tab re-tap, tab bar minimizing, and restoration use native behavior.

Alternatives: a `NavigationSplitView` on iPad and a `TabView` on iPhone, chosen by size class (a swap destroys identity and stack state). The soft-deprecated `.tabItem` form (a new use of a deprecated API). `defaultTabBarPlacement(.sidebar)` for the iPhone (iOS 27 only, and the iPhone needs the bottom bar).

### 5. Routes and stacks

Each tab holds `NavigationStack(path:)` with a `Binding` that reads `state.path(for:)` and writes `state.setPath(_:for:)`. The root view of the stack has one `.navigationDestination(for: ShellRoute.self)` that returns `ShellRouteView(route:)`. `ShellRouteView` is one `switch`. For this change it has one branch, `.analytics(.askAI)`, which returns `AskAIPage`. The Ask AI toolbar item calls `state.open(.analytics(.askAI))`, so one code path serves Analytics and any other destination.

### 6. Toolbar, space menu, and avatar

> Historical placement scope: Original toolbar-subtitle measurements remain historical. The owner-approved 2026-10-16 native header placement is recorded in [fix-native-root-header-composition](../fix-native-root-header-composition/design.md); exact visibility qualification is recorded in [correct-native-validation-execution](../correct-native-validation-execution/design.md).

`RootChrome` sets the native large title and toolbar. The concrete `NativeRootHeader` composes the existing app-provided content with the space Menu below the root environment boundary. List roots use a native Section header; Overview keeps its scroll composition. The original Menu publishes exact viewport visibility through a private preference to RootChrome. `RootToolbar` adds the plain inline subtitle only after complete viewport exit, without an environment override or duplicate Menu. `RootToolbar` is one shared `ToolbarContent`:

1. `ToolbarItem(.topBarLeading)`: `SpaceAvatarButton`. It is a 32 pt tinted disc with the monogram. The disc scales with `@ScaledMetric`. Without `sharedBackgroundVisibility` the system draws a glass capsule (65 by 44 points) around the disc, as the mockup does, so the shell does not hide the shared background. XCUITest reports a 56 by 36 point frame for the button inside the capsule, and a label frame of 44 by 44 points does not raise the height (decision 20), so the shell sets no frame on the label. It presents `.settings`. Its label is "Settings · <space>". The fallback `sharedBackgroundVisibility(.hidden)` draws the plain disc without glass and stays available for the visual review of task 16.10.
2. `ToolbarItem(.topBarTrailing)` holds `ContextItem`. Amounts calls `toggleAmounts()`. Search follows decision 8. Ask AI calls `open`.
3. `ToolbarItem` holds `MoreMenu`, a `Menu` with the `ellipsis` symbol and one Hide amounts or Show amounts command. At regular width its placement is `.topBarLeading`, beside the avatar. At compact width it stays `.topBarTrailing`. `RootChrome` reads the native size class and supplies it to the toolbar. This distributes the actions across both edges when the top tab strip is present. No fixed spacer separates these actions.
4. `ToolbarItem(.topBarTrailing)`: the Add button. It is a `Button` with `buttonStyle(.borderedProminent)` whose label is an `HStack` of the `plus` symbol and `Text` "Add". The system toolbar draws only the symbol for a `Label`, even with `labelStyle(.titleAndIcon)` on the button or on the label, so the shell does not use `Label` here. The spike drew "+ Add" in a tinted capsule (74 by 36 points) for the `HStack` and "Add" (55 by 36 points) for a text-only label. At accessibility text sizes the label can overflow the toolbar. Task 9.2 observed no overflow on the iPhone at the largest accessibility size, in English and in Russian (the toolbar text size is capped by the system), so the iPhone keeps the labeled Add. On an iPad the labeled Add does not fit: in portrait with the top tab bar on the iPad Pro 13-inch, the system moved Add into an overflow button (identifier `OverflowBarButtonItem`, label "More", the same label as the More menu of the shell), and the toolbar showed only Hide amounts, More, and that button (dump `.local-output/manual-16/pad-escape-base/`). So at regular width (`horizontalSizeClass == .regular`) `AddButton` shows the `plus` symbol only (36 by 36 points) inside a `Label`, and the accessibility label stays "Add". The same portrait state then showed the Add button at the place of the overflow button, with no overflow button (Review fixes, finding 22). That earlier check covered the iPad Pro 13-inch only. The review on the 11-inch iPad confirmed that Add still moved into overflow on every root. A first follow-up grouped Context and More and used primaryAction for Add, but the installed test still lost More and Add: Group retains separate toolbar items, and primaryAction does not pin them. The follow-up now removes the spacer and moves More to the leading edge at regular width, leaving two controls at each edge. Acceptance requires all four controls to remain visible on the 11-inch and mini in both orientations, including largest Russian text; the placement alone does not prove this. The symbol-only Add also shows at regular width in landscape on an iPhone Pro Max, and on an iPad in landscape with the sidebar, where the label would fit.

**Current native composition (2026-10-17):** `SpaceMenu` is a native `Menu` in `NativeRootSpaceHeader`, the first scrollable content header below the large title. Its label fills the row and has a minimum 44 pt hit region, so the native accessibility frame and ordinary center tap address the same control. Its content is a single-choice `Picker` with the active space, followed by Settings. The system draws the selected state, and the accessibility label remains "Space: <space>". No other item exists. The leading avatar also opens Settings; no space creation, joining, switching, or placeholder is introduced.

The menu's scroll visibility controls plain `Text` in `ToolbarItem(placement: .subtitle)` after the menu leaves the viewport. Returning to the header restores the menu. There is no unconditional `navigationSubtitle` that duplicates the expanded name. Transactions retains its native Search drawer before this header. Active Search hides the menu while preserving the app header, including an existing example-data banner and its exit action. This replaces the `.largeSubtitle` placement after real List roots failed to receive ordinary menu taps. Native validation and the remaining tasks stay open until the affected flows pass.

The mockup toolbar differs from this design in four ways:

- The eye glyph follows the state.
- The Ask AI page has no root toolbar and uses the system back control.
- The avatar label does not claim spaces ("Settings · Personal" and not "Settings and spaces").
- The monogram keeps the case of the name. The mockup uppercases it with the locale. DESIGN.md says to show a name exactly as typed and not to change the case of text in code.

Historical spike: the original `.largeSubtitle` menu opened on the tested placeholder roots on iPhone iOS 27.0, iPhone iOS 26.5, and iPad iOS 27.0. That evidence does not qualify the later real List roots and is superseded by the 2026-10-17 composition above. No title-menu fallback or touch forwarding is used.

Alternatives: `ToolbarOverflowMenu` and `topBarPinnedTrailing` (iOS 27 only). One `ToolbarItemGroup` for the context item, More, and Add (the system would draw one capsule, and the mockup separates the labeled Add). The inline title with a space name that is not a control (the mockup behavior, which gives no space menu).

### 7. Sheets

`SheetScaffold` wraps a sheet body in a `NavigationStack` with an inline title and a `Button(role: .close)` in the `cancellationAction` placement. The role gives the system close glyph and the system accessibility label. The scaffold applies the identifier `shell.sheet.close`. Privacy is provided above the native presentation boundary by the sole AppShell scene/window integration; the scaffold adds no redundant cover.

- `AddSheet` shows a `ContentUnavailableView` with the title "Adding records is not available yet" and the shared description. It has no Save button and creates no record. It is `refusal-only`. It uses the medium and large detents at the normal text sizes. At accessibility text sizes (`dynamicTypeSize.isAccessibilitySize`) it offers the large detent only, because the message passes the bottom edge of the medium detent: the Review fixes of `evidence.md` measured the description of the Russian sheet at 750 to 1001 points in a 874 point window, and the English description at 688 to 876. `ContentUnavailableView` is a scroll view itself, so a longer message scrolls inside the large detent and nothing clips. The sheet has no entry, so it shows no space. The entry feature must show the target space before Save (DESIGN.md section 6).
- `SettingsSheet` is a `Form` with one section "Privacy". The section holds one `Toggle` "Hide amounts" (closure label form) and a footer that says the setting resets when the app restarts. The switch reads `\.amountsHidden` and writes through `setAmountsHidden(_:)`. It uses the large detent. A row is present only when it works.

Dismissal sets `state.sheet` to `nil`. The selection and every stack are separate state, so they do not change. The shell stores the presenting root and sheet, then requests the matching toolbar control only after the native `onDismiss` callback. Each control has a local `@AccessibilityFocusState` binding for its exact root. A request is suppressed if another root or a pushed page is visible. Model tests prove request timing and address; task 16.9 still requires observed VoiceOver focus on a physical device.

Alternatives: one `Bool` for each sheet (the states can overlap, and the item form allows only one). `fullScreenCover` for Settings (a large sheet keeps the system dismissal and the presenting context). A custom Close button (the `close` role gives the system glyph, the label, and the localization).

### 8. Search

`TransactionsRoot` owns `@State` for the query and for `isSearchPresented`. It applies `.searchable(text:isPresented:prompt:)` with `Text("Search", bundle:)` and passes the presentation binding to `rootChrome(for:search:)`. It sets the search placement to `.navigationBarDrawer(displayMode: .always)`, so the native field stays under the navigation title and the toolbar has one custom Search trigger. It does not remove the default search item: the first removal candidate left no field or Cancel on the observed iPad. The Search item of the toolbar sets the binding to `true`, so the native field becomes active. While the search is presented, the root shows its own `ContentUnavailableView` ("No transactions to search yet") and not the system search placeholder, because the system text is not in the package catalog. This state is `refusal-only` and does not close F-013. The field shows under the title at rest. The observed regular-width iPad drawer creates no system Cancel. The shell provides a native `Button(role: .close)` in `.cancellationAction`, identified by `shell.search.close`, only when `horizontalSizeClass == .regular` and `UIDevice.current.userInterfaceIdiom == .pad`. This identifies the regular tablet container, not a particular Simulator model or runtime version. The system supplies its English and Russian label, as it does for the sheets. `RootChrome`, inside the searched hierarchy, reads `dismissSearch` and calls it before setting the presentation binding false. During Search, compact iPad windows and all iPhones supply empty app toolbar content and use the sole native field cancellation control. The normal root toolbar remains unchanged when Search is inactive: More follows horizontal size class and the other controls keep their native placements. Global `.searchPresentationToolbarBehavior(.avoidHidingContent)` remains so the regular-iPad Close is visible.

The observed compact phone regression exposed two Close controls with the explicit action present at every width. A real floating compact window on the iPad mini also showed two working cancellation paths: the leading app-owned toolbar Close and the trailing native field X. Each independently returned the Transactions root. This rules out an iPad-only cancellation rule. The automatic-presentation candidate was rejected: the first Russian Search test on the regular-width 11-inch iPad found no Close after 29.288 seconds. Automatic presentation therefore cannot supply the missing regular-iPad cancellation action. The next candidate combines interface idiom and native horizontal size class for the app-owned Close, without a runtime-version branch, UIKit search-control manipulation, or a new dependency. It is not accepted until installed checks pass. Wide-phone landscape still needs runtime proof because regular width alone does not establish that the system cancellation control is absent.

At compact and regular width, cancellation must close the native interface, clear the query, and restore the Transactions root. Add, Avatar, and More are absent in active Search, so they cannot present another sheet over the search controller. The normal root toolbar returns after cancellation. Installed tests must prove exactly one cancellation Button by its localized system label everywhere, with `shell.search.close` only on the regular iPad presentation. Field and keyboard activation, query clearing and repeated search remain required on both supported runtimes. The manual compact-iPad pass did not deliver a visible typed query and does not prove query clearing.

The Search item has three candidates. The spike of task 2.6 tried all three:

1. `.searchToolbarBehavior(.minimize)`. The system draws a Search button in the toolbar, and it expands to the field. The shell adds no custom item. The system owns this button, so a test finds it by role and label and not by `shell.toolbar.search`.
2. A custom Search `ToolbarItem` with the identifier `shell.toolbar.search`. It sets an `isSearchPresented` state that is bound to `.searchable(text:isPresented:prompt:)`.
3. `DefaultToolbarItem(kind: .search)`.

Result of the spike. Candidate 1 opened the field on iPhone iOS 27.0, iPhone iOS 26.5, and iPad, and the spike took the close control as proof that it returns to the root. The design chose candidate 1 on that evidence. Task 11.2 showed that it does not return the root: after the close control of the minimized field, the field collapsed into the Search button again, the keyboard was gone, and the query was empty, but `isSearching`, the `isPresented` binding, and the focus state of the field (`searchFocused`) all stayed true on iOS 27.0, so the root kept the search message. The spike had recorded the symptom without reading it: its dump after the cancel (`13-transactions-after-cancel.txt`) still lists `shell.search.empty`. Three runs of the Search tests (`isSearching`, the binding, and the focus) failed at "Cancel must return to the Transactions root". The design now uses candidate 2. Its costs, from the spike: the field shows under the title at rest on iPhone, and on iPad the system added a second Search button next to the custom item. The review confirmed the duplicate. The explicit navigation-drawer placement keeps the native field under the title instead of adding a second toolbar trigger. RootChrome provides the native Close action only in the regular tablet container as described above; other presentations keep the native field cancellation control. This requires installed checks on both supported runtimes. The custom item has the identifier `shell.toolbar.search`, sits in the context slot like the other roots, and is labeled "Search" ("Поиск"). The cancel control of the field is labeled "close" on iOS 27.0 and "Close" on iOS 26.5 (and "Закрыть" in Russian), so tests match it without regard to case. Task 11.2 observed that Cancel returns the root on iOS 27.0 (English and Russian). The full UI lane of task 16.6 passed on the iOS 26.5 runtime, so `ShellSearchTests` ran there too. Candidate 3 does not work: `DefaultToolbarItem(kind: .search, placement: .bottomBar)` draws no button, and the field hides behind the tab bar.

### 9. Ask AI

`AskAIPage` is a pushed page with an inline title "Ask AI" and a `ContentUnavailableView` that says "Analysis is not available yet". It has no root toolbar, so the system back control shows. It calls no consent, permission, or network API. It is `refusal-only` and does not close F-162.

### 10. Hide amounts

One flag, `ShellState.amountsHidden`, starts as `false` at every launch. `AppShell` injects `\.amountsHidden` above the `TabView` and the sheet modifier, so every destination and every sheet read the same value. The default of the environment key is `false`, so a view outside the shell shows amounts. No test-only production seam exists. The real consumers prove the propagation: the toolbar item and the More item in each destination, and the Settings switch in the sheet. A feature screen reads `@Environment(\.amountsHidden)` and never keeps its own flag.

`setAmountsHidden(_:)` changes the model before any view reads it (DESIGN.md section 12). This change has no amount value, so the controls change at once with no animation. A later change applies the Hide or show motion row of DESIGN.md section 10 to values: hide at once, show with a fade of about 0.2 s, and no motion under Reduce Motion.

The privacy action is a toolbar item on Overview, Planning, and Capital. On Transactions and Analytics the context slot holds Search or Ask AI. There the action is the first More item and the Settings switch. The More button and the avatar are visible toolbar controls. So the action is reachable from the root without a pushed page. DESIGN.md section 12 asks for a visible privacy action, and section 11 asks for a reachable visible route for menu actions. This reading meets both, and the owner confirms it (open questions).

The More menu repeats the toolbar item on Overview, Planning, and Capital. This follows the mockup and decision D1. The next More command is added on purpose, with the typed list of the non-goals.

The Settings footer states the reset on relaunch, so decision D3 does not surprise the person.

Alternatives: reading only `ShellState` in every view (leaf views and previews then need the model). `privacySensitive` and `redacted(reason: .privacy)` (they also hide the currency symbol, and DESIGN.md says to hide and not to blur). `@AppStorage` (it needs a privacy manifest entry and a review, and decision D3 excludes it).

### 11. Privacy cover

```swift
public enum PrivacyCoverPolicy {
    public nonisolated static func isCovered(phase: ScenePhase, amountsHidden: Bool) -> Bool   // phase != .active && amountsHidden
    public nonisolated static func removalDuration(reduceMotion: Bool) -> Double               // 0.2 or 0
}
```

`isCovered` is true when the phase is not `.active` and amounts are hidden. It is written as `phase != .active && amountsHidden`, not as a `switch`. `ScenePhase` is not frozen, so a `switch` needs an `@unknown default` line that no test can reach. The expression also covers a future phase and fails safe.

The cover is an opaque full-screen surface with the app name (`AppIdentity.name`, not localized) in a system text style, with the identifier `shell.privacy.cover`. It has no space name, destination, or chrome. One root integration in `AppShell` owns the scene/window renderer above all native sheet presentation boundaries. `SheetScaffold` no longer adds a cover. The root call is `privacyCover(state: state)` with the explicit `ShellState` owner. The integration reads native `scenePhase` and `accessibilityReduceMotion`, and the owner provides `amountsHidden`; it keeps the pure policy unchanged. A narrow iOS-native window bridge is needed because SwiftUI overlays inside the root or sheet cannot cover the native presentation contour and dimmed presenting surface. No new dependency is added.

The bridge resolves only the hosting window and its `UIWindowScene`; it does not enumerate or modify other windows, replace a key window, or write shell navigation or presentation state. It owns one privacy renderer and the observers needed for that connection. The renderer covers the entire app surface above presented sheets. While covered, underlying root and sheet accessibility content is hidden; the cover remains accessible. Cleanup removes only the owned renderer and observers and restores the prior accessibility state when the integration unmounts or its window disconnects. It must tolerate repeated updates and window replacement without leaving a cover or observer on the old window.

The cover appears at once without animation. Removal fades only the cover for `PrivacyCoverPolicy.removalDuration`, about 0.2 seconds, and is immediate under Reduce Motion. A new inactive transition during removal must restore a fully opaque cover at once. Sheets are never dismissed or recreated to produce a flat snapshot; their state, every navigation path, the selected root, and the hidden flag remain intact through background and foreground return.

DESIGN.md section 10 has no row for this cover. The value 0.2 s is borrowed from the App lock row ("the opaque cover appears at once; after authentication it fades out over about 0.2 s"). Visual inspection tunes it.

The system takes the app-switcher image after the phase becomes inactive. The permanent E2E tests read the actual card over the root and Settings, with a visible-content control and strict OCR and pixel checks. The actual Settings card exposed a native sheet contour and dimmed root despite both local covers; this is the public-boundary red for the scene/window correction. Runtime acceptance and the sole-root mutation check remain pending until observed (see `evidence.md`). Removing the single AppShell integration must fail both root and Settings privacy tests, and restoring it must make both pass. The cover trigger is "amounts hidden", as the owner decided in D3. The product default in F-077 is a protected snapshot at all times. Task 1.2 records in DESIGN.md section 12 and in F-077 that the first stage covers only while amounts are hidden. The later lock change adds "lock enabled" and widens the trigger.

Alternatives: a `fullScreenCover` (it needs a presentation round trip and cannot be immediate). A blur of the content (DESIGN.md says to hide and not to blur, and a blur shows the layout). Local root and sheet overlays (they hide text but retain native modal chrome). Dismissing and recreating a sheet to flatten the snapshot (it changes presentation and focus state).

### 12. Strings and Russian

Strings use the package catalog `Localizable.xcstrings`, with `extractionState` `manual`, the English text as the key, and an `en` and a `ru` value. Views use `Text(_, bundle: VeyrandiTypography.localizationBundle)` through one helper, `Text.shell(_:)`. A convenience initializer with a bare string resolves in the main bundle, so no view uses one. The guarded forms are `Text("...")`, `Label("...")`, `Button("...")`, `Menu("...")`, `Toggle("...")`, `Tab("...")`, `ContentUnavailableView("...")`, `Section("...")`, `Picker("...")`, `LabeledContent("...")`, `.navigationTitle("...")`, `.navigationSubtitle("...")`, `.accessibilityLabel("...")`, `.accessibilityHint("...")`, `.accessibilityValue("...")`, and `prompt: "..."`. Task 16.1 reviews them with `rg`. Pure code resolves a `String` through `Localizer`.

The 24 new keys, with Russian values from the mockup copy where it has them:

| English key | Russian |
| --- | --- |
| Overview, Transactions, Planning, Capital, Analytics | Обзор, Операции, Планирование, Капитал, Аналитика |
| Add, More, Search, Ask AI, Settings | Добавить, Ещё, Поиск, Спросить ИИ, Настройки |
| Personal | Личное |
| Settings · %@ | Настройки · %@ |
| Space: %@ | Пространство: %@ |
| Overview is not available yet | Обзор пока недоступен |
| Transactions are not available yet | Операции пока недоступны |
| Planning is not available yet | Планирование пока недоступно |
| Capital is not available yet | Капитал пока недоступен |
| Analytics is not available yet | Аналитика пока недоступна |
| Nothing is stored or shown here yet. | Здесь пока ничего не хранится и не показывается. |
| Adding records is not available yet | Добавление операций пока недоступно |
| Analysis is not available yet | Анализ пока недоступен |
| No transactions to search yet | Пока нет операций для поиска |
| Privacy | Конфиденциальность |
| Hides amounts across the app. The setting resets when the app restarts. | Скрывает суммы во всём приложении. Настройка сбрасывается при перезапуске приложения. |

"Hide amounts" and "Show amounts" already exist in the catalog. The five titles of the destinations are fixed by DESIGN.md. The mockup renders "records" as "операции" ("Add a record" is "Добавить операцию"), so the Add message follows that term. The other Russian values are proposals that the Russian review in task 7.2 checks against DESIGN.md (sentence case, whole phrases, no exclamation mark, no emoji) and against the mockup copy.

The host app declares only `en`. The system takes the language of its own controls from the languages that the app bundle declares. So the Close label and the search Cancel label can stay English on a Russian device while the package strings are Russian. Task 3.1 writes the Russian launch test first. If its system-owned assertion fails with an English label, the app declares Russian in the smallest way that makes the test pass. One example is an `App/InfoPlist.xcstrings` with `CFBundleDisplayName` in `en` and `ru`. Then the regenerated project shows the new region.

The default space name is resolved once in the App composition with a locale value. The view locale can differ from it on a Russian device, because the host app declares only `en`. The Russian UI tests assert the avatar label ("Настройки · Личное") and the space menu label ("Пространство: Личное"). If the name stays English, the fix comes from that evidence. One example is to resolve the default name in a view from the environment locale.

Spike result (task 2.6): with the host app declaring only `en`, the system-owned controls stay English on a Russian launch (the sheet Close control reads "Close", and the search close control reads "close" or "Close"), while the keyboard follows the language. After a temporary `App/InfoPlist.xcstrings` with `CFBundleDisplayName` in `en` and `ru` (Xcode then lists `ru` in `knownRegions`, and the app bundle holds `ru.lproj`), the sheet Close control reads "Закрыть", the system Search button reads "Поиск", and the close control of candidate 2 reads "Закрыть". The file was removed after the spike. Task 10.3 added the declaration after its own red result (see below). The spike used literal strings, so it did not measure the package strings.

Result of task 10.3. With the host app declaring only `en`, a Russian launch gives an English app, not only English system controls: the tab labels, the large titles, the space name, and every package string read in English, because the language of the process is chosen from the languages that the application bundle declares. A first Russian run passed with no declaration, because the build output in `.local-output/DerivedData` held two empty directories `en.lproj` and `ru.lproj`, left by the spike of task 2.6 (an incremental build does not remove them). A clean build (`xcodebuild build` into a new derived data path) has no `lproj` directory. All Russian results that were measured in that derived data path before task 10.3 are therefore void for the clean state: they ran on an app that declared Russian. Task 10.3 removed the stale directories, observed the red result, added `App/InfoPlist.xcstrings` with `CFBundleDisplayName` in `en` and `ru` (both "Veyrandi", so the display name stays the app name), and observed the green result. The build output then holds `en.lproj/InfoPlist.strings` and `ru.lproj/InfoPlist.strings`, and `knownRegions` lists `ru`.

Alternatives: generated string symbols (no code uses them, and a dynamic destination key does not fit them). `LocalizedStringResource` in the views (its locale handling in `Text` is not verified, and the card already uses the `Text(_:bundle:)` form with the environment locale).

### 13. Identifiers and accessibility

Identifiers have the form `shell.<area>.<element>`, never change with the language, and are not spoken.

| Element | Identifier |
| --- | --- |
| Tab | `shell.tab.<destination>` |
| Avatar, context items, More, Add | `shell.toolbar.avatar`, `.amounts`, `.askAI`, `.more`, `.add` |
| More menu item | `shell.more.amounts` |
| Space menu, Settings command | `shell.space.menu`, `shell.space.settings` |
| Root empty-state title | `shell.empty.<destination>` |
| Search empty state | `shell.search.empty` |
| Sheet Close, Add message, Settings switch | `shell.sheet.close`, `shell.add.unavailable`, `shell.settings.amounts` |
| Ask AI message | `shell.askAI.unavailable` |
| Privacy cover | `shell.privacy.cover` |

The row of the active space is a `Picker` row and has no identifier: it is lost on iOS 27.0 and kept on iOS 26.5, so tests find the row by the space name and read `isSelected`. A `Toggle` row or a `Button` with a checkmark `Label` keeps the identifier on both runtimes, but neither is a single-choice control, so the shell keeps the `Picker`.

Labels are localized and state the action: "Settings · Personal", "Space: Personal", "More", "Add", "Search", "Ask AI", and the Hide or Show amounts pair. A `Button` keeps its own label and gets no `accessibilityElement(children: .ignore)`, because the summary-card change found that this creates a second element. A symbol in a menu item is not decorative.

### 14. Tint and glass

`Colors.xcassets/ShellTint.colorset` holds the tint of the default palette, and `Colors.xcassets/ShellTintInk.colorset` holds the ink for text and glyphs on a tint fill. Both take their light, dark, and high-contrast values from the color token source `docs/design/color-tokens.json`; `tools/color_tokens.py` writes them (change rebuild-color-system, task 5). Until that task runs, the color sets hold the Harbor values #1F6F7F / #4FB0BF and the ink #FFFFFF / #062A30. The color sets store the sRGB components as hex strings, so tests compare exact values and not rounded floats. `ShellTint.assetName` and `ShellTint.inkAssetName` are the one source of the color set names for the views and the tests.

The dark tint is light, so white on it has a contrast of only 2.53 to 1. The avatar monogram therefore uses the ink, which gives 5.77 to 1 on the light tint and 6.0 to 1 on the dark tint. `ShellTintTests` checks the exact values from the token source and a WCAG contrast of at least 4.5 to 1 in both appearances (7 to 1 with Increase Contrast). The labeled Add button uses the system prominent style, and the system selects its label color. The branch started with Lagoon #4358D8 and a provisional dark #667CFF; the merge of main moved it to Harbor (task group 17).

`AppShell` applies `.tint` with this color outside `.sheet`, so the sheets share it. The tint marks only controls and selection. The shell sets no glass modifier: the tab bar, the sidebar, the toolbar, and the sheets get glass from the system. It uses no gradient, no custom haptic, and no animation other than the cover fade. No custom material exists, so Reduce Transparency, Increase Contrast, and Differentiate Without Color apply through the system. Task 16.10 checks them in the Simulator settings.

Alternatives: a `#if` or a trait check in code for the dark value (the color set needs neither). An `AccentColor` asset in the app target (the shell sets the tint once, and the package keeps its own resources).

### 15. Platform gating and coverage

The pure model, the environment key, and the policy compile on iOS and macOS and are fully covered by Swift Testing. Every view file is inside `#if os(iOS)`. The toolbar placements, the sidebar style, and the title display mode do not exist on macOS, and the first release targets iPhone and iPad. A later macOS stage adds its own container over the same pure model. The gate is not a way to hide code from coverage. The views hold presentation only, and every branch of decision logic (routing, commands, policy, monogram) is in the pure types.

Two consequences follow. `swift test` does not compile the views, so `./tools/build.sh` is the compile check, and each view task runs it. The views are not in the coverage numerator or denominator, and the UI, E2E, and snapshot lanes are their proof.

The coverage plan: run `./tools/check.sh` as soon as the pure model passes (task 7.4) and read the printed percentage X and the floor Y. If X is higher than Y, raise `config/coverage-floor.json` to X rounded down to two decimals in the same change. If X is lower than Y, add Swift Testing for the uncovered lines before the next task. Never lower the floor. Removing `HomeView` also removes uncovered lines. Result of task 7.4: X is 96.4557, so "X rounded down to two decimals" is 96.45, which equals Y, and the floor stays 96.45 (a floor of the printed 96.46 would fail the check). The gate does not count `VeyrandiUI` (see Context), so this change cannot move the percentage. The pure files are covered anyway: `llvm-cov report` on the `VeyrandiShellTests` binary shows 100% of the lines of `RootDestination`, `ShellRoute`, `ShellSpace`, `ShellState`, and `PrivacyCoverPolicy`. Counting `VeyrandiUI` in the gate is a change to the coverage tooling and is not part of this change.

### 16. Test boundaries

Layers: ST is Swift Testing in `VeyrandiShellTests` (also runs in the `unit` lane). UI is XCTest in `VeyrandiUITests`. E2E is `VeyrandiE2ETests`. SS is `VeyrandiSnapshotTests`. MAN is a manual check. REV is a review of the diff. ST tests use the public API and `@testable import VeyrandiUI` for internal members, as `VeyrandiTypographyTests` does. SwiftUI `Text` has no inspection API, and a view-inspection library would be a new dependency, so views are proved at the UI, E2E, and snapshot layers.

| Requirement | Scenarios | Layer and test |
| --- | --- | --- |
| Five root destinations | order, closed set | ST `RootDestinationTests` |
| | titles in English and Russian | ST `ShellCatalogTests`; UI `LaunchTests` |
| | symbols exist on iOS 26.5 | ST `ShellSymbolTests` (iOS unit lane on the iOS 26.5 Simulator). It guards against symbols newer than 26.5. The iOS 26.0 availability is the `name_availability.plist` read of the Context section (iOS 13 or 14 for every shell symbol) |
| One adaptive container | iPhone tab bar | UI `LaunchTests` |
| | iPad native navigation and rotation | UI `ShellIPadTests`, explicit `ipad` lane; runtime acceptance pending |
| | actual window width change | MAN on an iPad Simulator |
| Active space is visible | scrollable menu on every root; plain inline context after collapse and menu restoration | UI `ShellToolbarTests`, `ShellSpaceContextTests` (native acceptance pending) |
| | monogram, empty name, personal space names | ST `ShellSpaceTests` |
| | sidebar header | MAN |
| Independent navigation stacks | stack of another destination, route of another destination | ST `ShellStateNavigationTests` |
| | open page after a tab change | UI `ShellNavigationTests` |
| Opening a route from any destination | open, repeat | ST `ShellStateNavigationTests` |
| Root toolbar | every root, pushed page, avatar hit area | UI `ShellToolbarTests`, `ShellNavigationTests` |
| Context item by destination | mapping | ST `RootDestinationTests` |
| | on screen | UI `ShellToolbarTests` |
| Hide amounts controls show the next action | labels, symbols, Russian | ST `RootDestinationTests`; UI `ShellPrivacyTests` |
| More menu | first item on five roots, choose, privacy action reachable | UI `ShellPrivacyTests` |
| Add sheet host | open, close without change | UI `ShellSheetTests` |
| | focus after Close | MAN (Accessibility Inspector) |
| Settings sheet host | open, change, only operable rows | UI `ShellSheetTests` |
| | focus after Close | MAN (Accessibility Inspector) |
| Space menu | content, Settings command | UI `ShellSheetTests` |
| Search on Transactions | activate, text, cancel | UI `ShellSearchTests` |
| Ask AI page | open, return, no prompt | UI `ShellNavigationTests`; REV: no consent, permission, or network call in the diff |
| Honest empty roots | each root, no figure | UI `ShellToolbarTests`; SS images |
| App-wide Hide amounts | state, default, repeated set | ST `ShellStateSheetTests`, `AmountsHiddenEnvironmentTests` |
| | change in toolbar or Settings | UI `ShellPrivacyTests` |
| Shell state stays in memory | resume, relaunch | E2E `AppLifecycleTests`; UI `ShellNavigationTests` (rotation) |
| Privacy cover trigger | table of phases, removal durations | ST `PrivacyCoverPolicyTests` |
| | applied fade | MAN (task 16.8) |
| Privacy cover appearance | shared opaque name-only surface | SS `testPrivacyCover` |
| | whole card over root and Settings | E2E `ShellPrivacyCoverTests`; shown-content controls and sole-root mutation |
| | hidden from assistive technology; owned window cleanup | REV and native scene/window validation in `Sources/VeyrandiUI/Privacy` |
| | after return | E2E `AppLifecycleTests` |
| Complete English and Russian strings | catalog | ST `ShellCatalogTests` |
| | surfaces and system-owned controls in Russian | UI `LaunchTests`, `ShellToolbarTests`, `ShellSheetTests`, `ShellSearchTests`, `ShellNavigationTests` |
| Accessible names and stable identifiers | labels, identifiers | ST (presentation values); UI; MAN Accessibility Inspector |
| | tab identifier set by `AppShell` | ST `RootDestinationTests` proves the value. No running-app test proves it (decision 20). REV: `AppShell` sets `destination.accessibilityIdentifier` |
| Local Geist content | shell text uses the system font | REV: the shell sets no Geist face (`.font(` appears in `SpaceMonogram` and `PrivacyCover` only, with system styles); ST `styleSpecification` covers the style layer |
| Readable at accessibility text sizes | empty-state title | SS `testLargestTextTitleIsReadable` and `testShellPhoneAccessibility5` |
| | controls reachable | UI `ShellToolbarTests` |
| | Add message at the largest size, English and Russian | UI `ShellSheetTests`; audit of the sheets in `ShellAccessibilityTests` |
| | longest Russian title | MAN (task 16.10) |
| Tint and glass | light, dark | ST `ShellTintTests` (JSON and the compiled asset on iOS) |
| | native feedback only, system settings | REV: no gradient, haptic, or animation in the diff; MAN |
| No new data access or permission | declarations, no storage | REV: `plutil -lint`, the manifest diff, `rg` for storage and network calls |

The seven shell image cases are `testShellPhoneLight`, `testShellPhoneDark`, `testShellPhoneAccessibility5` (with a space name that wraps at the largest size), `testShellPhoneRussian`, `testShellPadPortrait`, `testShellPadLandscape`, and `testPrivacyCover`. `testLargestTextTitleIsReadable` reads the Overview title by text recognition. The shell cases host toolbar-free root content in a `UIHostingController`, because the software renderer draws no `AppShell` content. `testPrivacyCover` renders the existing `PrivacyCover()` directly and compares only its visual surface; it has no synthetic scene phase or native-window integration. The duplicate `testPrivacyCoverSheet` and its two byte-identical baselines are retired. Real root and presented-Settings coverage, trigger timing, window ownership, and sole-root mutation are installed-app E2E boundaries. The recording inventory includes the separate card and orb cases and must be updated from the actual case set (`SnapshotTests/README.md`).

Historical hosted evidence before the scene/window correction: the spike measured the hosting (decision 20). A hosted `AppShell` renders no tab content. A hosted `NavigationStack` renders the large title and plain text toolbar buttons but no glass, and a `.buttonStyle(.borderedProminent)` button in a toolbar makes the whole image transparent. So the pixel cases never host `AppShell` or a root with its toolbar. They host the root content (`RootEmptyState` inside a plain container with the title as text), the privacy cover, and the sheet content with the cover. `testPrivacyCoverSheet` first hosts `SheetScaffold { SettingsSheet() }` as designed. If the close control of the scaffold makes the image transparent, the case hosts the sheet content and the cover without the scaffold. The tab bar, the toolbar, the glass, and the sidebar are never in a baseline. Their evidence comes from the XCUITest screenshots of task 13.1 and the manual checks of group 16. `@testable import VeyrandiUI` works in the snapshot bundle. `drawHierarchyInKeyWindow` is impossible there, because SnapshotTesting stops with a fatal error when the bundle has no host application. Each candidate is inspected, and the evidence names what each image proves. Tablet images are render configurations on a phone Simulator and do not prove iPad interaction. The comparison runs three times in a row per profile (task 14.5), because a UIKit-backed `TabView` could differ between runs. Result of tasks 14.1 to 14.5: the shell cases host `ShellSnapshotContent`, a test-side view with the large title, the space name, and the real `RootEmptyState`. The sheet scaffold hosts without transparency, so `testPrivacyCoverSheet` hosts `SheetScaffold { SettingsSheet() }` as designed. The two cover images are byte-identical on each profile, because the cover is opaque. A mutation run that removes the cover from the scaffold shows the Settings sheet in the image and fails the case. The accessibility case uses a space name that wraps to two lines, because a four-line name clipped the last line on the iOS 26.5 runtime. Six comparison runs passed, three on each profile, so no hosting fallback was needed.

### 17. How a feature slice plugs in

1. New page in an existing destination: add a case to that destination's route enum (for Analytics, `AnalyticsRoute`) and one branch to the `switch` in `ShellRouteView`. The compiler checks the switch. Use `NavigationLink(value:)` only for a route whose `destination` is the current tab. Use `state.open(_:)` for any route that another destination may push. `setPath` drops a route of another destination.
2. Page in a destination that has no route enum: add a sub-route enum in `Destinations/`, one `ShellRoute` case, one line in `ShellRoute.destination`, and one `switch` branch.
3. Real root content: replace the body of `<Name>Root`, keep `rootChrome`, and delete the empty state.
4. More commands: the first feature that adds a second command adds a typed command list. The privacy item stays first by construction.
5. Services: inject them with the feature's own `@Entry` key, set in the App composition. `ShellState` holds no ledger data and no service.
6. Hidden amounts: read `@Environment(\.amountsHidden)`, and apply the Hide or show motion row of DESIGN.md section 10.
7. Spaces: the change that persists spaces replaces `ShellSpace.personal`, makes `space` a `var`, and adds the reset policy.

### 18. Removed

This change removes `HomeView.swift` and its two catalog keys. It removes the two Home tests in `TypographyTests` and their helper if no other test uses it. It removes the five Home image tests with their ten baselines, and the Home assertions in the UI and E2E tests. `VeyrandiTypography.localizationBundle` stays, because the shell views use it. There is no compatibility copy.

### 19. Deviations from the architecture contract

The review of this design found these points. Each is recorded here with its reason.

- Capital uses `building.columns` and not the mockup name `building.classical.columns`. The mockup name needs iOS 27.0 (decision 2).
- The tint has no deviation any more. DESIGN.md section 9 fixes the Harbor values, and the color set holds exactly those values. The earlier provisional dark value #667CFF, the mockup value #637FFE, and the two-degree hue gate were removed with the move to Harbor (decision 14).
- `RootDestination` has `titleKey` and no `title(locale:)` function. `titleKey` resolves in the package catalog, which keeps the localized title of the contract (decision 2).
- `ShellState` has `setAmountsHidden(_:)` as the one writer, and `setPath` keeps only routes of the given destination. Both keep the state valid when SwiftUI writes it back (decision 3).
- `ShellTint.assetName` is an internal constant that names the color set once (decision 14).
- The Search item is a custom toolbar item with `shell.toolbar.search`, as the contract says (candidate 2 of decision 8). The minimized system button (candidate 1) was tried first and dropped, because it does not return the root after Cancel. The native field shows under the title at rest.
- No `shell.space.current` identifier exists, because a `Picker` row loses its identifier on iOS 27.0. Tests find the row by the space name and its selected state.
- The Add button has a text label through an `HStack`, not through `Label` with `labelStyle(.titleAndIcon)`, which the system toolbar draws as the symbol only.
- The avatar has no 44 by 44 point frame in XCUITest. Every system toolbar control reports a 36 point high frame inside a 44 point capsule, so the spec measures the width and the height relative to the Add button.
- The system exposes the tab identifiers to UI tests late or not at all (never at launch on iOS 26.5, and on many launches not on iOS 27.0), so the tests find the tabs by position and label. `RootDestinationTests` proves the identifier values, and `AppShell` sets them (a review item).
- The pixel snapshots never contain the tab bar, the toolbar, the glass, or the sidebar (decision 16).
- The types of the contract stay `public`. A reviewer proposed to make them internal, because the repository convention is public only for what the app, other modules, or tests use. The contract names them public, and `ShellState` exposes them, so this change keeps them.
- The large navigation title can end with an ellipsis at the largest accessibility size in Russian ("Планирова…"). This is native behavior. The spec scenario "Longest Russian title" now asks for the full name in the selected tab label and the empty-state title and allows the ellipsis of the system. The inline fallback was tried and dropped (decision 20).

### 20. Runtime facts from the spike (task 2.6)

The spike used a temporary body of `AppShell`, a temporary UI test, and a temporary snapshot test on the dedicated iPhone iOS 27.0, iPhone iOS 26.5, and iPad iOS 27.0 Simulators. The temporary files were deleted and the stub restored. `evidence.md` holds the commands, the results, and the places of the dumps and screenshots in `.local-output/spike/`. Tests rely on these facts.

| Topic | Fact |
| --- | --- |
| Tab identifier | iOS 27.0: reaches the iPhone tab bar `Button` and the iPad sidebar `Cell`, from `Tab` and from the label (both set: `Tab` wins). iOS 26.5: no identifier on the iPhone tab bar buttons at launch in any tried form, and present after the first search activation. Task 10.2 found the same gap on iOS 27.0: in 3 of 42 launches the tab bar buttons had a label and no identifier, for 10 s and more (a hierarchy dump of such a launch is kept in `.local-output/x10b/`). Selecting the tabs did not repair it reliably: in one launch of the 11.2 run the identifiers were still absent after all five tabs were selected, and in another they appeared. The failing launches rose from 3 of 42 (10.1 to 10.3 runs) to 2 of 2 (11.1 and 11.2 runs) with no production change in between, so the exposure is not a stable property of the app. So tests find a tab by position and label, and no UI test asserts the identifier. |
| Tab symbol | The system draws the fill variant of every tab symbol that has one, selected or not. The selection shows by the tint and a highlight capsule. `calendar.badge.clock` and `chart.bar.xaxis` have no fill variant. |
| Container | iPhone: a bottom tab bar with five buttons on both runtimes. iPad: the sidebar by default (an overlay in portrait) with a header text that keeps its identifier. After a choice in portrait the sidebar hides and the navigation bar shows a top tab bar and a `ToggleSidebar` button. In landscape the sidebar stays. |
| Toolbar frames | Every toolbar control reports a 36 point high frame (Add 36 by 36, More 38 by 36, avatar 56 by 36), and the capsule is 44 points high. A label frame of 44 by 44 points gives a 68 by 36 point avatar frame. |
| Toolbar element types | iOS 27.0: `Button`. iOS 26.5: the avatar and a custom label Add show as `Other` and as `Button` with the same identifier, so tests use `firstMatch`. |
| Toolbar overflow | On an iPad with the top tab bar, four trailing items move Add and More into a system overflow button (identifier `OverflowBarButtonItem`, label More). Three items fit with a symbol-only Add. A labeled Add (74 points) is one of three items and still overflowed on the iPad Pro 13-inch in portrait (Review fixes, finding 22). |
| Back control | Identifier `BackButton`, label is the previous title ("Analytics"), 44 by 44 points. The page shows no avatar, More, or Add. |
| Menu items | A `Button` in a menu keeps its identifier (`shell.more.amounts`, `shell.space.settings`). A `Picker` row shows as a `Button` with the space name and `Selected`. |
| Sheet close | `Button(role: .close)` takes an identifier. Label "Close" in English and "Закрыть" in Russian after the declaration, 36 by 36 points. |
| Empty state identifier | The identifier on a `ContentUnavailableView` reaches its title and its image. On iOS 26.5 `firstMatch` is the image (its label is the symbol description), so tests read text from `staticTexts`. |
| Keyboard tip | The first keyboard on a new iOS 27.0 Simulator shows a "Speed up your typing" card with Continue. A typing test dismisses it. |
| Hosted render | `@testable import VeyrandiUI` works in the snapshot bundle. `drawHierarchyInKeyWindow` stops with a fatal error. A hosted `AppShell` shows no tab content. A hosted `NavigationStack` shows the large title and plain toolbar text buttons, with no glass, no subtitle, and no `Label` or `Menu` items. A `borderedProminent` toolbar button makes the whole image transparent. A plain `TabView` shows its content and an empty tab bar. |
| Large title at the largest size | In Russian at the largest accessibility size the native large title of Planning shows "Планирова…": the system ends a long large title with an ellipsis, and a native large title does not wrap. The full name stays readable in the selected tab label and in the wrapped empty-state title. A fallback with `.toolbarTitleDisplayMode(.inline)` at accessibility sizes was tried and dropped: the title and the subtitle then disappear from the navigation bar, because the toolbar controls use the whole width. The spec scenario "Longest Russian title" was amended (task 16.10). |

## Risks / Trade-offs

- [The 0.01 point coverage margin] → Decision logic is in pure types with full tests, task 7.4 runs `check.sh` early, and the floor never drops. Task 7.4 found that the gate does not count `VeyrandiUI`, so the margin does not depend on this change.
- [Code inside `#if os(iOS)` is not compiled by `swift test`] → Each view task runs `./tools/build.sh`. `./tools/analyze.sh --changed-since main` runs after task 12.2, and `./tools/analyze.sh` runs at the end.
- [Runtime differences between iOS 27.0 and iOS 26.5 for identifiers, element types, and system labels] → Decision 20 lists them. Tests use `.any` queries with `firstMatch`, read text from `staticTexts`, and match system controls without regard to case. The full gate runs on both runtimes (tasks 16.5 and 16.6).
- [A hosted render draws no tab content, tab bar, toolbar glass, or sidebar] → Observed in the spike (decision 20). The pixel cases host toolbar-free content, each image states what it proves, and XCUITest screenshots give the chrome evidence.
- [System-owned strings can stay English on a Russian device] → Confirmed by the spike. The Russian launch test is written first, and an `App/InfoPlist.xcstrings` with `en` and `ru` fixes it (decision 12).
- [The default space name can stay English on a Russian device] → The Russian UI tests assert the avatar label and the space menu label.
- [The labeled Add button can overflow the toolbar at accessibility text sizes, and four trailing items overflow on an iPad with the top tab bar] → The UI test asserts that Add is reachable on iPhone. The shell has three trailing items. The labeled Add overflowed on the iPad Pro 13-inch in portrait with the top tab bar, so at regular width the button shows the symbol only and keeps the accessibility label "Add". An ad hoc probe on the iPad Simulator showed Add in the toolbar and no overflow button. The explicit `ipad` lane now checks native chrome and rotation at default and largest Russian text sizes. A smaller iPad and the new lane still need observed acceptance (task 16.7).
- [The avatar disc inside the system glass capsule can look wrong] → The spike shows the disc inside a 65 by 44 point capsule on iPhone, and the visual review of task 16.10 judges it. The fallback is `sharedBackgroundVisibility(.hidden)`, which draws the plain disc.
- [iPad chrome and input differ from phone] → The review follow-up adds an explicit installed iPad lane and adaptive running-app scenarios. Actual window resizing, Full Keyboard Access, and VoiceOver require separate observed evidence.
- [The cover must exist before the system takes the app-switcher image] → Installed-app E2E tests inspect the real system card with a visible-content control. Runtime acceptance is pending; no hosted render substitutes for it.
- [An unfocused but visible iPad window can report an inactive scene] → The cover shows while amounts are hidden. This fails safe. The manual iPad check records it for Split View and Stage Manager.
- [The recording check counts expected passing tests] → The recording task uses the actual shell, card, and orb image inventory and the three passing nonimage cases, with a failing tooling test before any inventory change. Retiring the duplicate hosted sheet case must not leave stale counts or expected filenames.
- [The UI lane grows by about 25 launches, and the CI step has a 20 minute limit] → Tasks 13.1 and 16.5 record the duration of each lane. Assertions merge into fewer launches or the timeout rises with the evidence.
- [Swift 6 strict concurrency and warnings as errors] → Explicit `@MainActor` on the state, `nonisolated` pure functions, and `build.sh` after each view task.
- [The Hide amounts flag is in memory only] → It resets on relaunch. This is the owner decision D3, and the spec and the Settings footer state it.
- [Removing the sole scene/window cover wiring can expose content in the app switcher] → The permanent E2E cases inspect the root and open Settings card. Task 18.11 requires both to fail after removing the single AppShell integration, byte-exact restoration, and both restored green. Until these run, wiring sensitivity remains unverified; hosted pixels do not close the gap.
- [The cover hides content only while amounts are hidden] → A person who has not hidden amounts sees the usual app-switcher image. The later lock change widens the trigger.

## TDD applicability

TDD applies through each public boundary in the table of decision 16. Pure types and the catalog use Swift Testing, with a failing test before each implementation task. API stubs come first, so every red result is an assertion failure and not a compile error. Stubs return neutral values: empty strings, `.amounts`, no-op methods, and an `EmptyView`. UI and E2E tests drive the installed app. Their red result is an assertion that a required element is missing.

Some assertions have no red phase. The `Codable` round trips, the `CaseIterable` order, the raw values, and the default of the `@Entry` key pass at once, because the compiler or the macro supplies them. They are characterization tests, and `evidence.md` says so. Snapshot candidates, the look of the chrome, the iPad layout, and the app-switcher image have no red and green cycle. They use recorded candidates, inspection, and comparison, or a manual check. Contract documents and the tooling update carry a stated applicability. A Python regression test comes first for the changed recording case set. No red and green cycle is claimed that did not run.

## Open questions

These do not change the specs, the approach, or the task list. They are tab re-tap and restoration behavior and the width at which a list and detail pane appear on iPad. The keyboard shortcut set is also open.

Three questions need the owner:

- On Transactions and Analytics the privacy action is the first More item and the Settings switch (decision 10). Does this meet DESIGN.md section 12 ("a visible privacy action"), or does the owner require an extra toolbar control?
- Should the types of the contract stay `public` (decision 19), or should only `AppShell`, `ShellState`, and `ShellSpace` be public?
- At the largest accessibility size in Russian, the native large title of Planning ends with an ellipsis (decision 20). Does the owner accept this native behavior, which the amended scenario allows, or does the owner want a custom title that wraps and gives up native large-title behavior?

## Sources

- DESIGN.md sections on navigation (the five destinations, the space menu, Add, Search, Ask AI), hidden mode, motion, and accessibility, and section 9 for the Harbor tint (owner decision of 2026-10-08). Also `docs/architecture/application-structure.md`, `docs/architecture/execution-and-privacy.md`, `docs/testing.md`, `docs/code-quality.md`, and AGENTS.md.
- The root-screens mockup and handoff in `docs/design/mockups/` (read only; committed at the base commit, changed on main since). The research reports in `.local-output/research/app-shell/` (local, not tracked). CoreGlyphs `name_availability.plist` for symbol availability.
- The archived `add-summary-card` change, for the structure of the artifacts and the pure model and view split.
- [TabView](https://developer.apple.com/documentation/swiftui/tabview), [NavigationStack](https://developer.apple.com/documentation/swiftui/navigationstack), [ToolbarItemPlacement](https://developer.apple.com/documentation/swiftui/toolbaritemplacement), [ScenePhase](https://developer.apple.com/documentation/swiftui/scenephase), [ContentUnavailableView](https://developer.apple.com/documentation/swiftui/contentunavailableview), [Entry()](https://developer.apple.com/documentation/swiftui/entry()), [Observation](https://developer.apple.com/documentation/observation)
- [Tab bars](https://developer.apple.com/design/human-interface-guidelines/tab-bars), [Sidebars](https://developer.apple.com/design/human-interface-guidelines/sidebars), [Toolbars](https://developer.apple.com/design/human-interface-guidelines/toolbars)

## PR review follow-up (2026-10-10)

The user authorized correction of all reported review gaps, one commit per correction, and a push to PR 8. The test boundaries are the installed application and its real SpringBoard card, the existing ShellState presentation model, and the public test-runner CLI. No test-only flag enters production.

- Privacy: capture the real app-switcher card, excluding its external SpringBoard label; use Vision text recognition and opaque uniform background checks. A shown-content control proves capture sensitivity. The single AppShell scene/window integration covers root and native sheet presentation. Mutation removes this sole call temporarily and must fail both privacy regressions; restoration must make both pass. No redundant SheetScaffold cover remains. This changes the rendering boundary, not the privacy trigger.
- Focus: store the sheet origin while it is presented. After onDismiss, publish a typed root/control request. Each toolbar control binds its own AccessibilityFocusState and accepts only its exact root/control target. New presentation clears the request. Model tests start with no-op API stubs and observe the missing request before implementation. A Simulator proves model requests and dismissal, not VoiceOver speech.
- iPad: use the existing UI target with adaptive tab/sidebar helpers. An explicit ipad lane validates the device type before build and selects the adaptive scenario class. Normal all/ui gates include that class without skips. The parent inspects native chrome and actual width changes with a dedicated Simulator.
- Default palette tint: the tinted Add label uses ShellTintInk explicitly, as the avatar does. Inspect the actual toolbar in both appearances; hosted root images do not prove this control. No new palette or custom chrome is introduced.

Only Simulator is available. Physical-device VoiceOver speech and observed VoiceOver focus stay open; no task is marked complete from model or screenshot evidence alone.

### CI capacity after the review

The final full 713-file run took 43 min 54 s after acquiring the build slot; analyzer processing alone took 42 min 20 s. The earlier full run took 39 min 44 s. Set the analyzer step limit to 50 minutes. Preserve the 120-minute CI lock wait and reserve 120 minutes for the complete run, with a 240-minute job limit. This is a capacity calculation, not an observed hosted pass. The checks, source inventory, and four analysis groups stay the same.

### 23. Dedicated iPad coverage in normal CI

The full phone gate runs adaptive scenarios on a phone and cannot prove the regular-width top-tab toolbar. The same validation job creates an additional 11-inch iPad on the fixed iOS 27.0 (24A434) runtime, sets that iPad to Dark appearance, runs the `ipad` lane after normal phone comparisons, and retains both result bundles. Local light runs and this dark run provide native appearance evidence. Each created identifier is recorded immediately for cleanup if the next creation fails. Cleanup checks each exact job-owned identifier; the host lock and serial job are unchanged. Recording skips iPad acceptance. The local iPad lane duration determines its step limit; source configuration changes have no production behavior red phase. The existing installed-app red/green scenarios remain the behavior proof.

### 24. Semantic message identifiers

The identifiers for root, Add, Search and Ask AI unavailable messages belong to their title Text. The native ContentUnavailableView can become a ScrollView at larger text sizes and then exposes a container identifier on that ScrollView, leaving the title unidentified. Keeping the existing strings on the titles preserves the semantic query and avoids duplicate identifiers on title, icon and description. No appearance or spoken label changes.

### 25. Native switcher-card paging

The full hosted gate leaves a system Settings card from Reduce Motion validation. A hittable Veyrandi card can therefore be clipped at the right edge. The capture uses bounded native horizontal paging to bring that exact card fully within the screen, re-queries its frame after each gesture, and retains full-card containment before cropping. It never substitutes another card, resets the app-switcher history, or intersects away unseen content. The visible-content control and strict opacity/uniform-color mask remain unchanged.

### 26. Whole-window privacy rendering and native card boundary

The whole-card acceptance remains strict: one opaque uniform surface outside the app name, with no internal sheet contour or dimmed root exception. The captured root had seven deviations at measured curved antialiasing coordinates. The checker may extend only that curved boundary from two to three pixels; the four-pixel flat boundary and all sixteen pixels of the valid corner marker remain protected. Unexpected text, transparency, nonuniform interior pixels, and sheet chrome still fail. This calibrated outer-card exception does not change the production appearance requirement.

### 27. Shared test execution capacity

The observed full package run started 1,693 Core cases without a test-execution width limit. The linear-validation assertion exceeded its two-second bound while many other cases also took about 30 seconds. Limit compilation and Swift Testing execution to four workers using the installed Swift 6.4 CLI flags. Keep intra-test concurrency, all bundles, combined coverage, and the existing performance assertion. The next complete run must verify this execution change; contention is not claimed as the proved cause before that result.

### 28. Explicit Xcode compiler capacity

The iOS 26.5 iPad runner selected six compiler workers because the repository command supplied no worker limit. Every repository Xcode entrypoint now supplies the literal `-jobs 4`: build, analysis, tests, snapshot recording, Release verification, and Swift LSP preparation. No environment override may raise this limit. Preserve the machine-wide gate, existing command arguments, all selected cases, and all post-build verifiers. A routing test runs each actual shell script in a temporary workspace, captures Xcode arguments, and stops at a sentinel compiler failure. This proves routing only; it neither compiles source nor claims to fix native appearance delivery. Observe the missing-argument red before editing the scripts, then the routing green.

### 29. Coverage failure evidence

Hosted head 8f10366a passed all package tests but failed the coverage floor with only a rounded percentage. Its diagnostics upload contained no coverage report, so the exact counts and missing files cannot be recovered from that artifact. Copy the existing seven-bundle combined report to `.local-output/package-coverage.json` before verification and include that exact path in the always-run CI diagnostics upload. Print raw covered and executable line counts on coverage pass and failure. Preserve the export, production path filtering, module checks, and floor. Public command tests must prove that the identical report exists when the verifier starts and survives its failure; verifier CLI tests must prove exact diagnostics. These are evidence regressions, not synthetic package or hosted acceptance and not a fix for an unproved missing-line cause.

### 30. Canonical Portrait isolation in native fixtures

The earlier fixture restored an Unknown getter while a real Portrait screen remained Landscape. The attempt to preserve original physical orientation by mapping UIImage metadata is withdrawn: the actual upside-down iPad PNG was inverted while its UIImage orientation was up. Screenshot metadata cannot promise preservation of an unobservable original Unknown/upside-down pose. Follow the existing ShellIPadTests pattern instead: normalize the dedicated Simulator to concrete Portrait before work and return it to canonical Portrait after work. Remove the speculative capture-to-sensor mapper and pose preservation data. A small synchronous nonisolated global restoreShellPortrait uses the native setter and actual capture evidence. It captures no test instance and performs no asynchronous actor hop, synchronous waiter, or unchecked Sendable. The SDK main-thread check and activity attachments remain. Running-test bounded waits may check the actual portrait app window, metadata and concrete getter; cleanup remains synchronous and failure-safe.

The observed fail-fast red exposed a separate async teardown deadlock while the test held the main actor. Preserve that sample and diagnostic termination 143 without natural-cleanup credit. The subsequent old-getter red5 ended naturally with code 65 and proves the actual Landscape-to-Portrait failure. The attempted metadata preservation green also ended 65 at upside-down metadata; it is negative evidence, not four-pose acceptance. The replacement testRotationFixturesReturnToPortraitAfterEverySupportedPose exercises four supported iPad poses and three phone poses, forces the observed Unknown getter boundary, then checks canonical Portrait cleanup and pre/post PNG evidence. It never requires a down metadata encoding for the known inverted up image. Include the exact new method in the dedicated ten-case ipad lane; keep all/ui whole-bundle. Measure native duration before any CI budget change. This is test isolation for an owned destination, with no app production, private hooks, appearance, OCR, color, or financial source change. Original physical orientation preservation is outside this fixture promise.

### 31. Concurrent coverage instrumentation

Three unchanged-source full package runs passed every test but exported 21,165, 21,162, and 21,163 covered production lines. The observed differences are in CashRetentionStep and FXJSON, not the suspected FX coalescing path. Detailed final-run profiling shows impossible FXJSON execution counts near the unsigned counter limit, with ordinary surrounding counts in the thousands. LLVM coverage expressions subtract counters; lost concurrent increments can make those expressions inconsistent. Verify the installed Swift SDK's test-only `instrprof-atomic-counter-update-all` option in actual LLVM help and a bounded four-worker profile probe that also checks emitted atomic instructions and exact counts. Then forward it through SwiftPM's `-Xswiftc -Xllvm -Xswiftc` path in the existing coverage-enabled command. Retain four compilation and execution workers, all seven bundles, public assertions, and the floor. A routing red/green checks the actual compiler argument forwarding. Three full unchanged-source atomic runs must record raw combined counts and inspect detailed counters in both variable files. The candidate gives no hosted acceptance and cannot identify the missing lines in the earlier hosted report that was not retained. A remaining below-floor result stays a failure; no business source rewrite or arbitrary test-count increase belongs to this correction.

### 32. Explicit broken-response completion boundary

The first atomic full suite covered FXHTTP's response-free completion at lines 192–193 once; the third covered it zero times. Existing completion-before-start tests pass an explicit cancellation error, so they do not deterministically exercise no error plus no HTTP response. Late native cancellation callbacks can incidentally reach that branch. Add one test beside the existing body collector delegate/start tests: create the collector and an unstarted native task, deliver completion with nil error before start, then assert that start returns the existing typed FXError.invalidResponse. No request is resumed and no production behavior changes. Production TDD is not applicable because this behavior is already correct; the new regression must pass initially rather than invent a behavior red. The original atomic diagnostic chain remains failed for its invalid derived counter guard. This missing error-boundary test does not fix or conceal that separate SDK coverage-mapping gap.

### 33. Reject empty or incomplete normal Simulator results

The native orientation red command exited successfully with zero executed tests; that run earned no red or green credit. Add a post-result verifier to each normal test-ios lane. Read the actual SDK summary fields totalTestCount, passedTests, failedTests, skippedTests, expectedFailures, result, and testFailures. Require a positive total, Passed, all passed, and no failures or skips. For ipad, also read the SDK tests tree and require exactly the ten expected distinct Test Case identifiers under VeyrandiUITests, each Passed. Preserve Xcode failure even if a report is inconsistent. Save uniquely named summary and iPad tree JSON beside each xcresult and include only those sidecar patterns in the always-run CI upload. Keep recording and its expected image failures separate. Command regressions execute the real wrapper and verifier against controlled SDK-shaped output; they must first show the old wrapper accepting zero, incomplete, or skipped results, then strict rejection. These mocks prove runner behavior only. Current SDK schemas and an actual retained result establish field and identifier shapes; complete native acceptance remains separate. Worker limits, case selection, and coverage policy do not change.

The dedicated lane selects VeyrandiUITests/ShellOrientationTests/testRotationFixturesReturnToPortraitAfterEverySupportedPose by its exact method identifier. The preceding old-getter method executed a native red with one test and natural failure using the same exact-method selection pattern; the earlier class-filter run executed zero. No SDK cause is inferred from that difference. The class still contains one case, so the rename preserves the ten-case inventory. Full all and ui selections remain whole-bundle, and the post-result tree must prove execution of the new method.

### 34. Owned-phone mode initialization and run capacity

Hosted cf6b5e39 passed package coverage and semantic analysis, but its full phone gate reached the thirty-five-minute deadline while Settings privacy was still progressing. The retained log separately records five earlier UI actual-canvas readiness failures. Their decompressed original diagnostics all show requested Dark and provider Dark with initial/final opaque median 255 and a timed-out waiter; the exported full app PNG is visibly Light. All are real failures, not fixed by increasing a budget. Add one source-neutral CLI Dark-to-Light cycle after bootstatus on the exact job-owned phone. Launch built-in Preferences as a visually diagnosable surface, retain each getter and screenshot, and terminate Preferences before the unchanged tests. Do not use app style overrides, retries, erasure, or shared-service actions. Keep the strict foreground canvas oracle. The cycle mirrors the prior local live CLI initialization but earns no root-cause or hosted acceptance credit until the next exact-head native result.

Set the full phone step to fifty minutes: the observed thirty-five-minute cancellation left Settings privacy unfinished, four image-checker E2E cases and thirty-four snapshots unexecuted. Forty-nine UI cases had run with five mode failures and framework restarts; a healthy result must complete their full rendered-mode work, not count those failures as time savings. The prior complete iOS 26 command took forty-four minutes thirty-seven seconds including diagnostics. Fifty minutes is a bounded allowance for that full flow and its added cleanup case, not an assertion or diagnostics change. Current measured package, Release and semantic phases (about 8, 1.5 and 26.8 minutes), the new fifty-minute phone ceiling and the observed fifteen-minute iPad lane total about 101.3 minutes before overhead. This estimate is not a worst-case sum of every independent step ceiling; exact-head completion must still confirm the intended 120-minute validation-run envelope. Preserve the 240-minute job and 120-minute host-lock wait.


### 35. Empty-root reachability in a short native viewport

Hosted cff64e5d failed the English longest-root case at description bounds, after actual Dark delivery passed. The landscape window is 874 by 402 points; the native footer spans y 361.667 through 492.333 while the tab bar starts at y 338. The actual frame at 33 seconds in the retained video shows the footer clipped behind that bar. This proves initial clipping. It does not yet prove that native scrolling cannot reach it: ContentUnavailableView already exposes a ScrollView and a three-page vertical scrollbar in the same AX attachment. The previous test never scrolled. Preserve this distinction instead of treating the old initial-containment failure as a reachability red.

First update the installed public test to reach the title and description separately using the existing native scroll surface. Derive the unobscured viewport from its intersection with the window and visible native navigation, search and tab chrome; do not substitute whole-window containment or fixed chrome heights. Bound gestures and re-query geometry after each gesture. Require the entire canonical phrase in that viewport's captured pixel ROI, with the complete original element capture, geometry and root selection retained. Keep actual Light/Dark readiness, canonical Portrait cleanup and original appearance restoration. Normal content must remain centered. The existing title, symbol, description, fonts and native controls do not change.

An observed failure of the public reachability test authorizes the smallest native production correction. Prefer the existing scroll boundary. Transactions currently pins its native search drawer to always display; the observed 126-point unobscured viewport is shorter than its roughly 131-point title. The Search contract permits the field at rest but does not require this pinned drawer. First consider automatic native drawer presentation so scrolling can release that space. Preserve activation, query/cancellation behavior, the single native cancellation action, root selection and the existing avoidHidingContent behavior. Do not force a sidebar, manipulate native search internals or branch on runtime. Only if existing native adaptation cannot meet the observed boundary should content composition change; do not add a competing nested ScrollView. No Dynamic Type cap, reduced font, ellipsis, string substitution, app style override, private hook or new dependency is allowed. Verify normal centering, active Search/cancellation and largest short-viewport reachability on the installed phone, then affected iPad flows and image comparisons. A hosted image is visual evidence, not installed scroll proof.

The separate Russian root image contains legitimate native line hyphenation of the complete word, and the Russian Add image visibly contains lowercase "пока" although Vision returned "поКа". These are oracle portability questions, not proved missing source text. Task 18.24 preserves the strict OCR oracle and the original failures. Any alternate rendered-text evidence contract needs a separate decision before helper edits; no language correction, custom words, permissive candidate matching, character filtering or synthesized success is part of this slice.


### 36. Strict semantic reading of native rendered text

The approved scope is content completeness, not equality with every capitalization decision of Vision. The actual Russian Add crop visibly contains lowercase "пока"; the SDK result uses Cyrillic capital Ка U+041A. Unicode lowercasing preserves the same letters, while transliteration, diacritic removal, width folding and confusable replacement are forbidden. The Planning crop visibly has a native line-end hyphen and the complete next syllable. Preserve the original raw SDK strings, boxes and crops as diagnosis.

Use one pure test-support helper in Tests/VeyrandiShellTests/ShellTextReading.swift, compiled by the existing SwiftPM shell test target and included as a source in VeyrandiUITests. There is no production module or target dependency. Swift Testing regressions exercise that same helper; the UI adapter supplies native Vision top-candidate strings and normalized boxes. The helper never receives a canonical phrase. It first proves continuation from raw text and independent geometric row boundaries, removes only the single ASCII wrap hyphen at that boundary, preserves other line spacing, then lowercases the complete reading. A right-hand peer on the same row, a left-hand peer on the next row, overlapping rows, double hyphens or a next fragment that does not start with a raw lowercase letter prevent joining. The caller still requires exact canonical AX text and compares the resulting reading with the lowercased canonical phrase. Lexical hyphen ambiguity remains fail-closed; do not reconstruct an expected word.

Observe pure regression red using the existing raw whitespace-joined reading, then implement minimal semantic reading and observe green through the heavy-build gate. Include the observed two positive inputs and rejection cases for true ellipsis, a missing syllable, a missing complete word or description, internal/double hyphens, same-row fragments, capitalized next words, confusable letters and diacritics. A correctly preserved lexical hyphen still compares correctly; a line-break lexical hyphen that is ambiguous does not silently match a hyphenated canonical word. Unit boxes are controlled boundary evidence, not a replacement for actual UI acceptance. The native helper keeps recognitionLevel accurate, usesLanguageCorrection false, explicit supported language, strict geometry/opacity/mode and original captures. Do not add a snapshot matrix, dependency, retry, permissive recognition candidate, or app source change.


The first combined native regression exposed an extra pure-helper assumption: the actual Planning first-row Vision estimate has x -0.001073333466 and width 0.999632649402, although the complete native title crop is retained. Its previous-row minY 0.674703034604 is above the next-row maxY 0.556737586845, so the line break is independently proved. English native estimates also extend slightly beyond the horizontal crop edge. Require finite positive box geometry and the existing relative row/peer relations; remove the unrelated absolute zero-to-one box test rather than add a tolerance or clamp. Add this exact native estimate as a pure regression before the correction, and reject nonfinite/empty boxes. Full viewport, crop, appearance and opacity checks are unchanged.


The native scroll-limit image refines task 18.24: after automatic drawer collapse, the English title AX frame begins at y 70 while navigation ends at y 78, but its blank leading accounts for that difference and all glyphs are visibly unobscured. No additional app padding or gesture guess is justified. Validate the entire canonical phrase in the visible pixel ROI rather than demand blank AX leading fit. Project the viewport/AX intersection onto the existing native capture grid, convert it to the same display-normalized bottom-left coordinates used by the existing Vision ROI, and intersect that with the unchanged decorative-icon title region. Reject an empty ROI. Keep the original screenshot PNG and EXIF orientation; Vision already handles that image orientation. Retain full native element capture, full-screen evidence and viewport/ROI diagnostics. Keep full-capture geometry and existing actual appearance/opacity checks, and run the complete semantic phrase check only inside the visible ROI. No CGImage cropping, new orientation mapper, redraw, resize, font padding, epsilon or dependency is needed. A pure geometry regression covers the actual y 70/78 boundary, both display aspect ratios, missing intersection and pixel-grid drift. This geometry proof is not installed glyph acceptance.


### 37. Complete source-check capacity after current main integration

Exact-head d80f7dd9 Apple CI run 38122094868 failed because the ten-minute source step expired, not because a test or coverage assertion failed. Its actual PR merge checkout passed 1,591 Python tests in 583.996 seconds. Project, skill and privacy-manifest checks then passed, and Swift began its debug build before cancellation. No completed package result or coverage JSON exists for that run. Current main adds 552 Python cases relative to the 1,039-case branch-only check; no unrelated design behavior is changed by this correction. Preserve the failed stdout and do not attribute the timeout to SDK counters or invent a completed twelve-minute package phase.

Give the existing source/spec/package step fifteen minutes. The earlier ten-minute limit leaves no useful package-build capacity after the observed Python phase, while the parent reports a roughly fifteen-minute local complete-check bound. Fifteen minutes is a bounded allocation, not a claimed completed hosted duration. Keep the complete check command, all cases and assertions, four-worker limits, atomic test instrumentation, combined Sources coverage and the unchanged floor. Keep the 240-minute job, 120-minute host wait, intended 120-minute validation-run envelope, fifty-minute phone and twenty-five-minute iPad steps.

The earlier 101.3-minute estimate used a smaller source-check phase and is now stale. The observed ten-minute source step did not complete Swift work, so it supplies no new completed source duration. Fifteen minutes is an allocation supported by the near-fifteen-minute local complete check, not a measured new hosted duration. The next exact-head run must measure the complete source phase and confirm the intended 120-minute run envelope. Add a configuration regression against the real workflow source step, observe its old ten-minute red and corrected fifteen-minute green, then retain hosted acceptance separately. No local compiler or native rerun is needed for this configuration-only correction; no mock earns live credit.

### 38. Durable compact failure diagnostics

Upload summary/tree JSON, package coverage and bounded static/test logs first in a separate artifact. Then a standard-library Python exporter reads exact failed test identities from each SDK summary and exports PNG and TXT attachments with `xcresulttool export attachments --test-id` and filename filters. The installed SDK supports `--only-failures`, but an actual failed bundle contains keepAlways attachments marked `isAssociatedWithFailure:false`; that option returned an empty manifest. Exact test identity export preserves these original files without videos, resizing or redraw. Bound SDK subprocesses and the total collection deadline, retain partial output and explicit errors, and preserve the full artifact contents, action, conditions and retention. The normal-result verifier emits bounded actual summary testFailures JSON on rejection, so useful failure metadata also survives blob upload failure. Command-routing fixtures prove workflow routing only; export from an existing actual failed bundle proves retained files, not recovery of lost de2d7846 artifacts. No dependencies or app targets are added.

Task 18.24 fitting-content clarification: the actual iPad causal probe failed both root cases only at the mandatory ScrollView query, while its native hierarchy exposes the exact root text without a ScrollView and the English full-screen image shows complete centered content. Native ContentUnavailableView adaptation decides whether a scroll surface exists. The fixture must use window/chrome geometry when none exists, without issuing drags; intersect that viewport with a scroll frame and use bounded gestures only when the native scroll is present. Preserve complete actual visible-ROI phrase recognition, canonical AX labels, appearance/alpha checks, original images and cleanup. Do not wrap production content in a new ScrollView to satisfy the test's query. The current negative proves a fixture assumption, not a production text defect or completed matrix.

Full-upload capacity refinement: de2d7846 transferred 243,269,632 bytes before its five-minute cut; 15b274a5 transferred 234,881,024 bytes across 9,763 files before the same cut, while both compact artifacts completed in seconds. The latter run has no explicit network/blob exception and every source/native test gate passed. Give only the full upload ten minutes, preserving all paths and normal gates without retry or continue-on-error. The observed job took 94 min 12 s including the failed five-minute upload; an extra five-minute allocation remains below the intended 120-minute run envelope for that measurement. This is a capacity estimate, not a measured successful full transfer or worst-case guarantee. A future exact-head completed upload remains required.

### 39. Bounded nonempty Python source validation

The change `speed-up-source-check` now owns the runner bound requirement.

The integrated main runner uses host CPU count for concurrency and currently accepts an empty discovered suite. Cap the actual executor at four workers and fail before starting workers when no tests are discovered. Retain parallel batches, every discovered ID and all existing import/test/count/worker-result failures. Public CLI regressions use a simulated high-core host and bounded child-process barrier to measure actual peak concurrent workers, plus empty-directory rejection. These are runner boundary tests, not native/app proof. No dependency, Source/UI change, skip or deadline increase is needed.

Task 18.28 discovery refinement: hosted 2b40f3fc ran 1,677 discovered tests with zero failed workers but rejected one import error before Swift/native. Script-entry discovery lacked caller CWD in sys.path, while the original `python -m unittest discover` included it. Add actual caller CWD before discovery; preserve script-directory imports, directory selection and child invocation. A public absolute-entry CLI regression uses a caller-owned temporary support package and a separate test directory, without relying on an inherited PYTHONPATH. Do not change the verifier's valid package import, filter the failing module or alter the four-worker/nonempty gates.
