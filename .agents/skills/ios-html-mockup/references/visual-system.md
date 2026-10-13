# iOS 27 visual system for Veyrandi HTML screens

Values come from Apple specifications, the iOS 27.0 Simulator, the Apple iOS 27 UI kit, and
the repository. "Estimate" marks values that no source fixes. Re-measure when the SDK or the
device generation changes. DESIGN.md wins over this file.

## Devices (1 CSS px = 1 pt at 100 %)

| Item | iPhone 18 Pro Max | iPad Pro 13-inch (portrait / landscape) |
| --- | --- | --- |
| Screen | 440 x 956, radius 62 | 1032 x 1376 / 1376 x 1032, radius 30 |
| Body | 471 x 987, radius 78; band 7.24, black border 8.21 | 1120 x 1464, radius 74 (estimate), bezel 44 |
| Status bar | 62 high; time SF 19 Semibold centered at x = 90.5, baseline 39.3; signal 22.33 x 15, Wi-Fi 20.67 x 15.33, battery 32.33 x 15 from x = 302 to 394 (iOS 27.0 Simulator) | 32 high; time, date, and app name at x = 25 |
| Dynamic Island | 94.67 x 36.67 at (172.67, 14), radius 18.33 (estimate) | none |
| Safe area | top 62, bottom 34 | top 32, bottom 25 (third-party report) |
| Home indicator | 144 x 5, 8 above the bottom (offset estimate) | 314 x 5 |
| Content margin | 20 | 20 |

Hardware buttons (iPhone, from the body top): Action 186/41.7, volume up 258.6/67.6, volume
down 344.3/67.6 on the left; side button 281.8/106.9 and a flush Camera Control strip
623.4/103.2 on the right. Scale the device with `transform: scale()`, not `zoom`.

Apple publishes no Dynamic Island size for the iPhone 18 Pro Max. The iOS 27.0 Simulator
draws this device with the iPhone 17 Pro Max profile (the same screen mask, sensor bar
artwork, and device chrome), so it does not show the smaller island. Two unconfirmed
reports give about 81 pt and about 94 pt. Use the estimate above in every artifact, including
the Live Activity sensor gap, so that one later measurement changes one value.

## Chrome components

| Component | Values |
| --- | --- |
| Tab bar (iPhone) | glass capsule 398 x 62 at 21 from the sides and bottom, radius 31; five tabs that follow their content with equal gaps of about 29 (bar padding 13.6 plus half a gap at each end); the 54-high tab frames tile the bar; selected: a capsule lens that fills the tab frame and reaches 4.7 from the bar edge at the two ends (Overview x 25 to 109.6), black 8 % in light and black 68 % in dark (darker than the bar), tint symbol and label; labels SF 10 Medium, the selected label SF 10 Semibold; every tab uses the filled symbol variant when it exists, 23.5; symbol ink y 886 to 907, label ink y 914 to 922; a pressed tab shows the lens at scale 1.08 (iOS 27.0 native probe, Veyrandi tab set) |
| Toolbar row | y 62–116 (iPhone) or 32–86 (iPad); 44-pt glass circles and capsules; groups in one capsule; one prominent (tint) action per view |
| Large title | SF 34 Bold, row 52, x = 20; inline title SF 17 Semibold after scroll |
| Scroll edge | after scroll, a hard band from the top to the toolbar bottom (y 116; iPad 86): the page color at 96 %, 20-pt blur, no fade, and a 0.33-pt hairline at 10 % ink (black in light, white in dark). iOS 27 removed the soft iOS 26 fade (iOS 27.0 native probe) |
| iPad sidebar | edge-to-edge glass, 320 wide; header 54 with the space menu and `sidebar.leading`; rows 44, tint icons, selection `fill-4` capsule radius 22 |
| iPad top tab bar | portrait: glass capsule 44 high at y = 32, items 36 high, selected lens with tint label |
| Sheet | medium: inset 8, radii 38/54, glass; large: from y = 62, opaque grouped background; iPad: centered form sheet; class `elevated`; backdrop black 20 % (iOS 27.0 native probe) |
| Menu | glass, radius 31, rows 42, 10-pt vertical padding, SF 17; a button menu covers its source button (top at the button top), a row context menu opens below or above its row; symbols leading in a 24-pt column, label at 66 pt; no row separators (iOS 27.0 native probe) |
| Segmented control | track 32, radius 16, `fill-3`; white thumb radius 14 (dark: 30 % white) |
| List section | radius 26 at margin 20; rows 52 (68 for two lines); separators inset to the text |
| Buttons | content: filled tint 34.33 high, radius 17.17; large 50.33, radius 25.17 |

Liquid Glass recipe (approximation; real glass refracts and adapts). iOS 27 draws a defined rim
and a faint shadow; the dark fill and rim below match the iOS 27.0 native probe:

```css
.glass { background: rgba(249,249,249,.78); backdrop-filter: blur(16px) saturate(180%);
  box-shadow: inset 0 0 0 .5px rgba(255,255,255,.95), inset 0 1px 0 rgba(255,255,255,.95),
    inset .33px 0 0 rgba(0,0,0,.22), inset -.33px 0 0 rgba(0,0,0,.22),
    0 0 0 .33px rgba(0,0,0,.10), 0 4px 14px rgba(0,0,0,.05), 0 1px 3px rgba(0,0,0,.06); }
/* dark: fill rgba(255,255,255,.13), rims .35 / rgba(0,0,0,.40), shadow 0 4px 14px rgba(0,0,0,.40) */
/* Reduce Transparency: opaque #FFF / #1C1C1E, no blur. Increase Contrast: see the review states below. */
```

The mockups write the blur, saturation, and edge width as tokens (`--glass-blur` 16px,
`--glass-sat` 180%, `--glass-edge-w` .33px, `--glass-side` .22 in light and none in dark), so one
review state changes all glass. Native rims are hairlines (one device pixel): the top edge is light
(gray 231 of 255) and the sides are darker (175); the fill is neutral (249).

Glass review states (shared review key `glass`, on `<html data-glass>`). Each state changes
only the glass tokens. A device applies one glass setting; an accessibility setting overrides it.

| State | Light | Dark | Source |
| --- | --- | --- | --- |
| `regular` | the recipe above | the recipe above | iOS 27.0 native probe |
| `clear` | fill rgba(249,249,249,.36), blur 6, saturation 160 %, edge .16 | fill rgba(255,255,255,.07), edge .30 | estimate: no tool sets the iOS 27 setting |
| `tinted` | fill rgba(246,246,246,.92), blur 20, edge .22 | fill rgba(58,58,60,.92), edge .45 | estimate |
| `reduced` (Reduce Transparency) | fill #FFFFFF, blur 0, saturation 100 % | fill #1C1C1E | reference recipe |
| `contrast` (Increase Contrast, glass only) | same fill and tab bar; menu edge .26 | fill rgba(255,255,255,.08), rim .27 | native probe |

Increase Contrast on iOS 27 (native probe, gray levels of 255): the light tab bar does not
change and the light menu rim darkens from 207 to 200. In dark, over the same list, the bar
fill goes from 71 to 45, the rim from 113 to 89, and the selected lens from 45 to 11. The
earlier rule "1-pt outer border" is not what iOS 27 draws. Increase Contrast also changes text
and control colors; the `contrast` state does not show them.

Glass effects (root screens, review key `glassfx=on`; default off):

- Lensing: an inline SVG filter per tab bar and toolbar glass shape. A script draws a
  displacement map in a canvas: in a band near the rim (at most 14 pt) the backdrop is
  sampled from nearer the center, strongest at the rim. Only Chromium applies an SVG filter
  in `backdrop-filter`, so the script needs `navigator.userAgentData`; other browsers keep
  the regular blur. Chrome applies almost no blur after the SVG filter, so the order is
  `blur(half the regular radius) url(#lens) saturate(...)`.
- Highlight: the inner rim highlight follows a light direction (`--glass-lx`, `--glass-ly`; 0 and 1 is
  light from the top) that a pointer move over the device sets once per frame, on the glass
  elements only. Reduce Motion returns the light to the top.
- Morph: a button menu opens from its glass capsule and closes into it (the root `moMorph`
  helper); the items fade in after the shape opens. A row context menu and Reduce Motion keep
  the plain menu motion.

Press feedback (every glass control except the tab bar; a grouped capsule scales as one
shape): scale 0.96 and brightness 1.06 over the short duration; with Reduce Motion,
brightness only.

Native glass reference: `tools/native-chrome-probe.sh [device-type] [runtime]` builds a
SwiftUI probe (`tools/native-chrome-probe/`) in a throwaway Simulator (default iPhone 18 Pro
Max, iOS 27.0). It saves a large-title list at rest and scrolled, a toolbar menu, medium and
large sheets, and a tab bar over hard-edged stripes, in light, dark, and both with Increase
Contrast, to `.local-output/native-chrome-probe/<time>/`. It deletes the Simulator and the
build folder on exit. Compare a mockup state with these screenshots before you accept a glass
value. Browser glass stays an approximation.

Do not give an ancestor of a glass element `opacity < 1`, `filter`, `mask`, or `clip-path`;
each one stops the backdrop blur. The iOS 27 glass slider (clear to tinted) mixes the fill
toward the card color.

## Color tokens

System (light / dark): label #000 / #FFF; secondaryLabel rgba(60,60,67,.60) /
rgba(235,235,245,.60); separator rgba(60,60,67,.12) / rgba(84,84,88,.50); grouped background
#F2F2F7 / #000; card #FFF / #1C1C1E; elevated card in dark sheets #2C2C2E on #1C1C1E; fills
rgba(120,120,128,.20/.16) and rgba(118,118,128,.12) / dark .36/.32/.24.

Veyrandi caption text for financial meaning: rgba(60,60,67,.80) / rgba(235,235,245,.60), because
secondaryLabel is only 3.44:1 on white.

| Palette | Colors (deep, middle, pale) | Light tint | Dark tint (ink on it) |
| --- | --- | --- | --- |
| Harbor (default) | #1F6F7F; neutral faces | #1F6F7F | #4FB0BF (validate foreground in context) |
| Lagoon | #4358D8, #087F8C, #78DEC7 | #4358D8 | #637FFE (#FFF) |
| Verdant | #356B53, #76B798, #C1E3B8 | #356B53 | #639A80 (#FFF) |
| Twilight | #6554C0, #526CCB, #BDA9E8 | #6554C0 | #8779E9 (#FFF) |
| Copper | #A45C43, #BD7E60, #E5BA96 | #97553E | #C1765C (#FFF) |

The tint keeps the hue of the deep color in both appearances (owner decision of 2026-10-06,
DESIGN.md §9). The four original palette dark tints use the deep hue at OKLCH lightness 0.64; white text on them is
about 3.25 to 3.5:1, near the dark system blue. Increase Contrast dark tints use lightness 0.72 with a
dark ink: Lagoon #839EFF (#0E153F), Verdant #7BB398 (#002213), Twilight #9E94FF (#19113D),
Copper #DB8E74 (#360800). The middle and pale colors serve covers and artwork only.

Harbor is accepted as the default (2026-10-08). The other exact dark tint steps
remain review values. Review primary text and actions at their rendered size;
numeric contrast ratios and separate Increase Contrast color overrides are optional.

Status (light / dark, text-safe on cards): positive #00812F / #30D158; warning #B94E00 /
#FF9230; negative #D41329 / #FF5B5D; neutral #6C6C70 / #98989D. Increase Contrast: light
#046E28, #A14300, #BB0320, #555558; dark #4AD968, #FFA056, #FF7777, #AEAEB2. Information is
neutral (DESIGN.md §9). On a status chip, the symbol carries the status color and the text
stays in label color. Positive marks income only; a reached goal is neutral.

Category identity (light / dark / light Increase Contrast / dark Increase Contrast). The
colors stay readable and distinct from status and selection colors where meaning needs it
(DESIGN.md §9). OKLCH distances help review; no numeric hue distance is an acceptance gate:

| Category | Light | Dark | Light IC | Dark IC |
| --- | --- | --- | --- | --- |
| Housing | #7D5B43 | #B78A66 | #674C39 | #C89E7C |
| Groceries | #008575 | #00DAC3 | #037063 | #54DFCB |
| Eating out | #A16A00 | #FFD600 | #8A5B04 | #FEDF43 |
| Transport | #007EAE | #53D1FF | #066C95 | #78D7FF |
| Travel | #743DD4 | #B082F7 | #6528C1 | #CAA1FE |
| Subscriptions | #B02FC2 | #E33EFA | #9B0EAD | #EA8DFF |
| Health | #C4267A | #FF5FAE | #AD0168 | #FF8AC4 |
| Fees | #6A7B27 | #BCD155 | #57651A | #CFE56A |
| Uncategorized | #6C6C70 | #8E8E93 | #555558 | #AEAEB2 |

Fees is olive since 2026-10-12 (DESIGN.md §9): the earlier teal `#02828F` / `#02D2E1` was 5 to 7 degrees
from the Harbor tint. In the token report, olive is at least 25 degrees from every category
and status hue; that value is advisory.

The icon tile mixes the identity color with the actual surface: 14 % in light, 22 % in dark.
Text never uses the category color on its own tile. A category always shows its name and
Lucide icon. A planned occurrence draws the icon in a solid 1.5-pt ring of the category color
with no tile fill.

Chart tokens: chart ink #1D1D1F / #F2F2F7 (#000 / #FFF with Increase Contrast); track = fill 3;
income = positive; current-period line = palette tint at 2.5 pt; earlier periods =
secondary label at 2 pt (readable on the card; DESIGN.md sets no mandatory contrast ratio). Hero currency: the caption color for financial text, Medium, about
0.6 of the digit size, on the digit baseline.

Check the token set with `python3 .agents/skills/ios-html-mockup/scripts/token-matrix.py
<mockup.html>`. It reports advisory contrast warnings (4.5:1 text, 3:1 graphics) for light, dark,
and the Ink lead, and OKLCH hue distances between identity, status, and palette colors. It exits 0
for supported input and 2 for bad input. The mockups do not declare Increase Contrast tokens yet,
so the script does not check them.

## Typography

| Use | Face | Size at L |
| --- | --- | --- |
| Hero amount | Geist Bold, tabular figures | 48 on a lead sheet; 34 in a card (2026-10-07) |
| Compact tile figure | system font stack, semibold, tabular figures (2026-10-12) | 26 |
| Summary sentence | Geist SemiBold; chip text Geist Medium at the body size | 22 (Title 2), line height 1.28 |
| Content title / headline / body / callout / caption, rows, forms, chart labels | system font stack (SF Pro on Apple devices) | 22 / 17 / 17 / 16 / 12, line height 1.30 |
| System chrome (bars, tabs, buttons, menus, segmented, native rows) | system font stack | per component |

Geist is the display face for hero figures and summary sentences only (owner decision of
2026-10-06, DESIGN.md §2). In HTML, `--font-display` is Geist and `--font-content` is the system
stack. `VeyrandiTypography` matches: system content styles and the Geist display styles `hero`,
`summary`, and `summaryChip`.

Dynamic Type body sizes: L 17, xL 19, xxL 21, xxxL 23, AX1 28, AX3 40, AX5 53; large title
34 → 60 at AX5. Bar items keep their size and use the Large Content Viewer. Use tabular
figures for amounts and keep currency and period visible.

## Summary sentence card

DESIGN.md §4 owns the rules; these are the HTML values (`sumSent`, `sv`, `sumChip`).

- One per screen. Data spans and amounts in label color; connective words in secondary label
  (rgba(60,60,67,.60) / rgba(235,235,245,.60)). Income amounts stay in label color here.
- Chip: capsule, padding .2em .55em, fill = identity color mixed with the card (14 % / 22 %),
  or fill 3 for a neutral entity; Lucide glyph in the identity color (label color if neutral);
  text in label color. No-break inside the chip and up to the punctuation after it.
- Fit rule: after each render, a chip whose unit (chip and punctuation) is wider than the
  sentence box loses the capsule (glyph form); the name and the space before the amount can
  then break, the amount cannot. The native prototype of 2026-10-06 tested this rule at AX3 and AX5.
- Hidden mode: a separate sentence (subject + amounts hidden), with no chip.

## Neutral first and shape

Content color marks a category, income, an error, or a warning. The palette tint marks
controls, the current period of a trend line, and context covers and artwork. Lead circles,
chart columns, bars, rings, and flow nodes of neutral measures use label colors, fills, and
the chart ink. Each column has its own neutral track to the top of the plot; a selection is a
quiet band, and columns do not fade. Nested custom corners are concentric: inner radius =
outer radius minus inset, at least 4 pt (a 26-pt card at an 8-pt inset gives 18 pt).

## No gradients

Veyrandi uses no gradients (owner decision of 2026-10-04, DESIGN.md §1 and §9). Draw no gradient
zone, gradient block, gradient cover, animated palette layer, or gradient fill in charts,
rings, avatars, or controls. A cover or empty-state artwork uses a solid palette color with a
Lucide context icon. Hard-edged stripes for planned values are not a gradient. The CSS
approximation of Liquid Glass chrome and the device frame finish are not Veyrandi content and stay.
An alpha mask that fades system chrome, such as the scroll edge band or a sheet bottom fade, is
not a content gradient (owner decision of 2026-10-12).

## Icon roles

SF Symbols: tabs (`square.grid.2x2`, `list.bullet.rectangle`, `calendar.badge.clock`,
`building.columns`, `chart.bar.xaxis`), toolbar commands, menus, list chevrons,
status, and settings rows. A tab, toolbar, or menu symbol must exist on iOS 26.0, the
deployment floor. Check its year in `name_availability.plist` of the SF Symbols app: a
2026 symbol (for example `building.classical.columns`) needs iOS 27.0. Lucide: categories (`house`, `plane`, `shopping-basket`,
`utensils`, `bus`, `calendar-sync`, `heart-pulse`, `receipt-text`, `circle-dashed`), trips
(`luggage`), and identity chips for accounts, services, plans, and goals (extension of the
role; owner to confirm).
