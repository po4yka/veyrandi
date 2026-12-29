# Overview visual foundation ("Lumen")

Status: the owner of the UI layer selected this brief on 2026-11-16 for the
Overview root, and replaced its first edition with the second edition
("Halo") on the same day. On 2026-11-22 the owner extended it to each screen;
[DESIGN.md section 9](spec/09-visual-system.md#surfaces-glass-and-light) owns the
three surface layers. The five root screens and the Places report show the
layers. Since stage 2, each pushed page, sheet, form, and edge bar and the
Settings cover show them too; the parts that are not built are in the
[stage boundary](spec/09-visual-system.md#stage-boundary).
This brief replaces the "no gradients" rule of DESIGN.md section 9 for the
surfaces that it names. The gradient is not decoration: it encodes the state
of the month. On 2026-11-28 the owner set the next direction,
[light optics](#light-optics); the Overview root in a compact width has it.

**Owner decision (2026-12-21, light in the hero only):** on iPhone and iPad
the light is in the hero zone of the Overview root only. Each other screen has
the neutral page, and a card is the opaque card color with no wash.
[DESIGN.md section 9](spec/09-visual-system.md#surfaces-glass-and-light) owns
the rule. Where a paragraph below names the light behind another screen, the
veil of a card or a list, or the optical veil, that part is not current. The
Mac app has the neutral page and the opaque card, with no light.

**Owner decision (2026-11-22, Lumen wins):** where this brief and DESIGN.md
sections 2, 9, and 10 conflict, the value here is the current rule on a screen
that shows the light. This covers the hero and card type, the card padding, gap,
and radii, the aurora loop, `lumenShimmer`, the card scroll entrance, the
durations that are not in the section 10 token table, the chart and tile
gradients, and the tile wash. This brief is the one home of these values; the
sections name them as exceptions and link here. Other DESIGN.md rules stay in
force. The owner answered the other conflicts on the same day
and the last four points on 2026-11-23 ([decision log](decision-log.md)).

## Concept

Second edition ("Halo"), owner decision 2026-11-16. The first edition was
paper with one light above it. This edition is a deep, quiet page where the
data is the light:

- The **aurora** is a set of slow, soft curtains of color behind the page. On the Overview
  root its color tells the state of the month before the person reads a
  number. It shows in the hero zone of the Overview root only; each other
  root and each pushed page is the neutral page (owner decision 2026-12-21).
  While the life-time unit is selected, the hero zone shows the `life` mood
  (owner decision 2026-11-27).
- The **current** is the one bright object on the screen (owner decision
  2026-11-18; it replaces the arc). It shows the cash flow as 24 fine threads
  of light, the rays of the aurora. The current is the larger of the income
  and the spending. The lower threads are the money that came in and went
  out: their light goes out along the way. The upper threads are the
  difference. In a surplus they lift off the current and stay lit. In a
  deficit they come down into it from the leading side, in the deficit
  colors. The side of the lift tells the state without color. A difference
  that is not zero has one thread or more. The threads that go out take the
  colors of the categories of the period, each category with its part of the
  threads, in the groups of the Categories strip (the largest four and
  Other), so the current agrees with the summary sentence and the strip. A
  thread with no known share goes out in ink (owner decision 2026-11-18; an
  exception to "spending stays ink" for this mark).
- The hero sits on the open page, with no plate and no card. Cards start
  below it.

| Mood | When | Aurora |
| --- | --- | --- |
| `surplus` | income is equal to or more than spending | blue, ink blue, clay sand |
| `deficit` | spending is more than income | peach, ember, plum |
| `neutral` | no records, a future month, hidden amounts, an error, loading; each other root | blue, ink blue, sky |
| `life` | the life-time unit is selected and amounts are visible; each root | grey-blue, sand, cool silver |

The aurora stays in place while its page scrolls. It is a part of its page, so
in a transition the light moves with its page (owner decision 2026-11-22,
[section 10](spec/10-motion-and-feedback.md)). Each color has
a limit: 92 % of the alpha at which the secondary ink still has 4.5:1 on that
color (`LumenMood.limits`). A limit is lower where a category color has less than
3:1 at that alpha. In light mode the limits are 54 %, 32 %, and 44 % for the
surplus colors, 48 %, 27 %, and 39 % for the deficit colors, and 47 % for sky.
A curtain has two strengths. Under the bars it has the full limits
(the crown). Below the bars it falls to 70 % of the limits, which it reaches
420 pt below them. When the page scrolls 200 pt, that depth falls to 180 pt,
so the cards have a calm ground. The tint between the curtains falls in
the same way, from 70 % of a curtain under the bars to 25 % below, so the
top is always the strongest part. Dark mode uses 75 % of these strengths,
because a color shows more on the near-black page. The neutral mood uses
40 % in dark mode, so a root that tells no state of the month is quieter
than the Overview root.

In dark mode the page is near black, and the aurora is the only source of
color on it. A veil takes the color of the aurora behind it, so two cards in
one row can have different colors. This is the intended look, not a defect:
do not give a card a fill to make the cards equal. The text of a card must
pass its contrast floor above the brightest part of the aurora, not only
above the dark page ([section 9](spec/09-visual-system.md#surfaces-glass-and-light)).

Page text can be at each place below the bars, so no strength goes above the
limits. A mix of two colors is darker than each of them, so the lowest
value at the full limits is 4.53:1. `LumenAuroraContrastTests` checks each mix of each mood in the two
modes. Calculate the limits again when a stop, the page color, or the
secondary ink changes. Figures stay ink in light mode and white in dark
mode. Only marks and deltas take color.

Noise makes the curtains, and a random seed moves the noise at each launch,
so no two launches show the same pattern. A screen shows two or three
curtains on a weak tint of the same colors: a quarter of the strength or
more is at each place, so no launch shows an empty page. A curtain is about 2.5 times
longer down the page than across it, and it leans. The layers of noise go in
different directions at about 40 pt each second, so the curtains change
their form and the field has no common drift. A second noise bends
the field. The bend is small, because a field that folds shows sharp lines.
The last step of the shader is a dither of one 8-bit step, so a weak field
shows no bands. The dither fades out with the field: a page with no aurora
has no grain. It is not a texture, and a screen adds no grain of its own.

## Palette

The page, card, and aurora values are in `color-tokens.json`, section `lumen`,
each with light, dark, and two Increase Contrast values. The veil opacity is
`veilAlpha` in the same file. The values below without a token are in
`Sources/VeyrandiUI/DesignSystem`.

- Page: light `#F2F2F7`, dark `#000000`.
- Card: light `#FFFFFF`, dark `#1C1C1E`. A cell inside a card (the raised
  cell) has no token: it is the system tertiary fill, and the system
  secondary fill with Increase Contrast (`LumenRowPressStyle`). Correction
  2026-11-22: an earlier text gave it a `raised` token with the values
  `#F3F4F8` and `#1A1E26`; the token source and the code have no such value.
- Card edge (no token; in `LumenSurface.swift`): a hairline that is lit from
  the top (dark 20 % to 5 %, light 10 % to 5 % of the label color). A card
  on a near-black page needs its edge; the fill contrast alone is too low.
  Increase Contrast uses a plain 1.5 pt hairline at 30 %.
- Ink: the system label colors. Secondary text uses `ShellSecondaryLabel`,
  which keeps 4.5:1.
- Signals: income `OverviewPositive`; spending stays ink (no red for each
  expense); warning `OverviewWarning`; an overspend only uses
  `OverviewNegative`.
- Aurora stops, dark (owner decision 2026-12-25): surplus `#2F7DB5`,
  `#2750A6`, `#8A5A3A`; deficit `#B5553A`, `#94354A`,
  `#57304A`; the sky of the neutral mood `#1E9BD8`; life
  `#50688C`, `#7D7264`, `#9AA3B3`.
  The light values are the pastel forms.
- A tile has no wash of the color of its subject (2026-12-21). The pressed
  state of a tile keeps a short flash of that color.
- The chip of a summary sentence has a neutral capsule, and its bead is its one
  colored part (2026-12-21; DESIGN.md section 4, Chip). With Reduce Transparency
  or Increase Contrast the capsule mixes the dark appearance value of the
  category color into the card color at `chipLight.flat` of the token source,
  and the token gate holds the contrast of the name on it.
- The net worth history has a neutral fill of the ink color with no glow. Only
  its current period and end dot have the mark, and it has no loop: it is
  still at rest (2026-12-21).
- The budget chart of Planning and the category flow of Analytics have threads
  of the ink color with no mood gradient, no glow, no blur, and no moving
  light. The budget chart colors only the part over the limit; the category
  flow colors only the head and the face line of each category
  (2026-12-21).
- Category colors keep the existing assets: one category, one color.

## Typography

These values are current on a screen that shows the light (owner decision
2026-11-22, Lumen wins). They are exceptions to the hero sizes and the system
text set of [section 2](spec/02-native-foundation-and-identity.md).

- Hero: Allo Bold 60 pt with tabular digits, tracking -1.6. The whole part
  is full size and full ink. The minor units, the decimal separator, and the
  currency symbol are at 0.58 of the size in secondary ink.
- Card figure: Allo Semibold 28 pt, tabular digits, the same split.
- Row amount: Allo Semibold 17 pt, tabular digits, with no split. The whole
  part, the minor units, and the currency symbol have one size and full ink, as in
  the rows of Planning and Transactions. Only a hero figure and a card figure
  have small minor units.
- Labels: SF Pro, `headline` for card titles; `caption` for the scope
  (period, as-of date).
- All digits are monospaced. A changed value rolls (`numericText`).

## Depth and material

- [DESIGN.md section 9](spec/09-visual-system.md#surfaces-glass-and-light)
  owns the rules of the card and the glass: where each is, and no shadow.
- The veil of the Mac app has the opacity `veilAlpha` in `color-tokens.json`:
  40 % in light mode and 35 % in dark mode (owner decision 2026-11-22; text
  keeps 4.5:1 down to 30 % in light mode). A card on iPhone and iPad is opaque.
- The lit edge gives the depth in the two modes.
- Reduce Transparency and Increase Contrast lower the aurora to 40 %. The
  value for Increase Contrast is `LumenBackdrop.increasedContrast`. It can
  change: with Increase Contrast, text on the open page must keep 7:1, and the
  aurora weakens as much as that needs, down to off (owner decision 2026-11-22,
  [section 9](spec/09-visual-system.md#palette-and-appearance)).
  `LumenAuroraContrastTests` checks the floor at this value.
- Radius: card 30, inner element 14, a row with its own veil 26, chip
  capsule. Spacing grid 4; page margin 20; card padding 18; gap between
  cards 12. These values are exceptions to the spacing scale, the section
  gap, and the concentric rule of
  [section 9](spec/09-visual-system.md#hierarchy-shape-and-artwork) (owner
  decision 2026-11-22, Lumen wins).

## Motion

The loops, the scroll entrance, the loading pulse, and the durations below are
current exceptions to [section 10](spec/10-motion-and-feedback.md) (owner
decision 2026-11-22, Lumen wins). Section 10 names them and links here.

- Tokens stay in `Motion.swift`: `Motion.lumen` is the 0.9 s crossfade of
  the aurora colors.
- A month change (`LumenHeroMotion`): the aurora crossfades, the figure rolls
  under a short blur, the current draws back to its leading edge and its
  threads draw again, the outer thread first, one selection haptic. A change of the
  difference in the same month lifts or lowers the threads one after the
  other. Reduce Motion shows the final current at once. The outgoing month stays on screen for
  at most 300 ms (`LumenHeroMotion.hold`, the hold of
  [section 13](spec/13-state-and-recovery-design.md#waits)), so the hero changes in place and
  the blocks stay mounted; a slower calculation shows the loading state.
- Measure the part of the hero above the local viewport. The offset and
  scale follow the full distance. The fade starts at 12 % and the blur at
  35 %. All three intervals end at 100 %. Each uses `Motion.phase` and
  follows the same path on return. The hero falls back to 0.94 scale,
  45 % opacity, a 6 pt blur, and a 28 pt offset under the first card
  (`lumenHeroHandOff()`; `LumenHeroMotion` has the four values). Reduce
  Motion: opacity only. An
  accessibility text size: no change, because the hero is taller than the
  screen.
- Cards enter the viewport with a scroll transition: from 0.94 scale, an
  18 pt offset, and 30 % opacity at the bottom edge to rest when 15 % of the
  card shows. Use the visible fraction on each frame, including on return.
  Reduce Motion and accessibility text sizes: opacity only.
- Press: every card that opens a detail scales to 0.97 with no overshoot.
- The aurora is a loop. It moves at 30 frames each second only while
  its root is on screen, the scene is active, Reduce Motion is off, Low
  Power Mode is off, and the thermal state is below serious. In each other
  condition the GPU draws no new frame.
  **Owner decisions (2026-11-23):** the loop also runs on a pushed page. It stops
  while a sheet is open above the page and continues from the same frame when
  the sheet closes. `LumenLoop` holds the time of the loop; `LumenPageBackdrop`
  holds the conditions. **Owner decision (2026-12-01):** the loop stops in a
  serious or critical thermal state, as a hero loop does. The light stays
  visible and still. `LumenLoop.Conditions` is the one rule for the two loops.
- **Owner decision (2026-11-29):** only the hero of a root moves in a loop.
  Each other mark moves only as the result of an event: a tap, a scrub, a
  change of data, a change of period, or the first show. A hero loop moves
  only while its mark is on screen, the scene is active, no sheet or alert
  covers its page, Reduce Motion is off, Low Power Mode is off, and the
  thermal state is below serious (`LumenLoopGate`). The page gives the cover
  to the loop and to the light from one probe, so the two stop and start
  together. A full-screen cover, such as Settings, stops them in the same way
  as a sheet. `LumenLoop` holds its time.
  `LumenHeroClock` gives a hero its loop time at 30 frames each second. The
  time does not jump after a stop or after a change of speed.
  **Owner decision (2026-12-01):** a page has one clock (`LumenClock`). The
  light, the light of each card, and each hero loop of the page draw in the
  same frames, so the display shows 30 frames each second and not 60.
- A tilt moves one highlight band across a hero thread bundle. **Owner
  decision (2026-11-29):** the band changes a thread by 25 % at most, for each
  hero bundle (`LumenHeroBand.limit`). In light appearance the band makes a
  thread fainter; in dark appearance it makes a thread brighter. The band has
  a Gaussian form with a width of 14 % of the bundle, and its center moves
  from 8 % to 92 % of the bundle across the full tilt range. The band is one
  gradient above the thread layer (`lumenHeroBand(across:)`); a tilt moves
  the gradient and draws no thread again. The band is stronger with a
  larger tilt: it is full at 30 % of the tilt range, and a still device has
  no band. With no live tilt, with Reduce
  Motion, or with Increase Contrast the band is not drawn. The tilt comes
  from the responses of the light optics (`LumenHeroTilt`), so a hero does
  not read the device. The Overview root in a compact width gives a live
  tilt, so its hero threads have the band (owner decision 2026-12-01). Each
  other root has no [light optics](#light-optics) and no band.
- The hero current is the second loop: it flows (owner decision 2026-11-18).
  This is an exception to the rule of DESIGN.md section 10 against loops and
  moving chart marks, for this mark only. A slow wave moves through the
  threads to the trailing side. A light runs along each thread from the
  leading side: it goes out where the light of its thread goes out, and it
  reaches the head of a thread that keeps its light, so the motion shows the
  direction of the money. A press and hold makes the glow of the difference
  stronger. The values of the period set the flow:
  more spending as a part of the income makes it faster, from about half of
  the base speed to about twice, and a larger difference has a stronger
  glow. On the light page a moving light has the color that its thread has
  at that place. The current has the stop conditions of a hero loop, above:
  in each of them it draws no new frame. A current with no light has the
  wave only. The figure and the text do not move.

## Shaders

| Shader | Purpose | Fallback |
| --- | --- | --- |
| `lumenAurora` | the curtains of mood colors behind a root page; five value-noise reads for each pixel, no loop and no texture read | the same curtains at a fixed time (Reduce Motion); the last frame when paused |
| `lumenShimmer` | a loading pulse on the hero placeholders | a static fill (Reduce Motion); paused in an inactive scene and in Low Power Mode |

VoiceOver reads the spoken amount form
(the full currency name, "About" for an estimate), not the shown text.

## Light optics

Status (2026-12-21): the Overview root in a compact width has the curtain in
its hero zone, with the values that the owner selected, and the responses to a
tilt and to a touch. A mask fades the curtain to the neutral page below the
lead (`LumenHeroLight`), and the curtain fades out while the lead scrolls
away. The optical veil is removed: a card is opaque, and a hold on a card sends
its ring through the curtain only. The light optics on each other root, on a
pushed page, in a sheet, and in a regular width are not planned. The text
below about the optical veil is the record of the stage of 2026-11-29.
[Section 9](spec/09-visual-system.md#stage-boundary) owns the stages. The
[light optics research](light-optics-research.md) holds the audit, the
measured values, and the verdict for each technique.

**Owner decision (2026-11-28):**

1. The aurora becomes less distracting and less bright, and more effective
   where it reflects and refracts in the surfaces above it.
2. The cards become more interesting in their look and in their response to
   the movement of the phone, to a touch, and to a scroll. The same applies
   to the light.
3. The technical level of the algorithms goes up: the Metal effects and the
   procedural generation.

The app stays native to iOS 27. The points below are the proposal that the
owner asked to record on the same day. A value becomes a rule when a prototype
shows it on the device and the owner accepts it.

- **One light.** The light is one function in the shader language. Each
  surface reads this function, and no surface has a light of its own. The
  part of the light that depends only on the place along the page width is a
  table: Swift calculates it one time for a frame, and each surface reads the
  same table, so a pixel does not calculate that part again. A copy
  of the function in Swift, for a test of each pixel, is not built; the
  prototype has the calculated text limits below in its place.
- **A quiet page.** On the open page the light at rest has about one third
  of its strength today. The hue does not change in a month; only the
  luminance moves. The hue changes with the mood, in the crossfade of a month
  change. The light has the form of a curtain with a hem, rays, and folds,
  not soft areas. It has one form, an aurora in a lit sky (owner decision
  2026-11-30): a wide soft glow in the colors of the mood fills the sky from
  the top of the screen; two bands cross it, each with a clear lower edge,
  brightest above that edge, with a fade to the top; and the rays are a fine,
  soft texture in a band, not single streaks. Time moves the rays along a
  band; no ray appears or goes out in its place. The earlier forms, a
  curtain with clear rays and then folds of a sheet, showed a few bright long
  streaks on an empty page, which the owner saw as defects of the display.
- **Optics in light appearance, emission in dark appearance.** A light page
  cannot emit light. In light appearance the effect comes from the edges of
  the surfaces: refraction, a dispersion fringe, a rim, a highlight, and a
  caustic. The prototype showed that a color above white is only darker, so
  the light there must add brightness. **Owner decision (2026-11-28):** in
  light appearance the light has a color that is brighter than white on a
  display with a high dynamic range, and the page is a little darker than
  white, so that a white card stands above it. Brightness alone gave a pale
  light with no rays. **Owner decision (2026-11-29):** the light has color
  and brightness together. The curtain is a tint in the colors of the mood,
  as strong as the text limit permits, with dark gaps between its rays; the
  quiet page of the first point does not apply to light appearance. Above
  it, the cores of the rays have a color that is brighter than white: a
  shader gives them as a mask, and the color fills it. A display with no
  range left (full brightness, Low Power Mode) shows the tint only. The start
  values are in the [research record](light-optics-research.md). Dark
  appearance is the aurora in the night
  ([section 9](spec/09-visual-system.md#surfaces-glass-and-light)), and it
  shows the curtain itself.
- **A lamp above the page (owner decision 2026-11-28).** The curtain is a
  lamp that hangs above the page, not a picture behind it. A slab that faces
  the viewer cannot reflect a light that is behind it, so the light reaches a
  card in these ways:
  - Through the slab. The bevel at the edge refracts the light behind the
    card; the middle is frosted and shows that light with its fine detail
    removed, with no blur. A card shows this while it is over the light.
  - Into the top edge. The light of the curtain enters the top edge, travels
    in the slab, and the frost shows it as a tint that fades with the depth.
    The frost removes the rays in a short distance. A card nearer to the
    curtain gets more light, so each card on a screen shows the light, and a
    card gets brighter as it scrolls to the curtain. On a light page a color
    can only make a white card darker, which looks like dirt, so there the
    tint has a part of white: the card stays as light as its page and takes
    the hue of the light. The effect in a card is small in light appearance
    for this reason.
  - On the rim. The top line of a card is bright where the curtain above it
    is bright. No highlight has a fixed direction.
  - On the front, with a tilt (Responses, below).
  The veil is not Liquid Glass, and glass stays out of the content layer.
  Reduce Transparency and Increase Contrast keep the opaque card of today.
  The prototype showed no color fringe at the edge: the light has no detail
  as small as the difference between the color channels, so a card has one
  refracted ray.
- **Text limit.** Swift calculates the limits from the text colors
  (`LumenOpticsContrast`): the largest alpha of each color on the page, and
  one budget for the text area of a card. The light behind the card, the
  tint in the slab, and the reflection share that budget, so each text color
  keeps 4.5:1. The limit is soft, so the fade with the depth stays visible.
  The bevel has no text; its limit is twice as large.
- **Responses.** One small state on the CPU goes to each shader.
  - Tilt: the front of a card is polished. A tilt moves one wide band of
    the color of the curtain across the card, and a larger tilt makes it
    stronger; with no tilt a card has no reflection. A reflection with the
    rays of the page made the card look transparent. The sheen of the rim
    leans to the side of the tilt, and the
    light of the page shifts by 16 pt at most. Each way to hold the device
    becomes the neutral position in some seconds, and a filter removes the
    shake of the hand. The directions of a tilt are those of the interface
    in each orientation of it (owner decision 2026-12-01).
  - Touch: a ring that fades goes through the light of the page, the light
    in each slab, the front of each card, and each edge, and the card bends
    the light at that point. On the Overview root the ring starts when a
    finger has stayed on a card for about a tenth of a second with no move,
    so the start of a scroll sends no ring, and it adds no
    haptic ([section 10](spec/10-motion-and-feedback.md) gives a tap only
    its native feedback). The band of a tilt and the ring keep the color of
    the light, so a white card shows them as a tint.
  - Scroll: the light stays in place while its page scrolls. A card changes
    as it moves under the curtain: its edge shows the light behind it, and
    its top takes more light near the curtain. The speed of the scroll moves
    nothing (owner decision 2026-11-29): a lean of the folds with that speed
    made the light jump to each side.
  Reduce Motion, Low Power Mode, and a serious thermal state stop each
  response. The stop conditions of
  the loops in [Motion](#motion) apply. **Owner decision (2026-12-01):**
  Settings has one switch, "Tilt and touch effects", in the Appearance group
  below Haptics, on by default, for the device. While it is off, the tilt
  response, the touch response, and the read of the motion sensor stop, and
  the light continues to move.
- **Mood colors from the aurora lines.** The surplus mood uses the green
  line of oxygen, the deficit mood uses the red line of oxygen, and the
  neutral mood uses the palette tint. This replaces the mint, azure, and
  violet stops. The new values go into `color-tokens.json` with their
  contrast limits; they are not selected.
- **A Metal layer by measurement.** The first build uses SwiftUI shaders. A
  separate Metal layer comes only for highlights brighter than white, or
  when a measurement on the device shows that the shaders do not keep the
  frame time.
- **Check device.** The owner's iPhone 17 Pro Max
  ([physical device](../testing.md#physical-device)). Each stage records the
  frame time and the screenshots in light and dark appearance.

## Widgets

1. **Hero (Cash flow lead).** The crown of the aurora is behind the title.
   At a standard text size the order is the caption (Difference and, when the
   period contains today, the day of the period; the period row above names the
   period),
   the difference figure, the current, the names of its two ends (Income at
   the leading end, Spent at the trailing end), then the summary sentence. At an accessibility text size the order
   is caption, figure, sentence, then the current. The current shows with no
   light when the totals are not complete, the amounts are hidden, or the
   hero loads, so the hero keeps its height. Two `Canvas` layers draw the
   current, with no shader. The glow is a layer of its own that changes only
   with the difference and a press, so no frame of the flow has a blur. The
   threads draw on a thread that is not the main thread, so the main thread
   stays idle while the current flows. The lit head stops 14 pt before the
   edge, so the edge of the hero does not cut its glow. Increase Contrast draws heavier threads
   with no glow. A press and hold on the current shows the exact amounts.
   Tap opens the cash flow detail; the context menu keeps its actions.
2. **Cash flow charts.** Over time: thin capsule columns in plain ink
   ([section 5](spec/05-cash-flow-and-chart-language.md)); today has a quiet slot; the selected day is in the tint with a leader
   to an amount callout above the plot; dotted hairlines mark the weeks;
   future days are ghost stubs. The day parts are under the scrubber, so the
   readout, the plot, and the scrubber keep their places during a scrub.
   Flow: the bands run from the income color to the color of each target. A
   period step plays the entrance one time, on the values of the new period.
3. **Tiles (Week, Top spending, Net worth, Liabilities, Assets, Goals).**
   Bento slabs with one reading order: header, scope, figure, the change (an
   arrow and a signed amount in the color of its meaning), then the chart at
   the foot. Top spending is a ranked list of bars; a share that is not known
   has a dashed track. The goal mark is a strip of threads that a lens gathers
   to its target point ([section 5](spec/05-cash-flow-and-chart-language.md)). A press
   lights the slab in the color of its subject and moves the chevron.
4. **Accounts.** One slab; each account row has a monogram in the palette
   tint (the identity colors belong to the categories); the balance aligns to
   the trailing edge with tabular digits; a pressed row shows a raised cell.
5. **Upcoming.** One slab; the 14-day runway, then the next rows with a due
   chip. A tap selects a due day; a press and hold, then a drag, scrubs to
   the nearest due day. The selected day shows its date and its exact total.
6. **Categories.** The share strip is the lead of the card. A tap selects a
   segment: it grows, glows in its color, and gets a caret that points to the
   readout; the other segments become fainter. Only the leading segment has
   text (owner decision 2026-11-11).
7. **Trips and Insight.** A trip card has a ground in the color of its cover,
   a countdown, the spent figure with its share of the plan, and a track
   with a tick for today. The Insight card leads with its answer and ends
   with its route in the tint on a soft wash.
8. **Optional blocks.** The same slab and section header, so that a new
   block needs no new style.

## Components (`Sources/VeyrandiUI/DesignSystem`)

Surfaces. A screen uses these modifiers and draws no surface of its own
([section 9](spec/09-visual-system.md#surfaces-glass-and-light), One source):

| Modifier | Use |
| --- | --- |
| `LumenRootBackdrop` (in `rootChrome`), `LumenBackdrop`, `LumenHeroLight` | The page color behind a root, and the light in the hero zone of the Overview root |
| `lumenPage()` | The page color behind a pushed page, the Settings cover, or an iPad split view, with no light. In a sheet it shows no page color: the page finds the presentation of its view controller, so a page that a sheet also shows needs no second modifier |
| `LumenForm`, `LumenList` | A form or a list on the card surface: the sections use `lumenListRows`, and the container uses `lumenPage()`. Use them for each form and list of a pushed page, the Settings cover, and a sheet |
| `lumenSheet()` | A sheet with no light, for a list that states its rows itself: it removes the opaque background of a form or a list |
| `lumenCard(padding:)` | An opaque card with the edge line |
| `lumenListRows(_:separate:)` | The sections of a list on the veil, one veil for each section; `separate` gives each row its own veil in a sidebar column. A section header, a section footer, and the value of each `LabeledContent` get the secondary ink |
| `lumenListRow(_:separate:)` with `LumenRowPlace` | One row on its part of the section veil, for a long list of records |
| `lumenSwipeRow` | A row with swipe actions on its part of the section veil |
| `lumenOpenRows()` | Rows on the open page, with no surface and no separator. In `lumenListRows` such a row has no place in the veil of its section |
| `lumenSectionID(_:)` | The id of a section that is a scroll target. `lumenListRows` builds each section again, and a plain `.id` on the section is lost |
| `lumenFloating(cornerRadius:)`, `lumenFloating(in:)` | Liquid Glass behind an element that floats; put no glass control on it |
| `lumenFloating(_:)` with `LumenFloatingForm` | The form of a custom glass element: `.line` is a capsule, and `.block` is a rounded rectangle with the row radius |
| `LumenFloatingGroup` | One glass container for floating elements that are adjacent |
| `lumenPrimaryAction()` | The system glass button style of the one primary action, docked at the bottom of a sheet or a page. While the action is disabled, the fill is a system gray, because the system dims the label ink to a middle gray on which no label reads well |
| `Lumen.tile(_:in:)`, `LumenTile` | The tile of an identity color on a card or a veil: the opaque card color with the color mixed in at the tile mix |
| `Lumen.track(_:in:)`, `LumenTrack` | The track of a bar or a ring on a card or a veil: the opaque card color with the chart ink mixed in at the track opacity |
| `lumenEntrance()` | The scroll entrance of a card |
| `Lumen.card`, `Lumen.page` | The colors behind these modifiers, for a new design system component only |

Other components: `Lumen` (tokens), `LumenMood`, `LumenScroll`,
`LumenPressStyle`, `LumenMoneyText`, `LumenHeroCurrent`, `LumenHeroThreads`,
`LumenCardHeader`, `LumenPlaceholder`.

The hero kit. The hero mark of a root uses these types and adds no thread
stroke, loop, band, or hand-off of its own. The current (`LumenHeroFlow.swift`)
is the example of their use. [ADR 0019](../adr/0019-design-system.md#veyrandiui-hero-kit)
has the reasons and the known limits.

| Type | Use |
| --- | --- |
| `LumenHeroMood` | The state of a hero: `surplus`, `neutral`, or `deficit`. Its `lumen` value is the `LumenMood` of the light |
| `LumenRootBackdrop(mood:hero:optics:)` | The light of a root with the mood of its hero. `hero: nil` keeps the mood of the root |
| `LumenHeroThreads` | The thread math: `count` (24 threads), `lit(income:spending:)`, `split(_:into:least:)` for the threads of each part, `speed(pace:)`, and `seed(_:)`, `turn(seed:time:)`, and `head(turn:)` for a running light. `least: 1` gives each part with an amount one thread or more |
| `LumenThreadPaint`, `LumenThreadRun` | The strokes and the colors of a thread: `style(lit:)`, `arc(_:)`, `bright(_:)`, `dim`, `glowWeight`, `glowBlur`, `head(at:color:in:)`, and `run(_:color:in:part:)` for a running light. The view gives the scaled line: `@ScaledMetric(relativeTo: .body) var line = LumenThreadPaint.line` |
| `LumenHeroClock` | The loop of a hero, around the layer that moves only. Its closure gets the loop time. The time is `nil` with Reduce Motion or with `enabled: false`; draw the still form then. On a page that is not lazy, keep layout modifiers out of the closure or put the clock in a `GeometryReader` ([ADR 0019](../adr/0019-design-system.md)) |
| `LumenLoopGate` | The stop conditions only, for a mark with its own timeline: `runs`, `moves`, and `watch(_:)` |
| `LumenHeroPace` | The loop time across a change of speed, for a mark with its own timeline |
| `lumenHeroBand(across:)` | The highlight band, on the thread layer and inside the mirror of the hero. `across` is the part of the layer width that the bundle has, from the leading edge |
| `LumenHeroTilt` | The tilt from -1 to 1, or `nil` with no live tilt, for a mark that needs the value |
| `LumenHeroBand` | The band math and the band values |
| `lumenHeroHandOff()` | The fall back of the hero of a root as it leaves the top of the screen |

Thread values (`LumenThreadPaint`): the line is 1.4 pt, scaled with the body
text size. A lit thread is 0.2 pt heavier, and Increase Contrast adds 0.5 pt.
A thread with no light has the ink at 40 %, or at 70 % with Increase Contrast.
The glow stroke is 2.6 times the line, with an 8 pt blur. A head dot is 2.6
times the weight of a thread. A running light is 0.7 pt heavier than the line,
and its length is 22 % of its track. In dark appearance it is white at 60 %;
in light appearance it has the color that the hero gives, at 80 %.

Day line values (`LumenDayLinePaint`; `LumenDayLineMark` is the view and
`LumenDayLine` is the math). The mark of the Transactions root is 64 pt high,
and 24 pt for a period with no records. The thread is 20 pt from the top. A
strand is 40 pt at most and a stem is 15 pt at most; a slot with an amount
has 12 % of the full length at least. With hidden amounts a slot with records
has one stub of 5 pt. Each stroke is 0.8 pt heavier than the line of
`LumenThreadPaint`. At rest the ink is at 70 %. The track after today, and a
slot that is not selected, are at 22 %; the thread is at 40 % while a slot is
selected. The category color at the end of a strand is at 30 % at least. The
mark starts and ends half a head dot from each edge, so a head at the first
or the last slot is in the width. The mark uses `LumenThreadPaint` only: it
has no loop, no band, and no response to a tilt. The
[day line record](lumen-elements-dayline.md#part-6-the-production-build-2026-11-29)
has the form and its states.

Hem values (`LumenHemLayout`; the hem is the mark of the net
worth history, and [section 5](spec/05-cash-flow-and-chart-language.md) owns
its rule). The mark is 164 pt high, scaled with the caption text size, from
120 pt to 280 pt. The first ray and the last ray are 12 pt from the edges, and
the scale keeps 8 pt at the top and at the foot. The threads of the sheet have
a pitch of 2.6 pt, from 2 pt to 3.2 pt, and a thread between two rays has 30 %
or more of the strength of a ray. The sheet shows from three snapshots. A part
with no light is 3 pt long or more, so a small liability stays visible. With
more than 40 snapshots a part with no light is a 1 pt line. The running light
has a cycle of 5 s at the base speed: it crosses the range in 80 % of the
cycle and rests for the other part, and its window is 28 % of the range. Its
speed is 0.5 of the base speed with no change of the net worth and 2 at a
change of 5 % for each snapshot. A scrub starts after a press of 0.25 s. With a
selection the sheet goes to the dim opacity of a chart plus 10 %, or to 60 %
with Increase Contrast.

Reserve values (`LumenReserveLook`; `LumenReserveMark` is the view,
`LumenReserveScene` is the drawing, and `LumenReserve` and `LumenReserveFlow`
are the math; the reserve is the mark of the main budget block of Planning, and
[section 5](spec/05-cash-flow-and-chart-language.md) owns its rule). The bundle
has the 24 threads of `LumenHeroThreads`. The pitch is 2.86 times the line,
from 4 pt to 6 pt, and the mark limits the line to 2.6 pt, because the threads
join above that weight. The mark has 6 pt above the bundle and below it, so it
is 108 pt high at the default text size. Spending over the limit adds one row
for each thread below the baseline and one more; eight threads show there at
most. A track has the ink of a thread with no light of `LumenThreadPaint`. The
trace at the end of a spent thread is 36 pt long, lifts by 1.2 of the pitch,
and fades from the spent value to nothing; a thread that ends less than 36 pt before
today has a shorter trace with a smaller lift. The exact curve is 1 pt, or
2 pt with Increase Contrast: the ink at 55 % above the baseline, and the
overspend color at 80 % below it. Above the threads of an overspend the
baseline has the overspend color at 1.5 pt, or at 2.5 pt with Increase
Contrast. A spent thread is the ink at 75 %, or at 100 % with Increase Contrast, and a
track is the ink at its dim value. The mark has no glow, no mood gradient, and
no running light (2026-12-21). With a selected day the part after
that day is at 30 %, or at 45 % with Increase Contrast, and a 5 pt dot marks
the exact total of the day on the curve. A scrub starts after a press of
0.25 s. The [reserve record](lumen-elements-reserve.md#part-9-the-reserve-in-the-app-2026-11-30)
has the form and its differences from the lab.

By widget: `LumenReserve`, `LumenReserveFlow`, `LumenReserveLook`,
`LumenReserveScene`, `LumenReserveMark` (the reserve of the main budget block
of Planning; it uses the ink of the chart); `LumenHem`, `LumenHemScene`, `LumenHemLayout` (the
hem of the net worth history); `LumenChartCallout` (charts); `LumenTileColumns`,
`LumenTileRanks`, `LumenTileGoal`, `LumenTileTrendLine`, `LumenTileDelta`,
`LumenTilePressStyle` (tiles); `LumenAccountRow`, `LumenAccountMonogram`,
`LumenRowPressStyle`, `LumenDueChip` (Accounts and
Upcoming); `LumenCategoryStrip`, `LumenCategoryBar` (Categories);
`LumenCloth`, `LumenClothPose`, `LumenClothMark`, `LumenDayTrace` (the Categories
report); `LumenPeriodAxis` (the reserve and the cloth);
`LumenSpectrum`, `LumenSpectrumPart`, `LumenSpectrumLayout`,
`LumenSpectrumShares` (the spectrum, the hero mark of the Analytics root; it
uses the hero kit, and the [spectrum record](lumen-elements-spectrum.md) has
its geometry and values);
`LumenTripCountdown`, `LumenTripFigure`, `LumenTripTrack`,
`LumenInsightSegments`, `LumenPhrase` (Trips and Insight); `LumenChipPlan`,
`LumenChipCast`, `LumenChipPaint`, `ChipRenderer` (the chip of a summary
sentence: geometry, cast math, drawing, and the text renderer that
`SummarySentence` uses); `LumenDayLine`, `LumenDayLinePaint`,
`LumenDayLineMark` (the day line of the Transactions root: math, drawing,
and the view).

A new screen uses these and adds no local color, radius, or shadow.

## Checks

[Rules and their checks](../rules.md) maps the rules of this document to these checks:
[`corner-radius-literal`](../rules.md#source-rules), [`lumen-names`](../rules.md#repository-rules).
