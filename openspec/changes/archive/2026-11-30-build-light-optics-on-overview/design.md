# Design

## Context

The light optics prototype is in `Sources/VeyrandiUI/DesignSystem/LumenOptics*` behind a DEBUG condition, and the DEBUG gallery is its only user. The production light is `LumenBackdrop`, which `LumenPageBackdrop` draws behind each page; `RootChrome` gives the Overview root the mood of the month. A production card is `lumenCard`. The [research record](../../../../docs/design/light-optics-research.md) holds the owner's values and the measures of the prototype.

## Goals / Non-Goals

**Goals:**

- The Overview root on an iPhone shows the selected look in light and dark appearance, with the values that the owner selected.
- The loop of the light follows the current rules: it stops under a sheet, with Reduce Motion, and with Low Power Mode, and it continues from the same frame.
- A scroll of the Overview root has no more hitches than a small multiple of the current look.

**Non-Goals:**

- The responses to a tilt and to a touch. They stay in the DEBUG gallery.
- The light optics on each other root, on a pushed page, in a sheet, and in a regular width.
- A removal of the gallery or of its unselected options.

## Decisions

- **One switch at the page backdrop.** `LumenPageBackdrop` gets a flag that `RootChrome` sets for the Overview root. With the flag, and with no Reduce Transparency and no Increase Contrast, it builds the light with `LumenOpticsRecipe`, draws `LumenOpticsBackdrop`, and puts the light in the environment. Each other page backdrop and each sheet surface puts no light in the environment, so a pushed page and a sheet that get the environment of the root do not get the optics.
- **`lumenCard` selects the surface.** The card modifier reads the light from the environment and draws the optical pane when it is there; no call site of `lumenCard` changes. The hue of a tile stays above the pane.
- **Window coordinates.** A card gives its frame in the global space, and the page backdrop gives its own origin and its top safe area inset, so no screen needs a named coordinate space.
- **One loop clock.** The light takes its time from `LumenLoop`, as the aurora does, so a stop keeps the frame. The page backdrop owns the loop and gives it to the light; each card reads the same clock.
- **Cheaper card.** The shader reads no fold noise where frost removes the rays, which is most of a card. The first plan was a card in two views: the inside at one half of the size, and the bevel band at the full size above it. A trace showed 118 hitches in 12 seconds against 19, because each card then has one more pass off the screen, so it is not used.
- **Release build.** The files of the light, the recipe, the responses, and the math leave the DEBUG condition. The gallery, its launch arguments, and the Core Motion reader stay in DEBUG; the release check for the gallery strings stays.
- **Width.** The optics apply in a compact width, which is the width that the device checks covered. In a regular width (an iPad at its full size) the Overview root keeps the aurora and the veil; the page modifier stays in the view tree in each width, so a change of the width does not build the root again. The rule of section 11 selects by the width, not by the device.

## Risks / Trade-offs

- The page color of the Overview root in light appearance is 4.5 % darker than the page color of each other screen, so a tab change shows a small step. This is the owner's selection.
- Light that is brighter than white uses more energy. Low Power Mode removes it.
- The calculation of the limits runs when the mood, the appearance, or the palette changes, not in each frame.
- The first frame of a mood change shows a cross-fade on the page and on each card; the two fades are separate views.
