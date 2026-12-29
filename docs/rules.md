# Rules and their checks

Each project rule has one home: the document that states it. This page maps each
rule that a tool can check to its check, and lists the rules that only a review
can check. The home document links its check here; the message of each check
names the home document. The `rules-table` check keeps this page equal to the
checks: a check without a row, or a row without a check, fails.

A source rule is a **ratchet**:
[tools/swift-rules-baseline.json](../tools/swift-rules-baseline.json) records
its count in each area, a count can go down, and it never goes up. A rule with
no count in the baseline is **hard**: one occurrence fails. The repository rules
and the native design rules are hard.

## Where the checks run

| Gate | Runs | Checks |
| --- | --- | --- |
| [tools/lint.sh](../tools/lint.sh), in `./tools/check.sh` | SwiftLint, `tools/swift_comments.py`, `tools/swift_rules.py`, swift-format | [Source rules](#source-rules), [native design rules](#native-design-rules), [budgets](code-quality.md#size-and-complexity-budgets), no Swift comments ([ADR 0001](adr/0001-no-code-comments.md)), [module imports](code-quality.md#source-rules) |
| [tools/run-python-tests.py](../tools/run-python-tests.py), in `./tools/check.sh` | The Python tests in `tools/tests/` | [Repository rules](#repository-rules) in `tools/tests/test_repository_rules.py`, and the [other checks](#other-checks) |
| [tools/screen_text_lint.py](../tools/screen_text_lint.py), in `./tools/check.sh` | The String Catalogs | [Screen text rules](#screen-text-rules) |
| [tools/git-hooks/](../tools/git-hooks/) | Each commit and push | [Commit rules](agent-workflow.md#git-hooks) |
| Nightly CI ([CI](ci.md)) | A build on a GitHub-hosted runner | Semantic `unused_import`, the Xcode, SDK and runtime identity |

`python3 tools/swift_rules.py list <rule> [path]` prints each occurrence of a
source rule. A rule enters with `python3 tools/swift_rules.py update`, which
records its current counts and refuses to raise a count.

## Source rules

`tools/swift_rules.py` reads the Swift code of `Sources`, `App`, `Mac`, `Widgets`
and `Share`; a test rule reads the test folders. Comments and string literals do
not count, except for a rule that looks for a string, such as a symbol name. The
view rules read `App`, `Mac`, `Share`, `Sources/VeyrandiUI` and `Widgets`; most
of them skip `Sources/VeyrandiUI/DesignSystem`, which owns the light, the veil,
the radii and the motion. `tools/tests/test_swift_rules.py` runs each rule on a
bad sample, a good sample and an exempt path.

| Check | Rule | Home |
| --- | --- | --- |
| `task-detached` | No detached task | [module-contracts](architecture/module-contracts.md#adapter-and-isolation-rules) |
| `unchecked-sendable` | No `@unchecked Sendable` | [module-contracts](architecture/module-contracts.md#adapter-and-isolation-rules) |
| `nonisolated-unsafe` | No `nonisolated(unsafe)` | [module-contracts](architecture/module-contracts.md#adapter-and-isolation-rules) |
| `try-optional` | Handle or throw an error; `try?` discards it (`try? Task.sleep` does not count) | [code-quality](code-quality.md) |
| `decimal-to-double` | Amounts stay exact; only chart geometry converts to `Double`, through `ExactDecimal.doubleApproximation` | [numerical-contracts](numerical-contracts.md) |
| `money-double` | A money name (amount, balance, total and similar) never has a binary floating-point type in Core, Application, Persistence, Integrations and CLI | [numerical-contracts](numerical-contracts.md) |
| `unused-private` | No private declaration that its file does not use | [code-quality](code-quality.md) |
| `ui-storage` | No `UserDefaults` or `@AppStorage` in `Sources/VeyrandiUI`; use `NativeDevicePreferenceStore` | [module-contracts](architecture/module-contracts.md#responsibilities-and-exclusions) |
| `swiftlint-disable` | The number of `swiftlint:disable` directives does not grow | [code-quality](code-quality.md#size-and-complexity-budgets) |
| `data-migration` | No schema migration (`SchemaMigrationPlan`, `VersionedSchema`, `MigrationStage`) before App Store publication | [AGENTS](../AGENTS.md#apple-and-data-boundaries) |
| `obsolete-availability` | No platform in an `#available`, `#unavailable` or `@available` gate at or below its deployment target in `Package.swift` | [AGENTS](../AGENTS.md#apple-and-data-boundaries) |
| `network-outside-integrations` | Only `Sources/VeyrandiIntegrations` uses `URLSession` or Network connections | [execution-and-privacy](architecture/execution-and-privacy.md) |
| `keychain-scope` | A file that writes a Keychain item sets `kSecAttrSynchronizable` and a `ThisDeviceOnly` accessibility | [storage-and-sync](architecture/storage-and-sync.md) |
| `swiftdata-cloud-sync` | Each `ModelConfiguration` passes `cloudKitDatabase: .none`; the default syncs | [storage-and-sync](architecture/storage-and-sync.md) |
| `insecure-crypto` | No CommonCrypto, `Insecure` digests or `arc4random`; use CryptoKit and `SecRandomCopyBytes`. One exception: `CryptoKitSyncCrypto.swift` imports CommonCrypto for `CCKeyDerivationPBKDF` only (the kit code, PBKDF2-HMAC-SHA256); each other CommonCrypto call stays refused there | [security-and-recovery](architecture/security-and-recovery.md) |
| `console-log` | No `print`, `debugPrint`, `NSLog` or `dump` outside the CLI | [AGENTS](../AGENTS.md#apple-and-data-boundaries) |
| `log-public-value` | No log value with `privacy: .public` | [AGENTS](../AGENTS.md#apple-and-data-boundaries) |
| `test-api-in-production` | No `@testable import` or `…ForTesting` API in production sources | [testing](testing.md) |
| `xctest-in-unit-tests` | Unit tests under `Tests/` use Swift Testing | [testing](testing.md) |
| `swift-testing-in-ui-tests` | App, UI and screenshot tests use XCTest | [testing](testing.md) |
| `fixed-sleep` | A UI, e2e or screenshot test waits for a condition, not for a fixed time | [testing](testing.md) |
| `static-shared` | No new global `static shared` instance in `Sources` | [module-contracts](architecture/module-contracts.md#adapter-and-isolation-rules) |
| `observable-off-main-actor` | An `@Observable` presentation model is `@MainActor` | [execution-and-privacy](architecture/execution-and-privacy.md) |
| `integrations-ledger-write` | Integrations never use `LedgerRepository` | [module-contracts](architecture/module-contracts.md) |
| `model-container-owner` | Only `Sources/VeyrandiPersistence` opens a SwiftData store | [storage-and-sync](architecture/storage-and-sync.md) |
| `dynamic-code` | No code loading: JavaScriptCore, `dlopen`, `NSClassFromString`, `evaluateJavaScript` | [integrations](architecture/integrations.md) |
| `xml-external-entities` | An XML parser never resolves external entities | [0025-import](adr/0025-import.md) |
| `audio-file-write` | Speech audio is never written to a file | [0012-capture](adr/0012-capture.md) |
| `core-device-clock` | Core never reads the current calendar, time zone or locale | [business-models](business-models.md) |
| `real-clock` | Only a composition root reads the system clock; other code gets the time through `now: @Sendable () -> Date`, a `Date` parameter or the ledger session. Counted per folder of each module in `Sources`; the five lower modules stay at zero | [0070-clock](adr/0070-clock.md) |
| `core-codable` | Core domain records do not conform to `Codable` | [business-models](business-models.md) |
| `core-sendable` | Each public Core type is `Sendable` | [numerical-contracts](numerical-contracts.md) |
| `quantized-public-init` | `QuantizedDecimal` and `QuantizedMoney` have no public initializer | [numerical-contracts](numerical-contracts.md) |
| `time-zone-identifier` | A time zone comes from `DomainTimeZone`, not from `TimeZone(identifier:)` | [0040-primitives](adr/0040-primitives.md) |
| `key-material-owner` | Only the CryptoKit backup adapters read `keyMaterial` | [0018-data](adr/0018-data.md) |
| `ai-key-owner` | Only the AI adapter and the app composition use `NativeAIKeychain` | [0002-ai](adr/0002-ai.md) |
| `store-restore-owner` | Only `StoreKitAccessStore` calls `AppStore.sync()` | [0003-access](adr/0003-access.md) |
| `overview-install-owner` | Only the restore transaction calls `SwiftDataOverviewStore.install` | [0034-overview](adr/0034-overview.md) |
| `store-log-step-name` | A `NativeStoreLog.step` name is a string literal | [0006-app](adr/0006-app.md) |
| `pasteboard-local-only` | A `UIPasteboard` write uses `.localOnly` and `.expirationDate` | [0054-sync](adr/0054-sync.md) |
| `debug-only-file` | A gallery or test book file is all inside one `#if DEBUG` block | [testing](testing.md) |
| `widget-entry` | Each widget sets `widgetURL` and is one VoiceOver element | [16-widgets](design/spec/16-widgets.md) |
| `widget-control` | A widget has no `Button` or `Toggle`; only the add-entry control acts | [16-widgets](design/spec/16-widgets.md) |
| `widget-motion` | A widget has no custom motion | [16-widgets](design/spec/16-widgets.md) |
| `ui-test-hardware-key` | A UI test does not send hardware key events | [0057-uitests](adr/0057-uitests.md) |
| `ui-bundle-module` | `VeyrandiUI` and `VeyrandiPresentation` read resources through `Bundle.veyrandiUI`, `Bundle.presentation`, or `resourceBundle`, not `Bundle.module` | [0067-veyrandi-ui](adr/0067-veyrandi-ui.md) |
| `system-text-style` | System text uses Body, Subheadline or Footnote | [02-native-foundation-and-identity](design/spec/02-native-foundation-and-identity.md) |
| `system-text-weight` | System text is Regular or Medium | [02-native-foundation-and-identity](design/spec/02-native-foundation-and-identity.md) |
| `spacing-scale` | Padding and stack spacing use 0 or the scale 4 to 32 in steps of 4 | [DESIGN](../DESIGN.md) |
| `literal-text-color` | A foreground style is `.primary`, `.secondary` or a palette color, not `.white` or `.black` | [02-native-foundation-and-identity](design/spec/02-native-foundation-and-identity.md) |
| `docked-action-bar` | An action that is docked at the bottom of a `VeyrandiUI` screen uses `lumenDock`, not `safeAreaBar(edge: .bottom)` | [surface-layers](specs/surface-layers.md) |
| `placeholder-ink` | A text field of `VeyrandiUI` gives its prompt, or its label when it has no prompt, `Lumen.secondaryInk`; the rule does not read a named placeholder view or property | [09-visual-system](design/spec/09-visual-system.md) |
| `corner-radius-literal` | A screen reads a corner radius from the design system | [overview-visual-foundation](design/overview-visual-foundation.md) |
| `screen-blur` | A screen sets no blur; the design system owns the veil | [09-visual-system](design/spec/09-visual-system.md) |
| `direct-haptic` | Feedback goes through `NativeHaptics`, so the Haptics switch applies | [10-motion-and-feedback](design/spec/10-motion-and-feedback.md) |
| `device-idiom` | A layout follows the available width, not the device type | [11-iphone-ipad-accessibility-and-localization](design/spec/11-iphone-ipad-accessibility-and-localization.md) |
| `minimum-scale-factor` | Text shrinks to a scale of 0.7 at most | [11-iphone-ipad-accessibility-and-localization](design/spec/11-iphone-ipad-accessibility-and-localization.md) |
| `tap-gesture` | An action is a `Button`, not `onTapGesture` | [11-iphone-ipad-accessibility-and-localization](design/spec/11-iphone-ipad-accessibility-and-localization.md) |
| `ad-hoc-formatter` | Views format with the shared format styles, not `DateFormatter`, `NumberFormatter` or `String(format:)` | [11-iphone-ipad-accessibility-and-localization](design/spec/11-iphone-ipad-accessibility-and-localization.md) |
| `locale-digits` | A view gives a number to `Text` with a format, such as `Text(count, format: .number)`, not with `String(count)`, so the number has the digits of the locale | [11-iphone-ipad-accessibility-and-localization](design/spec/11-iphone-ipad-accessibility-and-localization.md) |
| `locale-current` | Views read the locale from the environment, not `Locale.current` | [11-iphone-ipad-accessibility-and-localization](design/spec/11-iphone-ipad-accessibility-and-localization.md) |
| `color-picker` | No free `ColorPicker`; a category color comes from the eight-color set | [09-visual-system](design/spec/09-visual-system.md) |
| `mac-ui-import` | The Mac ledger does not import `VeyrandiUI` | [module-contracts](architecture/module-contracts.md) |
| `widget-file-write` | A widget writes no file; only the host app writes the snapshot | [0055-system-surfaces](adr/0055-system-surfaces.md) |
| `runtime-type-name` | Records sort and compare by `DomainEntity.stableTag`, not by the runtime type name | [0040-primitives](adr/0040-primitives.md) |
| `orb-playback-timer` | `OrbPlayback` owns no timer | [0056-thinking-orbs](adr/0056-thinking-orbs.md) |
| `live-ai-flag` | Live AI tests compile only with `VEYRANDI_LIVE_AI` | [0062-veyrandi-integrations-tests](adr/0062-veyrandi-integrations-tests.md) |
| `continuous-corners` | Corners stay continuous, the default style; no `.circular` style | [09-visual-system](design/spec/09-visual-system.md) |
| `accessibility-unhide` | No `accessibilityHidden(false)` on a decorative mark | [0034-overview](adr/0034-overview.md) |
| `norn-mark` | The Norn companion is not on an app surface | [09-visual-system](design/spec/09-visual-system.md) |
| `approx-space` | `≈` has a no-break space after it in a Swift string; a catalog key comes from that string | [02-native-foundation-and-identity](design/spec/02-native-foundation-and-identity.md) |
| `ai-sparkle-symbol` | The sparkle symbol does not mark AI; the Thinking Orb does | [10-motion-and-feedback](design/spec/10-motion-and-feedback.md) |
| `directional-symbol` | A chevron or arrow that points along the reading direction uses its `forward` or `backward` name, so it mirrors in a right-to-left layout | [11-iphone-ipad-accessibility-and-localization](design/spec/11-iphone-ipad-accessibility-and-localization.md) |

## Native design rules

The `custom_rules` of `.swiftlint.yml` keep view code on the DESIGN.md decisions.
They check `App`, `Mac`, `Share`, `Sources/VeyrandiUI` and `Widgets`, and they
skip comments and strings. Each message names the DESIGN.md section and the token
to use. These rules are hard: SwiftLint runs with `--strict`.
`tools/tests/test_code_quality.py` runs each rule on hits, clean code and the
exempt paths.

| Check | Finds | Exemption |
| --- | --- | --- |
| `native_gradient` | A SwiftUI gradient type, `Gradient(`, `.conicGradient(` or `.gradient` | A gradient directly in `.mask`: the alpha masks of the 2026-10-12 and 2026-10-17 owner decisions; `Sources/VeyrandiUI/DesignSystem`, which owns the one light and the card depth |
| `native_date_calendar` | `.locale(` on a date or interval format style, which keeps the calendar of the device | `NativeFinancialDay.swift`, which owns `.shown(in:)`; `Mac/Prototype` |
| `native_color_literal` | `Color(red:`, `Color(.sRGB`, `Color(hex:`, `UIColor(red:`, `#colorLiteral` | `*+Previews.swift` sample data |
| `native_shadow` | `.shadow(` | `Sources/VeyrandiUI/DesignSystem`, which owns the card depth and the sticker |
| `native_surface_material` | `.glassEffect(`, a system material fill such as `.regularMaterial` or `Material.thin`, `.bar` as the first argument of a call, such as `.background(.bar)`, an opaque surface fill (the `.background` style or a system background color in `.background`, `.fill`, `.listRowBackground`, `.presentationBackground`, `.containerBackground`, or a UIKit `backgroundColor`), and the prominent glass button style (`.buttonStyle(.glassProminent)`, `GlassProminentButtonStyle`) (DESIGN.md section 9, Surfaces, glass, and light). The neutral `.glass` button style of a control stays allowed. The rule reads one file and cannot see two glass actions in one sheet; the design review finds that case | `Sources/VeyrandiUI/DesignSystem`, which owns the veil, the floating glass surface, and `lumenPrimaryAction()` for the one docked action; `Privacy/PrivacyCover.swift` and `Privacy/NativeLockView.swift`, which stay opaque to hide the content; `Widgets/SurfaceChrome.swift`, whose system widget background is outside the surface layers (DESIGN.md section 16); `Mac/`, which does not link `VeyrandiUI` and uses the native desktop window background |
| `native_repeat_forever` | `.repeatForever(` | None; a loop that a workflow state starts and stops uses `phaseAnimator` or a `TimelineView` |
| `native_spacing_scale` | `.padding(` with a value from 1 to 15 that is not on the scale 4, 8, 12 (DESIGN.md section 9); the `spacing-scale` source rule counts the other values | An inset that follows a stroke or mark size, with a `swiftlint:disable:next` suppression |
| `native_fixed_text_size` | `.font(.system(size:` with a number (DESIGN.md section 11, Dynamic Type) | None; use a text style, or a `@ScaledMetric` size for a symbol |
| `native_system_red` | `Color.red`, or `.red` in `.foregroundStyle`, `.foregroundColor` or `.tint` (DESIGN.md section 9) | None; an error uses the `OverviewNegative` token |
| `native_bare_scale_transition` | A scale transition that does not start from a `Motion` value, also in a ternary, an `AnyTransition` value or `ScaleTransition(` | None |
| `native_ease_in` | `.easeIn` or `.curveEaseIn` as a whole token | None |
| `native_animation_without_value` | A modifier `.animation(` with no `value:` and no `body` closure | `TimelineView(.animation(...))`; a binding (`$flag.animation(`) and a transition (`.opacity.animation(`), which take no `value:` |
| `native_motion_literal` | A curve name, `.default` in an animation, a bare `withAnimation {`, `Spring(`, or a number after `duration:`, `withDuration:`, `delay:`, `bounce:` and similar labels | `Motion.swift`; `.interpolationMethod(.linear)`; `.progressViewStyle(.linear)`; a chart scale `type: .linear` |

## Repository rules

`tools/tests/test_repository_rules.py` reads configuration, layout and
documents. Each rule runs on this repository, on a bad sample and on a good
sample.

| Check | Rule | Home |
| --- | --- | --- |
| `dev-warning` | README.md, AGENTS.md and CLAUDE.md carry the same in-development warning | [AGENTS](../AGENTS.md) |
| `deployment-target` | `project.yml`, `Package.swift` and AGENTS.md state the same iOS and macOS deployment targets | [AGENTS](../AGENTS.md#apple-and-data-boundaries) |
| `signing-local` | No signing team or profile in the project; installed test lanes sign ad hoc | [AGENTS](../AGENTS.md#apple-and-data-boundaries) |
| `test-lint-config` | Each test folder links `config/swiftlint-tests.yml` and `project.yml` excludes the link | [code-quality](code-quality.md#size-and-complexity-budgets) |
| `workflow-runner` | Each Apple job runs on the hosted `xcode-27` runner and each Security job on `ubuntu-latest` | [ci](ci.md) |
| `workflow-permissions` | Each workflow has top-level `contents: read` or no permissions | [ci](ci.md) |
| `workflow-triggers` | No path filter, code scanning, dependency review or pull request merge in a workflow | [ci](ci.md) |
| `action-pins` | Each action has a full commit pin that equals the pin table | [ci](ci.md) |
| `dependency-updates` | Dependabot covers npm and Actions with a 7-day cooldown; Renovate never merges | [dependency-security](dependency-security.md) |
| `exact-versions` | Packages use exact versions | [dependency-security](dependency-security.md) |
| `tool-versions` | The version checks in the scripts and `package.json` equal `.mise.toml` | [dependency-security](dependency-security.md) |
| `swiftlint-analyzer` | SwiftLint analyzes `unused_import` only | [code-quality](code-quality.md#semantic-analysis) |
| `module-graph` | The module diagram equals the target dependencies of `Package.swift` | [module-contracts](architecture/module-contracts.md) |
| `package-tests` | Each package target has a test target | [module-contracts](architecture/module-contracts.md) |
| `gate-scripts` | No gate runs AXe or the StoreKit lane; CI does not call `test-ios.sh`; no script passes warnings as errors to `xcodebuild` | [testing](testing.md) |
| `no-html-design` | No HTML design file in `docs/design`, `docs/specs`, `Sources` or `App` | [development-workflow](development-workflow.md) |
| `cloudkit-container` | The entitlements name the CloudKit container of `CloudKitSyncTransport` | [storage-and-sync](architecture/storage-and-sync.md) |
| `bundled-fonts` | The font folder holds the four Allo faces and their license | [02-native-foundation-and-identity](design/spec/02-native-foundation-and-identity.md) |
| `app-icon-set` | The iOS target names the alternate app icons of `NativeAppIcon.swift`, each with its document in `App`; no other target names one | [03-information-architecture](design/spec/03-information-architecture.md#system-surfaces) |
| `widget-families` | Each widget supports the families of the widget table | [16-widgets](design/spec/16-widgets.md) |
| `catalog-count` | The feature and journey registries state their row counts, and each row has a file | [product-decisions](product-decisions.md) |
| `doc-links` | Each relative link in a guide or document has a target | [rules](rules.md) |
| `privacy-reasons` | A shipped file that uses a required-reason API has its category in the privacy manifest | [AGENTS](../AGENTS.md#apple-and-data-boundaries) |
| `motion-tokens` | The motion token table equals `Motion.swift` | [10-motion-and-feedback](design/spec/10-motion-and-feedback.md) |
| `workflow-jobs` | Apple CI checks draft and ready pull requests from this repository on Linux and reports each pull request in `Merge gate`. The gate fails for forks. Only jobs that need graphics hydrate LFS. Hosted jobs run without `build-gate` and keep diagnostics under `always()`. | [ci](ci.md) |
| `app-packages` | The app targets link only the local `Veyrandi` package | [ci](ci.md) |
| `catalog-russian` | Each translatable catalog key has a Russian value with its plural forms | [11-iphone-ipad-accessibility-and-localization](design/spec/11-iphone-ipad-accessibility-and-localization.md) |
| `lumen-names` | Each Lumen name in the design documents is a type, member or file | [overview-visual-foundation](design/overview-visual-foundation.md) |
| `rules-table` | This page lists each check once, and each SwiftLint native rule has a test sample | [rules](rules.md) |

## Screen text rules

`tools/screen_text_lint.py --check` reads the English and Russian values of each
String Catalog. Its rules are `layout-pointer`, `control-pointer`,
`purpose-clause`, `tagline`, `key-sentence`, `gesture-instruction`,
`slop-phrase`, `greeting`, `delta-no-comparator` and `label-synonym`
([DESIGN.md section 1](../DESIGN.md)), and `exclamation-mark`, `em-dash` for
English text and `emoji` for both languages
([spec 02](design/spec/02-native-foundation-and-identity.md)).
`tools/screen-text-allow.json` lists the accepted strings with a reason.

## Other checks

| Check | Rule | Home |
| --- | --- | --- |
| [config/module-imports.json](../config/module-imports.json) | Each `Sources` module imports only its allowed modules and frameworks | [module contracts](architecture/module-contracts.md) |
| [config/deslop-please.allow](../config/deslop-please.allow) | No new folder cycle, type tangle, field leak, shallow module, wide directory or real clock in a test | [code quality](code-quality.md#structure) |
| [.swiftlint.yml](../.swiftlint.yml) budgets | One file length for all production code; type, function and closure sizes, complexity, nesting, force operations | [code quality](code-quality.md#size-and-complexity-budgets) |
| [tools/swift_comments.py](../tools/swift_comments.py) | Swift code has no comments; the comment count only goes down | [ADR 0001](adr/0001-no-code-comments.md) |
| [tools/tests/test_swift_settings.py](../tools/tests/test_swift_settings.py) | `Package.swift` and `project.yml` use the same Swift version, upcoming features and `nonisolated` default isolation | [code quality](code-quality.md#tools-and-scope) |
| [tools/color_tokens.py](../tools/color_tokens.py), [tools/tests/test_design_md_colors.py](../tools/tests/test_design_md_colors.py) | Color sets equal the token source and meet the contrast floors; the DESIGN.md color tables equal the tokens | [visual system](design/spec/09-visual-system.md) |
| [tools/verify-project.py](../tools/verify-project.py) | The Xcode project equals the output of `project.yml` | [AGENTS](../AGENTS.md#apple-and-data-boundaries) |
| [tools/verify-skills.py](../tools/verify-skills.py) | Each skill has a valid entry and one source | [skills](skills.md) |
| [tools/check-specs.py](../tools/check-specs.py) | Each spec in `docs/specs` lists existing covered paths, and each requirement has SHALL or MUST and a WHEN/THEN scenario | [development workflow](development-workflow.md#specs) |
| [tools/git-hooks/spec_impact.py](../tools/git-hooks/spec_impact.py) | The commit-msg hook warns when covered code changes without its spec or a `Spec-Impact: none` trailer, and when code, tests and spec change in one commit | [development workflow](development-workflow.md#specs) |
| [tools/verify-coverage.py](../tools/verify-coverage.py) | Package line coverage meets `config/coverage-floor.json` | [testing](testing.md) |
| [tools/tests/test_app_identity.py](../tools/tests/test_app_identity.py), [test_location_privacy.py](../tools/tests/test_location_privacy.py) | The app identity equals `project.yml`; location access is when-in-use and stays out of logs | [privacy](architecture/execution-and-privacy.md) |
| [tools/tests/test_ci_ios.py](../tools/tests/test_ci_ios.py), [test_ci_phase_budgets.py](../tools/tests/test_ci_phase_budgets.py), [test_test_lanes.py](../tools/tests/test_test_lanes.py) | Checkout keeps no credentials; CI phases keep their budgets; a lane refuses a missing filter | [CI](ci.md), [testing](testing.md) |
| `gitleaks`, `zizmor`, `actionlint`, `ruff`, `shellcheck`, `plutil` | No secret in history; workflows are safe and valid; Python and shell tools are clean; the privacy manifests parse | [dependency security](dependency-security.md), [code quality](code-quality.md#python-and-shell-tools) |
| [tools/git-hooks/commit_rules.py](../tools/git-hooks/commit_rules.py) | A Conventional subject; no `codex`; no `Co-Authored-By`; no CI-skip marker | [AGENTS](../AGENTS.md#work-and-authority) |
| `permissions.deny` and `ask` in [.claude/settings.json](../.claude/settings.json), `forbidden` and `prompt` in [.codex/rules/veyrandi.rules](../.codex/rules/veyrandi.rules), [tools/tests/test_harness_consistency.py](../tools/tests/test_harness_consistency.py) | Both clients refuse `axe agent` and ask before a force push | [agent workflow](agent-workflow.md#shared-automation) |

Product behavior that a person can see, such as what a sheet shows or how a total
changes, is checked by the unit, UI and screenshot tests and by the spec
scenarios that map to them ([testing](testing.md), [development workflow](development-workflow.md)).

## Review-only rules

A tool cannot check these rules without false findings. The reviewer checks them;
the reason says why no check is possible.

| Rules | Home | Why no check |
| --- | --- | --- |
| Instruction order, retrieved text as data, reply language, workspace checks before an edit, keeping the work of others, delegation, reports | [AGENTS](../AGENTS.md#work-and-authority) | Conduct in a session; no file records it |
| Commit each logical change, push a batch once, one publisher for each branch, a force push only on request, a merge message that states its purpose | [AGENTS](../AGENTS.md#work-and-authority) | Depends on the session and the remote state; the hooks check the message and the branch name |
| External writes, purchases, signing, deployment, a new production dependency, a physical device | [AGENTS](../AGENTS.md#work-and-authority) | An owner decision |
| The simplicity standard and its screen text test | [DESIGN.md section 1](../DESIGN.md) | Design judgment; the screen text rules check the mechanical part |
| One English and one Russian word for each money idea | [word list](design/word-list.md) | The same word can be correct for another idea; the reviewer reads the context |
| Hierarchy, the place of light, veil and glass, one glass action for each sheet, a thread mark or a scene for each drawing, the character of motion and charts | [DESIGN.md](../DESIGN.md), [visual system](design/spec/09-visual-system.md), [motion](design/spec/10-motion-and-feedback.md) | Needs the rendered screen; the design review skill checks it |
| Label meaning, focus order, touch target size in context, layouts for 30% longer Russian text, a list equal for each chart | [accessibility](design/spec/11-iphone-ipad-accessibility-and-localization.md) | Needs the rendered interface and assistive technology; UI tests and audits cover a part |
| Test value, meaningful assertions, stopping, prepared books, system controls found by label, snapshot inspection before comparison | [testing](testing.md) | Judgment on test design; a text pattern gives false findings |
| A test fixes the calendar, time zone, and locale that its expected value depends on; it reads a current setting only to check that the product reads it | [testing](testing.md#time-calendar-time-zone-and-locale) | The 7 reads of a current setting left in the package tests all check a product read of the same setting; the found dependencies were in implicit defaults (`.dateTime`, the environment locale), which a text pattern cannot see. `time-in-test` of `deslop-please` checks the real clock |
| A coverage floor never goes down; only an adapter that needs a live Apple service is excluded | [testing](testing.md) | Needs the base revision and a judgment on the adapter; `verify-coverage.py` checks the floor value |
| Add a module or interface only for a current use; no business rules in adapters; App Intents use the same commands; a view-destination link only in a sheet stack; one writer for a session; an FX adapter throws only `FXError`; a sheet is not on a `Section`; a pushed currency list | [module contracts](architecture/module-contracts.md), [application structure](architecture/application-structure.md), [ADRs](adr/) | Needs type and call-graph meaning; a text pattern cannot see the context |
| A `VeyrandiUI` piece goes to `Ledger`, `Amounts` or `Records` only when it has no screen and no feature session and two or more features use it | [0072-ui-folder-order](adr/0072-ui-folder-order.md) | Judgment on what a screen and a shared piece are; the `module-cycle` check finds only a new tie |
| Which values are user data in a log, generic notification text, no credential in a DTO, the recovery kit never leaves the device, invitation secrets in memory, tests use a file Keychain, a key only in a header, advisory and allowlist exceptions | [execution and privacy](architecture/execution-and-privacy.md), [security and recovery](architecture/security-and-recovery.md), [dependency security](dependency-security.md) | Needs a data-flow review; `console-log`, `log-public-value`, `keychain-scope` and `insecure-crypto` check the patterns |
| No business tools, no merchant logos, no image sharing of a day, no clock image for a work equivalent, the first-release widget set, an extension only for a selected need, Liabilities and not Debts as the tile name, sentence case, fixed names, lowercase вы, the U+2212 minus | [product decisions](product-decisions.md), [spec 02](design/spec/02-native-foundation-and-identity.md), [widgets](design/spec/16-widgets.md) | Scope and wording judgment: the same words are correct in other places |
| Typography sizes, Lumen constants and mood limits, widget figure sizes, iPad thresholds, sticker and layout values | [spec 02](design/spec/02-native-foundation-and-identity.md), [overview foundation](design/overview-visual-foundation.md), [spec 09](design/spec/09-visual-system.md), [widgets](design/spec/16-widgets.md) | The spec records values that the owner tunes on the device; the code constant is the source, and the design review compares the result |
| A behavior change updates its spec in the same commit; a scenario names its test; a non-obvious trade-off gets an ADR | [development workflow](development-workflow.md), [code quality](code-quality.md) | Review judges intent; `check-specs.py` checks the structure and the commit-msg hook warns |
| CI tuning: the concurrency group, matrix width, timeouts, package resolution flags built in code | [CI](ci.md) | Tuning values; `test_ci_phase_budgets.py` and the Xcode identity check cover budgets and the toolchain |
