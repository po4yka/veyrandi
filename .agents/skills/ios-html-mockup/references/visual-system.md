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

The values below are copies of `docs/design/color-tokens.json`, the token source (owner decision of 2026-10-13). The JSON wins over this file. Edit the JSON, then run `python3 tools/color_tokens.py --write --target <file>` for each page; never edit a generated region by hand. Every value has four columns: light, dark, Increase Contrast light (IC light), and Increase Contrast dark (IC dark). A mockup puts the IC values in `@media (prefers-contrast: more)`.

System (light / dark): label #000 / #FFF; grouped background #F2F2F7 / #000; card #FFF / #1C1C1E; elevated card in dark sheets #2C2C2E on #1C1C1E; Ink lead sheet #131315 in both appearances. The surfaces never change with the palette.

| Token | Base | Light | Dark | IC light | IC dark |
| --- | --- | --- | --- | --- | --- |
| `--label2` | rgba(60,60,67,a) / rgba(235,235,245,a) | a .77 | a .65 | a .98 | a .98 |
| `--cap` (caption text for financial meaning) | same | a .89 | a .77 | a 1.00 | a 1.00 |
| `--label3` (disabled or decorative only) | same | a .30 | a .30 | | |
| `--sep` | | rgba(60,60,67,.29) | rgba(84,84,88,.65) | | |
| `--fill` | | rgba(120,120,128,.16) | rgba(120,120,128,.32) | | |
| `--fill2` | | rgba(118,118,128,.12) | rgba(118,118,128,.22) | | |

Apple's own secondary label alpha (.60) is below 4.5:1. Veyrandi raises the alpha to the smallest value that passes on every surface of the mode (D2). `--label3` is exempt from the text floor and is allowed only for disabled controls and decorative text; a placeholder uses `--label2`. Text on the Ink lead uses the dark column (`--lead-ink2`, `--lead-cap`).

### Palettes

Four palettes from one recipe; Slate is the default. The `pal` review key takes `slate`, `sage`, `stone`, or `graphite`. An unknown value, including a removed id, selects `slate` and writes `pal=slate` to the address; there is no alias.

| Palette | Role | Light | Dark | IC light | IC dark |
| --- | --- | --- | --- | --- | --- |
| Slate (default) | `--tint` | #3D5E7A | #92B6D5 | #213E56 | #D4EBFF |
| | `--on-tint` | #FFFFFF | #0A1723 | #FFFFFF | #030E19 |
| | `--ink` | #1B2025 | #E8F0F6 | #0D1217 | #F3F9FF |
| | `--neutral` | #7A8187 | #80878D | #636A70 | #989FA6 |
| Sage | `--tint` | #3C635E | #92BBB5 | #20433E | #CFEEEA |
| | `--on-tint` | #FFFFFF | #041A18 | #FFFFFF | #00110F |
| | `--ink` | #192120 | #E7F1EF | #0C1312 | #F1FBF9 |
| | `--neutral` | #798281 | #7F8887 | #626B6A | #97A19F |
| Stone | `--tint` | #675849 | #BFAE9E | #46392D | #F3E6DB |
| | `--on-tint` | #FFFFFF | #1F1307 | #FFFFFF | #160A02 |
| | `--ink` | #221F1C | #F2EDE9 | #14110E | #FCF7F3 |
| | `--neutral` | #837F7C | #898581 | #6C6864 | #A29D9A |
| Graphite | `--tint` | #5B5B5B | #B1B1B1 | #3B3B3B | #E8E8E8 |
| | `--on-tint` | #FFFFFF | #161616 | #FFFFFF | #0D0D0D |
| | `--ink` | #1F1F1F | #EEEEEE | #121212 | #F8F8F8 |
| | `--neutral` | #808080 | #868686 | #696969 | #9E9E9E |

| Palette | `--cv-deep` | `--cv-mid` | `--cv-pale` |
| --- | --- | --- | --- |
| Slate | #173044 | #537693 | #C8DAEA |
| Sage | #163430 | #537A75 | #C8DDD9 |
| Stone | #362B21 | #7E6E60 | #DFD6CD |
| Graphite | #2E2E2E | #717171 | #D7D7D7 |

- **One tint per mode.** The tint passes 4.5:1 (IC 7:1) as text on every surface and fill of its mode, so it serves as text and as a fill. Do not darken it with `color-mix` and do not add a second text tint.
- **On-tint.** A fill in the dark tint needs dark ink, because white on it is about 2.1:1. Every prominent control sets `--on-tint` explicitly.
- **Covers.** A cover uses the same values in both appearances. Cover text is white and sits only on `--cv-deep` (7:1 or more). `--cv-mid` and `--cv-pale` are artwork only.
- **Track.** `--track` is `--ink` at 8 % alpha in light and 14 % in dark (the same in IC).
- **Ink lead.** The Ink lead is a dark sheet in the light appearance. Inside it the generated `ink-lead` rules set `--tint`, `--on-tint`, the status tokens, the category tokens, and `--on-identity` to their dark-appearance values (IC dark under IC). The lead uses `--tint` directly. The toolbar Add over the Ink lead takes the same dark values through the ink-lead templates (owner decision 2026-10-14).
- **One name per role.** There is no second text tint, no separate lead tint, no cover ink token, and no `--deep` alias (use `--cv-deep`). Never darken the tint with `color-mix`. The middle and pale cover colors never carry text.

Status (text-safe on every surface of the mode, including the Ink lead and #2C2C2E; 7:1 in IC):

| Token | Light | Dark | IC light | IC dark |
| --- | --- | --- | --- | --- |
| `--pos` | #057836 | #64CF80 | #035D28 | #7CE695 |
| `--warn` | #8E5300 | #F59E3B | #6F4000 | #FFBB77 |
| `--neg` | #B71824 | #FE9088 | #940015 | #FEB5AE |

Information is neutral (DESIGN.md §9). Status text never sits on `--fill` or `--fill2`. On a status chip, only the glyph carries the status color (3:1 or more) and the text stays in label color. Positive marks income only; a reached goal is neutral. Each status keeps its symbol and word, because positive and negative are close under deuteranopia. A warning never shows without its symbol, because the Stone tint is near the warning hue.

Category identity (light / dark / IC light / IC dark). `--on-identity` is the glyph ink on a category disc: #FFFFFF in light, #1C1C1E in dark, #FFFFFF in IC light, #000000 in IC dark. Use it instead of a literal `#FFF` or `#1C1C1E` on identity glyphs.

| Category | Token | Light | Dark | IC light | IC dark |
| --- | --- | --- | --- | --- | --- |
| Housing | `--c-housing` | #86323E | #D57981 | #73202E | #F19299 |
| Eating out | `--c-eating` | #8E7002 | #F0C543 | #735A00 | #FED252 |
| Fees | `--c-fees` | #5E7F57 | #B3D6AB | #486741 | #C0E3B8 |
| Groceries | `--c-groceries` | #07858A | #72DEE4 | #076B6F | #80ECF1 |
| Transport | `--c-transport` | #076E8B | #68BEDF | #015871 | #7CD1F3 |
| Travel | `--c-travel` | #0E519A | #5B9AEA | #004182 | #7AB4FE |
| Subscriptions | `--c-subs` | #60437E | #A788CA | #4F326C | #C0A1E4 |
| Health | `--c-health` | #733B68 | #BF80B1 | #612B57 | #D999CA |
| Uncategorized | `--c-uncat` | #6C6C70 | #A1A1A6 | #48484A | #BCBCC0 |

Each category color has 3:1 or more against every surface of its mode, its own tile, and the track of every palette; an IC value is never lower than its normal value. The gate also checks the separation from the status colors and the chromatic tints, the hue spacing, and the color-blindness distance (minimum 0.035; the set reaches 0.038).

Accepted neighbors (owner decision of 2026-10-13): Housing is about 10 degrees from negative, Fees about 10 degrees from positive, and Transport and Travel are 20 and 10 degrees from the Slate tint. These pairs stay readable because a status color always comes with its symbol and word, a control always has a non-color cue, and a category always shows its icon and name. Category text never uses the category color.

The icon tile mixes the identity color with the actual surface: 14 % in light, 22 % in dark. Text never uses the category color on its own tile. A category always shows its name and Lucide icon. A planned occurrence draws the icon in a solid 1.5-pt ring of the category color with no tile fill.

Chart tokens: `--ink` and `--neutral` are palette-tinted (chroma 0.012 or less); track = `--track`; income = positive; the current-period line is the palette tint at 2.5 pt with an end dot, and earlier periods are `--neutral` at 2 pt (D9). Hero currency: the caption color for financial text, Medium, about 0.6 of the digit size, on the digit baseline.

### Floors and the gate

The floors are stored once, in the `floors` table of the token source. `tools/color_tokens.py` and `token-matrix.py` both read them.

| Pair | Floor | IC floor |
| --- | --- | --- |
| Text: `--label`, `--label2`, `--cap`, `--lead-ink*`, and `--tint` on each surface of the mode and on `--fill` and `--fill2` over it; status on each surface; `--on-tint` on `--tint`; white on `--cv-deep` | 4.5:1 | 7:1 |
| System-drawn bold label (white) on the light tint | 3:1 (large text) | 3:1 |
| Graphics: `--ink`, `--neutral`, `--c-*` on each surface; `--c-*` on its tile and on `--track`; `--on-identity` on each `--c-*`; a status glyph on `--fill` and `--fill2` | 3:1 | 3:1, and not lower than the normal value |

Exempt: `--label3`, and the track against its surface (advisory only). Surfaces checked: light #FFFFFF and #F2F2F7; dark #000000, #1C1C1E, and #2C2C2E; Ink lead #131315.

Check a page with `python3 .agents/skills/ios-html-mockup/scripts/token-matrix.py <page.html> --gate`. It reads the `.app`, `.spec`, and `.stage` tokens, the `.dark`, Ink lead, `[data-pal]`, and `.ic` contexts, and the rules inside `@media (prefers-contrast: more)`, and it also reads the floors from the token source. With `--gate`, a finding on a floor, a separation, or the color-blindness distance exits 1; unused tokens and equal literals stay warnings. Without `--gate` it exits 0 for supported input; exit 2 means bad input. Run `python3 tools/color_tokens.py --check` to find drift between the source and every registered page.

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
  (`--label2`). Income amounts stay in label color here.
- Chip: capsule, padding .2em .55em, fill = identity color mixed with the card (14 % / 22 %),
  or fill 3 for a neutral entity; Lucide glyph in the identity color (label color if neutral);
  text in label color. No-break inside the chip and up to the punctuation after it.
- Fit rule: after each render, a chip whose unit (chip and punctuation) is wider than the
  sentence box loses the capsule (glyph form); the name and the space before the amount can
  then break, the amount cannot. The native prototype of 2026-10-06 tested this rule at AX3 and AX5.
- Hidden mode: a separate sentence (subject + amounts hidden), with no chip.

## Neutral first and shape

Content color marks a category, income, an error, or a warning. The palette tint marks
the prominent action (its glass background, not its symbol), links, selection, toggles, focus,
in-content icon buttons, the space monogram disc, the current period of a trend line, and context
covers. Toolbars and tab bars stay monochrome on system glass. A muted tint is a weak color cue,
so interactive text keeps a chevron, an underline for an inline link, or a button shape, and the
current period keeps a heavier stroke and an end dot (D9). A standalone text action (no chevron,
no underline, no fill of its own) uses the `.act-shape` capsule: `--fill` background and `--tint`
label (owner decision 2026-10-14); toolbar and navigation-bar glass buttons, menu items, chevron
rows, dialog buttons, and buttons with their own fill keep their form. Lead circles,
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
