# Design

## Sources

- Apple iPhone 18 Pro Max technical specifications: 163.4 x 78.0 mm, 2868 x 1320 px
  at 460 ppi, Dynamic Island, Action button, Camera Control, side button.
- iOS 27.0 Simulator (24A434), device type iPhone 18 Pro Max. Its profile uses the
  same screen mask, sensor bar artwork, and device chrome as the iPhone 17 Pro Max,
  so it does not show the smaller island of the iPhone 18 Pro Max.
- A throwaway SwiftUI probe in `.local-output/ios27-chrome-probe/` (ignored): a
  native `TabView`, `NavigationStack` with a large title and a `List`, a toolbar
  `Menu`, and medium and large sheets. A UI test scrolled the list, opened the
  menu and both sheets, and saved light and dark screenshots. The screenshots stay
  in that ignored folder.

## Decisions

- The island stays 94.67 x 36.67 pt at (172.67, 14). It is an estimate between
  the two unconfirmed reports (about 81 pt and about 94 pt). Every board uses the
  frame value, so a later measurement changes one value.
- Status bar: time centered at x = 90.5, digits from y = 25.3 to 39.3; signal
  22.33 x 15, Wi-Fi 20.67 x 15.33, battery 32.33 x 15; icon group from x = 302
  to 394, gaps 8 and 8.67.
- Scroll edge: a band from the top to y = 116 with no fade, and a 0.33 pt hairline
  at 10 % ink (black in light, white in dark).
- Glass: a 0.67 pt rim at 20 % black in light; shadow `0 4px 14px` at 5 % in
  light. Dark glass keeps its measured fill and rim. A selected tab in dark uses a
  darker lens than the bar.
- Menu: a button menu covers its source button: its top is the button top (y = 62
  in the probe, where the button starts at the toolbar row top), and it aligns with
  the trailing edge of the button. A row context menu opens beside its row. Radius 31,
  rows 42, 10 pt vertical padding, leading symbols, no row separators.
- Medium sheet: 8 pt inset, top radius 38, bottom radius 54. Backdrop: 20 % black.

## Test boundary

The template tests read the artifact source and run the artifact in headless
Chrome to read computed geometry. They do not prove Liquid Glass rendering,
native refraction, or VoiceOver.
