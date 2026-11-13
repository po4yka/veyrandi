---
name: ios-mockup-implementation
description: Implement a Veyrandi screen, view, sheet, widget, or flow in SwiftUI when docs/design/mockups has an HTML mockup or handoff for it (Overview, Transactions, Planning, Capital, Analytics, Settings, entry, Ask AI, calendar, widgets, cards). Use before native UI work; the mockup is a reference, not acceptance.
license: PolyForm-Noncommercial-1.0.0
---

# Implement a screen from its mockup

The HTML mockups in `docs/design/mockups/` show the current proposed composition, content, states, copy, and flow of a screen. Use them as the visual and behavioral reference for native work. They do not decide design questions, and their values and geometry are not test expectations. The native screen is correct when it satisfies the specifications and DESIGN.md. A copy of the HTML is not the goal.

## Authority

Each source decides its own area:

- The user's request and the owner's accepted decisions decide scope.
- Accepted specifications in `openspec/specs/` and the product contracts decide behavior and financial meaning.
- [DESIGN.md](../../../DESIGN.md), `docs/iconography.md`, and `docs/typography.md` decide design.
- The handoff and the mockup illustrate these sources. When they disagree with a source above, the mockup has a defect.

Your active OpenSpec change cannot override DESIGN.md. A mockup can contain defects and superseded variants. Do not copy them. Earlier work found these defects:

- A symbol that needs a newer OS than the app floor.
- A fixed glyph where the state changes.
- An uppercased space monogram.
- A tint value with no DESIGN.md source.

## Inputs

- Find the artifact and its handoff in the catalog `docs/design/mockups/README.md`. The two card catalogs keep their handoff in their notes panel. The directory rules are in `docs/design/AGENTS.md`.
- Handoffs are long. List the sections with `rg -n '^## '`. Read the sections for this screen: components, states, data, and selected behavior checks.
- Open the mockup at the root state that you implement. The address selects it, for example `root-screens.html#screen=planning&mode=dark&size=xxL&lang=ru`. Add `frame=1` to show the app layer only. The keys are in `docs/design/README.md`. Pushed pages and sheets have no address key; open them by hand from the root state.
- Read mockup source with bounded line ranges. Some lines hold embedded fonts or symbol outlines of up to 96,000 characters. The source map in [render check](../ios-html-mockup/references/render-check.md#read-a-large-mockup) lists the regions, pages, and actions with their lines, and `--find NAME` locates one of them.
- Look up each mockup element in the [component crosswalk](references/component-crosswalk.md). Reuse or extend a native view that already implements it.
- Record the mockup path and the commit that you read in the OpenSpec change. Mockups change on main.

## Translation rules

| Mockup | Native |
| --- | --- |
| CSS glass, tab bar, toolbar, sheet, menu | System SwiftUI components with their own Liquid Glass. Do not make glass again with blur or materials. CSS geometry of chrome is approximate. |
| Page tokens `--label`, `--label2`, `--sep`, `--fill`, `--bg` | The semantic system style for the same role. Do not copy an `rgba` value. A mismatch is a DESIGN.md question, not a custom color. |
| `--tint`, `--on-tint`, and the palettes | The token source is `docs/design/color-tokens.json`; the mockup tokens are generated copies and never a source. `--tint` maps to the `ShellTint` color set and `--on-tint` to `ShellTintInk`, both for the default Slate palette with light, dark, and high-contrast appearances. Do not edit these color sets by hand: edit the JSON, then run `python3 tools/color_tokens.py --write --target colorsets`. Use the palette tint only for the roles in DESIGN.md section 9, and set `--on-tint` explicitly on a prominent control (white on the dark tint is below 3:1). |
| Status colors (`--pos`, `--warn`, `--neg`), category colors (`--c-*`), `--on-identity`, and the chart `--ink`, `--neutral`, and `--track` | Asset colors with the four values (light, dark, Increase Contrast light, Increase Contrast dark) of the same name in `docs/design/color-tokens.json`. If a value has no source there or in DESIGN.md, ask the owner. Do not copy a hex value from a mockup. Add a color set only when the screen uses it. Update the relevant mapping in `tools/color_tokens.py`; `tools/tests/test_color_asset_parity.py` checks generated sets against their source roles. |
| `--font-display` (Geist) | `VeyrandiTypography`, for hero figures and summary sentences only. |
| CSS font sizes in px | The nearest Dynamic Type text style. Use `@ScaledMetric` for a custom metric. Do not use a fixed font size. |
| Padding, gaps, radii | System spacing and native control radii first. Custom nested corners stay concentric (DESIGN.md section 9). Measured values from the handoff are starting points. |
| SF Symbol outlines | `Image(systemName:)` with the same name. First check that the name is available on the deployment target in `project.yml`. If it needs a newer OS, use a fallback name or `#available`. |
| Lucide icons | Symbol sets in `Sources/VeyrandiUI/Resources/Symbols.xcassets`, made with `tools/lucide_symbol.py` as `docs/iconography.md` describes. |
| `position: fixed` bars and docked actions | Native bars first; then `.safeAreaInset(edge:)` or `.overlay`. Do not add padding for the inset again. |
| `@media` queries | `horizontalSizeClass` or `ViewThatFits` on the available width, not on a device name. |
| `z-index` | View order in a `ZStack` or an `.overlay`. |
| `<select>`, an accordion, a tooltip | `Menu` or `Picker`, `DisclosureGroup`, and `.help` or `.contextMenu`. |
| Focus ring (`:focus-visible`) | `@FocusState` and the system focus effect. |
| A toast | The status banner of [spec 02](../../../docs/design/spec/02-native-foundation-and-identity.md): no timer. |
| Scroll padding | `.contentMargins`. Check current API names in [latest APIs](../swiftui-expert-skill/references/latest-apis.md). |
| Motion tokens `--mo-*` | A motion plan from [ios-motion-design](../ios-motion-design/SKILL.md). The `--mo-*` tokens map by meaning to the `Motion` tokens in `Sources/VeyrandiUI/Motion/Motion.swift`: `--mo-dur-fast` to `Motion.fast` (and the same for short, medium, long, and reduced), `--mo-stagger` to `Motion.stagger`, `--mo-ease` to `Motion.settle()`, `--mo-menu-from` to `Motion.menuFrom`, and `--mo-ease-select` to `Motion.select`, which is a spring in native code and not the CSS curve. A token with no `Motion` member, such as the scan cycle, has its value beside its effect; find it in the [native crosswalk](../ios-motion-design/references/native-crosswalk.md). Do not copy a CSS duration or curve as a number. Reduce Motion keeps the state change. |
| `L10N` labels and `tr()` text with `RU_COPY` | Keys in `Sources/VeyrandiUI/Resources/Localizable.xcstrings`. The mockup's Russian text is a draft. Check it against the DESIGN.md text rules. |
| Fixture values and in-page calculations | Test inputs only after you calculate the expected result independently ([native handoff](../ios-html-mockup/references/native-handoff.md)). The in-memory session ledger is not an architecture. |
| Review layer: panels, scenario selectors, failure toggles, annotations | Do not copy it to the app. A failure toggle becomes an injected failure in a test fixture. |

## Previews and fixtures

- Put the previews of a view in a `+Previews.swift` file next to it, as `DifferenceCard+Previews.swift` does. Use a private fixture enum with synthetic values, and state the values and their totals in its doc comment.
- Reuse fixtures for affected states. Select loaded, empty, incomplete, hidden, locale, and adaptive cases from the changed contract and [local acceptance](../../../docs/testing.md#select-local-checks).
- Take fixture values from the mockup only after you calculate the expected totals independently. Previews use no real names, accounts, or amounts.
- A preview proves only the inspected layout. Select behavior tests or snapshots when the changed boundary needs that evidence; existing snapshot cases live in `SnapshotTests/`.

## Procedure

1. Read the owner documents and the handoff sections. Create or update the OpenSpec change as [the development workflow](../../../docs/development-workflow.md) requires.
2. Record material deviations in the change's `design.md`: the mockup element, native choice, and reason. Include mockup defects that affect this change.
3. Check existing coverage against the requested behavior using [test value](../../../docs/testing.md#test-value). Add or extend tests for an uncovered regression risk; select execution through [local acceptance](../../../docs/testing.md#select-local-checks).
4. Compare the native result with the mockup in the same state: appearance, text size, language, and width. Loop until no unexplained difference remains:
   1. Render the mockup side with `python3 tools/mockup_shots.py --artifact NAME --hash STATE` (add `--setup` for a pushed page). It writes L and xxL, light and dark, English and Russian.
   2. Render the native side. With Xcode running and external agent access on (see [agent workflow](../../../docs/agent-workflow.md#language-and-xcode-tools)), call the Xcode MCP `RenderPreview` tool for the view's `+Previews.swift` preview in the same state and read the returned image. Without it, bring the installed app to that state with the [axe](../axe/SKILL.md) skill on the dedicated Simulator and take its screenshot, or use a snapshot candidate.
   3. Compare the pair. Fix each material difference in content, state, hierarchy, or color role, or record it as a deviation, then render again.
   4. Compare the accessibility trees of the same state. Run `tools/test-ios.sh ui VeyrandiUITests/ParityTreeExportTests` (`UITests/ParityTreeExport.swift`, Settings only now; the normal lanes skip it), export its `parity-STATE` attachment with `xcrun xcresulttool export attachments`, then run `python3 tools/parity_check.py --native FILE --lang en --deviations openspec/changes/CHANGE/design.md`. The report lists missing, extra, moved, and changed labels and values. It is evidence, not a gate.

   Loop rules:

   - Look at each render before the next fix. Make few fixes between two renders.
   - A shot is invalid when it is blank or one color, shows a crash or a permission dialog, shows the launch screen, or has the wrong appearance. Do not compare an invalid shot.
   - After an invalid native shot with an observed stale artifact, reset once: erase only the dedicated Simulator of `VEYRANDI_SIMULATOR_ID`, never a booted personal device, and build clean ([testing](../../../docs/testing.md)). After a second failure, stop and report the log path.
   - A still proves layout only. Record motion with `xcrun simctl io <udid> recordVideo <file>` into `.local-output/` as [ios-motion-design](../ios-motion-design/SKILL.md) describes, and read it with `.agents/skills/ios-motion-design/scripts/motion_frames.swift`; without a recording, motion stays unverified.

   A mockup render is never a snapshot baseline, and a preview render does not prove behavior.
5. Inspect a representative native render and affected failure or privacy states. Select appearance, text size, accessibility, locale, and iPad combinations by the changed boundary. Use [independent critique](../ios-html-mockup/references/critique.md) when requested or a material visual question remains; recheck only unresolved findings and relevant edits. Review changed native strings with [taste review](../ios-html-mockup/references/taste-review.md) section C.
6. If the native result needs a different design decision, stop and ask the owner. After the owner accepts it, update DESIGN.md, the mockup, and the handoff in the same change.
7. Use [ios-accessibility](../ios-accessibility/SKILL.md) when labels, colors, input, or motion change. For a new or restructured screen, add `try app.performAccessibilityAudit(for: [.contrast, .dynamicType, .textClipped])` to its UI test at the affected state; admit a known issue only with a closure that names it, as `UITests/NativePlanningContrastTests.swift` does. Use [ios-ui-prototype](../ios-ui-prototype/SKILL.md) when a question needs native behavior before you select a design.
8. Run [design-review](../design-review/SKILL.md) on the changed screens before you report the work done.

## Completion

The change's `design.md` names the mockup revision and contains the deviation list. New reusable views have rows in the component crosswalk. The `evidence.md` names reused or added coverage, observed check results, the native render, and findings from any critique performed. The final report names each native check that did not run. A match with the mockup does not replace the checks of the specification.
