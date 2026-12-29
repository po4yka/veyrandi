# 9. Visual system

This file holds section 9 of the [Veyrandi design](../../../DESIGN.md) router.

### Palette and appearance

**Owner decision (2026-10-13):** this subsection replaces the palette, tint, and
contrast rules of 2026-10-06 and 2026-10-08. The owner accepted the values below on
2026-10-13. The [token source](../color-tokens.json) stores them, and
`tools/color_tokens.py` writes every copy from it. This subsection and the token
source state the same values; `tools/tests/test_design_md_colors.py` compares them.
To change a value, change the token source and this subsection together.

Use system semantic backgrounds, foregrounds, separators, and native control
states. System appearance is the default; Settings permits Light or Dark. Each
custom color has four values: light, dark, Increase Contrast light (IC light), and
Increase Contrast dark (IC dark). No surface changes with the palette. A screen
that shows the light takes its page, card, and veil colors from the
[Lumen foundation](../overview-visual-foundation.md#palette), not from the system
backgrounds (Surfaces, glass, and light, below).

**Color layers.** Four layers supply every color:

| Layer | Tokens | Source | Changes with palette |
| --- | --- | --- | --- |
| System | `--bg`, `--label`, `--label2`, `--label3`, `--cap`, `--sep`, `--fill`, `--fill2`, `--seg-thumb` and `--seg-on` (the selected segment), the retired lead surfaces | Apple semantic colors; `--label2` and `--cap` have tuned alphas | No |
| Palette | `--tint`, `--on-tint`, `--mark`, `--solid`, `--ink`, `--neutral`, `--track`, `--cv-deep`, `--cv-mid`, `--cv-pale` | The palette and cover tables | Yes |
| Status | `--pos`, `--warn`, `--neg` | The status table | No |
| Identity | `--c-housing` to `--c-health`, `--c-uncat`, `--on-identity`, `--tile-mix` | The category table | No |

The `--name` form of a token is the name in this document. The token source uses
camel-case keys, such as `onTint` and `label2Alpha`, and the native color sets have their own names,
such as `ShellTintInk`. System glass has no token: the app gives it no color. The
`lumen` section of the token source holds a fifth group, the page, card, and
aurora colors; the [Lumen foundation](../overview-visual-foundation.md#palette)
owns it.

Status and identity colors are the same in every palette, so their meaning stays
stable. The roles are:

| Role | Token | Use |
| --- | --- | --- |
| Label | `--label` | Primary text, financial values, and data spans |
| Secondary label | `--label2` | Connective words, captions, secondary row lines, and placeholders |
| Caption | `--cap` | The currency symbol of a hero figure and other small financial text |
| Tertiary label | `--label3` | Disabled controls and decorative text only |
| Tint | `--tint` | Interactive controls (list below) |
| On-tint | `--on-tint` | Text and symbols on a tint fill |
| Mark | `--mark` | The one lit part of a thread mark or a chart: the current period, the spent share, the selected day. The fill of a bar that shows one share of a whole and has no category: a total budget, a goal, a share of assets. On a cover this bar keeps the label ink |
| Solid | `--solid` | A fill below the white that the system draws: the track of a switch, a swipe action, the Add control, and a prominent button of the Mac app |
| Ink | `--ink` | Chart marks without a category that are not the lit part, and progress rings |
| Neutral | `--neutral` | Earlier periods of a trend line and other quiet chart marks |
| Track | `--track` | The empty track of a bar, a ring, or a strip |
| Cover | `--cv-deep`, `--cv-mid`, `--cv-pale` | Context covers and artwork |
| Status | `--pos`, `--warn`, `--neg` | Income, warnings, errors, and Over |
| Identity | `--c-*` | Category bars, rings, discs, strip segments, and widget glyphs |
| On-identity | `--on-identity` | The glyph on a category disc |

**System label colors.** `--label` is black in light appearance and white in dark
appearance. `--label2`, `--cap`, and `--label3` use the Apple base label color
(`#3C3C43` in light, `#EBEBF5` in dark) at the alphas below. The `--label2` and
`--cap` alphas are the smallest values that meet the text floor. The floor applies
on every surface of the mode and on `--fill` and `--fill2` over that surface. On the
Ink lead,
`--lead-ink2` and `--lead-cap` use the dark column. The track is `--ink` at the
track alpha. A category tile mixes the category color into the actual surface at
the tile mix.

| Alpha | Light | Dark | IC light | IC dark |
| --- | --- | --- | --- | --- |
| `--label2` | 0.77 | 0.65 | 0.98 | 0.98 |
| `--cap` | 0.89 | 0.77 | 1.00 | 1.00 |
| `--label3` | 0.30 | 0.30 | 0.30 | 0.30 |
| `--track` (of `--ink`) | 0.08 | 0.14 | 0.08 | 0.14 |
| `--tile-mix` | 0.14 | 0.22 | 0.14 | 0.22 |

`--label3` is only for disabled controls and decorative text, which the text floor
does not cover. A placeholder uses `--label2`. `--sep`, `--fill`, and `--fill2`
keep the Apple values. The separator is `#3C3C43` at 0.29 in light and `#545458`
at 0.65 in dark. The fill is `#787880` at 0.16 and 0.32. The secondary fill is
`#767680` at 0.12 and 0.22.

**Palettes.** Settings offers four muted palettes from one recipe, with a preview
of each. Slate is the default. The owner's reference palettes of 2026-10-13 set
the direction: low chroma, off-black and off-white, and even tonal scales.
Character comes from material and light, not from hue.
**Owner decision (2026-12-25), ink and clay:** new values for Slate, the
categories, and the light. Slate has the
label ink for controls and one ink blue for data. The category set has two
families of pigments: warm clay, ochre, and rose, and cold ink blue and teal.
Sage is a grey-green, Stone a warm grey, and Graphite a monochrome grey
with no hue. **Owner decision (2026-10-14):** the palette names are product
names and stay in English in every interface language. A palette changes only the
palette layer: the tint, the mark, the solid, a slight hue in
the ink and the neutral, the track, and the cover colors. Earlier palette names
have no alias; an unknown palette id selects Slate.

| Palette | Role | Light | Dark | IC light | IC dark |
| --- | --- | --- | --- | --- | --- |
| Slate (default) | `--tint` | `#1C1C1E` | `#F2F2F7` | `#000000` | `#FFFFFF` |
|  | `--on-tint` | `#FFFFFF` | `#0B0B0D` | `#FFFFFF` | `#000000` |
|  | `--mark` | `#1D4A8F` | `#A9C6EE` | `#12336A` | `#DBE9FF` |
|  | `--solid` | `#1D4A8F` | `#4673CC` | `#12336A` | `#4673CC` |
|  | `--ink` | `#1C1C1E` | `#F2F2F7` | `#0D0D0F` | `#FFFFFF` |
|  | `--neutral` | `#7B7B80` | `#85858A` | `#68686D` | `#9D9DA3` |
| Sage | `--tint` | `#3C635E` | `#92BBB5` | `#20433E` | `#CFEEEA` |
|  | `--on-tint` | `#FFFFFF` | `#041A18` | `#FFFFFF` | `#00110F` |
|  | `--mark` | `#3C635E` | `#92BBB5` | `#20433E` | `#CFEEEA` |
|  | `--solid` | `#3C635E` | `#4E7D76` | `#20433E` | `#4E7D76` |
|  | `--ink` | `#192120` | `#E7F1EF` | `#0C1312` | `#F1FBF9` |
|  | `--neutral` | `#767E7D` | `#7F8887` | `#626B6A` | `#97A19F` |
| Stone | `--tint` | `#675849` | `#BFAE9E` | `#46392D` | `#F3E6DB` |
|  | `--on-tint` | `#FFFFFF` | `#1F1307` | `#FFFFFF` | `#160A02` |
|  | `--mark` | `#675849` | `#BFAE9E` | `#46392D` | `#F3E6DB` |
|  | `--solid` | `#675849` | `#88715F` | `#46392D` | `#88715F` |
|  | `--ink` | `#221F1C` | `#F2EDE9` | `#14110E` | `#FCF7F3` |
|  | `--neutral` | `#7F7B78` | `#898581` | `#6C6864` | `#A29D9A` |
| Graphite | `--tint` | `#4D4D4D` | `#B1B1B1` | `#3B3B3B` | `#E8E8E8` |
|  | `--on-tint` | `#FFFFFF` | `#161616` | `#FFFFFF` | `#0D0D0D` |
|  | `--mark` | `#4D4D4D` | `#B1B1B1` | `#3B3B3B` | `#E8E8E8` |
|  | `--solid` | `#4D4D4D` | `#757575` | `#3B3B3B` | `#757575` |
|  | `--ink` | `#1F1F1F` | `#EEEEEE` | `#121212` | `#F8F8F8` |
|  | `--neutral` | `#7C7C7C` | `#868686` | `#696969` | `#9E9E9E` |

Each palette has one tint per mode, and the tint keeps one hue in both appearances.
The tint meets 4.5:1 as text on every surface and fill of its mode, and 7:1 in IC.
The same token therefore serves as text and as fill. There is no separate text
tint and no darkened tint.

**Mark and solid.** The mark is separate from the tint because the Slate tint is
the label ink: a lit part in the tint would look the same as the ink around it. The
mark meets the text floor on each surface and fill of its mode. In Sage, Stone, and
Graphite the mark is equal to the tint. The system draws a white knob on a switch
and a white symbol on a swipe action, and an app cannot change that white. The dark
appearance tint is light, so these fills use the solid, on which white has 4.5:1 or
more. `lumenPage()` gives the solid to each switch of a page. The Mac app uses the
solid also for its prominent buttons, checkboxes, and today, because macOS draws
their white label or check mark. The Add control of the widgets uses the solid too.
The system also draws a white label on the selected row of the iPad sidebar. In dark
appearance the sidebar has the solid as its tint. Slate takes the solid of Graphite
there, because the system colors each sidebar icon with the tint, and bars stay
monochrome.
A swipe action that deletes also takes the tint of its page, not red. Each one sets
`ShellTint.destructive`, the system red, on which white has 3:1 or more; the error
color of the dark appearance is too light for a white symbol.

The native tab bar draws a light tint lighter than its token value (Graphite
`#4D4D4D` shows as about `#626264` on the selection lens, iOS 27.0). Measure a new
light tint on the selected tab label in the Simulator; it needs 4.5:1 on the lens.

**On-tint rule.** A fill in the tint uses `--on-tint` for its text and symbols.
On-tint is white in light appearance, at 6.6:1 or more on the tint. In dark
appearance it is a dark ink, because white on the dark-appearance tint has almost no
contrast: 1.1:1 in the default Slate palette. Every prominent control sets its on-tint color explicitly; the native color
is `ShellTintInk`. Where a system-drawn control draws white on the tint in dark
appearance or in IC, set the on-tint color explicitly.

**Covers.** A cover is a solid artwork block, like a photo, so it uses the same
values in both appearances and in IC. Text on a cover is white and sits only on the
deep color, at 7:1 or more. The mid and pale colors are artwork only and carry no
text. Financial text sits on a surface with reliable contrast, not on artwork.

| Palette | Deep (`--cv-deep`) | Mid (`--cv-mid`) | Pale (`--cv-pale`) |
| --- | --- | --- | --- |
| Slate | `#1D2C4E` | `#5F7AA3` | `#E3D8C8` |
| Sage | `#163430` | `#537A75` | `#C8DDD9` |
| Stone | `#362B21` | `#7E6E60` | `#DFD6CD` |
| Graphite | `#2E2E2E` | `#717171` | `#D7D7D7` |

**Ink lead.** Retired with the lead sheet (2026-11-22, Surfaces, glass, and light,
below): no screen uses it. The values stay because the token source and the gate
still hold them. The Ink lead was a proposal for a dark sheet (`#131315`) in light
appearance. Inside it, `--tint`, `--on-tint`, the status tokens, the
category tokens, and `--on-identity` use their dark values, and their IC dark
values under Increase Contrast. The token tool writes these overrides. The lead
uses `--tint`; it has no separate lead tint. The lead surface does not change with
the palette. **Owner decision (2026-10-14):** when the Ink lead is on, the toolbar
Add uses the dark-appearance tint and on-tint ink too. It sits over the dark sheet.

**Status colors.**

| Status | Token | Light | Dark | IC light | IC dark |
| --- | --- | --- | --- | --- | --- |
| Positive, income | `--pos` | `#057032` | `#64CF80` | `#035D28` | `#7CE695` |
| Warning | `--warn` | `#8E5300` | `#F59E3B` | `#6F4000` | `#FFBB77` |
| Negative, error, Over | `--neg` | `#B71824` | `#FE938B` | `#940015` | `#FEB5AE` |

Each status value meets 4.5:1 as text on every surface of its mode, including the
Ink lead and `#2C2C2E`, and 7:1 in IC. Status text never sits on `--fill` or
`--fill2`, with one exception: the label of a destructive text action uses `--neg` on
`--fill`, at 4.5:1 or more. On a fill, such as a chip, only the status glyph uses the status color,
at 3:1 or more. Positive and negative are close under deuteranopia, so each status
keeps its symbol and word everywhere. An income mark keeps its dot, and an over mark
keeps the Over symbol. The Stone tint is near the warning hue, so a warning
never shows without its symbol. An information status and a reached goal are
neutral and keep their symbol and word.

**Category identity set.** This table is the category color set. A person chooses
a category color from this set only (owner decision of 2026-10-05); Veyrandi
offers no free color picker. Uncategorized uses Apple system greys.

| Category | Token | Light | Dark | IC light | IC dark |
| --- | --- | --- | --- | --- | --- |
| Housing | `--c-housing` | `#AD4E35` | `#DA7B59` | `#913D26` | `#ED9E7F` |
| Eating out | `--c-eating` | `#AD6628` | `#E3BA74` | `#9D6229` | `#FFE9BD` |
| Fees | `--c-fees` | `#64312B` | `#C5857D` | `#4E201C` | `#D0938C` |
| Groceries | `--c-groceries` | `#3167A9` | `#6CA5E7` | `#225693` | `#A0C8F7` |
| Transport | `--c-transport` | `#4D84A7` | `#A8D9F6` | `#386F92` | `#B8E7FA` |
| Travel | `--c-travel` | `#23366E` | `#6E92E5` | `#15265C` | `#92ADE8` |
| Subscriptions | `--c-subs` | `#B46980` | `#DE9EBD` | `#984E62` | `#FECFE2` |
| Health | `--c-health` | `#195C6A` | `#73BBCA` | `#1E5561` | `#75C9DA` |
| Uncategorized | `--c-uncat` | `#6C6C70` | `#A1A1A6` | `#48484A` | `#BCBCC0` |
| Glyph on a category disc | `--on-identity` | `#FFFFFF` | `#1C1C1E` | `#FFFFFF` | `#000000` |

A category has two color steps. The identity color serves its bar, ring, disc, and
strip segment. The tile color of a calendar day mixes the identity color into the
actual surface at the tile mix. A category icon in a row has the label color and no
tile ([section 2](02-native-foundation-and-identity.md#icon-roles)). Tracks stay neutral. Text never uses a category color;
category text uses the label color. When colors are near, the icon and the name
keep the categories apart.

**Design default:** the set has eight category colors, and people can add more
categories. A new category takes the first color in table order that no category of
the space uses. When all eight are in use, it takes the color that the fewest
categories use, first in table order on a tie. The person can change it to any color
of the set. Two categories can share a color, so no screen depends on a color alone.
The icon and the name always show with it, and the rows of a share strip name every
part.

Every category value meets 3:1 on every surface of its mode, on its own tile, and
on the track of every palette. `--on-identity` meets 3:1 on each category color.
In every mode, each category is at an OKLab distance of 0.07 or more from every
status color. It is 0.04 or more from every chromatic palette tint and mark. No
hue distance applies between two categories: two families of pigments have near
hues, and lightness keeps the members apart (owner decision 2026-12-25; the floor
`categoryHueGap` is 0). For every pair, Uncategorized included, the smallest OKLab
distance is 0.035 or more. The distance is taken over normal vision and simulated
protanopia, deuteranopia, and tritanopia (Machado 2009). The set reaches 0.037.

**Owner decision (2026-10-13), accepted neighbors:** a category may sit near a
status hue or a tint hue. No hue-distance rule applies between a category and a
status color or a tint; the distance and color-blindness gates above stay. This
replaces the hue reasoning of the Fees decision of 2026-10-12. The ink and clay
palette of 2026-12-25 has these neighbors:

| Category | Near | Hue gap |
| --- | --- | --- |
| Housing | Negative | 15° or less |
| Fees | Negative | 3° or less |
| Eating out | Warning | 15° or less |
| Groceries and Travel | The Slate mark | 9° or less |

These pairs stay readable for three reasons. A status always shows its symbol and
word. A control always has a non-color cue. A category always shows its icon and
name.
Retune a category color in the token source when the rendered screen makes it look
like a control or a selected element.

**Owner decision (2026-10-05, kept on 2026-10-13):** Veyrandi is neutral first.
Content color marks meaning only: category identity, income, errors, and warnings.
Other content uses the label, secondary label, fill, and separator colors and the
neutral chart ink. The ink is near the label color, with a slight palette hue. The
tint marks only these items:

- the one prominent action, such as Add, on its glass background and not on its symbol
- the selected tab item (owner decision of 2026-10-14, below)
- links
- selection, including the today marker of a calendar
- toggles, with the solid
- focus
- in-content icon buttons
- the space monogram disc
- the current period of a trend line, with the mark
- context covers and artwork, through the cover colors
- the wash of a Lumen tile whose subject has no color of its own, with the mark (owner decision
  2026-11-22, Lumen wins; the
  [Lumen foundation](../overview-visual-foundation.md#palette) owns the wash)
- the account monogram of a Lumen account row (owner decision 2026-11-22)
- the selected day of Over time on a screen that shows the light, with the mark (owner
  decision 2026-11-22; section 5)

The tint does not color other chart marks, row icons, decorative tiles, or emphasis
text.
**Owner decision (2026-10-14, tab tint):** the selected tab item uses the
tint. Unselected tab items and toolbar glyphs stay monochrome on system glass, and
the glass stays neutral. A palette change applies at once to the controls, the
selected tab item, the covers and artwork, and the current period of trend lines.

**Non-color cues.** A muted tint is a weak color cue, so every palette keeps these
cues. Interactive text keeps a chevron, an underline for an inline link, or a
button shape. **Owner decision (2026-10-14):** a standalone text action uses a
capsule button shape in every palette. A standalone text action is a text label with
an optional icon, and no chevron, no underline, and no fill of its own. The capsule
is the neutral `--fill` with the label in `--tint`. Under Increase Contrast the
system fill gets darker, so the capsule has no fill and a tint outline instead.
At the accessibility text sizes the shape is a rounded rectangle with a 20-point
radius, because the corners of a tall capsule cut a label of more lines.
A choice chip has the same capsule. While the chip is on, its fill is `--tint` and
its label is `--on-tint`. In a list, the separator below a row with a capsule
starts at the leading edge of the row content, as in the other rows, and not at the
text of the capsule.
Under Increase Contrast only the label color sits on a fill. Toolbar and
navigation-bar buttons, menu items, rows with a
chevron, buttons in system dialogs, and buttons that already have their own fill
keep their form. The current period of a trend line keeps a heavier stroke and an end
dot. The mark and the neutral differ in OKLCH lightness by 0.12 or more in
every mode. Graphite has no hue, so it depends fully on these cues. Each colored
element also has a text or symbol equivalent.

**Contrast floors and the gate.** The token source stores the floors.
`tools/color_tokens.py --gate` checks the stored values against the floors in
the token source, and a finding fails the check.

| Pair | Floor | IC floor |
| --- | --- | --- |
| Text: `--label`, `--label2`, `--cap`, the lead inks, `--tint`, and `--mark` on each surface and fill of the mode; status text on each surface; `--on-tint` on `--tint`; white on `--cv-deep` | 4.5:1 | 7:1 |
| Large text: only a system-drawn bold label that the app cannot recolor, white on the light-appearance tint | 3:1 | 3:1 |
| Graphics: `--ink`, `--neutral`, and `--c-*` on each surface; `--c-*` on its tile and on `--track`; `--on-identity` on each `--c-*`; a status glyph on `--fill` and `--fill2` | 3:1 | 3:1 |

The system white on `--solid` has 4.5:1 or more in each mode.
The pair white on the light-appearance tint has one floor per drawer. The floor is
4.5:1 where the app draws the label (`--on-tint` on `--tint`), and 3:1 only where
the system draws it. The app sets the on-tint color explicitly wherever it can. An
IC value never has
less contrast than its normal value. `--label3` and the
track against its surface are exempt. The gate checks these surfaces: `#FFFFFF`
and `#F2F2F7` in light appearance; `#000000`, `#1C1C1E`, and `#2C2C2E` in dark
appearance; and the Ink lead `#131315`. **Owner decision
(2026-11-22):** the Lumen page, the Lumen card, and the veil over the aurora are
in the gate too, for text at 4.5:1 and for graphic marks at 3:1. A mark that
fails gets a new color in the token source. With Increase Contrast, text keeps
7:1 everywhere, also on the open page; the aurora then weakens as much as that
needs, down to off, and a test checks it. `LumenAuroraContrastTests` is that
gate: it checks the secondary ink, the status text, and each tint at 4.5:1, the
chart ink, the neutral chart color, and each category color at 3:1, and the
text at 7:1 with Increase Contrast, on the page, the card, and the veil. It also
checks each category color on its tile and on the track. The system `.secondary`
style is below 4.5:1 in light appearance on each of these surfaces, so no text
on them uses it; `NativeSystemLabelContrastTests` measures the labeled values and
the placeholders that the system draws.

**Owner decision (2026-10-04):** Veyrandi's in-app surfaces use no gradients. They have no gradient
element, gradient zone, gradient block, gradient cover, or animated gradient, and
no chart, ring, or control uses a gradient fill. An expressive block gets its
character from the main figure and its chart. Since 2026-10-05, solid palette
colors appear only on context covers and artwork (neutral first, above). A striped
pattern with hard edges, such as the planned-value stripes, is not a gradient.
System materials such as Liquid Glass remain native. This decision replaces the
earlier animated-gradient decision. **Owner decision (2026-10-12):** an alpha mask
that fades system chrome is not a content gradient. It adds no color. Examples are
the scroll edge band and the bottom fade of a scrolling sheet. **Owner decision (2026-10-17):** a transient monochrome mask that adds no color and leaves with its animation is not a gradient or a texture. Examples are the grain of the frost reveal and the leading edge of the ink bleed (section 10). **Owner decision (2026-11-16, extended on 2026-11-22):** the light of the [Lumen foundation](../overview-visual-foundation.md) is the one gradient on a screen. The next subsection owns its use. **Owner decision (2026-11-22, Lumen wins):** on a screen that shows the light, the gradients that the [Lumen foundation](../overview-visual-foundation.md) defines are also current: the lit edge and the wash of a card, and the lit chart and tile marks of its Widgets section. The Lumen foundation is their one home. No other element has a gradient.

### Surfaces, glass, and light

**Owner decision (2026-11-22):** the whole app is light, translucent, and uncluttered:
a quiet light behind the page, translucent content surfaces, and more Liquid Glass.
This decision extends the [Lumen foundation](../overview-visual-foundation.md) from
the Overview root to each screen. **Owner decision (2026-11-22):** "light" in this
decision means the aurora, not the light appearance. Dark appearance is the aurora
in the night: a deep dark page with the aurora on it and the same three layers.
**Owner decision (2026-11-28):** the next stage of the three layers is light
optics: a quieter light, and a veil that refracts the light and responds to
tilt, touch, and scroll. The Overview root in a compact width has it, with the
responses to a tilt and to a touch (stage 3 of the [stage boundary](#stage-boundary)).
**Owner decision (2026-12-21, light in the hero only):** the light is in the
hero zone of the Overview root only, and content sits on opaque cards on a
neutral page. The owner compared the three grounds on the real screens
([decision log](../decision-log.md)). In light appearance the light behind
each screen read as a pastel gradient with no meaning, and each root had a wash
of another color. This decision replaces the light on each screen and the
translucent veil of 2026-11-22, and the optical veil of 2026-11-28. Where a
bullet or a stage below names the veil, read it as the card: the opaque card
color with the edge line. Where it names the light behind a screen other than
the Overview root, the neutral page replaces it. The Mac app has the neutral
page and the opaque card, with no light ([section 17](17-mac.md)).
A screen has these layers:

| Layer | What it is | Where |
| --- | --- | --- |
| Page | The neutral page color of the Lumen foundation, with no gradient | Behind each root, each pushed page, and the Settings cover |
| Light | The aurora of the Lumen foundation, in the mood of the month. It is at full strength behind the lead, fades to the page below the lead, and fades out while the lead scrolls away. It stays in place while its page scrolls | Behind the hero zone of the Overview root only |
| Card | An opaque content surface: the card color with the edge line. It shows no light and has no color wash. It is not Liquid Glass | Cards, grouped blocks, and list sections |
| Glass | System Liquid Glass: the system bars, the glass button styles, and `glassEffect` | Each element that floats above content, and each control that is not a row: bars, the sidebar, toolbar items, the period control, the space chip, filter chips, banners, and floating actions |

- **Glass is not a content surface.** A card, a row, a chart, and an amount use the
  veil or the open page. [Apple Materials guidance](https://developer.apple.com/design/human-interface-guidelines/materials)
  keeps glass in the layer above content. **Owner decision (2026-11-22):** an
  element that floats above a map or other content is glass also when it shows a
  value. Examples are the card and the pin labels of the Places report.
- **No glass on glass.** A glass element sits on the page or on a veil. Do not add
  one in a system bar or on another glass element. Related glass
  elements share one `GlassEffectContainer`.
- **One glass action in a sheet.** **Owner decision (2026-11-22):** a sheet can
  have one primary action with the system glass button style, docked at the
  bottom. A sheet has no other glass and no custom glass panel.
- **A floating element uses glass,** not a system material fill such as
  `.regularMaterial`.
- **Design default:** a sheet keeps the system sheet background, which is Liquid
  Glass at a partial height. Do not give a sheet an opaque custom background.
  In dark appearance, the Add sheet puts the page color at 70 percent over that
  glass (`lumenSheetGround()`), because the plain glass is a mid gray there and its text is
  below 4.5:1. The tint of a `UIGlassEffect` has no effect on a sheet.
- **Sheets and covers.** **Owner decision (2026-11-22):** a sheet shows no light. While a sheet is open above the Overview root, the light of the hero zone stays visible and its loop stops (owner decision 2026-11-23, section 10).
  Its form sections and list sections have the card surface, as on a
  root. The full-screen Settings cover counts as a page: it has the neutral page
  and the card surface.
- **Edge bars and the space name.** **Owner decision (2026-11-22):** an edge bar
  is its own glass element, inset from the edges, like the undo banners. In a
  sheet, an edge bar becomes the one glass action. The space name has no element
  of its own since 2026-11-23: the avatar shows the space (section 3).
- **Form of a custom glass element.** **Owner decision (2026-11-22):** an element
  with one line is a capsule. An element with more lines is a rounded rectangle
  with the Lumen row radius (`Lumen.rowRadius`). Its padding comes from the
  spacing scale of this section. Glass elements that are adjacent share one
  container. The card of the Places report has another radius today.
- **iPad.** A window has one neutral page behind its columns (2026-12-21). The
  navigation sidebar is system glass, and its rows have no card surface. The
  list column and the detail pane use the card surface. A popover stays a system popover. **Owner decision (2026-11-27):** the
  system glass that `NavigationSplitView` puts behind the list column stays. It
  lightens the one light behind that column and makes a soft edge at the column
  divider; do not replace the native split view to remove it.
- **Whole-screen states.** An empty state or an error of the whole screen sits on
  the open page ([section 13](13-state-and-recovery-design.md)).
- **Charts on the veil.** **Owner decision (2026-11-22):** a chart stays on the
  veil. A gap in a mark is transparent and shows the veil. The category tile mix
  and the contrast of the track are calculated from the opaque card color.
- **Fewer surfaces.** A block with one figure or one mark sits on the open page
  with no surface, also when it has the control of that figure, such as the lead
  of the Analytics root (owner decision 2026-11-22). The header that the app puts
  on a root, such as the example-data band, also sits on the open page. Related rows share one veil. A veil does not contain a second
  veil; the raised cell of the Lumen foundation is the only surface in a veil.
  **Owner decision (2026-11-22):** where iPad shows the list column of a root in
  the sidebar column of a split view, as Transactions does, a list has no section
  shape there, so each row has its own rounded veil. This is the veil of a list
  column (iPad, above). The rows of the navigation sidebar have no veil.
  **Design default:** a veil has no shadow, because a shadow shows through a
  translucent fill.
- **Contrast.** Text and marks on a card meet the floors above on the opaque
  card color, and text and marks on the open page of the Overview root meet them
  over each aurora color at its full limit, in light and dark appearance.
  `LumenAuroraContrastTests` checks each pair. The `veilAlpha` token of the
  token source is the opacity of the Mac veil only.
- **Accessibility settings.** With Increase Contrast, a card has the card color
  of that setting and a plain edge. System glass follows the system. The aurora
  of the hero zone follows the Lumen foundation, within the 7:1 rule of the gate
  above.
- **Color.** Neutral first stays in force. The card and the glass add no color:
  the glass stays neutral, and only the one prominent action has tinted
  glass. A tile has no wash of the color of its subject (2026-12-21; this
  replaces the exception of 2026-11-22).
- **One source.** Only `Sources/VeyrandiUI/DesignSystem` draws the light and the
  veil. A screen sets no opacity, material, blur, or gradient of its own for a
  surface. The
  [component list](../overview-visual-foundation.md#components-sourcesveyrandiuidesignsystem)
  of the Lumen foundation names the modifiers for a card, a list, the open page,
  and a floating element. The `native_surface_material` lint rule finds a material,
  a `glassEffect`, an opaque surface fill, or a glass button style outside the
  design system. The one docked action uses `lumenPrimaryAction()`.
- **Evidence.** A hosted snapshot draws no glass ([testing](../../testing.md)).
  Review a changed screen in the Simulator in light and dark appearance, and with
  Reduce Transparency and Increase Contrast.

#### Stage boundary

The owner decision of 2026-12-21 (above) is the current state: the neutral
page, the opaque card, and the light in the hero zone of the Overview root.
The stages below are the history of the three layers that it replaced. The
glass of each stage stays as built.

- **Stage 1, built (2026-11-22):** the five root screens show the light, the
  veil, and glass. The example-data band of a root sits on the open page. On the
  Places report, the card and the pin labels are glass. The undo banners are
  glass.
- **Stage 2, built (2026-11-24 to 2026-11-27):** in the owner order of
  2026-11-22, each pushed page and the Settings cover show the neutral light and
  the veil, and each sheet and form has veil sections and no light. A docked save
  strip is the one glass action of its sheet (`lumenPrimaryAction()`). An empty
  state or an error of the whole screen sits on the open page. The composer of
  Ask AI and the two banners of the sharing presentation are floating glass; the
  footer of the AI change preview is the one glass action of its sheet. On iPad, a split view
  has one light behind the list column and the detail pane. The rules above apply
  to these screens. The value of a labeled row in a veil list or form uses the
  secondary ink through the design system style of `lumenListRows()`; a button
  row and the value of a picker keep the tint. Each text field gives its
  placeholder the secondary ink through its label or its prompt (2026-11-27).
- **Not built:**
  - These docked actions keep the bordered style and are not glass: the space
    name sheet, the two budget cover forms, the two investment price forms, the
    found-subscription review, and the Ask by voice dock.
  - A bar next to the undo banner is not in one glass container with it.
  - The contrast of text next to the glass action in a docked strip, over
    scrolled content, is not measured.
  - The one light of an iPad window is checked on the 11-inch iPad only.
- **Stage 3, stopped at the hero zone (2026-12-21):** light optics. The curtain
  of the Overview root stays, in the hero zone only, with its responses to a
  tilt and to a touch. The optical veil for a card is removed, and steps 3 and
  6 of the order below are not planned. The text of the stage as it was: The light
  becomes a curtain with folds, and the veil reads the light through optics
  and responds to tilt, touch, and scroll. The
  [Lumen foundation](../overview-visual-foundation.md#light-optics) is the one
  home of the direction, and the
  [light optics research](../light-optics-research.md) holds the evidence. The
  Overview root in a compact width has the light and the optical veil
  (2026-11-29). Each rule of this section stays in force for a part
  that is not built. The veil stays a content surface that is not Liquid Glass.
  The order of the work:
  1. A SwiftUI prototype of the light and the optical veil on the Overview root,
     in two or three variants, on the owner's iPhone 17 Pro Max. The owner
     selects a variant. The prototype exists since 2026-11-28 as the Debug
     gallery `LumenOpticsGallery` ([launch arguments](../../testing.md#physical-device),
     [results](../light-optics-research.md#prototype-results)); the owner has
     not selected a variant.
  2. The one light function with its Swift copy, the new mood colors, and the
     contrast test.
  3. The optical veil for a card and a list section.
  4. The responses to tilt, touch, and scroll.
  5. A Metal layer, only if the measurement of step 1 to step 4 shows the need.
  6. The other custom elements and the heroes of the other roots, from the
     elements plan.
- The points that are still open are in
  [section 15](15-remaining-implementation-decisions.md).

Widgets keep the rules of [section 16](16-widgets.md).

### Hierarchy, shape, and artwork

History: the lead sheet of a root was Paper (`#F2F2F7` light, `#1C1C1E` dark,
owner decision 2026-10-08). The three layers replaced it on 2026-11-22
(Surfaces, glass, and light, above).

The restrained sticker is the decorative treatment of a trip cover. Use a small
solid tile, a keyline, and a tilt of 6 degrees. The shadow is 3 pt offset, 6 pt
blur, and 28% black in the UI (prototype values). Adapt the keyline to dark
surfaces. **Owner decision (2026-11-29):** the chip of a summary sentence is not a
sticker. It is a round bead with no tilt, keyline, or shadow
([section 4](04-modular-dashboard.md#summary-sentence-card), Chip). Since
2026-12-21 the chip has a neutral capsule with no trail of light.
Keep the one-chip sentence limit and current category/account/trip
meanings. This does not accept new chip kinds, multiple chips, or Ink surfaces.
Sticker presentation must not become chart ink, text decoration, or repeated
ornament. SF Symbols still own controls; Lucide still owns category/context glyphs.
Since 2026-10-13, the sticker keeps this treatment with the ink, cover, and category
values of the palette subsection above.

In-app illustrations
use solid flat shapes, readable silhouettes, and sparse color. Their source art
contains no sticker border, tilt, shadow, gradient, texture, or baked lighting.
[Threads and scenes](#threads-and-scenes) says when a screen can have one.

**Owner decision (2026-12-22):** a country scene uses local color. The land and the
walls keep the cover colors of the palette. Roofs, plants, a landmark accent, and a
moving vehicle have their own color; fog and birds keep a cover color. The colors are
flat and give no financial meaning. The scene is in the country card of the life-time
profile, where it stays while a country is selected (2026-12-23,
[section 10](10-motion-and-feedback.md), Country selection), and on the country page of the
[first setup](12-setup-spaces-and-privacy.md#first-setup) only. Section 12 owns the setup
at an accessibility text size.
**Design defaults (2026-12-23):** the scene takes the trailing side of its row, so the
country and the birth year have a caption above the value. Only this row has that
layout; the other rows keep the label at the leading edge and the value at the
trailing edge. In the card the scene is 220 x 132 pt, and 1.4 times that size in a
regular width. In the first setup it fits the width of the drawing area and at most 76%
of its height. A scene continues past the trailing side of its frame, so that side is
always at the trailing edge of the card or of the drawing area (2026-12-26).
**Owner decision (2026-12-26):** on an iPad in landscape the drawing of the first setup
stays at the trailing edge, beside the centered question.
In dark appearance the dark parts are lighter, and the ground line uses the middle
cover color, so that both stay visible on the card.
**Owner decision (2026-12-23):** each country with a life table has its own scene: one
landmark or landscape that people connect with the country, and one object that moves.
A scene has no flag, no text, no emblem, and no scene of war or poverty. A scene shows
no border and makes no statement about the status of a territory. Another entry of the
country list uses the neutral scene.

**Owner direction (2026-10-16):** the selected Norn companion, design 04,
has a narrow exception to the flat illustration rule. Keep the selected face,
hair, hood, braid with white thread, linen tunic, and dark overdress. Soft matte
volume is allowed inside this character and its props. Remove fine ornament,
engraving, and detailed fabric texture. Keep a transparent background with no
external glow or cast shadow. Use a dedicated compact composition at 64 points
and the regular composition at 96 points or larger; show the meaning in adjacent
text. This exception does not change UI surfaces, control icons, charts, or color
tokens, and does not authorize native app integration.

**Owner direction (2026-10-08):** app-icon exploration starts with application
identity and compares distinct concepts before refinement. Launcher artwork is
a separate scope from the flat in-app surface rules above: concept renders can
use purposeful material, depth, lighting, and texture. Production layers separate
intrinsic artwork detail from native Icon Composer effects and the system mask;
avoid applying the same lighting or shadow twice. Preserve monochrome-first
recognition and inspect the supported appearances. A concept palette is an
exploration, not a change to application color tokens. Linepop for illustrations
and Nimble for app icons are fallback directions when the identity brief does not
suggest a better profile. This does not authorize production artwork integration.

**Owner decision (2026-11-15):** the spacing scale is 4, 8, 12, 16, 20, 24, 28,
and 32 points. Use these layout values in Veyrandi's custom views:

| Element | Value |
| --- | --- |
| Gap between a label and its list or content | 12 pt |
| Gap between sections | 28 pt |
| List row padding | 12 pt vertical, 20 pt horizontal |
| Navigation icon | 24 pt |
| List row icon | 28 pt |
| Category icon in a list row | 20 pt in a column 24 pt wide |
| Button or call to action | 44 pt minimum height, 16 pt horizontal padding; the label has 4 pt horizontal padding and no gap between its text and its icon |

- Native controls keep their own metrics: toolbars, tab bars, `List`, `Form`, and
  system buttons. Do not override them to match this table.
- Icon sizes scale with Dynamic Type through `@ScaledMetric`. The 44 pt height is a
  minimum; text at large sizes makes a button taller (section 11).
- Start with these values. Add a new value only when a screen needs it, and record
  the reason.
- **Owner decision (2026-11-22, Lumen wins):** a Lumen card has its own padding,
  gap between cards, card radius, and inner radius. The
  [Lumen foundation](../overview-visual-foundation.md#depth-and-material) owns
  these values. They are exceptions to the scale and the section gap above, and
  to the concentric rule below.

**Design defaults:** Use continuous content corners. Let control shape reflect its
function. Precise corner radii are tuned in the actual adaptive layout.

**Owner decision (2026-10-05):** nested corners are concentric. The inner radius of
a nested custom shape is the outer radius minus the inset, with a minimum of 4
points. For example, an outer radius of 28 points at an inset of 7.5 points gives
20.5 points, and the next level gives 13 points. Veyrandi takes insets from its spacing
scale: a 26-point section at an 8-point inset gives 18 points. A capsule inside a
capsule stays a capsule. Use the native concentric shape where it exists. Native
controls keep their own radii.

The main figure and chart have the strongest hierarchy. Supporting values use
aligned labels and figures. Add whitespace around expressive content and compact
rows where comparison benefits from proximity. Permit wrapping and vertical growth.

Use original, context-relevant artwork. Category identity combines icon, name,
and color. Income/expense direction, due/paid status, warnings, and errors retain
text or symbol equivalents. Artwork and palette never determine access or the
calculation result.

#### Threads and scenes

**Owner decision (2026-12-23):** a custom drawing on a screen is a thread mark or a
scene, and its subject selects the kind. A thread mark shows money, time, a state, or a
process. A scene shows only a real place or a real thing. The two kinds have one line,
one set of colors, and one motion curve, and only an event starts their motion.

**Design defaults (2026-12-23):**

| Part | Thread mark | Scene |
| --- | --- | --- |
| Form | Lines with round caps; no picture of an object | Flat shapes, as the illustration rule above states; the ground is a thread |
| Line | 1.4 pt, scaled with the text; `LumenThreadPaint` owns the line, its lit weight, its Increase Contrast weight, and its dash | The same line for the ground and for each part that is a line |
| Color | `LumenThreadPaint`: the label ink and one lit part in the palette mark. A category or status color only where the mark shows that category or status | `NativeCountryInk`: the cover colors of the palette, and the `scene` colors of `color-tokens.json`, which the color gate keeps apart from the status colors; the colors give no financial meaning |
| Motion | [Section 10](10-motion-and-feedback.md) | [Section 10](10-motion-and-feedback.md) |

- A drawing adds no line width and no system color of its own.
- When the two kinds are possible, use a thread mark. An empty screen is not a reason
  for a scene.
- A metaphor is not a scene. A wait is time, so it is a thread mark and not a fruit
  that becomes ripe.
- A screen has one scene at most. A card has a scene or a thread mark, not the two.
- A chart keeps the widths of `NativeChartStyle`. A mark that the
  [Lumen foundation](../overview-visual-foundation.md) names keeps its values there. A
  category icon, a tab symbol, a trip cover, the sentence chip, and the Thinking Orb
  keep their own rules.

## Checks

[Rules and their checks](../../rules.md) maps the rules of this document to these checks:
[`screen-blur`](../../rules.md#source-rules), [`placeholder-ink`](../../rules.md#source-rules), [`color-picker`](../../rules.md#source-rules), [`continuous-corners`](../../rules.md#source-rules), [`norn-mark`](../../rules.md#source-rules).
