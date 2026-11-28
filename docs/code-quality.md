# Swift code quality

Select local checks through [the testing procedure](testing.md#select-local-checks).
`./tools/lint.sh` checks all Swift sources without compiling; bounded edits can
lint/format the affected files. `./tools/check.sh` includes lint, tooling and
integrity checks, and host package tests with warnings as errors. Select semantic
analysis when its compiler evidence is needed. Normal CI retains both gates.
These commands do not record images or execute UI tests.

## Tools and scope

- **SwiftLint 0.65.1:** metrics, safety, naming and selected performance rules.
  Its version remains pinned in `.mise.toml`. Install with `mise install`.
- **swift-format:** the formatter bundled with the selected Xcode 27 toolchain.
  `.swift-format` owns formatting. Do not add another formatter with a second style.
  It also owns trailing commas, so SwiftLint disables `trailing_comma`.
  It also owns the brace after a multiline signature, condition or type header,
  so the `opening_brace` rule of SwiftLint ignores these three cases.
- **Swift compiler:** Swift tools 6.4, Swift 6 language mode, strict concurrency,
  warnings as errors for Xcode first-party targets, and
  `swift test -Xswiftc -warnings-as-errors` for SwiftPM. `Package.swift` and
  `project.yml` enable the same Swift 6.4 upcoming features: `ExistentialAny`,
  `MemberImportVisibility`, `InternalImportsByDefault`,
  `InferIsolatedConformances`, `NonisolatedNonsendingByDefault` (Approachable
  Concurrency), and `ImmutableWeakCaptures`. Default actor isolation stays
  `nonisolated`. `tools/tests/test_swift_settings.py` keeps the two manifests
  equal.
- **Imports:** import each module whose members a file uses. An import is
  internal unless a public declaration needs the module; then write
  `public import`.
- **SwiftLint analyze:** type-checked `unused_import` checks from a fresh compiler
  log. Syntax lint alone does not execute analyzer rules.

Lint and format include `App`, `Sources`, every test layer and `Package.swift`.
Generated project files, vendored skills, dependencies and build output are out
of scope. SwiftLint refuses an empty source inventory. The commands fail on
warnings and errors; no baseline suppresses existing findings. They do not edit
source. Format selected owned files explicitly with `xcrun swift-format format
--in-place <file>` and rerun lint. Avoid automatic formatting of parallel work.

The Xcode bundle pins the formatter; its `--version` can print `main` and does
not identify a standalone release. CI verifies the exact Xcode build before use.
A toolchain upgrade requires rerunning formatting and semantic regression checks.

## Native design rules

The `custom_rules` of `.swiftlint.yml` keep view code on the DESIGN.md decisions. They check `App`, `Mac`, `Share`,
`Sources/VeyrandiUI` and `Widgets`, and they skip comments and strings. Each message names the DESIGN.md
section and the token to use.

| Rule | Finds | Exemption |
| --- | --- | --- |
| `native_gradient` | A SwiftUI gradient type, `Gradient(`, `.conicGradient(` or `.gradient` | A gradient directly in `.mask`: the alpha masks of the 2026-10-12 and 2026-10-17 owner decisions |
| `native_color_literal` | `Color(red:`, `Color(.sRGB`, `Color(hex:`, `UIColor(red:`, `#colorLiteral` | `*+Previews.swift` sample data |
| `native_shadow` | `.shadow(` | None; the sticker modifier gets an exemption when it exists |
| `native_surface_material` | `.glassEffect(`, a system material fill such as `.regularMaterial` or `Material.thin`, `.bar` as the first argument of a call, such as `.background(.bar)`, an opaque surface fill (the `.background` style or a system background color in `.background`, `.fill`, `.listRowBackground`, `.presentationBackground`, `.containerBackground`, or a UIKit `backgroundColor`), and the prominent glass button style (`.buttonStyle(.glassProminent)`, `GlassProminentButtonStyle`) (DESIGN.md section 9, Surfaces, glass, and light). The neutral `.glass` button style of a control stays allowed. The rule reads one file and cannot see two glass actions in one sheet; the design review finds that case | `Sources/VeyrandiUI/DesignSystem`, which owns the veil, the floating glass surface, and `lumenPrimaryAction()` for the one docked action; `Privacy/PrivacyCover.swift` and `Privacy/NativeLockView.swift`, which stay opaque to hide the content; `Widgets/SurfaceChrome.swift`, whose system widget background is outside the surface layers (DESIGN.md section 16); `Mac/`, which does not link `VeyrandiUI` and uses the native desktop window background |
| `native_repeat_forever` | `.repeatForever(` | None; a loop that a workflow state starts and stops uses `phaseAnimator` or a `TimelineView` |
| `native_spacing_scale` | `.padding(` with a value outside the scale 4, 8, 12, 16, 20, 24, 28, 32 (DESIGN.md section 9) | An inset that follows a stroke or mark size, with a `swiftlint:disable:next` suppression |
| `native_bare_scale_transition` | A scale transition that does not start from a `Motion` value, also in a ternary, an `AnyTransition` value or `ScaleTransition(` | None |
| `native_ease_in` | `.easeIn` or `.curveEaseIn` as a whole token | None |
| `native_animation_without_value` | A modifier `.animation(` with no `value:` and no `body` closure | `TimelineView(.animation(...))`; a binding (`$flag.animation(`) and a transition (`.opacity.animation(`), which take no `value:` |
| `native_motion_literal` | A curve name, `.default` in an animation, a bare `withAnimation {`, `Spring(`, or a number after `duration:`, `withDuration:`, `delay:`, `bounce:` and similar labels | `Motion.swift`; `.interpolationMethod(.linear)`; `.progressViewStyle(.linear)`; a chart scale `type: .linear` |

Asset catalogs hold the generated colors, so no Swift file needs a color
exemption. `SwiftUI.AnyTransition.scale` starts at a scale of 1e-5 in the iOS 27
SDK interface, so `.scale(Motion.menuFrom)` is the start that DESIGN.md section
10 allows. For a value that has no token yet, use one named
`swiftlint:disable:next`, and give the reason in the commit message.
`tools/tests/test_code_quality.py` runs each rule on hits, clean code and the
exempt paths. The rule ideas are adapted, with new patterns and text, from
[expo/skills](https://github.com/expo/skills/blob/a9e5bd3fa00b4e61f632e43f85da73aee1942582/plugins/expo/skills/expo-design-system/references/native-slop.md)
`plugins/expo/skills/expo-design-system/references/native-slop.md` (MIT, 650
Industries) and
[emilkowalski/skills](https://github.com/emilkowalski/skills/tree/f1090bec277140d02ed202440185ad9d02ac1490/skills)
`skills/animate/SKILL.md` and `skills/remove-animations/SKILL.md` (MIT, Emil
Kowalski).

## Size and complexity budgets

These are project review budgets, not Apple requirements. Each pair is the
SwiftLint warning/error threshold. **Strict gates already fail at warning level**;
the higher value signals severity in editor diagnostics, not extra CI allowance.

| Metric | Production warning/error | Test warning/error |
| --- | --- | --- |
| File length | 400 / 600; 350 / 600 in `Sources/VeyrandiUI` | 800 / 1000 |
| Type body: class, struct, enum, actor, protocol, extension | 200 / 300 | 400 / 600 |
| Function, initializer, deinitializer or subscript body | 50 / 80 | 100 / 150 |
| Closure body | 40 / 60 | Same |
| Function parameters | 5 / 8 | 8 / 10 |
| Cyclomatic complexity | 10 / 15 | Same |
| Nested type declarations | 1 / 2 | Same |
| Nested function declarations | 2 / 3 | Same |
| Tuple members | 3 / 4 | Same |
| Line width | 120 / 160 | Same |

`.swiftlint.yml` is the production source of truth. Each test directory's nested
config links to `config/swiftlint-tests.yml`. `Sources/VeyrandiUI/.swiftlint.yml`
lowers only the file length of the UI module, so that each screen file stays small. Xcode source entries exclude these
configs from test bundle resources. Run from the root without an explicit
SwiftLint `--config`: that flag disables nested configuration discovery. The real
CLI regression tests check both production limits and inherited test safety.

Function and type lengths exclude comments/whitespace according to SwiftLint's
code-line calculation. File length ignores comment-only lines but still counts
blank lines. Extensions and protocols are included in type budgets. Parameters
with default values and switch cases count. Nesting counts declarations, not
if-statement depth or SwiftUI layout containers. Computed-property getters,
including SwiftUI `body`, are not covered by the function-length rule; their
containing type and any closures still have budgets. CodingKeys is exempt from type
nesting; other type budgets still apply.

The file/type budgets let one cohesive SwiftUI component fit while making large
stateful classes visible early. The function and closure budgets keep calculation
and interaction steps reviewable. Test bodies can carry readable setup and
assertions; their larger parameter budget accommodates snapshot configuration
and file/test/line diagnostics. Branch complexity and force-operation checks
remain active in tests. Use `#require`, `XCTUnwrap`, guarded decoding, or thrown
errors instead of force unwrap/cast/try.

Prefer a smaller responsibility, a named view component, or a behavior helper
when a budget is exceeded. Do not scatter code across arbitrary extensions or
increase a global limit to hide a finding. For a real framework constraint, use
one named `swiftlint:disable:next <rule>`, and give the concrete reason in the
commit message. Keep the suppression local and review it with the change's test evidence.
The `swiftlint-disable` rule of the [source rules](#source-rules) keeps the number of
suppressions from growing.
A SwiftLint suppression does not disable compiler or formatter safety checks.

## Source rules

`tools/swift_rules.py check` runs in `tools/lint.sh`. It reads the production
Swift files in `Sources`, `App`, `Mac`, `Widgets` and `Share`, and the test folders
for the suppression rule. Comments other than tool directives and string literals
do not count; the code of a string interpolation counts. Each finding names the
file or area and the next step.

**Module imports.** [config/module-imports.json](../config/module-imports.json)
lists the modules and frameworks that each `Sources` module can import, under the
[module contracts](architecture/module-contracts.md). SwiftPM blocks only a
first-party module that is not a declared dependency; this check also blocks a
framework. Core imports only `Foundation`. Core, Application and UI cannot import
`SwiftData`, so no storage model can cross their public interfaces. The `files`
section holds known boundary leaks, one file and one framework each:
`Observation` in `NativeAccessSession.swift` and `Security` in
`NativePersonalAPI.swift`. An exception applies only to its file. A new module,
an allowed framework that no file imports, and an unused exception fail.
Change the policy only with the module contract, in the same change.

**Ratchet.** [tools/swift-rules-baseline.json](../tools/swift-rules-baseline.json)
records how often each pattern occurs in each area (`Sources/<module>` or a
top-level folder). A count above the baseline fails. A count below the baseline
also fails until `python3 tools/swift_rules.py update` shrinks the baseline; the
command refuses to raise a count. A new rule enters the baseline with its current counts.

| Rule | Finds | Use instead |
| --- | --- | --- |
| `task-detached` | `Task.detached` | Structured work, or an `@concurrent` function |
| `unchecked-sendable` | `@unchecked Sendable` | An actor, a `Mutex`, or a `Sendable` value |
| `nonisolated-unsafe` | `nonisolated(unsafe)` | An actor, a `Mutex`, or a `Sendable` value |
| `try-optional` | `try?`, except `try? Task.sleep` | Handle or throw the error |
| `decimal-to-double` | `.doubleValue`, `.floatValue`, `Double(truncating:`, and `Double(` of a `canonicalString` | Exact arithmetic; for chart geometry, an existing `plotted` value |
| `money-double` | A name whose last word is amount, balance, price, total, cost, fee, spent, remaining or money, such as `totalAmount`, with a `Double`, `Float` or `CGFloat` type, in Core, Application, Persistence, Integrations and CLI; `totalDuration` does not count | `Money` or `ExactDecimal` |
| `unused-private` | A `private` or `fileprivate` function, type, computed property or SwiftUI property-wrapper value whose name no other line of its file uses. A stored property without a wrapper does not count, because synthesized `Codable` or a kept observer can use it; `CodingKeys` and an application delegate adaptor do not count | Delete the declaration |
| `swiftlint-disable` | Each `swiftlint:disable` directive, also in tests | Code inside the budget; see the suppression rule above |

**Hard rules.** A hard rule has no baseline. Each occurrence fails, and
`update` refuses to record one. `ui-storage` finds `UserDefaults` and
`@AppStorage` in `Sources/VeyrandiUI`. Use `NativeDevicePreferenceStore` from
Application instead; a view reads it through the `nativeDevicePreferences`
environment value ([module contracts](architecture/module-contracts.md)).

`python3 tools/swift_rules.py list <rule> [path]` prints each occurrence. Counts are
per area, so a rename inside an area keeps its count. The two amount rules apply
[numerical contracts](numerical-contracts.md): `money-double` has no allowed
occurrence, and `decimal-to-double` lists the chart conversions that remain. In
`Sources/VeyrandiUI`, only `NativeChartValue` converts, for chart geometry and the
number roll animation hint.
When code moves to another
area, edit the two counts by hand in the same change and keep the sum.

## Python and shell tools

`./tools/check.sh` runs `ruff check tools` and `shellcheck` on `tools/*.sh` and
`tools/ci-host/*.sh`. [ruff.toml](../ruff.toml) selects the pyflakes rules (`F`:
undefined names, unused imports and variables) and syntax errors (`E9`).
shellcheck uses its default rules. Both tools have exact versions in `.mise.toml`.
Vendored skill scripts under `.agents` are out of scope. Style rules are not
selected; the bugbear findings that remain (`B023`, `B905`) need review one by one
before `B` joins the selection.

## Semantic analysis

`./tools/analyze.sh` creates a fresh `.local-output/static-analysis.<id>/DerivedData`
and runs unsigned `build-for-testing` for the current host architecture and generic
iOS Simulator. It compiles the app, first-party modules and all four test targets
with the locked package graph. It does not install or boot a device or run tests.
Existing DerivedData is preserved. Logs remain in that dedicated output directory;
CI retains build/analyzer logs on failure without uploading DerivedData.

A second fresh verbose `swift build --build-tests` uses the host macOS SDK, locked
packages, four jobs, warnings as errors and a dedicated `HostBuild` scratch directory.
`tools/analysis_platforms.py` verifies the target, SDK and actual expanded response-file
inputs. An unsigned Mac build-for-testing supplies the app and desktop UI test compiler inputs.
Mac-only targets and sources with explicit macOS conditional declarations use the host context;
all other selected sources use the iOS context. A mixed-platform file receives host
semantic analysis plus complete iOS compilation; this is not semantic analysis of
every inactive branch on every platform. No file is removed from the selected union,
and a missing platform invocation fails instead of falling back. Each platform
uses at most the configured analyzer group width; platforms run sequentially.

Before `swiftlint analyze --strict`, `tools/verify-analysis.py` requires compiler
inputs for every current first-party Swift file and rejects first-party package
warnings. `Package.swift` is linted/formatted but is not an app compiler input.
The analyzer checks one file at a time, so `tools/analysis_scope.py` splits the
selected files into `VEYRANDI_ANALYSIS_JOBS` groups (default 4, at most 64).
`tools/run-analysis-groups.sh` runs them in parallel and reports every failed
group. Each group writes `ios/analyze-<n>.log` or `host/analyze-<n>.log`. The analyzed-file counts of all
groups together must match the selected files. Skipped files, analyzer
diagnostics, failed builds or invalid arguments fail the lane. A previous
successful incremental build is not valid semantic evidence.

`./tools/analyze.sh --changed-since REVISION` still builds all files and requires
complete compiler evidence. The analyzer then checks only first-party Swift
files that changed after the merge base with `REVISION`, including uncommitted
and untracked files. A change to a `.swiftlint.yml` file,
`config/swiftlint-tests.yml`, `project.yml`, `Package.swift`, a
`Package.resolved` file, an `.xcconfig` file, a file in `Veyrandi.xcodeproj/`,
`.mise.toml`, `.github/workflows/ci.yml`, or an analysis tool selects all files.
This scope cannot find an import that becomes unused in an unchanged file;
the full analysis finds it. For bounded local analysis, use this scope when the
changed inputs permit it. Shared inputs select all files automatically; broad
acceptance and the full CI runs retain full analysis.

In CI, only the nightly and manual runs analyze. The Sunday run and each manual
run analyze all files; the other nights analyze the files changed since the last
analysis that passed ([CI](ci.md#validation-and-candidates)).
Pull requests and pushes to `main` do not run semantic analysis.

Xcode settings apply warnings-as-errors to first-party targets. Do not pass the
setting globally on the xcodebuild command: Xcode's third-party SwiftPM targets
can use `-suppress-warnings`, which conflicts with `-warnings-as-errors`. Host
SwiftPM tests and the compiler-evidence guard cover our package modules separately.
Do not change dependency warning policies or relax first-party checks to pass.

The enabled semantic rule finds imports not needed for compilation. It does not
prove whole-program dead-code reachability or correct use of dynamic entry points,
reflection, privacy or financial arithmetic. Tests and review still cover those
boundaries. `unused_declaration` is not enabled as a blanket rule for public
exports, SwiftUI macros and runtime test discovery.

## Tool choice and sources

The existing tools cover this request without a new production dependency or a
paid account. Periphery's OSS repository was archived on 2026-08-12 and its
maintained product has a different commercial distribution. That tool requires
separate evaluation for the selected Swift/Xcode release before integration.
[Periphery status](https://github.com/peripheryapp/periphery).

Primary references checked on 2026-10-03:
[SwiftLint 0.65.1 analysis and nested configurations](https://github.com/realm/SwiftLint/blob/0.65.1/README.md),
[rule directory](https://realm.github.io/SwiftLint/rule-directory.html),
[unused import](https://realm.github.io/SwiftLint/unused_import.html),
[Swift formatter](https://github.com/swiftlang/swift-format).
