# Native UI quality

Use this reference for a changed screen, interaction, or visual validation.
Read `DESIGN.md` for the approved experience. Validate the implemented scope;
record a missing decision rather than invent a financial rule.

## Controls and materials

Use native navigation, buttons, lists, forms, pickers, menus, sheets, and scrolling
before a custom control. Put Liquid Glass in the navigation and control layer and
on each element that floats. Keep financial content on the veil or the open page
([DESIGN.md section 9](../../../../docs/design/spec/09-visual-system.md#surfaces-glass-and-light)).
A screen builds no surface of its own: no material, opacity, blur, gradient, or
opaque fill. Use the modifiers of `Sources/VeyrandiUI/DesignSystem`:

| Need | Modifier |
| --- | --- |
| A card or a grouped block on the veil | `lumenCard` |
| The sections of a `List` on the veil | `lumenListRows`; `lumenListRow` for one row of a long list |
| A block with one figure on the open page | `lumenOpenRows`, or no surface |
| An element that floats above content, on glass | `lumenFloating` |

Only the design system draws the light, the veil, and the fills that the
[Lumen foundation](../../../../docs/design/overview-visual-foundation.md) defines.

Section 9 also holds these owner decisions of 2026-11-22. Read its Stage boundary
before you change a pushed page, a sheet, or an edge bar: stage 2 is not built.

| Topic | Rule |
| --- | --- |
| Sheet | No light. Form and list sections use the veil. One primary action with the system glass button style, docked at the bottom, and no other glass |
| Settings cover | A page: the neutral light and the veil |
| Edge bar; space name | Its own glass element, inset from the edges; the space name is a glass capsule. In a sheet, the bar becomes the one glass action |
| Custom glass element | One line: a capsule. More lines: a rounded rectangle with `Lumen.rowRadius`. Padding from the spacing scale. Adjacent elements share one `GlassEffectContainer` |
| Empty or error state | Of the whole screen: on the open page. Of one block: in the veil of that block (section 13) |
| Tint | The closed list of section 9, which includes the account monogram and the selected day of Over time |
| Dark appearance | The same three layers: the aurora in the night |
| Stage 2 order | The detail pages, then the Analytics reports and the Overview details, then the rest |

Group related glass controls only
when their geometry and interaction need that group. Check legibility over the
actual content and palettes, including material accessibility settings.
Verify glass API defaults, shape, and grouping behavior against the selected SDK.
Container spacing controls how glass effects interact; it need not equal layout
spacing. Inspect the resulting geometry rather than enforcing an arbitrary match.

Keep drafts, selection, and context stable when the keyboard appears, a sheet
opens, or the window resizes. Check safe-area and keyboard insets without duplicate
padding. Focus the intended input and return focus to a useful control after
dismissal. Preserve standard editing and keyboard commands. Pointer or hover
feedback supplements touch; every required action has an accessible equivalent.
Check drag intent, scrolling, gesture reversal, cancellation, and rapid repeat
actions. Prefer system gesture behavior before custom thresholds or physics.

## Content and state

Use Geist text styles for hero figures and summary sentences, and system text
styles for other product content, both with semantic scaling (DESIGN.md section 2).
Keep system-owned controls and navigation typography native. Verify actual font
weights and script fallback; a font declaration does not prove the rendered face.
Use the [accessibility matrix](../../ios-accessibility/SKILL.md#validation-matrix)
for large text, exact values, assistive technology, and input modes.

Show the currency, sign, period, and scope required to interpret a number. Provide
the full exact value when a compact summary abbreviates it. A chart or animated
counter has a readable exact-value route; an intermediate frame is not the stored
result. Use the current calculation and localization contract for formatting.

Feedback reports actual state: pending, saved, partially saved, canceled, or
failed. A press effect, haptic, or completed animation does not prove a save.
Show which changes succeeded and which remain unresolved. Preserve recoverable
drafts and pending work through retry and re-entry under the approved storage
contract. Keep financial errors and recovery actions available in the affected
screen; a transient message alone is insufficient. Cancellation must not claim
success or erase unresolved work. Check denied permissions and interrupted work.

Review feedback, hidden values, and shared context with
[ios-privacy](../../ios-privacy/SKILL.md). Check motion against `DESIGN.md`, including
the reduced-motion equivalent, without delaying final values or required actions.
Use the actual display and workload to judge frame delivery and hitches; a fixed
60 fps rule does not cover every device or mode. An immediate state change can be
correct, especially with reduced motion. Missing animation alone is not a defect.

## Evidence and dependencies

Observe the affected flow with synthetic data. Distinguish layout inspection,
executed interactions, spoken semantics, screenshot comparison, and profiling.
Report unverified cases; a build or still image cannot prove the entire flow.
Use the existing validation commands in the skill entry point and repository docs.
Apply the dependency and authority rules in `AGENTS.md` before adding a library,
capability, or external action. A visual preference does not grant that authority.
