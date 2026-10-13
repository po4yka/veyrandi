# Proposal

## Why

The root mockup tab bar does not look native. An audit against the iOS 27.0
Simulator (iPhone 18 Pro Max, native probe) found these differences:

- The selected lens is a 77 x 65 pt rounded rectangle that touches the bar edges.
  Native draws an 84 x 53 pt capsule, inset about 4 pt, wider than its tab slot.
- The bar is 66 pt high; native is 62 pt.
- Every label is SF 10 Semibold; native unselected labels are SF 10 Medium.
- The label sits 4 pt below the symbol; native leaves about 7 pt, and native
  symbols are about 7 % larger.
- The glass edge is the same dark ring on every side and the fill has a blue
  cast; native has a light top edge, darker sides, and a neutral fill.

## What Changes

- Draw the selected lens as a separate capsule behind the tab: full tab height,
  the tab frame, neutral gray. The lens travel motion uses it.
- Fix the bar at 62 pt with 54 pt tabs that follow their content with equal gaps
  (the native layout), and use the filled symbol variant on every tab.
- Use SF 10 Medium for unselected labels, Semibold for the selected label, 23.5 pt
  symbols, and the native vertical positions.
- Use a neutral glass fill, a lighter outer edge, and darker side edges.
- Show the lens under a pressed tab and scale it slightly; with Reduce Motion it
  does not scale.
- Draw the Veyrandi tab set in the native probe and keep the geometry under test.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: add a requirement that the mockup tab bar follows the
  native iOS 27 tab bar.

## Impact

The root mockup, the glass tokens of the glass mockups, the native probe, the
visual system reference, handoffs, and tests change. The native app keeps the
system `TabView` and its own selection. There is no migration or compatibility work.
