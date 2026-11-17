# Overview visual foundation ("Lumen")

Status: the owner of the UI layer selected this brief on 2026-11-16 for the
Overview root, and replaced its first edition with the second edition
("Halo") on the same day. The rest of the app adopts it later, one screen at a time.
This brief replaces the "no gradients" rule of DESIGN.md section 10 for the
surfaces that it names. The gradient is not decoration: it encodes the state
of the month. Other DESIGN.md rules stay in force.

## Concept

Second edition ("Halo"), owner decision 2026-11-16. The first edition was
paper with one light above it. This edition is a deep, quiet page where the
data is the light:

- The **aurora** is a slow field of color behind the hero. Its color tells the
  state of the month before the person reads a number.
- The **arc** is the one bright object on the screen. The whole arc is the
  income of the period, the lit part is the spending, and a tick marks today.
  A lit part that ends before the tick shows spending behind the calendar.
- The hero sits on the open page, with no plate and no card. Cards start
  below it.

| Mood | When | Aurora |
| --- | --- | --- |
| `surplus` | income is equal to or more than spending | mint, azure, violet |
| `deficit` | spending is more than income | amber, coral, magenta |
| `neutral` | no records, a future month, hidden amounts, an error, loading | the palette tint, lower |

The aurora is clear at its bottom edge and reaches its full strength 620 pt
above it, on a steep curve. It is strong behind the title and weak behind the
hero text, so the caption keeps 4.5:1 and the first card starts on the plain
page. Figures stay ink in light mode and white in dark mode. Only
marks and deltas take color.

## Palette

The values are in `color-tokens.json`, section `lumen`.

- Page: light `#F1F2F6`, dark `#07090D`.
- Card: light `#FFFFFF`, dark `#12151B`. A cell inside a card (`raised`):
  light `#F3F4F8`, dark `#1A1E26`.
- Card edge: a hairline that is lit from the top (dark 20 % to 5 %, light
  10 % to 5 % of the label color). A card on a near-black page needs its
  edge; the fill contrast alone is too low. Increase Contrast uses a plain
  1.5 pt hairline at 30 %.
- Ink: the system label colors. Secondary text uses `ShellSecondaryLabel`,
  which keeps 4.5:1.
- Signals: income `OverviewPositive`; spending stays ink (no red for each
  expense); warning `OverviewWarning`; an overspend only uses
  `OverviewNegative`.
- Aurora stops, dark: surplus `#19C3A6`, `#2F7BFF`, `#6B4BFF`; deficit
  `#FF9F1C`, `#FF5A3C`, `#C2337A`. The light values are the pastel forms.
- A tile can carry a wash of the color of its subject (`lumenCard(hue:)`):
  the top category, income green for Net worth, warning for Liabilities, the
  tint for the others. The wash adds no meaning that the title does not give.
  Increase Contrast removes it.
- Category colors keep the existing assets: one category, one color.

## Typography

- Hero: Geist Bold 60 pt with tabular digits, tracking -1.6. The whole part
  is full size and full ink. The minor units, the decimal separator, and the
  currency symbol are at 0.58 of the size in secondary ink.
- Card figure: Geist Semibold 28 pt, tabular digits, the same split.
- Labels: SF Pro, `headline` for card titles; `caption` for the scope
  (period, as-of date).
- All digits are monospaced. A changed value rolls (`numericText`).

## Depth and material

- Content cards are opaque slabs. Liquid Glass stays on controls: the
  toolbar, the month stepper, and the floating actions.
- Dark mode: no shadow; the tonal step and the lit edge give the depth.
  Light mode: the edge and a soft two-layer shadow (1 pt / 4 %, 20 pt / 7 %).
- Reduce Transparency and Increase Contrast lower the aurora to 40 %.
- Radius: card 30, inner element 14, chip capsule. Spacing grid 4; page
  margin 20; card padding 18; gap between cards 12.

## Motion

- Tokens stay in `Motion.swift`: `Motion.lumen` is the 0.9 s crossfade of
  the aurora colors.
- A month change (`LumenHeroMotion`): the aurora crossfades, the figure rolls
  under a short blur, the arc goes dark and its light sweeps to the new
  share, one selection haptic.
- The hero falls back as it leaves the top of the screen: to 0.94 scale,
  45 % opacity, and a 6 pt blur. Reduce Motion: opacity only. An
  accessibility text size: no change, because the hero is taller than the
  screen.
- Cards enter the viewport with a scroll transition: from 0.94 scale, an
  18 pt offset, and 30 % opacity at the bottom edge to rest when 15 % of the
  card shows. Reduce Motion and accessibility text sizes: opacity only.
- Press: every card that opens a detail scales to 0.97 with no overshoot.
- The aurora is the one loop. It drifts at 30 frames each second only while
  the hero is on screen, the scene is active, Reduce Motion is off, and Low
  Power Mode is off. In each other condition the GPU draws no new frame.

## Shaders

| Shader | Purpose | Fallback |
| --- | --- | --- |
| `lumenAurora` | the field of mood colors behind the hero; sine fields only, no loop and no texture read | the same field at a fixed time (Reduce Motion); the last frame when paused |
| `lumenArcGlow` | a bright core at the head of the lit part of the arc, so it reads as a light and the rest as its track | none needed; the stroke keeps its gradient |
| `lumenShimmer` | a loading pulse on the hero placeholders | a static fill (Reduce Motion); paused in an inactive scene and in Low Power Mode |

Core Motion runs under the same conditions as the aurora; a power state
change stops or starts it at once. VoiceOver reads the spoken amount form
(the full currency name, "About" for an estimate), not the shown text.

## Widgets

1. **Hero (Cash flow lead).** The aurora fills the top of the page behind the
   title. On the open page: the caption (Difference · period), the difference
   figure, the summary sentence, then the arc with the names of its two parts
   and today's day under it. A press and hold on the arc shows the exact
   amounts. Tap opens the cash flow detail; the context menu keeps its
   actions.
2. **Daily chart.** Capsule columns in ink, lit from the top; the selected
   day in the tint; category parts in category colors; future days as ghost
   stubs. Drag to scrub with the lens and the selection haptic.
3. **Tiles (Week, Top spending, Net worth, Liabilities, Assets, Goals).**
   Bento slabs: a round badge and the wash in the color of the subject, the
   title, the scope, the figure, the micro chart, the caption. Press scale.
4. **Accounts.** One slab; each account row has a monogram badge; the
   balance aligns to the trailing edge with tabular digits.
5. **Upcoming.** One slab; the 14-day runway, then the next rows.
6. **Categories, Insight, Trips, optional blocks.** The same slab and
   section header, so that a new block needs no new style.

## Components (`Sources/VeyrandiUI/DesignSystem`)

`Lumen` (tokens), `LumenMood`, `LumenBackdrop` (aurora), `lumenCard(hue:)`,
`LumenPressStyle`, `LumenMoneyText`, `LumenHeroArc`, `LumenArcShape`,
`LumenTilt`, `LumenCardHeader`, `LumenBadge`, `LumenPlaceholder`. A new
screen uses these and adds no local color, radius, or shadow.
