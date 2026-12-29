# Iconography for Veyrandi

Status: owner-approved design policy, recorded on 2026-10-04 and changed on
2026-12-25. This document defines asset and motion requirements. It does not claim
that custom icon animations are implemented or tested.

[DESIGN.md](../DESIGN.md) owns the product design baseline. The
[development workflow](development-workflow.md) owns implementation and evidence.

## Asset roles

| Role | Source | Use |
| --- | --- | --- |
| Root destinations | Veyrandi tab symbols | Tabs, sidebar destinations with Review on the Mac, the Accounts and Upcoming widgets, and the notification of a due payment |
| Widget blocks | Veyrandi surface symbols | The header of each other widget, the Budget widget on the Lock Screen, the trip cover, and the trip Live Activity |
| Actions | SF Symbols | Toolbars, menus, search, Add, Edit, Delete, and other commands |
| Categories and contexts | Lucide | Category identity, category breakdowns, trips, and other life contexts |
| Subscription services | Veyrandi service marks | A subscription of a known service in the rows, the calendar, the subscription page, Transactions, the Upcoming widget, and the choice of a service |
| Page rows | Veyrandi settings symbols and row symbols, and the category symbol of the same object, such as `tag`, `wallet`, `book`, or `scale` | On iPhone and iPad: the rows of the Settings root, Setup guides, Connections, Personal facts, batch edit, and What's new, and the link rows of Planning |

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

Select only the Lucide icons required by an implemented feature. Bundle each one
as a custom symbol in a Symbol Image Set and load it with `Image` by asset name.
Only a symbol image scales with Dynamic Type, aligns with the text baseline inside a
SwiftUI `Text`, and has layers; an ordinary Image Set keeps its own size.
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

The category glyphs and the tab symbols are in
`Sources/VeyrandiPresentation/Resources/Symbols.xcassets`, with the complete upstream Lucide license in
`Sources/VeyrandiPresentation/Resources/Lucide-LICENSE.txt`.

| Files | Source | Local changes |
| --- | --- | --- |
| `arrow-left-right`, `bike`, `bot`, `brain`, `camera`, `circle-question-mark`, `coffee`, `coins`, `credit-card`, `fuel`, `gamepad-2`, `glasses`, `graduation-cap`, `hammer`, `handshake`, `heart-pulse`, `house`, `laptop`, `mail`, `music`, `package`, `palette`, `percent`, `piggy-bank`, `pill`, `plane`, `plug`, `printer`, `receipt-text`, `refresh-cw`, `scale`, `scissors`, `ship`, `shirt`, `shopping-bag`, `sofa`, `sprout`, `square-parking`, `stamp`, `stethoscope`, `tag`, `tent`, `ticket`, `tv`, `umbrella`, `utensils`, `wallet`, `wifi`, `wine`, `wrench` | Lucide `icons/<name>.svg` at `500620a2e8123f8d1db191538886dc0c223f69a9` | Drawn as a glass thread by `tools/lucide_symbol.py --thread`: filled outlines with a line width of 2.2 units in place of 2, and a strip of light as a second layer |
| `backpack`, `ball`, `balloon`, `bed`, `book`, `briefcase`, `bus`, `cake-slice`, `candle`, `car`, `cigarette`, `clapperboard`, `cloud`, `dice`, `droplets`, `dumbbell`, `flame`, `gem`, `gift`, `globe`, `hand-heart`, `id-card`, `key`, `lightbulb`, `lipstick`, `lotus`, `luggage`, `megaphone`, `newspaper`, `paw-print`, `pizza`, `shoe`, `shopping-basket`, `siren`, `smartphone`, `spray-bottle`, `stacking-rings`, `stroller`, `taxi`, `tooth`, `train-front`, `tulip`, `washing-machine`, `watch` | Veyrandi drawings in [`docs/design/category-symbols`](design/category-symbols) | Drawn as a glass thread by `tools/lucide_symbol.py --thread` |
| `tab-overview`, `tab-transactions`, `tab-planning`, `tab-capital`, `tab-analytics`, `tab-review` | Veyrandi drawings in [`docs/design/tab-symbols`](design/tab-symbols) | Filled outlines by `tools/lucide_symbol.py` |
| `surface-*` | Veyrandi drawings in [`docs/design/surface-symbols`](design/surface-symbols) | Filled outlines by `tools/lucide_symbol.py` |
| `settings-*` | Veyrandi drawings in [`docs/design/settings-symbols`](design/settings-symbols) | Drawn as a glass thread by `tools/lucide_symbol.py --thread` |
| `row-*` | Veyrandi drawings in [`docs/design/row-symbols`](design/row-symbols) | Drawn as a glass thread by `tools/lucide_symbol.py --thread` |

Each result is an SF Symbols template v4.0 at scale 3.6, centered on the cap height, with one outline for the
Ultralight, Regular, and Black variants. To add a category glyph, fetch the SVG at the recorded revision, run
`tools/lucide_symbol.py --thread icon.svg "Lucide name" > name.svg`, put the result and a `Contents.json` in
`name.symbolset`, and check it with `xcrun actool`. For a tab symbol, edit its drawing and run the tool without
`--thread` and with the name `"Veyrandi tab-<destination>"`; a test compares the symbol with the drawing. A widget
symbol follows the same steps with the name `"Veyrandi surface-<block>"`. For a
Settings symbol, edit its drawing and run the tool with `--thread` and the name `"Veyrandi settings-<row>"`. A row symbol
follows the same steps with the name `"Veyrandi row-<object>"`. A test compares these symbols too. A Veyrandi category drawing follows the same steps with the name `"Veyrandi <name>"`.
Use it where the Lucide icon has details that merge at 20 points, or where Lucide has no clear icon for the object.
The cloud and the globe use the drawings of the Settings rows, so that one object has one drawing. The eye of Hide amounts is a SwiftUI shape, because its lid moves with the state. It has no
strip of light: the strip would need a new outline for each position of the lid.

A symbol that shows a list or a direction of reading has `"language-direction" : "left-to-right"` in its
`Contents.json`. The system then mirrors it in a layout from right to left. `tab-transactions` has this key. A symbol
with a check mark, such as `settings-rules`, does not have it, because a check mark has one direction in each language.
The other symbols show an object and keep one direction.

One object has one drawing, and one action has one SF Symbol, on each platform. Before you draw or select a symbol,
look for the object or the action in the app.

### Service marks

A service mark is the Veyrandi drawing of the current official logo of the service: one glass thread, with no color of
the brand. The drawings are in [`docs/design/service-symbols`](design/service-symbols), on the same 24-unit grid. The
list of services is `Sources/VeyrandiApplication/Resources/SubscriptionServices.json`, one service in each line. The
field `mark` names the drawing, and services of one brand can share it.

- To add a mark, draw `docs/design/service-symbols/<name>.svg`, run `python3 tools/service_marks.py --write`, and put
  `"mark": "<name>"` in the line of the service. A test compares the marks with the drawings and with the list.
- To replace a logo by the letter, remove `mark` from the line of the service, then remove the drawing if no other
  service uses it, and run the tool again.
- A service with no mark shows its first letter in `letter-frame`.
- Draw from the public page of the service. Do not trace a file and do not add a logo file to the repository. Leave
  out a holiday decoration.

### Glass thread

The line of a category glyph is a glass rod. The light comes from the upper left. The body of the rod is the
primary layer. The strip of light is the secondary layer: it is on the side of the line away from the light, it
stops before the rim, and it goes out where another line is near. A straight line almost parallel to the light
also keeps its strip: the tool turns the light to 10 degrees off that line. A line shorter than 3 units, such as a
dot, has no strip, because the strip looks like dust there. `symbolRenderingMode(.hierarchical)` shows the
glass, in one drawing for light and dark appearance. Monochrome rendering shows a plain line. Use the glass only in
`NativeEntityMark`, `NativeServiceGlyph`, and `SettingsGlyph`, at 20 to 28 points; at a smaller size the strip is thinner than a pixel. The map of
Connections, the life line of Personal facts, and the inbox draw the same symbols smaller, with a plain line.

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
export, and validation as a Symbol Image Set. The category
glyphs and the tab symbols use this route.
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
