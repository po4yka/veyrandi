# Overview visual foundation ("Lumen")

Status: the owner of the UI layer selected this brief on 2026-11-16 for the
Overview root. The rest of the app adopts it later, one screen at a time.
This brief replaces the "no gradients" rule of DESIGN.md section 10 for the
surfaces that it names. The gradient is not decoration: it encodes the state
of the month. Other DESIGN.md rules stay in force.

## Concept

The page is calm paper and ink. One light lives above the page: the Lumen.
Its color tells the state of the month before the person reads a number:

| Mood | When | Light |
| --- | --- | --- |
| `surplus` | income is equal to or more than spending | cool teal and blue |
| `deficit` | spending is more than income | warm amber and coral |
| `neutral` | no records, a future month, hidden amounts, an error, loading | the palette tint, low saturation |

The light fades to the page color before the first card starts. Figures never
sit on a moving or saturated background: the hero figure sits on a frosted
plate with a measured contrast of at least 7:1.

## Palette

- Page: light `#F4F4F1`, dark `#0B0C0F`.
- Card: light `#FFFFFF`, dark `#17181C`; a hairline stroke (light 8 %,
  dark 10 % of the label color). Increase Contrast doubles the stroke and
  removes the tint from secondary text.
- Ink: the system label colors. Secondary text uses `ShellSecondaryLabel`,
  which keeps 4.5:1.
- Signals: income `#1E9D50` / dark `#4ADE80`; spending stays ink (no red for
  each expense); warning `#B37A00` / dark `#F5B83D`; an overspend only uses
  `OverviewNegative`.
- Lumen stops: surplus `#2BB3A3`, `#3E7BFA`, `#7FD4C1`; deficit `#F59E0B`,
  `#F2683C`, `#F7C873`; neutral: the palette tint at 35 % saturation.
- Category colors keep the existing assets: one category, one color.

## Typography

- Hero: Geist Bold with tabular digits (`VeyrandiTypography.heroLead`).
  The whole part is full size and full ink. The minor units, the decimal
  separator, and the currency symbol are at 0.58 of the size in secondary ink.
- Card figure: Geist Semibold, title size, tabular digits, the same split.
- Labels: SF Pro, `subheadline` semibold for card titles; `caption` for the
  scope (period, as-of date).
- All digits are monospaced. A changed value rolls (`numericText`).

## Depth and material

- Content cards are opaque. Liquid Glass stays on controls: the toolbar,
  the month stepper, and the floating actions.
- Light mode: a 1 pt hairline and a soft two-layer shadow (2 pt / 4 %,
  16 pt / 6 %). Dark mode: no shadow; tonal steps and the hairline.
- Reduce Transparency and Increase Contrast: the hero plate becomes the opaque card color.
- Radius: card 26, inner element 14, chip capsule. Spacing grid 4; page
  margin 20; card padding 18; gap between cards 14.

## Motion

- Tokens stay in `Motion.swift`. New tokens: `Motion.press` (a 0.12 s scale
  to 0.97), `Motion.lumen` (a 0.9 s settle for the light color).
- A month change: the figures roll, the chart columns rise
  (existing), the Lumen moves to the new mood, one selection haptic.
- Cards enter the viewport with a scroll transition: from 0.96 scale and
  35 % opacity at the bottom edge to rest when 15 % of the card shows.
  Reduce Motion and accessibility text sizes: opacity only. The lead hero
  does not fade.
- Press: every card that opens a detail scales to 0.97 with no overshoot.
- No loop runs while the page is at rest. The tilt light (below) moves only
  when the device moves.

## Shaders

| Shader | Purpose | Fallback |
| --- | --- | --- |
| `lumenGrain` | dither on the Lumen so that the 8-bit gradient shows no bands | none needed; it only adds noise of 1/255 |
| `lumenSheen` | a specular edge on the hero plate that follows device tilt; it tells that the plate is a touchable object | a static top highlight |
| `lumenShimmer` | a loading pulse on the hero placeholders; it replaces the static placeholder rule of DESIGN.md section 4 on the Overview hero | a static fill (Reduce Motion); paused in an inactive scene and in Low Power Mode |

Core Motion runs only while the hero is on screen, the scene is active,
Reduce Motion is off, and Low Power Mode is off; a power state change
stops or starts it at once. Without tilt, the light and the sheen make no
new frames. VoiceOver reads the spoken amount form (the full currency name,
"About" for an estimate), not the shown text.

## Widgets

1. **Hero (Cash flow lead).** The Lumen fills the top of the page behind the
   title. The frosted plate holds: the caption (Difference · period), the
   difference figure, the summary sentence, then an income/spent split bar
   with the two amounts under it. The split bar shows the ratio at a glance.
   Tap opens the cash flow detail; the context menu keeps its actions.
2. **Daily chart.** Capsule columns in ink; the selected day in the tint;
   category parts in category colors; future days as ghost stubs. Drag to
   scrub with the lens and the selection haptic (existing).
3. **Tiles (Week, Top spending, Net worth, Liabilities, Assets, Goals).**
   Bento cards: a tinted symbol badge and the title, the scope, the figure,
   the micro chart, the caption. Press scale.
4. **Accounts.** One card; each account row has a monogram badge; the
   balance aligns to the trailing edge with tabular digits.
5. **Upcoming.** One card; the 14-day runway, then the next rows.
6. **Categories, Insight, Trips, optional blocks.** The same card surface and
   section header, so that a new block needs no new style.

## Components (`Sources/VeyrandiUI/DesignSystem`)

`Lumen` (tokens), `LumenMood`, `LumenBackdrop`, `LumenCard` modifier,
`LumenPressStyle`, `LumenMoneyText`, `LumenSplitBar`, `LumenTilt`,
`LumenSectionHeader`. A new screen uses these and adds no local color,
radius, or shadow.
