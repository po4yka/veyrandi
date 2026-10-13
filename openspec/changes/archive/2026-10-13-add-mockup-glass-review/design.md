# Design

## Review states (`glass`)

The key selects one system setting at a time: the iOS 27 Liquid Glass setting
(`clear` or `tinted`; `regular` is the default) or one accessibility setting
(`reduced` for Reduce Transparency, `contrast` for Increase Contrast). The
accessibility settings override the glass setting on a device; the mockups do not
show combinations. The state sits on `<html data-glass>`, and the rules change only the
glass tokens under it: fill, blur, saturation, rim, and edge. The Ink lead toolbar sets its own
glass tokens, so it has its own rule for each state. Reduce Transparency uses the opaque
recipe of the visual system reference. Increase Contrast uses the directions of the
native probe: in light only the menu edge darkens; in dark the fill darkens and the rim dims. Clear and Tinted are estimates, because no tool sets the iOS 27
slider.

## Fidelity effects (`glassfx=on`, root screens only)

- Lensing: an inline SVG filter per glass shape. A script draws a displacement
  map for the shape size (capsule or circle) in a canvas: a bezel band near the
  edge moves the backdrop toward the center. Chrome applies almost no blur after
  an SVG filter in `backdrop-filter`, so the inline value is
  `blur(half the regular radius) url(#lens) saturate(...)`. Only Chromium applies
  an SVG filter there, so the script sets it only when `navigator.userAgentData`
  (a Chromium API) exists; other browsers keep the regular blur.
- Highlight: the rim highlight is an inset shadow whose offset follows a light
  direction (`--glass-lx`, `--glass-ly`). A pointer move over the device sets the direction
  once per animation frame, on the glass elements only. With Reduce Motion the
  light returns to the top.
- Morph: with full motion, opening a button menu morphs the button into the
  menu, and closing morphs a copy of the menu back into the button. The glass
  capsule of a grouped button is the morph shape, and the menu items fade in after
  the shape opens and fade out before it closes. It reuses the
  root motion helper `moMorph` (Web Animations), which the Add sheet already uses,
  so it needs no View Transitions API. Row context menus and Reduce Motion keep
  the existing menu motion.

## Press feedback

A pressed glass control scales to 0.96 and brightens over the short duration and
returns with the standard curve. A grouped capsule scales as one shape when one of
its items is pressed. With Reduce Motion it only brightens.

## Native reference

`tools/native-chrome-probe.sh` makes a throwaway Simulator (default iPhone 18 Pro
Max, iOS 27.0), builds the probe from `tools/native-chrome-probe/`, runs one UI
test in light, dark, and Increase Contrast, and deletes the Simulator and the
build folder on exit. The screenshots stay in ignored `.local-output/`.

## Test boundary

Template tests read the artifact source and run the artifacts in headless
Chrome for computed values and events. Tool tests check the script contract
without a Simulator. Neither proves native glass rendering.
