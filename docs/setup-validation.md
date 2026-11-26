> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Setup validation

Historical record. Product labels and command examples use the current naming.
The examples are current-name equivalents of the original commands, not new
executions. Original transcripts are retained in ignored local output. Current
identity validation is recorded in the standardize-product-identity change.


Observed on 2026-10-03. This record applies to the initial application shell.
It is not acceptance evidence for future finance or AI features.

## Environment

- Xcode 27.0, build 27A266a; Apple Swift 6.4.
- XcodeGen 2.46.0; SwiftLint 0.65.1; Xcode's `swift-format`.
- Dedicated Simulator: Veyrandi Development, iPhone 17 Pro, iOS 26.5.
- Simulator ID: `537C608B-BF3A-4CA7-8CEF-42E903AEBBCE` (local evidence only;
  use a dedicated device from your own inventory on another machine).

## Results

| Check | Observed result |
| --- | --- |
| `xcodegen generate` | Project and shared scheme generated |
| `./tools/check.sh` | Passed: project freshness, six skill hashes and resources, privacy plist, strict SwiftLint, strict swift-format, SwiftPM test |
| `swift test` | One Swift Testing test passed; shared UI module compiled on macOS |
| `./tools/build.sh` | Ad-hoc signed generic iOS Simulator build passed |
| `VEYRANDI_SIMULATOR_ID=537C608B-BF3A-4CA7-8CEF-42E903AEBBCE ./tools/test-ios.sh` | All scheme tests passed: one Swift Testing unit test and one XCTest UI launch test |
| Skill frontmatter validation | Six of six passed the skill-creator validator |
| Integrity failure smoke | In a temporary copy, an altered skill and an external Claude discovery link were both rejected |
| Instruments helper smoke | Both upstream Python entry points accepted `--help`; profiling was not run |
| Visual inspection | Home screen inspected in light mode at default size and dark mode at maximum accessibility text size; text was visible without clipping |
| Fresh local clone | `check.sh` and unsigned `build.sh` passed with no sibling checkout or staged input |
| CI configuration | `actionlint` passed; embedded Python parsed and runtime selection matched the local inventory; remote execution not checked |
| Independent scaffold review | No confirmed functional defect found in app graph, module boundary, signing, or privacy setup |

Build and test logs, the xcresult bundle, and screenshots are in the ignored
`.local-output/` directory. The result bundle for the observed iOS test run is
`tests-20261003T101355Z-17880.xcresult`. Xcode emitted an App Intents metadata
warning because the shell has no App Intents dependency; the build passed.

The initial screenshot command encountered a shutdown Simulator after Xcode's
test session ended. The dedicated Simulator was booted, the app was launched,
and new screenshots were captured and inspected. The dedicated device was
returned to light mode with default text size and shut down after inspection.

Project-authored diffs passed `git diff --check`. Unmodified vendored upstream
Markdown retains its original whitespace and can emit whitespace warnings in a
full historical diff. The recorded hashes cover the original upstream bytes.

## Remaining gates at initial setup

For the current Mac app and its desktop checks, see [Mac ledger tests](testing.md#mac-ledger).

- Only the iOS app exists. iPad is enabled in its device family; tablet runtime
  checks, a native Mac app, and a Watch app are future work.
- Host compilation does not prove native macOS or watchOS application behavior.
- VoiceOver speech, keyboard navigation, full accessibility auditing, physical
  devices, signing, archives, App Store assets, and distribution were not checked.
- The shell has no product data, persistence, bank or market-data integration,
  subscription scheduling, or AI provider. Define the first flow before adding
  these features; see `product-brief.md`.
- CI configuration is prepared separately. No remote workflow was run and no
  commits were pushed. Paid services and account setup remain user decisions.

On the next machine, install the pinned development tools, select Xcode, and
run the commands in `README.md`. Skills become available on a new agent turn or
session after discovery refreshes. Agent instruction parsing and model access
were checked from official documentation; a new Claude Code or Codex process
was not launched for this setup.
