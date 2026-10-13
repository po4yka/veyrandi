# Design

## Measurements (iOS 27.0 Simulator, iPhone 18 Pro Max, light, 3x pixels)

- Bar: x 20.3 to 419.7, y 872.7 to 935.3 (62.6 high, 21 above the bottom).
- Selected lens: capsule, x 25 to 109, y 877 to 930; tab slots are 76.4 wide with
  about 9 pt side padding, so the lens is about 4 pt wider than its slot on each side.
- Symbols: ink from y 886 to 907 (grid symbol); about 7 % larger than 22 pt.
- Labels: ink from y 914 to 922. Widths match SF 10 Medium within 0.1 pt for
  unselected labels and SF 10 Semibold for the selected label.
- Rim (gray levels of 255): top edge 241 and 231, side edge 218 and 175, bottom
  edge 227 and 238, then a faint shadow. Fill over white: 249, neutral.

## Approach

The Veyrandi tab set in the probe shows that native tabs follow their content:
equal gaps of about 29 pt between the contents and at the ends, and the lens of
the first tab runs from 4.7 pt inside the bar edge to midway to the next tab. So
the tabs grow from their content width with equal shares (bar padding 13.6 pt),
their frames tile the bar, and the lens is a `::before` capsule that fills the
frame, extended 8.9 pt at the two bar ends. The lens travel motion reads the
capsule color and its offsets. A pressed tab shows the same
capsule at scale 1.08 (no scale with Reduce Motion). The outer glass edge gets a
lighter token and the sides an inset darker edge token (`--glass-side`; none in
dark, where the probe shows no dark side edge).

## Test boundary

Template tests read the rendered geometry and computed styles in headless Chrome.
The values come from the native probe screenshots; the native app keeps the
system tab bar.
