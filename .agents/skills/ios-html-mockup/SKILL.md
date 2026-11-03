---
name: ios-html-mockup
description: Design Veyrandi screens as HTML wireframes, mockups, or prototypes and hand them off to native iOS development. Use for app screen HTML; project rules override generic HTML visual defaults.
license: PolyForm-Noncommercial-1.0.0
---

# Veyrandi HTML screen design

An HTML screen design of Veyrandi must look like the iPhone and iPad app that the owner approved.
Fidelity can stay low in content and behavior. It must not drop the confirmed design system.
The generic HTML skills ask for grayscale, invented device frames, the page's own fonts,
and placeholder glyphs. For Veyrandi screens, those defaults are defects.

## Authority

1. The user's request and accepted decisions.
2. [DESIGN.md](../../../DESIGN.md), `docs/iconography.md`, and `docs/typography.md`.
3. The feature, journey, and domain documents that own the content and states.
4. [Visual system reference](references/visual-system.md) for measured iOS 27 values.
5. Generic HTML skills ([html-wireframe](../html-wireframe/SKILL.md),
   [html-prototype](../html-prototype/SKILL.md)) for structure, review aids, and verification only.

Report a conflict when a lower source would change a higher decision.

## Required visual system

- **Devices.** Use the measured render profiles in the visual system reference. Scale the
  whole frame with a transform for review. Check adaptive content separately at the available
  size; scaling a fixed frame does not prove iPhone or iPad layout behavior.
- **Chrome.** Use the iOS 27 Liquid Glass components: floating tab bar, glass toolbar buttons
  and groups, large title with a scroll edge effect, edge-to-edge iPad sidebar or top tab bar,
  inset glass sheets, glass menus. Content stays on solid surfaces (DESIGN.md §2).
- **Color.** Use iOS system colors for both appearances and the Veyrandi palettes. Slate is the
  default; offer Sage, Stone, and Graphite. The `pal` review key takes `slate`, `sage`, `stone`,
  or `graphite`; an unknown value selects `slate` and writes `pal=slate`. The token source is
  `docs/design/color-tokens.json`. Never type a token value by hand: put the
  `color-tokens:begin` and `color-tokens:end` markers in the page and run
  `python3 tools/color_tokens.py --write --target <page>`; run `--check` to find drift (see
  `docs/design/AGENTS.md`). Veyrandi is neutral first (DESIGN.md §9). Content
  color marks a category, income, an error, or a warning. The palette tint marks controls
  (the prominent action, links, selection, toggles, focus), the current period of a trend
  line, and solid context covers and artwork. Every other element uses label, fill, and
  separator colors or the chart ink; an information status is neutral. Each colored element
  has a text or symbol equivalent; an inline link keeps an underline or a chevron, and the current
  period of a trend line keeps a heavier stroke and an end dot. Draw no gradient: no gradient zone, block, cover, or fill
  (DESIGN.md §1). Hard-edged stripes for planned values are allowed. A grayscale screen is
  still a defect: categories, income, error and warning statuses, controls, and covers keep
  their colors.
- **Shape and charts.** Nested custom corners are concentric: inner radius = outer radius
  minus inset, at least 4 pt; native controls keep their radii. Charts follow DESIGN.md §5:
  ink columns on neutral tracks, income in the positive color, categories in their colors, a
  category share strip, an even-pace marker on budget bars, and a trend line with neutral
  earlier periods and a tinted current period.
- **Type.** Embed Geist from the pinned release for hero figures and summary sentences only
  (DESIGN.md §2). Use the system font stack for rows, forms, block titles, captions, chart
  labels, and system chrome. Never embed or host an Apple font.
- **Summary sentence.** At most one summary sentence card per screen (DESIGN.md §4): data
  spans in the label color, connective words in the secondary label color, an optional chip
  whose capsule shows only when the whole chip fits on one line. Follow the component rules in
  [visual system](references/visual-system.md#summary-sentence-card).
- **Icons.** Use real SF Symbols for navigation, commands, and system states. Use Lucide from
  the pinned revision for categories, trips, and other contexts. Never draw look-alike symbols.
  To get SF Symbol outlines, follow [SF Symbols export](references/sf-symbols-export.md).
- **Accessibility and settings.** Keep readable text, meaningful controls, and larger-text
  layouts. Add appearance, palette, contrast, transparency, or motion review controls when
  those settings are part of the question; a small mockup need not implement every setting.

## Procedure

1. Read the screen's owner documents and DESIGN.md. List the content, states, routes, and the
   open structure questions. Use [native component mapping](references/native-component-map.md)
   for component choices, adaptive layout, and OS availability. For financial values, select
   relevant examples from [financial scenarios and handoff](references/native-handoff.md);
   use shared synthetic data with independently checked exact totals. State the design read
   and the mode (New, Preserve, or Overhaul) from [taste review](references/taste-review.md);
   for an existing artifact, audit the affected screens before you change them. To find code in
   a large artifact, use the source map in [render check](references/render-check.md#read-a-large-mockup).
   Before any layout, write the exact content of each screen in scope from the fixtures: labels,
   values, names, dates, and buttons, with a realistic mix of states. Content sets the layout.
   Name the category default that the screen refuses (taste review quick tests).
2. Research references with the Mobbin and 60fps MCP servers before you choose a layout or a
   unique element. Follow [design reference research](references/design-research.md); keep
   product names, links, and images out of the tracked artifact.
3. Build one self-contained HTML file: inline CSS and JavaScript, embedded fonts and icons, no
   network request. Keep review controls, annotations, and stage tags outside the app layer.
   Use a review-only color for annotation markers.
4. Show the states needed to judge the requested flow. Include empty, error, or hidden
   states when affected. Check EN/RU when copy or locale behavior matters; keep user names.
5. Offer two or three structurally different directions only where DESIGN.md leaves the
   structure open. Do not vary decided structure. Render each direction with real content, not
   as a wireframe. Record the selected direction and one line on why each other one lost; for a
   merge, say which part came from which direction. A signature moment (see
   [ios-motion-design](../ios-motion-design/SKILL.md)) shows as two or three full frozen frames
   of its beats, not as a scaled storyboard.
6. Verify before handoff:
   - Render the changed screens and representative states. Fix runtime errors, `undefined`,
     `NaN`, broken markup, and unreachable actions. A script can help a large mockup.
     [Render check](references/render-check.md) gives the procedure and an audit script for hit
     regions, overlaps, overflow, clipping, small or overlapping text, and copy tells.
   - Check overflow at the affected layout with normal and one larger text size. Add iPad
     when its layout changes.
   - Inspect representative renders. Check both appearances when colors change. Look for leftover
     placeholder glyphs, any gradient, glass in content, clipping, and dark-mode contrast.
     Also look for tint on content that is not a control, a current-period line, or a cover;
     corners that are not concentric; and a menu action with no visible path.
   - Run the visual tell gate of the [taste review](references/taste-review.md#measured-tells),
     and `python3 tools/screen_text_lint.py --check` for layout captions (EN) and generated copy
     (EN and RU).
   - For color work, run
     `python3 .agents/skills/ios-html-mockup/scripts/token-matrix.py <mockup.html> --gate`.
     It reads the `.app`, `.spec`, `.stage`, `.dark`, Ink lead, `[data-pal]`, and `.ic` tokens and
     the `prefers-contrast: more` rules. The gate is a failing gate: a finding on a contrast
     floor, a category separation, or the color-blindness distance exits 1, and the work is not
     done until it prints `Gate: 0 failure(s)`. Unused tokens and equal literals stay warnings.
     Input errors exit 2. Also run `python3 tools/color_tokens.py --check`.
   - Check for unintended horizontal overflow at the smallest layout in scope.
   - Run sections A to C and the quick tests of the [taste review](references/taste-review.md)
     on the changed screens. Record the findings, or "No findings", with the handoff evidence.
   - Use [independent critique](references/critique.md) when requested or a material visual
     question remains. Stop when scoped acceptance is met; repeat only for unresolved findings
     or relevant edits. Record actual findings with the handoff evidence.
7. Deliver the companion [native handoff](references/native-handoff.md): connect sources,
   states, expected data, components, decisions, and browser evidence to the selected native
   behavior checks and existing coverage using [test value](../../../docs/testing.md#test-value).
   Name coverage gaps and unrun checks. A mockup does not prove native
   behavior, real Liquid Glass rendering, VoiceOver output, or performance. Route decisions
   that require those behaviors to the existing native prototype skill within authorized scope.
   Native work reads the handoff through
   [ios-mockup-implementation](../ios-mockup-implementation/SKILL.md); write it so that
   skill finds the components, states, and known mockup defects.
8. Register the artifact in the design documentation: give it the shared review keys in its
   address (`mode`, `pal`, and where they apply `size`, `lang`, `weekStart`), a `hashchange`
   listener, and the header link to `docs/design/index.html`; add it to the `ARTIFACTS` registry
   and the open decisions of that index and to `docs/design/mockups/README.md`. The checklist
   is in `docs/design/README.md`; `test_design_index.py` fails until the registration is
   complete.
9. Run [design-review](../design-review/SKILL.md) on the changed states before you report the work done.

## Assets and licenses

- Geist: OFL 1.1 notice in the page source and a visible credits panel.
- Lucide: ISC and MIT notices from the pinned revision.
- SF Symbols: the owner installs the SF Symbols app and accepts Apple's license before any
  export. Mark the outlines as Apple artwork used for a mock-up of an app for Apple platforms,
  not covered by the repository license. Use restricted symbols (`faceid`, `icloud*`) only for
  their Apple features.
- Keep exported symbol files, research media, and screenshots in ignored local output. A
  tracked artifact carries only the outlines it uses, inside the page.

## Setup, purchase, and store screens

For setup or first-run screens, a purchase screen, or App Store screenshots, read
[selling screens](references/selling-screens.md). It does not authorize a purchase or a price.

## Fidelity

A wireframe question (structure, content, flow) still uses this visual system with simpler
content. A mockup adds final copy and states. A prototype adds working navigation and review
controls. Use [ios-ui-prototype](../ios-ui-prototype/SKILL.md) when the decision needs native
SwiftUI behavior rather than an HTML view.
