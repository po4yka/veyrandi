# Proposal

## Why

The owner selected the look of the light optics prototype on the device in light and dark appearance (2026-11-29): a curtain of light in the colors of the mood with soft folds, cores that are brighter than white in light appearance, and a card that shows that light as a slab. The look exists only in a DEBUG gallery with synthetic content. The owner asked to move it to the real Overview root and to make the card shader cheaper, because a scroll in the prototype has 14 to 19 hitches in 12 seconds against 1 for the current look.

## What Changes

- The Overview root draws the light optics page light in place of the current aurora: a curtain with folds in the colors of the mood, on a page that is a little darker than the page color in light appearance, with cores that are brighter than white on a display with the range.
- A card on the Overview root is the optical veil: its bevel refracts the light behind it, and its top edge takes the light of the curtain.
- The light stays in place while the page scrolls; a card changes as it moves under the light.
- The card light is drawn at a lower resolution inside the card and at the full resolution only at its edge, so that a scroll keeps its frames.
- Each other screen, a pushed page, a sheet, and the Overview root in a regular width keep the current light and the current veil.
- Reduce Transparency and Increase Contrast keep the current opaque card and the current calm aurora.
- Not in this change: the responses to a tilt of the device and to a touch. The tilt needs a privacy review and a module that owns Core Motion; the touch needs a gesture that does not start with a scroll. The DEBUG gallery keeps both.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `surface-layers`: the Overview root gets the light optics page light and the optical veil, with their text contrast, their accessibility and power rules, and the limit to the Overview root.

## Impact

- `Sources/VeyrandiUI/DesignSystem`: the light optics files leave the DEBUG condition; the page backdrop and the card modifier select the optics on the Overview root; the shaders get a cheaper card path.
- `Sources/VeyrandiUI/Chrome/RootChrome.swift`: the Overview root asks for the optics.
- Tests: the contrast tests of the optical veil run in each configuration; a new test covers the bright color and the selected values.
- Documents: the Lumen foundation, DESIGN.md sections 9 and 10, section 15, the root guide, and the research record change from "planned" to "built on the Overview root".
- No new data access, permission, dependency, or stored format.
