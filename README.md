# Cost Of Live

> [!WARNING]
> **In development: not published anywhere; no users.**
> Cost Of Live is in development, has not been published anywhere, and has no users.
> Until its first confirmed publication in the App Store, database migrations and
> backward compatibility for earlier app versions, schemas, or stored data formats
> are prohibited. Keep this warning and rule in `README.md`, `AGENTS.md`, and
> `CLAUDE.md` until that publication is confirmed.

An iOS application by **po4yka**. The bundle ID is `dev.po4yka.costoflive`.
The product name is **Cost Of Live**. The repository name is `costoflife`.

The repository contains a native SwiftUI application shell, portable SwiftPM
modules, tests, local validation tools, and shared agent skills. The planned
scope covers personal finances, expenses, investments, service
subscriptions, and AI analysis. See [the product brief](docs/product-brief.md).
The first feature and its data model still need acceptance criteria.

## Start

Use macOS with Xcode 26 or later, Swift 6.2 or later, and an iOS 26 Simulator.
The initial setup was checked with Xcode 27.0 and Swift 6.4. Select a compatible
Xcode with `xcode-select` before using the tools. Install the versions of XcodeGen
and SwiftLint in `.mise.toml` (`mise install` if you use mise).

```sh
./tools/check.sh
./tools/build.sh
open CostOfLive.xcodeproj
```

`project.yml` owns the Xcode project. After a graph change, run
`xcodegen generate` and commit the generated project with the specification.

For all iOS unit and UI tests, select a dedicated Simulator:

```sh
xcrun simctl list devices available
COST_OF_LIVE_SIMULATOR_ID='<dedicated-simulator-udid>' ./tools/test-ios.sh
```

The tools use `.local-output/` for build logs and results. They do not publish or
sign release artifacts. A paid Apple Developer account is not needed for
Simulator work. For a physical device, set your own team in an ignored
`config/Local.xcconfig`. See [signing and platform research](docs/apple-platform-research.md).

## Project guide

- [Architecture and platform plan](docs/architecture.md)
- [Apple and Swift research](docs/apple-platform-research.md)
- [Agent workflow and model guidance](docs/agent-workflow.md)
- [Installed skills and provenance](docs/skills.md)
- [Continuous integration](docs/ci.md)
- [Validation evidence](docs/setup-validation.md)

Skills are tracked in `.agents/skills`; `.claude/skills` points to the same tree.
Read `AGENTS.md` for repository rules. `CLAUDE.md` imports these rules for Claude Code.

Veyrandi is source-available, not open source. The project license is the
[PolyForm Noncommercial License 1.0.0](LICENSE): it permits noncommercial use
only, and each copy must keep the license terms and the `Required Notice` line.
The license gives no right to use the Veyrandi name or the app icon as a brand.
Vendored skills
retain their own licenses.
