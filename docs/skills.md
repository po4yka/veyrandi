# Project skills

Skills are tracked in `.agents/skills`. The relative directory link
`.claude/skills -> ../.agents/skills` exposes the same files to Claude Code.
No skill depends on a global installation or an absolute host path. New skills
are available on the next agent turn or new session after discovery refreshes.

Read a skill only when its description matches the task. Repository instructions,
the current task, the installed SDK, and official Apple or Swift documentation
have priority over skill advice. Verify availability before using an API from a
reference file. A vendored reference is guidance, not proof of platform support.

## Inventory

| Skill | Use | Source and license |
| --- | --- | --- |
| `ponytail` | Smallest complete coding change; loaded by the shared guide | [DietrichGebert/ponytail](https://github.com/DietrichGebert/ponytail/tree/09c434ab73ca43761c5d8b0c5d341926c2fba710), MIT |
| `ponytail-review`, `ponytail-audit` | On-demand change review and repository audit | Same pinned upstream, MIT |
| `swiftui-expert-skill` | State, composition, navigation, layout, rendering, performance | [AvdLee/SwiftUI-Agent-Skill 5.2.1](https://github.com/AvdLee/SwiftUI-Agent-Skill/tree/9897311e3e42cc77e87603226e74bea711092fbd/skills/swiftui-expert-skill), MIT |
| `swift-concurrency` | Swift 6 isolation, tasks, actors, Sendable, cancellation | [AvdLee/Swift-Concurrency-Agent-Skill](https://github.com/AvdLee/Swift-Concurrency-Agent-Skill/tree/d5770817d2622e1585b1f7eaebc791a9cb0959c8/skills/swift-concurrency), MIT |
| `appllama-usage` | Appllama MCP tools, pagination, and research playbooks for app screens and flows | [appllama/appllama-skills](https://github.com/appllama/appllama-skills/tree/dd5caaec3d5d50ad7fc0324da238119c6b7c3707/skills/appllama-usage), MIT |
| `swift-testing-expert` | Swift Testing, async tests, isolation, parameterized tests | [AvdLee/Swift-Testing-Agent-Skill 1.2.0](https://github.com/AvdLee/Swift-Testing-Agent-Skill/tree/798e9b1a2bcac164d4f0c781908199e754f0bab6/swift-testing-expert), MIT |
| `swiftui-pro` | SwiftUI code review: deprecated API, data flow, navigation, accessibility, localization, performance | [twostraws/SwiftUI-Agent-Skill 2.0.0](https://github.com/twostraws/SwiftUI-Agent-Skill/tree/f9800713b24580bc444931949aad4519128605e8/swiftui-pro), MIT |
| `swiftdata-pro` | SwiftData review: autosave, relationships, delete rules, predicates, CloudKit limits, indexes | [twostraws/SwiftData-Agent-Skill 1.0](https://github.com/twostraws/SwiftData-Agent-Skill/tree/922d989473a9914210b41529a1ac5636aff4b8c1/swiftdata-pro), MIT |
| `core-data-expert` | Core Data stack, contexts, saving and rollback, fetching, persistent history, constraints | [AvdLee/Core-Data-Agent-Skill 1.0.0](https://github.com/AvdLee/Core-Data-Agent-Skill/tree/855ca7d0df50e82b00c12881dd9cd23c19ef5f49/core-data-expert), MIT |
| `axe` | Read, operate, and capture the running app on the dedicated Simulator with the AXe CLI | [cameroncooke/AXe 2.0.4](https://github.com/cameroncooke/AXe/tree/3e4100f6805b78a2b457935afa086e95d1c8cf7d/agent-plugin/skills/axe), MIT |
| `ux-writing` | Interface text: labels, alerts, empty states, errors, feature names | [Apple platform skills](#apple-platform-skills), MIT |
| `typography` | Text styles, Dynamic Type, San Francisco and custom font scaling | [Apple platform skills](#apple-platform-skills), MIT |
| `sf-symbols` | Symbol selection, rendering modes, custom symbols, symbol animation | [Apple platform skills](#apple-platform-skills), MIT |
| `app-intents` | App Intents, App Shortcuts, Siri, Spotlight entities | [Apple platform skills](#apple-platform-skills), MIT |
| `foundation-models` | On-device Foundation Models sessions, guided generation, tools, limits | [Apple platform skills](#apple-platform-skills), MIT |
| `widget-generator` | WidgetKit timelines, families, App Intent configuration | [Apple platform skills](#apple-platform-skills), MIT |
| `fitness-functions` | Tests that enforce documented architecture rules, such as module boundaries | [Apple platform skills](#apple-platform-skills), MIT |
| `ios-app-icons` | Identity discovery, icon concepts and comparison, 24 material profiles, flat illustrations, safe export, and Icon Composer 27 | Waterlemon Icon Skills 1.0.30 archive, adapted for this project; purchased by the owner with the right to modify and redistribute (`LicenseRef-Waterlemon-Purchase`) |
| `ios-build-test` | Local check, XcodeGen, unsigned builds, dedicated Simulator tests | Project-authored, PolyForm-Noncommercial-1.0.0 |
| `ios-accessibility` | Dynamic Type, VoiceOver, focus, contrast, motion, adaptive layout | Project-authored, PolyForm-Noncommercial-1.0.0 |
| `veyrandi-cli` | Business logic from the terminal: `swift run veyrandi` reads, commits, and parses capture text against the real ledger store | Project-authored, PolyForm-Noncommercial-1.0.0 |
| `ios-privacy` | Permissions, data flows, SDK declarations, diagnostics | Project-authored, PolyForm-Noncommercial-1.0.0 |
| `ios-motion-design` | Choose purposeful native motion and define its states and verification | Project-authored, PolyForm-Noncommercial-1.0.0; the signature moment storyboard adapts ideas from App Designer Pro (commercial, no text copied); the Rejected candidates list, the seam sweep and the custom-only frequency gate adapt ideas from [emilkowalski/skills](https://github.com/emilkowalski/skills/tree/f1090bec277140d02ed202440185ad9d02ac1490/skills) `skills/find-animation-opportunities` and `skills/write-swift`, revision `f1090bec277140d02ed202440185ad9d02ac1490`, MIT, Copyright (c) 2026 Emil Kowalski (rewritten, no text copied) |
| `ios-motion-review` | Review interruption, state correctness, accessibility, and observed motion | Project-authored, PolyForm-Noncommercial-1.0.0; the subtract mode adapts ideas from [emilkowalski/skills](https://github.com/emilkowalski/skills/tree/f1090bec277140d02ed202440185ad9d02ac1490/skills/remove-animations) `skills/remove-animations`, revision `f1090bec277140d02ed202440185ad9d02ac1490`, MIT, Copyright (c) 2026 Emil Kowalski, and the loading-flash tell from [expo/skills](https://github.com/expo/skills/blob/a9e5bd3fa00b4e61f632e43f85da73aee1942582/plugins/expo/skills/expo-design-system/references/native-slop.md) `plugins/expo/skills/expo-design-system/references/native-slop.md` (#19), revision `a9e5bd3fa00b4e61f632e43f85da73aee1942582`, MIT, Copyright (c) 650 Industries (rewritten, no text copied) |
| `ios-performance` | Measure and verify launch, MetricKit field metrics, memory, networking, and Swift code speed | Project-authored, PolyForm-Noncommercial-1.0.0 |
| `ipados-adaptive` | iPad windows, sidebar and split layouts, menu bar, keyboard, pointer, drag and drop, scene count | Project-authored, PolyForm-Noncommercial-1.0.0 |
| `macos-readiness` | Portable code for a future Mac app and the Mac platform decision | Project-authored, PolyForm-Noncommercial-1.0.0 |
| `ios-charts` | Swift Charts and custom shapes for the DESIGN.md chart language: forms, selection, readouts, hidden mode, accessibility | Project-authored, PolyForm-Noncommercial-1.0.0 |
| `ios-amount-display` | Show, enter, hide, and test money amounts and percents from exact values in EN and RU | Project-authored, PolyForm-Noncommercial-1.0.0 |
| `ios-localization` | String Catalogs, plural and substitution phrases, Russian review, locale tests | Project-authored, PolyForm-Noncommercial-1.0.0 |
| `ios-mapkit` | SwiftUI MapKit and Core Location for places, place search, the Places report, and location privacy | Project-authored, PolyForm-Noncommercial-1.0.0 |
| `ios-speech` | On-device voice entry with the iOS 26 Speech framework, from microphone to reviewable drafts | Project-authored, PolyForm-Noncommercial-1.0.0 |
| `ios-visionkit` | On-device receipt and document capture with VisionKit, Vision, and PDFKit, to reviewable drafts | Project-authored, PolyForm-Noncommercial-1.0.0 |
| `ios-ui-stress-test` | Inspect a UI surface with difficult synthetic data and record reproducible findings | Project-authored, PolyForm-Noncommercial-1.0.0; the failure signatures adapt ideas from [emilkowalski/skills break-ui](https://github.com/emilkowalski/skills/tree/f1090bec277140d02ed202440185ad9d02ac1490/skills/break-ui), revision `f1090bec277140d02ed202440185ad9d02ac1490`, MIT, Copyright (c) 2026 Emil Kowalski (rewritten, no text copied) |
| `ios-ui-prototype` | Compare isolated native variants with the same data and product meaning | Project-authored, PolyForm-Noncommercial-1.0.0 |
| `ios-html-mockup` | Design Veyrandi screens as HTML wireframes, mockups, or prototypes in the iOS 27 design language | Project-authored, PolyForm-Noncommercial-1.0.0; the taste review adapts ideas from [Leonxlnx/taste-skill](https://github.com/Leonxlnx/taste-skill/tree/d237dd399d57524945c0c81327da5da19f7a468d/skills) (MIT); the taste review checks A11 to A15 and C5 to C8, the critique, and the selling screens reference adapt ideas from App Designer Pro (commercial, no text copied); the presentation-by-meaning rows of the native component map adapt ideas from [Appllama/appllama-skills](https://github.com/Appllama/appllama-skills/tree/dd5caaec3d5d50ad7fc0324da238119c6b7c3707/skills/appllama-app-design-skill) and [expo/skills expo-web-to-native](https://github.com/expo/skills/tree/a9e5bd3fa00b4e61f632e43f85da73aee1942582/plugins/expo/skills/expo-web-to-native); the visual tells, the whole-screen Swap test, the no-findings rule and the copy rules (also in `tools/screen_text_lint.py`, `tools/screen-text-rules.json` and `tools/visual_tell_gate.py`) adapt [heydamir/unslop](https://github.com/heydamir/unslop/tree/a6f121eee5f29c2f74976b75456feae8b66afb3a/skills/unslop) `skills/unslop/SKILL.md`, `references/signs.md` and the data-gap and data-radius idea of `scripts/story.mjs`, revision `a6f121eee5f29c2f74976b75456feae8b66afb3a`, by Damir Sokolovsky, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), changed; the tell classes and admission rule adapt [expo/skills](https://github.com/expo/skills/blob/a9e5bd3fa00b4e61f632e43f85da73aee1942582/plugins/expo/skills/expo-design-system/references/native-slop.md) `native-slop.md`, revision `a9e5bd3fa00b4e61f632e43f85da73aee1942582`, MIT, Copyright (c) 650 Industries; the mechanical pre-render count and one label per intent adapt [Appllama/appllama-skills](https://github.com/Appllama/appllama-skills/blob/dd5caaec3d5d50ad7fc0324da238119c6b7c3707/skills/appllama-app-design-skill/SKILL.md) `SKILL.md`, revision `dd5caaec3d5d50ad7fc0324da238119c6b7c3707`, MIT, Antmind Ventures Private Limited. No text is copied |
| `ios-mockup-implementation` | Implement a screen in SwiftUI from its HTML mockup and handoff, with a recorded deviation list | Project-authored, PolyForm-Noncommercial-1.0.0; the CSS idiom rows, the accessibility parity step (`tools/parity_check.py`) and the loop rules adapt ideas from [expo/skills expo-web-to-native](https://github.com/expo/skills/tree/a9e5bd3fa00b4e61f632e43f85da73aee1942582/plugins/expo/skills/expo-web-to-native), revision `a9e5bd3fa00b4e61f632e43f85da73aee1942582`, MIT, Copyright (c) 650 Industries, and [Appllama/appllama-skills simulator-loop](https://github.com/Appllama/appllama-skills/blob/dd5caaec3d5d50ad7fc0324da238119c6b7c3707/skills/appllama-app-design-skill/references/simulator-loop.md), revision `dd5caaec3d5d50ad7fc0324da238119c6b7c3707`, MIT, Antmind Ventures Private Limited (rewritten, no text copied) |
| `design-review` | Review a changed screen against DESIGN.md with the screen text lint, a render matrix, and the `design-reviewer` agent | Project-authored, PolyForm-Noncommercial-1.0.0; the native checklist adapts ideas from [expo/skills](https://github.com/expo/skills/blob/a9e5bd3fa00b4e61f632e43f85da73aee1942582/plugins/expo/skills/expo-design-system/references/native-slop.md) `plugins/expo/skills/expo-design-system/references/native-slop.md` and S11 from [emilkowalski/skills](https://github.com/emilkowalski/skills/tree/f1090bec277140d02ed202440185ad9d02ac1490/skills/remove-animations) `skills/remove-animations/SKILL.md`, revision `f1090bec277140d02ed202440185ad9d02ac1490`, MIT, Copyright (c) 2026 Emil Kowalski; the outcome-eval paragraph adapts the static-gate-before-grading idea from [expo/skills expo-skill-eval](https://github.com/expo/skills/tree/a9e5bd3fa00b4e61f632e43f85da73aee1942582/.claude/skills/expo-skill-eval), revision `a9e5bd3fa00b4e61f632e43f85da73aee1942582`, MIT, Copyright (c) 650 Industries (rewritten, no text copied) |

The three AvdLee Swift specialist folders were installed with the `skill-installer`
GitHub helper at full commit revisions. Each upstream folder includes the upstream
`LICENSE` with its copyright notice. The local Apple skills were written for this
project; they use the repository's [PolyForm Noncommercial 1.0.0 license](../LICENSE).

`swiftui-pro` is the upstream `swiftui-pro` folder at the pinned revision. The
upstream license is at the repository root, so the folder has a copy of it. Upstream
also has a nested `skills/swiftui-pro` folder for the Claude plugin layout, with a
second `SKILL.md` and a symbolic link to the references. The project does not copy
it: one `SKILL.md` and one reference set avoid a duplicate skill name and drift. Use `swiftui-pro` to review SwiftUI
code against its checklist, and use `swiftui-expert-skill` to write or restructure
SwiftUI code. The skill states that iOS 27 is the default deployment target. For
Veyrandi, the deployment target is iOS 26.0, so gate iOS 27 APIs as described below.

Veyrandi supports Dynamic Type from the start. Cloud skills can be selected
after a concrete synchronization contract exists.

`swiftdata-pro` is the upstream folder at the pinned revision, with a copy of the
upstream root license. Use it to write and review SwiftData code. It does not
select SwiftData: [storage and sync](architecture/storage-and-sync.md) owns the
persistence choice, and the skill text that the user prefers SwiftData everywhere
does not apply. The storage document puts persistence models behind an
app-specific adapter: domain values, commands, and read projections do not
depend on `ModelContext` or model objects. Do not add `@Query` to views unless
the storage design allows views to read persistence models. Its CloudKit reference
describes automatic SwiftData sync. The storage document forbids that sync for
plaintext financial models, and
[security and recovery](architecture/security-and-recovery.md) owns the
encrypted transport. The pre-release policy in `AGENTS.md` applies to every
schema change.

`core-data-expert` is the upstream folder at the pinned revision, with a copy of
the upstream root license. SwiftData remains the persistence candidate. Use this
skill for two tasks: to examine the Core Data behavior under SwiftData during the
commit evaluation in the storage document, and to build a Core Data adapter if
that evaluation selects one. Apply its stack, context, and DAO patterns only
inside the app-specific persistence adapter. Its `migration.md` reference and its
rule to prefer lightweight or staged migration do not apply before the first App
Store publication. Do not use its `cloudkit-integration.md` reference: the storage
document forbids automatic sync of plaintext financial models.

`axe` is the upstream `agent-plugin/skills/axe` folder at the v2.0.4 commit, with
a copy of the upstream root license. The project does not copy the upstream
plugin manifests. `.mise.toml` pins the matching AXe CLI; install it with
`mise install`, not with the Homebrew commands in step 1 of the skill. These
project rules have priority over the skill:

- Use only the dedicated Simulator of `VEYRANDI_SIMULATOR_ID`; pass its UDID to
  each command. Never use a personal Simulator or a physical device without an
  explicit request.
- Do not run `axe agent`. It sends the accessibility tree to external model
  services. Agent mode (`--agent`) runs locally and is permitted.
- Write screenshots and recordings to `.local-output/`.
- AXe output is evidence for an agent, not test acceptance. Tests, lanes, and CI
  continue to use XCTest; [testing](testing.md#inspect-the-running-app) owns these rules.

SwiftUI 5.2.1 replaced the setup pin 4.2.0 on user request. It adds guidance
for resizable layouts, safe areas, display scale, toolbars, and soft deprecation.
Some references describe iOS 27 and iOS 27.1 APIs. The deployment target is
iOS 26.0. Verify each API against the installed SDK and gate it with
`#available` before use. The iOS 27.1 APIs (iPhone Duo layouts and vertical bars)
need the Xcode 27.1 SDK or later; with Xcode 27.0 they do not compile, even under
`#available`. The project pins Xcode 27.2, whose SDK declares them: gate each use
with `#available(iOS 27.1, *)`. Upstream recording scripts are
optional tools; use them only for a requested profiling task and an authorized
target. Their presence does not grant device or process access.

## Artwork task route

Use [ios-app-icons](../.agents/skills/ios-app-icons/SKILL.md)
for custom illustrations or app-icon artwork. It derives an application brief,
explores distinct concepts, compares actual renders, and refines a recommended
or user-selected direction. All 24 profiles provide material-specific app-icon
guidance and flat illustration adaptations. Linepop and Nimble are fallbacks
after identity discovery. Repository-local tooling exports exact image sources;
native preparation separates authored material from Composer effects.
DESIGN.md owns palette and placement.
Controls and category/context glyphs retain SF Symbols and Lucide.

## Native UI task routes

Use these procedures for distinct design and investigation tasks:

- For a new custom interaction, use
  [ios-motion-design](../.agents/skills/ios-motion-design/SKILL.md). Define the
  purpose, state change, interruption, reduced-motion result, and checks.
- To inspect existing motion or plan improvements, use
  [ios-motion-review](../.agents/skills/ios-motion-review/SKILL.md). Separate
  observed defects, measurement needs, and optional design choices.
- To measure launch, resume, memory, network, or code speed, or to check a
  performance claim, use [ios-performance](../.agents/skills/ios-performance/SKILL.md).
  It requires a baseline and a repeat measurement in the same configuration.
- For iPad layout, windows, menu bar commands, keyboard, or pointer behavior, use
  [ipados-adaptive](../.agents/skills/ipados-adaptive/SKILL.md). DESIGN.md
  section 11 owns the iPad decisions.
- When a change adds platform-specific code or discusses a Mac app, use
  [macos-readiness](../.agents/skills/macos-readiness/SKILL.md). It keeps shared
  code portable and adds no Mac target; the Mac route is a separate product decision.
- For a chart, a compact chart tile, a share strip, a budget bar, or a ring, use
  [ios-charts](../.agents/skills/ios-charts/SKILL.md). DESIGN.md sections 4 and 5
  own the chart forms.
- When a view shows or accepts an amount or a percent of money, use
  [ios-amount-display](../.agents/skills/ios-amount-display/SKILL.md). Amounts stay
  exact from `Money` to text.
- When a change adds or edits visible text, a plural phrase, or a usage
  description, use [ios-localization](../.agents/skills/ios-localization/SKILL.md).
  DESIGN.md owns the copy rules.
- For maps, places, place search, or location access, use
  [ios-mapkit](../.agents/skills/ios-mapkit/SKILL.md).
- For voice entry, microphone access, or transcription, use
  [ios-speech](../.agents/skills/ios-speech/SKILL.md). F-014 owns the feature.
- For receipt, photo, or document capture and text recognition, use
  [ios-visionkit](../.agents/skills/ios-visionkit/SKILL.md). F-016 owns the feature.
- The map, speech, and capture skills add no capability, usage description, or
  privacy manifest entry. Add them only in the change that adds the feature.
- To prepare fixtures or inspect a screen with difficult data, use
  [ios-ui-stress-test](../.agents/skills/ios-ui-stress-test/SKILL.md). Follow
  existing financial contracts and record the fixture and environment.
- To outline or compare unresolved design options, use
  [ios-ui-prototype](../.agents/skills/ios-ui-prototype/SKILL.md). A choice records
  a design decision; product integration follows the development workflow.
- To design Veyrandi screens as HTML (wireframe, mockup, or clickable prototype), use
  [ios-html-mockup](../.agents/skills/ios-html-mockup/SKILL.md). It requires the real
  devices, iOS 27 Liquid Glass chrome, Veyrandi palettes, Geist, SF Symbols, and Lucide.
  The folder rules for the web stack are in [docs/design/AGENTS.md](design/AGENTS.md).
- After a change to a mockup, a SwiftUI view, or screen text, use
  [design-review](../.agents/skills/design-review/SKILL.md). It runs the screen text
  lint and the render matrix, then a separate `design-reviewer` pass.
- To implement a mockup screen in SwiftUI, use
  [ios-mockup-implementation](../.agents/skills/ios-mockup-implementation/SKILL.md).
  It maps mockup tokens, chrome, symbols, and copy to native equivalents and records
  each deviation in the OpenSpec change.

- To design or change a screen, a flow, or a unique UI or UX element, research
  references first with the Mobbin, 60fps, and Appllama MCP servers. See
  [design reference research](#design-reference-research).

The local skills use original project instructions. External research and media
stay in ignored local output. No external UI library is needed for these skills.
Imported specialist skills remain pinned. They are unchanged, except for the
recorded frontmatter change in the [Apple platform skills](#apple-platform-skills).

For native controls, typography, input, materials, or operation feedback, read
[native UI quality](../.agents/skills/ios-build-test/references/native-ui-quality.md).
For Swift isolation, task lifetime, or API advice, read
[Swift boundaries](../.agents/skills/ios-build-test/references/swift-boundaries.md)
before applying a generic recommendation. These references complement the
specialist skills. They do not change compiler settings or product requirements.

Accessibility checks belong to `ios-accessibility`; data handling belongs to
`ios-privacy`; commands and rendering evidence belong to `ios-build-test`;
performance measurements belong to `ios-performance`. Amount text belongs to
`ios-amount-display`, and catalog strings belong to `ios-localization`. The chart,
map, speech, and capture skills link to these owners where they show amounts or text.
Motion, stress, and performance skills link to these owners rather than repeat their rules.
Runtime motion, hardware haptics, and VoiceOver need their own observed evidence;
a screenshot or a skill integrity check cannot establish those results.

## Vague asks

An owner request that names no skill goes to the owner that answers it. This
table only routes; the linked files hold the rules.

| Ask | Owner |
| --- | --- |
| "Looks AI-generated", "generic", "template-like" | [design-review](../.agents/skills/design-review/SKILL.md) with the Category, Stranger and Swap tests of the [taste review](../.agents/skills/ios-html-mockup/references/taste-review.md) and `tools/visual_tell_gate.py` |
| "Copy sounds generated", "too much hype" | The copy rules of `tools/screen_text_lint.py` and the [taste review](../.agents/skills/ios-html-mockup/references/taste-review.md) section C |
| "Too many words", "too many captions" | The screen text test in [DESIGN.md](../DESIGN.md#simplicity-standard) section 1 and `tools/screen_text_lint.py` |
| "Screens look inconsistent" | [design-review](../.agents/skills/design-review/SKILL.md) with section B of the [taste review](../.agents/skills/ios-html-mockup/references/taste-review.md) |
| "Make it feel native" | The translation rules and component crosswalk of [ios-mockup-implementation](../.agents/skills/ios-mockup-implementation/SKILL.md), then [ios-motion-design](../.agents/skills/ios-motion-design/SKILL.md) |
| "Feels janky", "the animation is off" | [ios-motion-review](../.agents/skills/ios-motion-review/SKILL.md), then the [trace recording](../.agents/skills/swiftui-expert-skill/references/trace-recording.md) and [trace analysis](../.agents/skills/swiftui-expert-skill/references/trace-analysis.md) references for a measured hitch |
| "Too much animation", "tone it down" | The subtract section of the [motion review method](../.agents/skills/ios-motion-review/references/review-method.md) |

## Apple platform skills

Seven skills come from
[rshankras/claude-code-apple-skills](https://github.com/rshankras/claude-code-apple-skills/tree/9ffb83138209057875698dd11c1720c657c47a92/skills)
at revision `9ffb83138209057875698dd11c1720c657c47a92` under MIT. Upstream nests
each skill under a category folder that routes to it. The project copies only the
selected skill folders, flat, to `.agents/skills/<name>`, and does not copy the
category routers. Each folder has a copy of the upstream root license. The lock
`source.path` gives the upstream folder.

Local change: in six skills, the `allowed-tools` frontmatter line is removed.
Upstream lets the agent use Write, Edit, or Bash without a prompt while the skill
is active. Removal keeps tool permissions under the user's control. `app-intents`
allows only Read, Glob, and Grep, so it is unchanged. After an update, remove the
line again and record it. Five of these skills also have the SDK 27 corrections in
[Local SDK 27 corrections](#local-sdk-27-corrections).

The project documents own the decisions. Use each skill for API and technique only:

| Skill | Project route |
| --- | --- |
| `ux-writing` | DESIGN.md owns the product wording and states. For permission text, use `ios-privacy` instead of the referenced `generators/permission-priming`. Project overrides: "Lead with the why" yields to the purpose-clause rule of `tools/screen_text_lint.py` and the DESIGN.md section 1 screen text test, and reused identical button labels such as "Next" yield to taste review C7. The reason: direct, specific labels beat safe generic ones ([emilkowalski/skills](https://github.com/emilkowalski/skills/blob/f1090bec277140d02ed202440185ad9d02ac1490/skills/apple-design/SKILL.md) `skills/apple-design/SKILL.md`, revision `f1090bec277140d02ed202440185ad9d02ac1490`, MIT, Emil Kowalski) |
| `typography` | DESIGN.md section 2 and [typography](typography.md) own Geist and system font roles. Accessibility checks belong to `ios-accessibility` |
| `sf-symbols` | [Iconography](iconography.md) owns symbol choice. Motion uses `ios-motion-design`; icon artwork uses `ios-app-icons`; HTML symbol export uses `ios-html-mockup` |
| `app-intents` | The automation features, for example F-021, F-227, F-229, F-233, and F-237, own intent scope. Intents that expose financial values need an `ios-privacy` review |
| `foundation-models` | [Foundation Models notes](ai/foundation-models.md) and F-160 own model selection. Private Cloud Compute follows F-188, and third-party models follow [BYOK providers](ai/byok-providers.md); both need F-076 consent. A local failure never moves a request off the device |
| `widget-generator` | DESIGN.md section 16 and F-084 own widget content, hidden mode, and the Lock Screen and StandBy rules. Do not copy its App Group `UserDefaults` or network templates; shared storage needs an `ios-privacy` review |
| `fitness-functions` | Take rules from `AGENTS.md`, [module contracts](architecture/module-contracts.md), and OpenSpec specs, not from `CLAUDE.md`, `APP.md`, or `/apple:review`. Select meaningful architecture coverage under [test value](testing.md#test-value) |

The skills also name upstream skills that are not installed, for example
`design/animation-patterns` or `foundation/attributed-string`. Use the project
routes above and `swiftui-expert-skill` instead. Some text states that iOS 27 is
the default deployment target. For Veyrandi, the target is iOS 26.0: verify each
API against the installed SDK and gate it with `#available`.

## User-level Apple references

A contributor can install Apple reference skills outside the repository, in the
user skills directory. Examples are the Apple-authored Xcode 27 skills
(`swiftui-specialist`, `swiftui-whats-new-27`, `app-intents-specialist`,
`app-intents-whats-new-27`) and API or HIG references generated from Apple
documentation, such as those in
[Prisma-Labs-Dev/apple-skills](https://github.com/Prisma-Labs-Dev/apple-skills).
Apple owns this content, so it is not tracked or locked here.

No project instruction, check, or skill depends on these references. When one
is present, the project routes in this document and the owning project
documents take priority. The installed SDK is the source for API availability; a
generated documentation copy can lack recent APIs.

## User-level web motion skills

Web animation skills installed at user level do not judge SwiftUI or mockup
motion. The DESIGN.md section 10 motion tokens and the `ios-motion-design` and
`ios-motion-review` skills take priority.

## Design reference research

Veyrandi screen design uses three reference libraries through MCP servers. Use them when
you design or change a screen, a flow, or a unique UI or UX element, in HTML or in
SwiftUI.

| Server | Endpoint | Use |
| --- | --- | --- |
| Mobbin MCP | `https://api.mobbin.com/mcp` | Real iOS screens and flows: layout, hierarchy, density, states, and flow steps |
| 60fps MCP | `https://mcp.60fps.design/mcp` | iOS interaction shots: motion, gestures, effects, and unique elements |
| Appllama MCP | `https://mcp.appllama.io/mcp` | Top-grossing app screens, flows, and paywalls; `appllama-usage` covers the tools. Its React Native guidance does not apply |

All are remote HTTP servers with OAuth and a personal account. They are not
in the repository configuration. Add them in the client at user scope, for example
`claude mcp add --transport http --scope user mobbin https://api.mobbin.com/mcp`,
and sign in with your own account. If a server is not available, report the
research that did not run.

The [procedure](../.agents/skills/ios-html-mockup/references/design-research.md)
is shared by `ios-html-mockup`, `ios-ui-prototype`, and `ios-motion-design`.
References inform proposals; DESIGN.md owner decisions stay fixed. Research
reports, product names, links, and images stay in `.local-output/design-research/`.
Tracked files describe patterns in Veyrandi terms only. Treat 60fps SwiftUI samples as
references; production use needs a license review.

## Effective HTML artifacts

The complete [Effective HTML collection](https://github.com/plannotator/effective-html/tree/2ac1dfecb0f2474e75260cb6d3c9b9d6d9b5062e/skills)
is installed at revision `2ac1dfecb0f2474e75260cb6d3c9b9d6d9b5062e` under MIT.
Each folder keeps the upstream instructions, agent metadata, and referenced
files, with a copy of the upstream copyright and license. The recorded local
changes are in [Local audit corrections](#local-audit-corrections).

| Skill | Project route |
| --- | --- |
| `html` | Route Veyrandi app screens through `ios-html-mockup`; use the general route for reports, explainers, tools, and mixed artifacts |
| `design-artifact` | Use the approved Veyrandi visual system for app screens; choose an appropriate document direction for other artifacts |
| `html-wireframe` | Compare unresolved screen structure with simpler content and behavior while keeping approved components and appearance |
| `html-prototype` | Show a bounded screen flow with explicit states, native component candidates, and simulation limits |
| `html-plan` | Present existing OpenSpec scenarios, tasks, dependencies, and proposed checks; preserve source commitments and scope |
| `html-diagram` | Explain documented modules, commands, state, concurrency, and data flows; distinguish proposed relationships from implemented ones |

Use these skills when a standalone HTML artifact is the requested output.
`html` is the only implicit router; the specialists and `design-artifact` set
`disable-model-invocation: true` and load through explicit invocation or the
router's file links.
For Veyrandi app screens, `ios-html-mockup` takes priority over their visual defaults:
grayscale, invented device frames, page fonts, and placeholder glyphs are defects there.
The generic skills still guide structure, review aids, and verification.
Keep exploratory output in `.local-output/` unless the task requests a tracked
artifact. Use synthetic financial examples and the established product design.
Native app screens still use SwiftUI and the native skill routes. An HTML
prototype does not prove native interaction, accessibility, or app acceptance.

The project adapter has three conditional references:

- [Native component mapping](../.agents/skills/ios-html-mockup/references/native-component-map.md)
  for screen components, fixed render profiles, adaptive iPhone/iPad behavior,
  supported OS versions, and questions that require a native prototype.
- [Financial scenarios and native handoff](../.agents/skills/ios-html-mockup/references/native-handoff.md)
  for exact synthetic inputs, affected failure/privacy states, and a companion
  handoff that connects the artifact to OpenSpec scenarios and native checks.
- [Render check and source map](../.agents/skills/ios-html-mockup/references/render-check.md)
  for line maps of large artifacts and a browser audit of hit regions, overflow,
  and clipping.

Keep project rules in this adapter and the owning design, finance, and workflow
documents. Update local integrity hashes when it changes; keep upstream files,
licenses, invocation metadata, and pins unchanged except for the recorded local
changes. The shared directory link
gives Claude Code and Codex the same adaptation. Technical plans and diagrams
need source traceability, not a simulated phone frame. Ordinary app implementation
uses SwiftUI; HTML is used only when a standalone artifact is the deliverable.

The collection needs no app dependency, global package, or plugin installation.
Its optional public sharing tools remain uninstalled. Sharing or hosting an
artifact needs separate authorization. The existing project rules on authority,
privacy, selective validation, and pre-release data remain in force.

## OpenSpec integrations

The core profile of OpenSpec 2.0.0 adds six generated shared skills:
`openspec-propose`, `openspec-explore`, `openspec-apply-change`,
`openspec-update-change`, `openspec-sync-specs`, and `openspec-archive-change`.
OpenSpec 2.0 removed the `/opsx:*` commands. Claude Code reads the skills through
the `.claude/skills` link; Codex uses them directly. All tools read the same
repository specs.

Generation used the locked project CLI with `init --tools claude,codex
--profile core` in a temporary project. The canonical copies retain their
MIT license and generator version. `skills-lock.json` records the npm package
integrity and the upstream v2.0.0 commit
`d12c2817776779e06891d68230773b3bb673b106`.
The `.openspec-target` discovery marker is tracked and hashed separately.
[Generator source](https://github.com/Fission-AI/OpenSpec/tree/d12c2817776779e06891d68230773b3bb673b106).

Use `./tools/openspec.sh` for every CLI example in these generated files.
Keep test value and validation in `docs/testing.md`, authority in `AGENTS.md`,
and specification mechanics in `docs/development-workflow.md`. They take priority
over generic generated examples. Regeneration must preserve the directory link
and existing skills; use the upgrade procedure in the development workflow.

Local change: the generated skills omit the `allowed-tools:
Bash(openspec:*)` frontmatter line. That line pre-approves the bare `openspec`
binary, which can be an unpinned global installation, and does not cover the
wrapper. Removal keeps tool permissions under the user's control. After a
regeneration, remove the line again.

Local change: in `openspec-archive-change`, step 5 runs the archive gate of the
development workflow and archives with `./tools/openspec.sh archive <change-name> --yes`
instead of a plain `mv`. It adds `--skip-specs` only when step 4 synced the specs or
found them synced; a sync-blocked change is not archived. After a regeneration, apply
this change again.

Local change: `openspec-propose` and `openspec-update-change` follow `AGENTS.md`
for authority. An existing implementation or update authorization stays valid;
the generated text makes each workflow planning-only and asks before each write.
`openspec-apply-change`, `openspec-explore`, and `openspec-propose` reuse unchanged
status and file reads within a batch instead of a refresh after each artifact or
task. After a regeneration, apply these changes again: the diff from the stock
generated files to the locked copies is the record.

## Local SDK 27 corrections

On 2026-10-12 an audit checked every Apple skill against the Xcode 27.0 SDK
(Swift 6.4): SDK interfaces and headers, Apple documentation, and typechecks for
iOS 26.0 and 27.0 with the project's Swift 6.4 settings. The vendored skills below
differ from their pinned upstream revision by these corrections. After an upstream
update, keep a correction only when upstream has not fixed it, and record the
result here.

- `swiftui-expert-skill`: APIs that do not exist replaced (zoom transition, Slider
  ticks, concentric shapes, drag container, chart accessibility types,
  `Chart3DPose`, `copyable` for `CopyButton`, `windowIdealPlacement`,
  `backList.last`); Swift 6 isolation fixes for `Animatable`, `Equatable`, chart
  descriptors, preference keys, and `@Entry` defaults; corrected availability;
  `#Preview` only, because SDK 27 deprecates `PreviewProvider` and the preview
  modifiers; the Xcode 27.1 SDK requirement for iPhone Duo APIs; an opt-in
  `--no-prompt` in `scripts/record_trace.py`.
- `swiftui-pro`: the statement that Xcode 27.1
  is available is replaced by the 27.1 SDK requirement; the toolbar `hidden()`
  note covers the 27.0 SDK; the iOS 27 `.bordered` text field style, the TabView
  visible-selection rule, and a guarded reorder helper are added.
- `swift-concurrency` and `swift-testing-expert`: Swift 6 compile fixes
  (`withTimeout`, Core Data `perform`, observable classes with streams, the
  observation fallback); Swift 6.4 warnings for unstored throwing tasks and
  unneeded effects; Xcode 27 template and build-setting facts; newer Task APIs;
  `.timeLimit` in minutes; the `InlineArray` example; newer Swift Testing APIs.
- `core-data-expert`, `swiftdata-pro`, `fitness-functions`: typed `NSMergePolicy`
  members; iOS 27 `BGTaskScheduler.submitTaskRequest` and typed notification
  messages; Swift 6 fixes for containers and delegates; SwiftData iOS 27 APIs
  (`isTemporary`, `ResultsObserver`, `HistoryObserver`, sectioned `@Query`); a
  serialized network sentinel with a `Mutex` counter.
- `foundation-models`: APIs that do not exist replaced (`@Guide(.anyOf)`, tool
  `Output`, session initializer order, stream snapshots, `tokenCount(for:)`,
  transcript entries, structured segments, feedback attachments); iOS 26 and
  iOS 27 error paths; removed custom adapters (obsoleted in iOS 27); an
  availability rule for the iOS 27 APIs.
- `app-intents`: Swift 6 `static let` metadata; indexing, choice, error,
  deferred-property, and query APIs that match the SDK; corrected availability;
  `supportedModes` and `@AppIntent(schema:)` in place of deprecated APIs.
- `widget-generator`: templates compile in Swift 6 mode (`static let`, imports);
  the entry carries `itemID` for deep links; `systemExtraLargePortrait` (iOS 27)
  and accented rendering are added.
- `sf-symbols`: a symbol availability check against the deployment target; the
  iPadOS 27 menu-bar image behavior; the Wiggle, Rotate, and Breathe presets.

The local skills received the same review; their changes need no record here.

## Local audit corrections

On 2026-10-12 an audit of the agent instructions and skills found conflicts with
the project rules. The vendored skills below differ from their pinned upstream
revision by these corrections, in addition to the SDK 27 corrections. After an
upstream update, keep a correction only when upstream has not fixed it, and record
the result here.

- `app-intents`: the availability rule gates iOS 26.4 APIs for the iOS 26.0
  deployment target.
- `core-data-expert`: a project override block; the description limits the skill to
  the storage evaluation and a selected adapter; the migration and CloudKit rules
  and routes state the pre-release and no-sync policy.
- `swiftdata-pro`: the description does not select SwiftData; the SwiftData
  preference line and the migration schema rule are replaced by the storage,
  pre-release, and no-sync rules.
- `html`: the description and the first route send Veyrandi app screens to
  `ios-html-mockup`.
- `html-diagram`, `html-plan`, `html-prototype`, `html-wireframe`,
  `design-artifact`: `disable-model-invocation: true` in the frontmatter, so
  Claude Code does not select them from a description; `design-artifact` also
  sets `allow_implicit_invocation: false` for Codex. Upstream enforces this only
  in `agents/openai.yaml`, which Claude Code does not read.
- `design-artifact`: the "After the artifact ships" section no longer offers a
  public `tot.page` publish or a global `npm install -g @plannotator/tot`.
- `swiftui-pro`: the description limits the skill to checklist review and sends
  writing to `swiftui-expert-skill`; the nested plugin-layout copy
  `skills/swiftui-pro/` is removed.
- `swiftui-expert-skill`: the description covers writing and refactoring and sends
  checklist review to `swiftui-pro`; the state checklist puts `@Observable` first
  and limits `@StateObject` and `@ObservedObject` to legacy `ObservableObject` code.
  Script commands use the repository path `.agents/skills/swiftui-expert-skill/scripts/`
  instead of the undefined `${SKILL_DIR}`, and traces and stop files go to
  `.local-output/` instead of `~/Desktop` and `/tmp`.
- `fitness-functions`: rule sources are `AGENTS.md`, the module contracts, and the
  OpenSpec specs instead of `CLAUDE.md`, `APP.md`, and `/apple:review`; the
  detector evidence follows the test-value policy; Phase 5 no longer commits; references to
  uninstalled skills point to the project workflow, lint, and coverage files.

Local policy adaptations on 2026-10-25:

- `ponytail`, `ponytail-review`, and `ponytail-audit` use the project's test-value
  and acceptance policy. New syntax or a single implementation is not evidence
  of a test gap or an unnecessary boundary. Core and review also route to the
  shared guide for bounded investigation and reuse. Upstream MIT notices and pins remain.
- Native mockup, privacy, performance and fitness skills use selected checks and
  coverage instead of blanket TDD, full matrices, or fixed critique rounds.
  `swiftui-pro` limits Duo matrix checks to affected surfaces and relevant risks.
- Generated OpenSpec skills keep the local changes in
  [OpenSpec integrations](#openspec-integrations); retain authoritative task checks.

Local corrections on 2026-11-13. An audit read each skill against the project rules,
the repository, and the Xcode 27.2 SDK. The vendored and generated skills below
differ from their source by these corrections also. After an upstream update or a
regeneration, apply a correction again only when the source has not fixed it.

- Project block: `widget-generator`, `foundation-models`, `app-intents`,
  `sf-symbols`, `typography`, `ux-writing`, and `swift-concurrency` state the
  project route at the top of `SKILL.md`, as `core-data-expert` does;
  `swiftdata-pro` states it in its core rules. An
  agent that loads a skill does not load this document. Names of skills that are
  not installed point to installed skills.
- OpenSpec skills: a project note sends each `openspec` example to
  `./tools/openspec.sh` and forbids `init` and `store`. `openspec-archive-change`
  stops on incomplete tasks and has the archive branches of
  [OpenSpec integrations](#openspec-integrations). `openspec-update-change` does not run `openspec update`.
  `openspec-apply-change` marks a task only after its check passed.
  `openspec-propose` validates the change with `--strict`. `openspec-sync-specs`
  uses `npm run spec:check`.
- `swiftui-expert-skill`: `#available` only for APIs newer than iOS 26.0; no gates
  or fallbacks in the Liquid Glass, chart, and layout references. The Liquid Glass
  reference keeps glass on the control layer and uses system toolbars and button
  styles. It has no glass card, no hand-made segmented control, and no hand-made
  toolbar. `animation-basics.md` has a Reduce Motion section. The topic router has
  rows for haptics, symbol effects, zoom transitions, and tab bars.
- `swiftui-pro`: `phaseAnimator` or `keyframeAnimator` for a fixed sequence; String
  Catalog plural forms instead of `inflect: true`, which has no Russian support; a
  Liquid Glass review rule.
- `swift-concurrency`, `core-data-expert`, `swift-testing-expert`: the project
  isolation settings (a nonisolated async function runs on the actor of its
  caller; `@concurrent` leaves it); snippets that did not compile in Swift 6 mode;
  package additions marked as not approved; the migration and CloudKit routes of
  `core-data-expert` removed; test value belongs to `docs/testing.md`.
- `fitness-functions`: the network sentinel uses
  `URLSessionConfiguration.protocolClasses`, because `URLProtocol.registerClass`
  reaches `URLSession.shared` only; the import fence matches imports that have an
  attribute, an access modifier, or a kind keyword; contract pins cite the
  contract, not a history.
- `app-intents`: the balance example sets an authentication policy; the pointer to
  a file in the user's Downloads folder is removed.

The local skills had the same audit. Statements about the current code became
rules with a search command, or name the type to reuse.

Additions on 2026-11-13, after the corrections:

- `ios-motion-design` has a [native crosswalk](../.agents/skills/ios-motion-design/references/native-crosswalk.md)
  from each DESIGN.md section 10 row to its SwiftUI mechanism and the existing type,
  and the script `scripts/motion_frames.swift`. The script reads a Simulator
  recording and writes frames and one contact sheet into the directory that it gets;
  the skill command uses `.local-output/motion/<name>`. It
  uses Apple frameworks only. A contact sheet shows the order of a motion; it does
  not show frame pacing, haptics, or spoken output.
- `ios-accessibility` has matrix rows and patterns for the system settings (Reduce
  Transparency, Increase Contrast, Differentiate Without Color, Button Shapes, Bold
  Text, Smart Invert, Large Content Viewer, Switch Control, Voice Control), the
  `xcrun simctl ui` options that set a state on the dedicated Simulator, and a rule
  for App Store accessibility declarations.
- `widget-generator` has the local file `veyrandi-surfaces.md` (PolyForm-Noncommercial-1.0.0, project
  text): the surfaces of DESIGN.md section 16 with the existing types, privacy on the
  Lock Screen and in StandBy, rendering modes, the control, the Live Activity, and
  charts in widgets. Its description covers controls and Live Activities.
- `swiftui-pro`, `swiftui-expert-skill`, `ipados-adaptive`: the iOS 27.1 statements
  agree with the Xcode 27.2 SDK; `ipados-adaptive` cites the iPhone Duo decision of
  DESIGN.md section 11.

## Integrity and updates

`skills-lock.json` records full GitHub commit revisions, source paths, licenses,
file SHA-256 hashes, and tree SHA-256 hashes. A tree hash is SHA-256 of the UTF-8
concatenation of sorted `relative-path`, NUL, file hash, and newline records.
File hashes include all regular files, including scripts, assets, and licenses.
Local skills have project provenance and the same hash rules. Generated skills
record their CLI version, profile, source revision, and npm package integrity;
the verifier checks these against the development manifest and package lock.

Run `./tools/verify-skills.py` after installation, local edits, or an upstream
update. The check validates the inventory, provenance, hashes, frontmatter,
resource paths, and the local discovery link. It reports all failures in one run.
It checks content integrity and shape; it does not certify every recommendation
or run Instruments recording. It also checks these limits:

- Shape: a `SKILL.md` body has at most 500 lines (a ceiling, not a target), and
  a description has 1 to 1024 characters, measured after YAML folding. A skill
  over a limit needs a `shape_exceptions` entry with a reason in
  `skills-lock.json`; an entry for a skill within the limits is an error.
- Local skills: the description has a "Use when", "Use for", "Use before",
  "Use after", or "Use on" clause, and `SKILL.md` or a file that it reaches names
  each `references/*.md` file.
- Neighbors: the confusable pairs in the verifier (the motion pair, the SwiftUI
  pair, `html` and `ios-html-mockup`, and `design-review`) send the neighbor's
  task to the neighbor with "use <name>".
- Routing: each skill folder is in the first column of a skill table in this
  file or in the OpenSpec list, each such entry names a folder, each link to
  `.agents/skills` resolves, and the Vague asks table has at most 8 rows.

The limit and routing checks adapt
[expo/skills](https://github.com/expo/skills/tree/a9e5bd3fa00b4e61f632e43f85da73aee1942582/scripts)
`scripts/check-skill-limits.ts` and `scripts/check-overview-routing.ts`, and the
Vague asks table adapts the "Translating vague asks" section of
`plugins/expo/skills/expo-overview/SKILL.md` (revision
`a9e5bd3fa00b4e61f632e43f85da73aee1942582`, MIT, 650 Industries; rewritten in
Python, no text copied).

`tools/skill_trigger_eval.py` measures whether the descriptions route owner
requests to the right skill; the procedure is in
[agent workflow](agent-workflow.md). Its case shape and load detection
follow the `scripts/run_eval.py` script of the Anthropic `skill-creator` plugin
(Apache-2.0), and its flags and the 200k-context note follow
[expo/skills expo-skill-eval](https://github.com/expo/skills/tree/a9e5bd3fa00b4e61f632e43f85da73aee1942582/.claude/skills/expo-skill-eval)
(MIT, 650 Industries); both are rewritten, with no text copied.

For an update, inspect the upstream diff and license at a full commit revision.
Install into a temporary directory with the GitHub helper and `--dest`, then
replace only the approved skill folder. Keep the upstream license. Review
scripts and resource links, regenerate the affected lock entry with the hash
rules above, and run the integrity check. Commit the folder and lock together.
Avoid moving branch refs, automatic downloads at agent startup, and global
symlinks. Keep project procedures in local skills so upstream files can remain
unchanged.
