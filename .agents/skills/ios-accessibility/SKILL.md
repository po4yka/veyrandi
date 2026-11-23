---
name: ios-accessibility
description: Design or review SwiftUI accessibility in Veyrandi, including Dynamic Type, VoiceOver, focus order, contrast, Reduce Motion, keyboard use, and adaptive layouts. Use when a UI change affects these behaviors.
---

# Veyrandi accessibility

Prefer system controls, semantic colors, and meaningful action labels. Add stable
test identifiers when UI automation needs them. Let text wrap and controls grow;
keep primary actions and financial values usable with larger text.

## Validation matrix

This is a menu of checks for the changed boundary, not a mandatory full matrix.
For layout work, inspect normal text and one larger size on the affected layout.
Use the largest sizes or another device when the layout risk calls for them.
Run VoiceOver checks when spoken labels, focus, custom controls, or privacy change.
Check Reduce Motion when custom motion changes, and visual access when colors or
materials change. A small spacing or copy edit needs no complete assistive audit.

| Dimension | Checks |
| --- | --- |
| Layout and text | Affected widths and larger text; wrapping, clipping, reachable actions, and touch targets; rotation or resizing when affected. A control has a hit region of at least 44 × 44 pt; a smaller glyph keeps that region. Apple's absolute minimum is 28 × 28 pt; a control between 28 and 44 pt needs a stated reason. Keep space between adjacent controls ([HIG: Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility)) |
| Difficult content | Long labels, extreme and negative amounts, missing values, multiple currencies, and RTL content where supported; preserve the domain contract and distinguish zero from unavailable |
| Exact values | A readable route to complete sums, currency, sign, period, and scope; abbreviated charts and summaries expose their full values without relying on animation |
| VoiceOver | Meaningful labels, logical reading order, actions, focus changes and return; hidden or locked data stays hidden in spoken values and hints |
| Visual access | Readability of changed colors or materials in relevant appearances; meaning beyond color; system contrast and transparency settings when affected |
| Transparency and contrast | A screen builds no surface; it uses the [design-system surfaces](../ios-build-test/references/native-ui-quality.md#controls-and-materials). When a change adds or moves a surface, glass, or a color on the veil, render it in the Simulator with Reduce Transparency and with Increase Contrast: the veil becomes the opaque card color and the aurora becomes weaker ([DESIGN.md section 9](../../../docs/design/spec/09-visual-system.md#surfaces-glass-and-light)). Text and marks on the veil keep the floors below over each aurora color; `Tests/VeyrandiShellTests/LumenAuroraContrastTests.swift` checks the pairs. The token gate checks stored colors only; it does not check a rendered surface |
| Differentiate Without Color and Button Shapes | When a change adds a status, a chart series, or a text action, turn both settings on. Each state keeps a symbol, a word, an underline, or a shape; no meaning stays in color alone |
| Bold Text | When a change adds a custom font, a fixed-width label, or a fixed-height row, turn Bold Text on. Text must not clip or wrap into a hidden line |
| Smart Invert | When a change shows a photo, a receipt, a cover, or a merchant mark, turn Smart Invert on. These images must keep their original colors; `accessibilityIgnoresInvertColors()` does that |
| Large Content Viewer | When a change adds a bar item, a tab, or a toolbar control that cannot grow with Dynamic Type, it must show its large content on a long press |
| Switch Control and Full Keyboard Access | When a change adds a gesture, a hover, a drag, or a timed element, every action must also be reachable without the gesture. No required control disappears by itself; a banner with an action stays until a person dismisses it |
| Voice Control | When a change adds a control with an icon or a short label, its spoken name matches the visible label, or `accessibilityInputLabels` adds the synonym |
| Motion | The `DESIGN.md` Reduce Motion equivalent; final data and required actions remain available without decorative movement. When a change adds a flashing or looping effect, also check Dim Flashing Lights. When a change adds a custom transition, also check Prefer Cross-Fade Transitions |
| iPad input | Touch, keyboard, and pointer reach the same required actions; visible focus, standard editing commands, accessible alternatives to drag and hover, and usable keyboard insets |

For a custom view, use the [SwiftUI patterns](references/swiftui-patterns.md): hit
regions, rows with actions, spoken amounts, custom controls, chart descriptors, rotors,
focus, larger-text layouts, and system settings. A new screen, sheet, or menu adds its states to the
automated audit in `UITests/ShellAccessibilityTests.swift`; the patterns file states how.

For a future Mac feature, extend only that feature's input and layout checks.
Keep the current platform scope from the authorized task.

Keep test identifiers separate from spoken labels. Labels, screenshots, and test
logs must not expose real private data. Use synthetic values in previews and tests.
Use SwiftUI previews for layout inspection, XCTest for interaction, and assistive
technology for spoken semantics. A screenshot cannot prove VoiceOver behavior. On an
iOS 27 Simulator, XCTest can also drive VoiceOver and read its speech. To inspect the
installed app at a text size, Increase Contrast, or Reduce Motion, set it with
`axe settings set` on the dedicated Simulator, read the tree with the [axe](../axe/SKILL.md)
skill, and restore the setting after; [testing](../../../docs/testing.md#inspect-the-running-app) owns the limits.
Read [ios-privacy](../ios-privacy/SKILL.md) when values are hidden, locked, or shared.

Use `docs/testing.md` to select local lanes. Report the checks performed and any
material gap briefly. Exhaustive device, palette, text-size, and setting
combinations are not required.

## App Store accessibility declarations

App Store Connect lets an app declare the accessibility features that it supports
(Accessibility Nutrition Labels). A declaration is a public claim about the common
tasks of the app. Declare a feature only after the checks of this skill ran for
those tasks and the evidence is recorded. Take the feature list and the evaluation
criteria from Apple's current page, not from memory:
[Overview of Accessibility Nutrition Labels](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/overview-of-accessibility-nutrition-labels).
A declaration is an account change: it needs the owner's explicit request.

## Color contrast

Contrast has numeric floors (WCAG 2.2; `docs/design/color-tokens.json` `floors`, DESIGN.md §9). A failing gate decides; judgment at the rendered size does not replace it.

| Pair | Floor | Increase Contrast floor |
| --- | --- | --- |
| Text (label, secondary label, caption, tint as text, status text, on-tint on tint, white on cover deep) on each surface of its mode | 4.5:1 | 7:1 |
| Graphics (chart ink and neutral, category colors, on-identity on a category color, a status glyph on a fill) and large or bold text | 3:1 | 3:1 |

- The surfaces include the Lumen page, the card, and the veil over the aurora: text 4.5:1 and graphic marks 3:1. A mark that fails gets a new color. With Increase Contrast, text keeps 7:1 on each surface, also on the open page; the aurora weakens as much as needed, down to off (owner decisions 2026-11-22, DESIGN.md §9). Not built: the gate and the tests do not cover these pairs yet.
- An Increase Contrast value is never lower in contrast than its normal value.
- Every custom color token has a light, a dark, an Increase Contrast light, and an Increase Contrast dark value. A custom color with no IC value is a defect; the IC values are required, not optional.
- The tertiary label is allowed only for disabled controls and decorative text, which WCAG exempts. A placeholder, a hint, or any text that carries meaning uses the secondary label.
- Status text never sits on a fill; on a chip only the status glyph is status-colored. A status and a control always keep a non-color cue (symbol, word, underline, chevron, or heavier stroke). A standalone text action uses a capsule button shape with the neutral fill and a tint label (`ActionCapsuleButtonStyle`; owner decision 2026-10-14).
- The color token gate is a gate, not advice: `python3 tools/color_tokens.py --gate` fails on a stored value below its floor. Fix the finding or take the exception to the owner; do not loosen a floor.
