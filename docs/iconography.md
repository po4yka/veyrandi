# Iconography for Veyrandi

Status: owner-approved design policy, recorded on 2026-10-04. This document
defines asset and motion requirements. It does not claim that Lucide assets or
custom icon animations are imported, implemented, or tested.

[DESIGN.md](../DESIGN.md) owns the product design baseline. The
[development workflow](development-workflow.md) owns implementation and evidence.

## Asset roles

| Role | Source | Use |
| --- | --- | --- |
| Navigation and actions | SF Symbols | Tabs, sidebar destinations, toolbars, menus, search, Add, Edit, Delete, and other commands |
| Categories and contexts | Lucide | Category identity, category breakdowns, trips, and other life contexts |

Keep native navigation and control behavior. A category picker can show a Lucide
category image; its command and selection controls still use the native symbol
path. Do not mix outline families within a category list or context collection.
Pair each category image with its name. Color and artwork do not carry financial
meaning or state alone.

Use `Image(systemName:)` for system symbols. Check the symbol and effect against
the selected SDK and deployment target. SF Symbols provide weights, scales,
rendering modes, and symbol motion; a normal image asset does not gain these
features from its file format. Follow the symbol-specific use restrictions in
the SF Symbols inspector. [Apple SF Symbols](https://developer.apple.com/sf-symbols/),
[Apple symbol guidance](https://developer.apple.com/design/human-interface-guidelines/sf-symbols).

## Lucide resource boundary

Select only the Lucide icons required by an implemented feature. Bundle the
selected SVG files in Image Sets in `.xcassets` and load them with `Image` by
asset name. Use template rendering for monochrome category and context images.
**Owner decision (2026-10-07):** the glyph of a summary sentence chip (DESIGN.md
section 4) is the Lucide icon as a custom symbol in a Symbol Image Set. Only a symbol
image scales with Dynamic Type and aligns with the text baseline inside a SwiftUI
`Text`; an ordinary Image Set keeps its own size.
Validate each exported SVG through the actual Xcode asset build and rendered
screen. Asset-catalog support does not establish support for arbitrary SVG
markup at runtime. No Lucide JavaScript package, runtime SVG parser, network
download, or executable dependency is required by this policy.
[Apple image assets](https://developer.apple.com/documentation/xcode/adding-images-to-your-xcode-project),
[Template rendering](https://developer.apple.com/documentation/swiftui/image/renderingmode(_:)).

The inspected source revision is
`500620a2e8123f8d1db191538886dc0c223f69a9`. Treat it as the initial reviewed
reference; record the exact source revision of assets actually imported.
Lucide uses a 24-by-24 source grid, a 2-unit stroke, and round caps and joins.
Preserve a consistent optical size and line weight across category assets.
Check these at the displayed size rather than relying on the source grid alone.
[Pinned source](https://github.com/lucide-icons/lucide/tree/500620a2e8123f8d1db191538886dc0c223f69a9/icons),
[Design rules](https://github.com/lucide-icons/lucide/blob/500620a2e8123f8d1db191538886dc0c223f69a9/docs/contribute/icons/specification.md).

The inspected license contains ISC terms and MIT terms for its listed derived
icons. Both permit modification and distribution subject to their notices.
When assets are imported, retain the complete upstream `LICENSE`, including
copyright, permission notices, and disclaimers, with the distributed resources.
Record each imported filename, source revision, and any local modification in
the resource notice. The research report does not replace these notices.
[Pinned license](https://github.com/lucide-icons/lucide/blob/500620a2e8123f8d1db191538886dc0c223f69a9/LICENSE).

### Imported assets

The summary sentence chip glyphs (DESIGN.md section 4) are in
`Sources/VeyrandiPresentation/Resources/Symbols.xcassets`, with the complete upstream license in
`Sources/VeyrandiPresentation/Resources/Lucide-LICENSE.txt`.

| Files | Source revision | Local changes |
| --- | --- | --- |
| `house`, `shopping-basket`, `utensils`, `bus`, `calendar-sync`, `heart-pulse`, `receipt-text`, `plane`, `circle-dashed`, `wallet`, `tag` (`icons/<name>.svg`) | `500620a2e8123f8d1db191538886dc0c223f69a9` | Strokes converted to filled outlines with picosvg 0.23.0 (arcs to cubic curves for `tag`); written as SF Symbols template v4.0 by `tools/lucide_symbol.py` at scale 3.6, centered on the cap height, with one outline for the Ultralight, Regular, and Black variants |

To add a glyph, fetch the SVG at the recorded revision, run `picosvg icon.svg > outlined.svg`, convert any arc
with picosvg `SVGPath.arcs_to_cubics`, run `tools/lucide_symbol.py outlined.svg name`, put the result and a
`Contents.json` in `name.symbolset`, and check it with `xcrun actool`.

## Native animation and interactive response

Use native feedback first. For a custom interactive icon, a small scale or
color change can explain press and selection. Keep feedback tied to the control
state; do not add a second press effect to a control that already provides it.
An icon can remain static when native feedback already explains the action.
Touch, keyboard, VoiceOver, and pointer activation must produce the same result.
Hover can add pointer feedback on iPad; it must not be the only way to reveal
meaning or invoke an action.

Two animation paths are permitted:

- **Whole image:** SwiftUI scale, rotation, translation, opacity, and local color
  transitions on a bundled Lucide image. Use soft spring motion where it helps
  explain the interaction. Tune the effect in the actual screen.
- **Internal elements:** prepare separate layers or SwiftUI shapes for selected
  icons, then animate their state with native SwiftUI mechanisms. A bounded
  sequence can use `KeyframeAnimator`. Examples include an opening wallet,
  a departing plane, chart columns appearing, or a contour being drawn.

Richer motion belongs to a named transition, such as a successful save, a
context selection, or a goal reached. Define the trigger, affected state,
stable identity, start and final appearance, and repeat behavior before coding.
Do not run a decorative loop on every category row or restart a success effect
when a view merely appears. [Apple motion guidance](https://developer.apple.com/design/human-interface-guidelines/motion),
[KeyframeAnimator](https://developer.apple.com/documentation/swiftui/keyframeanimator).

An ordinary Lucide SVG Image Set is not a symbol image. Do not apply
`.symbolEffect` and assume that its internal paths will animate. An optional
custom-symbol route requires a valid SF Symbols template, layer annotations,
export, and validation as a Symbol Image Set. Use that route only for a selected
icon whose effect needs symbol behavior, or for a summary sentence chip glyph.
[Symbol effects](https://developer.apple.com/documentation/swiftui/view/symboleffect(_:options:isactive:)),
[Custom symbols](https://developer.apple.com/documentation/uikit/creating-custom-symbol-images-for-your-app),
[Layer annotations](https://developer.apple.com/documentation/technologyoverviews/annotating-sf-symbols).

All custom effects must meet these conditions:

- Rapid repeat, interruption, gesture reversal, cancellation, and task exit
  leave the icon in the state of the latest accepted action. No stale callback
  changes the current state or repeats a success response.
- Financial calculation, confirmation, persistence, and accessible values do
  not wait for animation. Final values are available immediately. Canceling a
  visual effect does not undo a confirmed operation.
- With Reduce Motion, remove nonessential travel, rotation, bounce, and contour
  sequences. Show the final state immediately or use a restrained local fade
  or color change. Text and control state retain the full meaning without
  motion or haptics.
- Pause decorative work when offscreen or when the scene is inactive. Resume
  from current state without replaying an old completion event. Financial text
  and chart values remain readable over any moving decoration.

## Implementation acceptance

For a new asset, verify compilation, provenance, license notices, and its visible
size on a representative screen. For changed colors, inspect readability in the
affected appearances. For new custom effects, check interruption, Reduce Motion,
and final values independent of animation. Select label, focus, and input checks
through [ios-accessibility](../.agents/skills/ios-accessibility/SKILL.md) when those
behaviors change. Routine icon edits need no full device or palette matrix.
Mark duplicate decorative images as hidden from accessibility.

Source inspection and a successful build do not establish rendered interaction
quality. Report unexecuted device or assistive-technology checks explicitly.
