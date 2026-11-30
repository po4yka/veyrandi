# Veyrandi

Veyrandi is a phonetic reworking of Verðandi.

Every financial decision shapes how you use the time you have in life.
Work turns time into money. Purchases, subscriptions, and savings show where
that resource goes next.

> [!WARNING]
> **In development: not published anywhere; no users.**
> Veyrandi is in development, has not been published anywhere, and has no users.
> Until its first confirmed publication in the App Store, database migrations and
> backward compatibility for earlier app versions, schemas, or stored data formats
> are prohibited. Keep this warning and rule in `README.md`, `AGENTS.md`, and
> `CLAUDE.md` until that publication is confirmed.

Veyrandi by **po4yka** has two native SwiftUI app targets. The first release is planned for iPhone and iPad.

| Xcode scheme | Destination | Bundle ID |
| --- | --- | --- |
| `Veyrandi` | iPhone and iPad, iOS/iPadOS 27 or later | `dev.po4yka.veyrandi` |
| `VeyrandiMac` | My Mac, macOS 26 or later | `dev.po4yka.veyrandi.mac` |

The repository contains a native SwiftUI application shell, portable SwiftPM
modules, tests, local validation tools, and shared agent skills. The planned
scope covers personal finances, expenses, investments, service
subscriptions, and AI analysis. See [the product brief](docs/product-brief.md).
The [product decision baseline](docs/product-decisions.md) records the full target
scope and the first local stage. The [domain model](docs/domain-model.md) and
[data model](docs/data-model.md) define business objects and integrity rules.
[Business models in code](docs/business-models.md) now provide the full Core model
surface, exact calculation foundation and [financial engines](docs/financial-engines.md).
Core executes accounting value commands, calendars, forecasts and funding rules.
[Currency rate integrations](docs/currency-rate-integrations.md) provide twelve direct
source routes, exact conversion and a shared query service for future UI use.
The iPhone and Mac apps write expenses to a local command journal. Personal books support opt-in encrypted iCloud sync.

## Run on Mac

Open `Veyrandi.xcodeproj`, select the **VeyrandiMac** scheme and **My Mac**, then run.
The development app requires macOS 26 or later. Create a personal account with an opening
balance and currency. Use **⇧⌘N** to enter an expense and **⌘N** to open another window.
The book stays local until you enable **iCloud sync**. On the device that holds the book,
turn on sync and save its recovery kit. On the other device, open **iCloud sync** on Mac
or **Sync and backup** on iPhone and join with that kit. The apps must use the same Apple
Account, CloudKit container, and environment. A Mac can switch back to its original book
in the sync panel.

For sync, both app IDs need a provisioning profile for `iCloud.dev.po4yka.veyrandi`.
To try the local ledger without a profile, run these commands from the repository root:

```sh
build-gate -- xcodebuild -project Veyrandi.xcodeproj -scheme VeyrandiMac \
  -configuration Debug -destination 'platform=macOS' -jobs 4 \
  -derivedDataPath .local-output/mac-local \
  VEYRANDI_MAC_ENTITLEMENTS=config/MacLocal.entitlements DEVELOPMENT_TEAM= CODE_SIGN_IDENTITY=- build
open .local-output/mac-local/Build/Products/Debug/Veyrandi.app
```

The local build keeps books in the app sandbox and shows the profile requirement in the sync panel.
See [Mac ledger tests](docs/testing.md#mac-ledger) for the desktop tests and live iCloud acceptance step.

## Start

Use macOS with Xcode 27.2 (27B52), its bundled Swift compiler, and the reference iOS 27.0 Simulator.
OpenSpec needs the Node 26.13.1 runtime pinned in `.mise.toml`.
The initial app setup was checked with Xcode 27.0 and Swift 6.4. Select a compatible
Xcode with `DEVELOPER_DIR` for the current task or `xcode-select` before using the tools. Install the versions of XcodeGen
and SwiftLint in `.mise.toml` (`mise install` if you use mise). The shader effects need the Metal Toolchain
(`xcodebuild -downloadComponent MetalToolchain`); without it, VeyrandiUI does not build.
iCloud sync needs the CloudKit container `iCloud.dev.po4yka.veyrandi` in the signing team, with the iCloud
capability and CloudKit enabled for the app identifier. Unsigned Simulator builds compile without it, and the
example book and test stores never sync.

```sh
mise install
git lfs install --local
git lfs pull
npm ci --ignore-scripts --no-audit --no-fund
git config core.hooksPath tools/git-hooks
./tools/check.sh
open Veyrandi.xcodeproj
```

The setup check above is an initial full gate. For later edits, select checks
from [the testing procedure](docs/testing.md#select-local-checks); build, test, and
analysis commands are not a mandatory sequence.

The `core.hooksPath` setting turns on the tracked Git hooks in `tools/git-hooks/`
for the clone and all its worktrees. They reject commit messages that break the
Git metadata rules and run the fast checks before a push; see
[Git hooks](docs/agent-workflow.md#git-hooks). Git then ignores `.git/hooks/`, so the
tracked `pre-push`, `post-checkout`, `post-commit`, and `post-merge` hooks run the
Git LFS hooks that `git lfs install --local` writes there.

Graphics and artwork bundles use Git LFS. Install the pinned tool before cloning,
or run the commands above after a clone made with smudging disabled. Stage intentional
media edits before checks. See [artwork storage](docs/artwork-storage.md) for hydration,
contribution, CI, and history-transfer instructions.
Run `python3 tools/verify-native-icons.py --index` to check native icon artifacts and staged delivery separately; `check.sh` includes this check.

`project.yml` owns the Xcode project. After a graph change, run
`python3 tools/verify-project.py --write` and commit the generated project with
the specification. The tool generates under the CI checkout name `veyrandi`, so
the project does not depend on the name of a clone or worktree directory.

For the iOS phone unit, UI, e2e, and screenshot lanes, use a dedicated iPhone 17 Simulator
with the exact iOS 27.0 runtime in `config/snapshot-environments.json`.
Use a separate dedicated iPhone Duo with iOS 27.1 for display and pose acceptance.
Earlier rendering profiles retain their original toolchain requirements.
Screenshot profiles require the exact Xcode builds in
`config/snapshot-environments.json`.

Find the UDID of the dedicated Simulator, and write it one time in the ignored
`.mise.local.toml` at the root of the main checkout. The test scripts read it from mise
when the shell does not set `VEYRANDI_SIMULATOR_ID`, and the worktrees under
`.claude/worktrees/` use the file of the main checkout. If mise reports that the
file is not trusted, run `mise trust .mise.local.toml` one time:

```sh
xcrun simctl list devices available
```

```toml
[env]
VEYRANDI_SIMULATOR_ID = "<dedicated-simulator-udid>"
```

```sh
./tools/test-ios.sh ui VeyrandiUITests/<Class>
```

The tools use `.local-output/` for build logs and results. They do not publish or
sign release artifacts. A paid Apple Developer account is not needed for
Simulator work. For a physical device, set your own team in an ignored
`config/Local.xcconfig`, then follow [physical device](docs/testing.md#physical-device). See [signing and platform research](docs/apple-platform-research.md).

## Development workflow

Each change meets the [simplicity standard](DESIGN.md#simplicity-standard): a
simple purpose, architecture, design, and implementation that serves the user, the
developer, and the next agent at once.

Use [OpenSpec](docs/development-workflow.md) for changed product or workflow
contracts. Implement the smallest complete slice, select coverage and validation
through [docs/testing.md](docs/testing.md), and reuse results while their inputs
remain unchanged. Archive only completed work. Normal CI retains its full gate.

OpenSpec 2.0.0 is a locked development dependency. Use the local wrapper:

```sh
./tools/openspec.sh list --specs
./tools/openspec.sh new change <change-name>
./tools/openspec.sh status --change <change-name>
npm run spec:check
```

Claude Code and Codex use the `openspec-propose`, `openspec-apply-change`, and
`openspec-archive-change` skills (`/openspec-propose` in Claude Code,
`$openspec-propose` in Codex). These agent workflows use the same tracked specs and the pre-release data policy.
See [the development procedure](docs/development-workflow.md) for the full cycle.

Swift semantic tools use Xcode's SourceKit-LSP: a tracked `swift-lsp` plugin for
Claude Code and a locked MCP bridge for Codex. Prepare the unsigned iOS index:

```sh
./tools/prepare-swift-lsp.sh
claude plugin marketplace add ./.claude/plugins --scope project
claude plugin install swift-lsp@veyrandi-agent-tools --scope project
claude plugin install veyrandi-automation@veyrandi-agent-tools --scope project
node tools/test-swift-lsp.mjs
```

Restart the agent client after setup. See [Swift LSP setup](docs/swift-lsp.md)
for tool discovery, index refresh, and limitations. The `veyrandi-automation`
plugin adds Claude Code hooks and subagents; see
[Claude Code automation](docs/agent-workflow.md#shared-automation).
Codex reads the same hooks, agents, command rules, and Xcode MCP bridge from
`.codex/` in a trusted project; review the hooks once with `/hooks`. See
[Codex automation](docs/agent-workflow.md#shared-automation).

## Tests

| Layer | Framework | Current coverage |
| --- | --- | --- |
| Unit | Bundled Swift Testing | App identity, all Core model families, exact values and local invariant checks |
| UI | XCTest + XCUIAutomation | Installed app shell on a phone: five roots, toolbar, menus, sheets, Search, Ask AI page, Hide amounts, Russian strings, system accessibility audit (semantic types) |
| E2E | XCTest + XCUIAutomation | Launch, background, resume, terminate, relaunch of the shell with its in-memory state |
| Screenshot | Point-Free SnapshotTesting 1.19.7, test-only | Seven hosted shell renders (phone, tablet, and the privacy cover visual) and seventeen Difference card renders |

`swift run veyrandi` exercises the ledger and the capture parser from the terminal in a
local book folder, with JSON in and out; see [the CLI skill](.agents/skills/veyrandi-cli/SKILL.md).
`./tools/test-ios.sh` runs the iOS and iPadOS lanes. By default it runs targeted tests: a lane
(`unit`, `ui`, `large-text` for the UI tests at the largest text size, `e2e`, or `snapshot`) and
the `Target/Class[/method]` filters that cover the change. `--full <lane>` runs a complete lane,
also `ipad` or `all`, when the owner asks or for release validation. The `ipad`
lane runs sixteen adaptive, rendered-text/ink, and Portrait-cleanup cases on a dedicated iPad Simulator. Normal screenshot
tests use exact comparison and never record references. `./tools/record-snapshots.sh` creates candidates for
manual review. Set `VEYRANDI_TEST_OUTPUT_ROOT` to put test artifacts and unique
run logs on a volume with enough free space. See [testing commands and baseline review](docs/testing.md) and
[framework research](docs/testing-research.md).

The [real on-device analysis capability lane](docs/testing.md#real-on-device-analysis-capability-lane)
uses `VEYRANDI_RUN_ON_DEVICE_ANALYSIS=1` on a capable host. Normal CI retains the
mandatory service boundary tests; an omitted capability test proves no generation.

Unit tests cover business models; UI, e2e and screenshot tests cover the current
shell. Financial workflows, storage and external services need their own observed
acceptance. The `VeyrandiMac` scheme runs its own desktop UI tests. Watch support is planned.

## Project guide

- [Name, origin, and brand meaning](docs/brand-origin.md)
- [Mascot meaning, appearance, and character guide](docs/mascot.md)
- [Mythology, money, time, and brand research](docs/brand-research/README.md)
- [Unified character and symbol icon registry](artwork/index.html)
- [Product design](DESIGN.md)
- [Design documentation map](docs/design/README.md)
- [Icon sources, native motion, and interaction checks](docs/iconography.md)
- [Product decisions and questionnaire answers](docs/product-decisions.md)
- [Domain model](docs/domain-model.md)
- [Logical data model](docs/data-model.md)
- [Business models in code](docs/business-models.md)
- [Exact numerical contracts](docs/numerical-contracts.md)
- [Unified calculation basis and execution](docs/calculation-foundation.md)
- [Accounting, obligation calendar, forecast and funding engines](docs/financial-engines.md)
- [Complete financial calculation runtime](docs/remaining-financial-calculations.md)
- [Bounded numerical analytics](docs/numerical-analytics.md)
- [Security and recovery](docs/architecture/security-and-recovery.md)

- [Development workflow](docs/development-workflow.md)
- [Swift lint and static analysis](docs/code-quality.md)
- [Testing strategy and commands](docs/testing.md)
- [Testing framework research](docs/testing-research.md)
- [Architecture and platform plan](docs/architecture.md)
- [Apple and Swift research](docs/apple-platform-research.md)
- [Agent workflow, hooks, and permissions](docs/agent-workflow.md)
- [Swift LSP for Claude Code and Codex](docs/swift-lsp.md)
- [Installed skills and provenance](docs/skills.md)
- [Continuous integration](docs/ci.md)
- [Dependency updates and security checks](docs/dependency-security.md)
- [Validation evidence](docs/setup-validation.md)

Skills are tracked in `.agents/skills`; `.claude/skills` points to the same tree.
Read `AGENTS.md` for repository rules. `CLAUDE.md` imports these rules for Claude Code.

Veyrandi is source-available, not open source. The project license is the
[PolyForm Noncommercial License 1.0.0](LICENSE): it permits noncommercial use
only, and each copy must keep the license terms and the `Required Notice` line.
The license gives no right to use the Veyrandi name or the app icon as a brand.
Vendored skills, plugins, fonts, and icons retain their own licenses.

## Native processing indicators

`VeyrandiUI` provides `ThinkingOrb` and `ThinkingOrbStatusRow`. The caller supplies
a pattern, a localized status, active state, and an optional cancellation action.
The component performs no work and reports no progress percentage. Existing
Home and Difference card loading behavior is unchanged.

In a Debug build, launch with `-show-thinking-orbs` to inspect the native gallery.
It contains synthetic examples only and is absent from Release. The public
indicator supports separately tuned 20-point inline and 64-point regular sizes,
Reduce Motion, and scene/scroll lifecycle suspension. Covered workflows must
set `isActive` to false.

## Artwork checkout

Graphics use Git LFS. After installing the pinned tools, run `git lfs install --local`
and `git lfs pull`. See [artwork storage](docs/artwork-storage.md) for validation
and recovery instructions.
