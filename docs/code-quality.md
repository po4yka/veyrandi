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

## Size and complexity budgets

These are project review budgets, not Apple requirements. Each pair is the
SwiftLint warning/error threshold. **Strict gates already fail at warning level**;
the higher value signals severity in editor diagnostics, not extra CI allowance.

| Metric | Production warning/error | Test warning/error |
| --- | --- | --- |
| File length | 400 / 600 | 800 / 1000 |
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
config links to `config/swiftlint-tests.yml`. Xcode source entries exclude these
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
one named `swiftlint:disable:next <rule>` with the concrete reason in an adjacent
comment. Keep the suppression local and review it with the change's test evidence.
A SwiftLint suppression does not disable compiler or formatter safety checks.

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
inputs. Sources with explicit macOS conditional declarations use that host context;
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

In CI, a pull request analyzes the files changed since the base branch tip, and
a push to `main` the files changed since the previous `main` tip. A push without
a known previous tip analyzes all files. The nightly and manual runs analyze all
files. They also cover the commits of a push run that a newer push cancelled.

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
