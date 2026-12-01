# Light optics research (2026-11-28)

Status: a dated record, not a rule. It holds the audit of the light and the veil on 2026-11-28, the review of three research reports, and the verdict for each technique. The direction that came from it is in the [Lumen foundation](overview-visual-foundation.md#light-optics). [Section 9](spec/09-visual-system.md#stage-boundary) owns the stage boundary. Nothing of the direction is built.

## Question

How can the light and the veil look less generic, have a higher quality, and give a strong first impression, and stay native to iOS 27?

**Owner request (2026-11-28):**

1. Make the aurora less distracting and less bright, and more effective where it reflects and refracts in glass.
2. Make the cards more interesting in their look and in their response to the movement of the phone, to a touch, and to a scroll. The same applies to the background.
3. Raise the technical level of each algorithm and calculation: the Metal effects and the procedural generation go one level up.

The owner set no limit on the complexity of an idea or on the size of a design or code change. The owner permits changes to `AGENTS.md`, `DESIGN.md`, and the color palette for this work. The connected iPhone 17 Pro Max is the check device.

## Inputs

| Input | What it is |
| --- | --- |
| "Стекло и свет в iOS 26/27: преломление, дифракция, процедурная аврора" (<https://claude.ai/artifact/UFCpzqadFdugRfuaHbYwTH>) | The first report: system Liquid Glass, SwiftUI shaders, a lens from a signed distance function, a procedural aurora |
| "Математика стекла и света: алгоритмы и формулы" (<https://claude.ai/artifact/BXobbnJYVbdWgf8pajfpRB>) | The math report: formulas and numeric checks for refraction, dispersion, thin films, diffraction, caustics, filters, and springs |
| "Metal в iOS 27: возможности для стекла, света и авроры" (<https://claude.ai/artifact/7vqMnyGzTK2D2T2uTLW4cW>) | The Metal report: Metal 4, one render pass on a tile-based GPU, extended dynamic range, tools |
| `aurora_lens.py`, `math_checks.py`, `slop_metrics.py` | The CPU reference scripts of the reports. They are not in the repository |
| The installed app on an iPhone 17 Pro Max | Four screenshots of the Overview root in light appearance, about 3 seconds apart |

## Audit of the current state

### Measured on the device

Method: `xcrun devicectl device capture screenshot` on the launched app, then the `metrics` function of `slop_metrics.py` on the top 30 % of the frame (the aurora zone) and the mean absolute difference between frames. The installed build can be older than `main`.

| Measure | Value | Meaning |
| --- | --- | --- |
| Mean chroma of the aurora zone (OKLab) | 0.031 | The color is weak. Brightness is not the problem |
| Mean difference between frames about 3 seconds apart | 3.6 to 10.3 of 255 levels | The whole background changes color. This is the distraction |
| Hue of the zone, weighted by chroma | 53 % in 180° to 210°; 46 % in 210° to 300° | Mint, azure, and violet: the most common generated gradient |
| Structure of the zone (fine detail against coarse detail) | 0.92 with status bar text; the field alone has no edge | Soft areas with no form |

In about 10 seconds the top of the screen changed from mint to blue-lavender. No frame shows a shape.

### Found in the code

- `lumenAurora` in `LumenEffects.metal` mixes three mood colors with five value-noise reads for each pixel. It has no curtain model. Its hash is `fract(sin(...))`, which can differ between GPUs.
- `lumenCard` in `LumenSurface.swift` is a flat fill at the veil opacity, a radial wash of the hue in one corner, and a hairline with a linear gradient. The card does not read the light behind it.
- The light and the veil share no data. The aurora does not know where a card is, and a card does not know what light is behind it.
- No file imports Core Motion. A touch gives a scale of 0.97 and a fill. A scroll gives only the card entrance.
- `LumenHeroCurrent` (24 threads) is the one custom element that no other product has. Keep it.
- These parts are correct and stay: the stop conditions of the loops, `LumenAuroraContrastTests`, and the dither at the end of the shader.

## Review of the reports

### What the scripts confirm

- `math_checks.py`: each of its ten blocks gives the numbers of the math report.
- `aurora_lens.py`: the mean luminance of the aurora (1.7 % to 2.0 %, linear) and the largest lens sample offset (33.2 px) agree with the first report.
- `slop_metrics.py`: the luminance, the colored area, the detail ratio, and the share of the blue-violet band agree with the report.

### What they do not confirm

- **Anisotropy.** The report gives 0.94 for blobs against 0.58 to 0.63 for the aurora. The script gives 0.17 against 0.11 to 0.21. The report used another version of the measure. Its conclusion stays: this measure does not separate the two images. A local measure with an energy weight is necessary.
- **The 8 % threshold.** The report says that 99 % of the pixels are darker than 8 %. For seed 7 the 99th percentile is 8.3 %.
- **White point.** The report says that the spectral method does not shift white. The script prints that a flat spectrum becomes (1.20, 0.95, 0.91) in linear sRGB. A port must divide each channel by the sum of its weights.
- **Two luminance spaces.** The 1.7 % to 2.0 % values are linear, before the tone curve. A screenshot gives 2.7 % to 3.1 %, and its 99th percentile reaches 11.8 %. A check of screenshots needs thresholds from the screenshot space.
- **Boundaries of the wave simulation.** The script uses a grid that wraps at its edges. A glass shape needs a boundary that reflects or absorbs.

### Assessment

- **The reports describe light that emits on a dark base.** A light page cannot emit. On white, color is possible only as a tint. In light appearance the strong effect must come from optics: refraction at an edge, a dispersion fringe, a rim, a highlight, a caustic. The curtain of the reports belongs to dark appearance.
- **The physical aurora colors agree with the meaning of the moods.** The green line of oxygen (557.7 nm) is the surplus. The red line of oxygen (630 nm) is the deficit. This gives the palette a reason that the mint, azure, and violet triad does not have.
- **A SwiftUI shader cannot read the content behind its view.** `layerEffect` samples only the layer of its own view (Apple documentation, checked on 2026-11-28). The light is procedural, so a card shader can compute the same light again at the refracted point. This gives refraction with no backdrop capture and no blur pass.
- **A structured light also helps system glass.** Liquid Glass refracts its backdrop. A light with form gives the system bars and controls something to refract, with no change to them.

## Technique verdicts

| Technique | Source | Verdict | Reason |
| --- | --- | --- | --- |
| Integer hash (PCG) in place of `fract(sin())` | math report | Adopt | Stable between GPUs; the CPU copy gives the same values |
| Curtain model: hem, rays, folds, domain warp | first report, `aurora_lens.py` | Adopt | Gives the light a form; the script shows the structure |
| Height profile of the curtain (Lazarev) | math report | Adopt for dark appearance | The emissive curtain is correct only on a dark base |
| Rounded-rectangle distance function with a bevel height | first report | Adopt | The shape of the optical veil |
| Refraction (Snell) of the light at the bevel | first report, math report | Adopt | The main effect of the veil; computed from the light function, not from a backdrop |
| Dispersion with the Cauchy model, three samples at the edge band only | math report | Adopt, with the weight sum for each channel | The fringe at the edge; the weight sum keeps white neutral |
| Fresnel rim (Schlick) and a darker edge | first report | Adopt | Depth with no shadow |
| One Euro filter for the device attitude | math report | Adopt | 0.66 mrad of jitter at 17 ms of lag in the script, against 117 ms for a plain low-pass filter |
| Spring in closed form | math report | Adopt | One state for the scroll and touch response, with no integration error |
| Triangular dither at the output | first report | Keep | The shader has it; compare with `Shader.dithersColor` |
| Analytic frost: the light function with its high frequencies removed | this research | Adopt | A frosted middle of a card with no blur pass |
| Damped ring in closed form for a touch | this research | Adopt | Replaces the wave simulation; needs no buffer between frames |
| Wave equation with a caustic from the Jacobian | math report | Reject for the veil | Needs state between frames, which a SwiftUI shader does not have, and a non-periodic boundary |
| Stable fluids | math report | Reject | State between frames; a curl-noise warp of the light function gives the flow |
| Dual-filter blur | math report | Not necessary | The analytic frost replaces it |
| Starburst from a Fourier transform of an aperture | math report | Reject | The result is mostly gray; color shows only in the fine fringes |
| Thin film (Airy sum), anisotropic GGX, glints | math report | Open | For single elements, not for the page; the elements plan decides |
| One Metal layer: `rgba16Float`, extended dynamic range highlights, the Metal 4 compiler and pipelines | Metal report | Later, by measurement | Necessary only for highlights brighter than white, or if the SwiftUI shaders do not keep the frame time |
| Synchronised Metal layer that also draws the cards | Metal report | Reject | A separate layer can be one frame behind the SwiftUI content during a scroll; a shader on the card has no lag |
| MetalFX, ray tracing, mesh shaders, machine learning in a shader | Metal report | Not necessary | No use in a two-dimensional light |

## Prototype results

The Debug gallery `LumenOpticsGallery` shows an Overview-like page with three states: Today (the current light and veil, as the control), Rays, and Curtain. The two variants have the same optical card and differ in the form of the light: Rays has light from the top with a soft lower end, and Curtain has a hem with a decay above it. A switch selects the mood and the aurora line colors. `LumenOptics.metal` holds the one light function, the page shader, and the card shader. The prototype has no response to tilt, touch, or scroll speed; the lamp direction is fixed.

Measured on the iPhone 17 Pro Max on 2026-11-28:

| Measure | Today | Rays | Curtain |
| --- | --- | --- | --- |
| Mean change of the top 30 % of the screen between captures about 4 seconds apart, of 255 levels | 3.6 to 10.3 | 0.6 to 0.7 | 0.4 to 0.5 |
| Mean distance of the strip under the status bar from the page color, light appearance, of 255 levels | 34.6 | 14.7 | 7.6 |
| The same in dark appearance | 63.1 | 31.2 | 22.5 |
| Contrast of the "Difference" caption against the brightest pixel behind it, light and dark (reviewer estimate) | 4.77:1 and 6.98:1 | 5.1:1 and 7.33:1 | 5.13:1 and 7.13:1 |

The strength values are from the build before the review fixes. A 12 second Animation Hitches trace of Curtain in dark appearance at rest gave no hitch, a render time of 4.1 ms median and 6.1 ms maximum, a GPU time of 0.6 ms median and 7.1 ms at the 95th percentile, and a nominal thermal state.

An independent design review of the first build found a soft pillow edge in light appearance, a bright outline with a second border in dark appearance, a colored glow border, and a light with too little form in light appearance. The build after it removes the shade, puts a hairline of the label color at each edge, keeps the mirror line on the edges that face the lamp only, limits the color in the rim and lets it fade with the distance from the curtain, and gives the rays more contrast.

Not done in the prototype, for the production stages:

- The corners of the card shader are circular; the design asks for continuous corners.
- Each card has its own 30 Hz loop, and only Reduce Motion stops it. Production needs one loop with the stop conditions of the Lumen foundation.
- A card reads the light in window coordinates. A page in a push transition or an iPad detail pane needs the coordinate space of its backdrop.
- The share of the card color is a constant, not the `veilAlpha` token.
- The gain of the light in the bevel can pass the contrast limit of text. Text stays off the bevel today because the card padding is larger than the bevel.
- The dark appearance after the review fixes was not captured, and no trace exists during a scroll. A scroll runs the card shader at the display rate, and 7 ms of GPU time is near the 8.3 ms frame of a 120 Hz display.
- The dispersion fringe is not visible in the captures at the tested values.

### Audit of the prototype (2026-11-28)

Method: the OKLab distance times 100 between two areas of a device capture. A distance of about 2 is just visible, and 5 is clear. The values of the build after the review fixes are in light appearance only.

| Measure, light appearance, card at rest | Today | Prototype after the fixes |
| --- | --- | --- |
| Middle of the first card against the page | 4.6 | 1.6 |
| Strongest line at the top edge of the card against the page | 4.1 | 1.6 to 2.0 |
| Largest chroma in the rim and the bevel | 2.0 | 0.8 to 1.1 |
| Bevel against the middle of the card | 0.7 | 0.6 to 0.7 |
| Part of the flat open page above the cards where the light is visible | 100 % | 15 % to 28 % |

- In light appearance at rest the optics of the card is not visible. The card is also less distinct than the card of today: the veil is 40 % of the card color above the page, and it separated the card from the page only because the page had a tint. A quiet page needs a stronger veil or a stronger edge.
- A card under the light, in the build before the fixes, had a bevel at 2.7 to 3.0 against its middle and a chroma of 2.6 to 4.5: just visible.
- In dark appearance, in the build before the fixes, the card was clear: the bevel at 5.5 to 9.7 against the middle, and the edge line at 48 to 60 against the page.
- Cause in the shader: each of the two ways in which a card uses the light needs the light near the card. The refraction reads the light at most 8 pt from the pixel, and the light ends at 190 pt to 400 pt from the top, above the first card. The mirror line reads one far point, but it is 1.5 pt wide and gets at most 22 % of the light color at the first card. The lamp direction is a constant that does not follow the light.
- A slab that faces the viewer cannot reflect a light that is behind it. The physical ways for that light to show in a card are transmission through the slab and light that enters an edge and travels inside the slab (an edge-lit panel). A reflection shows what is in front of the slab, so it belongs to the tilt response.

### Edge-lit card (2026-11-28)

The owner accepted the model of the audit, and the prototype has it. The curtain is a lamp above the page, and its light reaches a card in three ways.

1. Through the slab, as before: refraction at the bevel and a frosted middle. This needs the light behind the card, so it shows in a scroll.
2. Into the top edge. The light of the curtain above the card enters the top edge, travels in the slab, and the frost shows it as a tint that fades with the depth (150 pt). The rays of the curtain continue in the card and get softer with the depth. A card nearer to the curtain gets more light, so a card gets brighter as it scrolls to the light. The light that is left at the bottom edge falls on the page as a small pool.
3. On the rim. The lamp direction comes from the light: the top line of a card is bright where the curtain above it is bright, and the sheen leans to the brighter side. The constant lamp direction is gone.

The slab collects light along its edge, so the tint in a card can be stronger than the light on the open page. In the area with text its alpha stays under the smallest text limit of the three colors, or under the alpha of the light itself. The hairline at the edge is stronger than before.

| Measure, first card at rest | Today | First fix build | Edge-lit build |
| --- | --- | --- | --- |
| Edge line against the page, light appearance | 3.9 | 1.7 | 6.0 to 7.2 |
| Top of the card against the page, light appearance | 3.7 | 1.6 | 2.0 to 2.9 |
| Rays in the top band of the card, range in levels of 255, light appearance | no rays | 0.7 | 7.1 to 8.2 |
| Top of the card against the page, dark appearance | 1.1 | not captured | 11.9 to 14.7 |
| Rays in the top band of the card, dark appearance | no rays | not captured | 10.6 to 25.6 |
| Contrast of the secondary label color on the most tinted row of the card, light and dark | 9.8:1 and 15.9:1 | 10.2:1 in light | 9.1:1 and 12.0:1 |

A 12 second Animation Hitches trace of Curtain in dark appearance at rest gave no hitch, a render time of 5.3 ms median and 13.1 ms maximum, a GPU time of 0.8 ms median and 6.9 ms at the 95th percentile, and a nominal thermal state.

Still open: a card that is near the curtain with the aurora line colors in dark appearance gets a tint at the limit over its whole area, which can compete with its content (the gain is the `guide` value of the variant); the reflection of the curtain on the front of a card belongs to the tilt response and is not built; no trace exists during a scroll.

### Tilt response (2026-11-28)

The prototype has the response to the tilt of the device. The App target reads the gravity of the device motion service (Core Motion) at 60 Hz and gives it to the gallery; `VeyrandiUI` cannot import Core Motion (`config/module-imports.json`). The tilt is the gravity against a rest value that follows the device with a time of 4 seconds, so each way to hold the phone becomes the neutral position. `LumenTiltFilter` (a One Euro filter) removes the shake of the hand; its test checks a steady value, a shake, and a quick tilt.

The tilt does three things in the shaders:

- The front of a card reflects a sky that holds the same curtain. A tilt moves the reflection across the card, and a larger tilt makes it stronger. In the text area the tint in the slab and the reflection together stay under the text limit.
- The sheen of the rim leans to the side of the tilt.
- The light of the page shifts by 6 pt at most.

Measured with a fixed tilt and one fixed pattern of the light (`-light-optics-seed`):

| Change against no tilt, of 255 levels | Tilt 0.15 (about 9°) | Tilt 0.3 (about 17°) |
| --- | --- | --- |
| Top of the first card, dark appearance | 5.1 | 13.2 |
| Top of the first card, light appearance | 1.6 | 4.6 |
| Open page | 0.2 to 0.4 | 0.7 to 1.0 |
| Contrast of the secondary label color on the most tinted pixel, light and dark | 8.9:1 and 11.7:1 | 8.8:1 and 11.3:1 |

Load, not settled:

- The first build with the tilt drew at 60 Hz and read the noise at each pixel of the screen. A 12 second trace gave a GPU time of 29.9 ms median and 351 hitches, and the thermal state went from nominal to fair and then to serious.
- Two changes followed. The light function reads no noise below the lowest hem, which changes no pixel. The gallery draws at 30 Hz again; the sensor stays at 60 Hz.
- Three traces after the first change gave 0 to 2 hitches, but the device was hot, on a charger, and its screen was shared, so the values are not a clean measure. A trace on a cool device, at rest and with the device in motion, is necessary before a production stage.
- The last build (30 Hz, the live sensor, the device at rest) gave 1 hitch in 12 seconds, a GPU time of 1.2 ms median and 6.0 ms at the 95th percentile, and a thermal state that fell from fair to nominal during the trace.
- A unit test target cannot run on a device ("tool-hosted testing is unavailable"), and the host package build does not find the Metal tool. The filter test ran on the host in a separate package with the same two source files: 3 tests passed with warnings as errors.

Not done: the hero threads do not respond to the tilt; no module owns Core Motion for production; the privacy review of the motion read is not done; a Settings switch for the response does not exist (the gallery has a toggle).

### Audit of the whole prototype and its fixes (2026-11-28)

The audit read the code again, compared the prototype with the direction, and checked the doubtful points by calculation.

**Corrections to earlier values in this record.** The contrast values above used an opaque secondary label color. The real color has an alpha of 0.77 in light appearance and 0.65 in dark appearance, so those ratios are too high. The first parser of the hitch tables read only a part of the rows; the corrected values differ little (a GPU time of 6.7 ms and not 6.9 ms at the 95th percentile for the edge-lit build). A median GPU time near 1 ms in each trace shows that this table is not a measure of the shader cost.

**Found and fixed.**

| Finding | Fix |
| --- | --- |
| The limit of the tint in a card was a guess (0.9 of the smallest page limit), and the dark appearance did not have the strength factor of production. With the worst light behind the card, the overspend color fell to about 2:1 in dark appearance | `LumenOpticsContrast` calculates the limits from the text colors: the page limit of each color, with the veil above it, and one budget for the text area of a card. The light behind the card, the tint in the slab, and the reflection share the budget. The calculated page limits agree with the production table (0.34, 0.46, 0.56 against 0.33, 0.45, 0.53 for the surplus mood in dark appearance). The dark factor of production applies |
| The line colors used the limits of other colors | The same calculation gives their limits. The switch is off for the neutral mood, which has no line colors |
| The tilt came from two parts of gravity. A device that stands upright gave the same value for a lean back and a lean forward | The tilt is the change of two angles from the three parts of gravity (`LumenTiltAngle`), with tests for the sign and for each way to hold the device |
| Touch and scroll speed had no response | A touch on a card sends a ring through the light, bends the light under the finger for a part of a second, and plays one haptic through the Haptics switch. The scroll speed (`LumenScrollSway`) makes the rays lean and the refraction longer |
| Three reads of the light for each bevel pixel gave a color fringe that no capture showed: the channels differ by 1.8 pt at most, and the light has no detail of that size | One refracted ray |
| The loops stopped only for Reduce Motion | The gallery uses the stop conditions of production: on screen, active scene, Reduce Motion, and Low Power Mode with its notification. The motion sensor stops with them |
| A card read the light in window coordinates | A named coordinate space with the offset of the safe area |
| The share of the card color was a number | The opacity of the veil color |
| The frosted light was 10 % stronger than the light with rays | The mean of the squared rays (0.28) |
| The pool under a card is a darker band on a light page and can look like a shadow | No pool in light appearance |
| The App target made a motion manager at each evaluation of the scene | The manager is made at the first start |
| The filter and the math were in the Release build with no caller | Debug only. The Release check looks for the gallery and its launch argument |

**Checked and found correct.** The line that feeds the cards has 74 % to 80 % of the strongest light of the same column. The filter lags 21 ms to 57 ms behind a tilt. CI on `main` failed for the coverage floor (95.41 % against 95.75 %) and for a compile error in other tests, not for the prototype; the tests of the prototype passed there.

**Checks of the fixed build (2026-11-28).**

- `LumenAuroraContrastTests` has a case for the optical card: for each mood and appearance, each text color keeps 4.5:1 on the page at the calculated page limit, on the veil above it, and in a card at the calculated budget. It passed on the iPhone 18 Pro Simulator (7 tests in the suite). The 12 tests of the tilt angles, the scroll speed, the filter, and the contrast math passed on the host in a separate package with the same source files.
- The calculated budget for the text area of a card is 0.38 in light appearance and 0.29 to 0.39 in dark appearance, for the mood colors and the line colors.
- Responses, measured as the change against the same frame with no response (one fixed pattern, of 255 levels): a touch changes the first card by 3.3 in dark appearance and 1.9 in light appearance (99th percentile 15 and 9); a tilt of 0.2 and 0.3 radians changes it by 12.3; the full scroll speed changes the open page by 1.7.
- Frames during a scroll. The gallery moved its page down and up without a hand, one step for each frame, and `displayed-surfaces-per-second` of an Animation Hitches trace counted the frames. A hitch table alone does not show lost frames.

| 12 second trace on the iPhone 17 Pro Max | Displayed frames each second | Hitches | Thermal state |
| --- | --- | --- | --- |
| Today, dark appearance, scroll | 58 to 60 | 1 | Nominal |
| Curtain, dark appearance, scroll | 54 to 60 | 5 | Nominal |
| Curtain, light appearance, scroll | 50 to 60 | 4 | Nominal |
| Curtain, dark appearance, at rest with the motion sensor | 28 to 32 (the loop draws at 30 Hz) | 1 | Nominal |

  The prototype loses up to 10 of 60 frames in a second during a scroll, and the current light loses up to 2. The app draws at 60 Hz in these traces; a 120 Hz scroll is not measured.
- Reference research ran on AppLlama with two searches by meaning (finance screens with frosted cards above a light, and dark screens with panels lit from the top). The results are static screens of other products; none shows light in a slab or a tilt response, so they changed no variant. The 60fps server, which has motion, needs an authorization.

**Second independent review and its fixes (2026-11-28).** The design reviewer judged the fixed build not ready for a selection. Its findings and the changes:

| Finding | Change | Measured after the change |
| --- | --- | --- |
| In light appearance the tint makes the card darker than its page; it looks like dirt and like a pressed surface | The tint and the reflection have a part of white (0.55) on a light page | The card body is 241 to 243, 245, 249 against the page 241, 242, 246. The effect in the card is near the limit of what a person can see |
| The hard limit made a flat area and a line where the bevel ends | A soft limit: `room * (1 - exp(-a / room))` | In dark appearance the body goes from 16, 29, 44 under the lip to 16, 26, 41 at 60 pt lower |
| In dark appearance a bright outline and a glowing top lip look like Liquid Glass | A weaker hairline (0.08), a weaker gain at the bevel (0.5), a weaker rim (0.55) | The edge line is 94 to 104 against 131 to 138 before and 61 for the current card; the lip is 26 to 30 against 36 before |
| The light in the card showed the rays as vertical stripes | The frost removes the rays in 25 pt | — |
| The tilt reflection showed the rays of the page, so the card looked transparent; it was also present with no tilt | One wide band of the curtain color that moves from corner to corner; none with no tilt | A tilt of 0.1 and 0.2 radians changes the first card by 4.0 in dark appearance (99th percentile 13) and by 0.7 in light appearance |
| The ring did not look like a ring | The ring acts on the light in the slab under the soft limit and on each edge | A touch changes the first card by 4.1 in dark appearance (99th percentile 13) and by 0.7 in light appearance |
| The pool under a card was 1 to 3 levels | Removed, with its extra height of the view | — |
| The limit tested only the pure colors; a mix of two colors can be darker | The pair mixes at 0.25, 0.5, and 0.75 are in the calculation | The budget changes by 0.002 at most |
| A touch could make the top bevel the solid color for a moment | The bevel has a limit of twice the budget | — |
| Two reads of the light for the lamp direction of the rim | Removed; the sheen leans only with the tilt | — |
| Rays and Curtain look the same | Curtain has a sharper hem and a quarter of the rays | The frames still differ by 2.1 levels in light appearance and 3.4 in dark appearance: the two variants are not a real choice |

The values of the responses in the list above ("Checks of the fixed build") are from before these changes. The frames during a scroll were not measured again, and the reviewer did not see the changed build. `LumenAuroraContrastTests` did not run again after the pair mixes; the budget moved by 0.002 at most in a calculation from the token values, and the lowest budget is 0.29 against the 0.2 that the test needs.

**Conclusions of the audit and the two reviews.**

- In light appearance the light in a card cannot be clean and clear at the same time, because a color on white is only darker. The strong effect of this direction is in dark appearance. In light appearance the difference from the current look is a quiet page and a clean card.
- Rays and Curtain are one variant in practice.
- The responses to tilt and touch are clear in dark appearance and under the limit of what a person can see in light appearance.

**Light appearance: light that is brighter than white (2026-11-28).** The owner asked for another technique for light appearance, where the light in a card was near the limit of what a person can see. The cause is physical: a color above white can only make it darker. Two techniques add brightness in place of color, and the gallery has them as options of light appearance (`-light-optics-day`).

- **Paper.** The page is 4.5 % darker than the page token (233, 234, 237), a card has 85 % of the card color, and the colors of the light have 75 % of white. The light makes the paper lighter, and a white card stands above gray paper, as a cell stands above a grouped background.
- **Bright.** The light has a color that is brighter than white: `Color.exposureAdjust` with 1.2 stops, on a display with a high dynamic range, with the constrained range of `allowedDynamicRange`. The page shader and a new card shader (`lumenOpticsShine`) give only the alpha, and SwiftUI fills the color through that mask. The card part is the top line where the curtain above it is bright, a glow under that line, the band of a tilt, and the ring of a touch; it is under the content of the card. A weak tint of the first technique stays under it for a display with no range left.
- **Both.** The two together.

| Measure in light appearance (one fixed pattern) | Today | Clean | Bright | Both |
| --- | --- | --- | --- | --- |
| Lightness of the lit page against the plain page, in a capture | -2.8 | -1.5 | +1.8 | +5.9 |
| Card body against the page | 3.5 | 0.7 | 2.5 | 6.3 |
| Contrast of the secondary text on the darkest part of the card top | 5.0:1 | 5.2:1 | 5.4:1 | 5.5:1 |

- The headroom of the display that the gallery reads went from 1.2 to 2.3 when Bright was on; 2.3 is 1.2 stops. So the display did show the light above white. A capture has no high dynamic range: it clips the light to white, so it shows the lightness and not the hue or the rays of the light. Only a person at the device can judge the real look.
- In Both, a tilt of 0.1 and 0.2 radians changes the first card by 1.9 (99th percentile 13) in a capture.
- Limits: a display at its full brightness and Low Power Mode leave no range, and then the light is the weak tint. More range uses more energy; this is not measured. The hem of the curtain is a visible edge between white and gray behind the hero figure. Dark appearance has no bright layer, because light text on a brighter ground has less contrast. The lint passed; no reviewer saw these options, and no test covers them.

**Selection (2026-11-28).** The owner looked at the options on the device and selected Both for light appearance. The gallery opens with it. The options Clean, Paper, and Bright stay in the gallery for a comparison until the owner asks to remove them. Not selected yet: the form of the light and the look of dark appearance.

**One form of the light (2026-11-29).** The owner asked for one form. Four candidates ran on the device with one fixed pattern, in light appearance (the selected option) and in dark appearance. The form values are launch arguments, so a candidate needs no new build.

| Candidate | Lower edge | Decay above the edge | Part of the rays | Result |
| --- | --- | --- | --- | --- |
| A, the old Rays | 0.5 | 0.2 | 1 | In light appearance the top of the page is one white area with no rays (ray measure 0.16) |
| B, the old Curtain | 0.1 | 2.6 | 0.25 | Rays show (1.76), but the hem makes gray forms behind the hero figure |
| C, the middle | 0.3 | 1.0 | 0.6 | One white area with no rays (0.00) |
| D | 0.45 | 1.8 | 0.8 | Rays show (1.25), and the lower edge is soft. Selected |

The ray measure is the standard deviation of the column means in the strip under the status bar, in levels of 255. In dark appearance the four candidates are near each other (1.18 to 1.66). The gallery has two states now: Today (the control) and Optics.

**Cost of the bright layer (2026-11-29).** The first bright layer was too costly. It drew the page light two times and had a mask over each whole card. In light appearance a scroll then had 45 to 56 frames in a second with 267 hitches in 12 seconds, and the thermal state went to serious. Two changes: the page has one pass (the bright light, or the tint when Low Power Mode is on), and the bright part of a card is a strip of 96 pt at its top with the top line and the glow only; the band of a tilt and the ring of a touch stay in the usual range of the card shader.

| 12 second trace during a scroll, light appearance, option Both | Displayed frames each second | Hitches | Thermal state |
| --- | --- | --- | --- |
| Before the change | 45 to 56 | 267 | Fair to serious |
| After the change | 55 to 60 | 2 | Nominal |
| Today, the control | 56 to 60 | 1 | Fair |

The trace tool did not find the app process on the device after these runs, so dark appearance has no trace for the last build. Its earlier trace, on a hot device, had 55 to 61 frames and 43 hitches, which is not a clean value.

**Visual audit and its fixes (2026-11-29).** An audit of 18 device states of the last build found one layout defect and five weak points. The owner asked to fix them. The table has the measures of a capture with one fixed pattern, before and after. The chroma is the CIELAB chroma of the page strip beside the title. The ray measure here is the standard deviation of the column means of the lightness in that strip after the slow trend is removed, so its values do not compare with the table above.

| Finding | Cause | Change | Before | After |
| --- | --- | --- | --- | --- |
| A white rounded form in the middle of each light card | The bright strip of 96 pt was in the vertical center of the card, not at its top | The strip is at the top, and its glow ends above its lower edge | A step of 4 levels 63 pt below the top | No step |
| The mood does not show in light appearance | The bright color had 60 % of white, so a capture clips each channel to white; the colors of the paper tint had 75 % of white | The bright color has 30 % of white, and the paper tint has 40 % | Chroma 1.2, 0.5, 1.6 (surplus, deficit, neutral) | 2.5, 1.7, 4.4 |
| The rays are weak | The squared noise changed the light by a factor of 1.5 only | A curve gives each ray a clear edge; the light changes by a factor of 4, and its mean is the same as the light with no rays | Ray measure 0.16 light, 0.14 dark | 0.39 light, 0.28 dark |
| The dark neutral mood has almost no light | It had 40 % of its limit, as the production light has | 60 % of the limit | Chroma 6.8, ray measure 0.04 | 10.5 and 0.19 |
| The dark deficit mood looks brown | Amber and orange at a low luminance on the near-black page | The body of the light is the middle of the orange and the magenta, the top is the magenta, and the amber is only the line at the hem | Page strip (21, 15, 15), chroma 2.7 | (24, 13, 22), chroma 7.2 |
| A tilt and a touch do not show in light appearance | The band had a part of white, and the ring was only in the top of the slab and on the rim | The band and the ring keep the color of the light; the ring is a band on the front of the card also; the light of the page shifts by 16 pt at most (was 6) | Change of the first card: tilt 0.2 (99th percentile 1), touch 0.2 (1) | Tilt 1.5 (4), touch 1.6 (5) |

- Dark appearance: the touch went from 2.9 (99th percentile 11) to 4.8 (14); the tilt is 2.9 (8), as before.
- The bright color is lighter than the paper page in each mood, also when a display clips it to white (luminance 0.97 to 1.0 against 0.80), so the dark text on the page does not lose contrast. On a display with the range, its luminance is 1.4 to 1.7 times white. A capture cannot show that light, so only a person at the device can judge its hue and strength.
- In light appearance the responses stay small. The text limit of a card holds the band and the ring, and a color on white is only darker. A stronger response there needs the bright layer, which was too costly over a whole card.
- The dark deficit colors use the tokens in a different order and one mix of two tokens. A production stage must decide if the mix becomes a token.
- The changes add no read of the light function, so the cost of a frame is the same by design. No trace ran after them: the trace tool does not find the app process.
- The lint passed. No reviewer saw these changes.

**The owner at the device (2026-11-29).** The owner looked at the fixed build in light appearance and said that the light is almost not visible. Two causes:

- The light used 10 to 25 % of the alpha that its colors permit. The form of the light (the decay above the hem, the rays, the folds, two curtains) holds it there, and the old strength had a limit of 1.
- The bright color was made from the paper tint, which has a part of white already, so it had 58 % of white and not the 30 % of the value.

The changes: a strength above 1 makes the light stronger, and a soft limit holds its alpha under the smallest alpha of the three colors; the bright color comes from the pure color of the mood. The start values in light appearance are a strength of 4, the rays at 1, 35 % of white, and 1.2 stops; dark appearance does not change (its capture is the same in each pixel region that was measured). The gallery has a slider for each of the four values, and it shows a warning when the bright color is darker than the page, because the dark text then loses contrast. The owner selects the values at the device; the values above are not a decision yet.

**Color and brightness together (2026-11-29).** The owner said that the stronger light is still weak: the color is pale, the rays do not show, and the glass of the cards is weak. A capture agrees. Today's light has a channel spread of 29 to 51 levels in the top of the page; the bright light had 13 to 17, and 28 at the largest slider values, where it is one flat area with no rays. The cause: a light that is only brighter than white has one hue and clips to white, and a strength that fills the light also fills the gaps between the rays. The owner selected color and brightness together.

- The page has two layers. The first is the tint of the curtain in the pure colors of the mood (no part of white), with the alpha that the text limit permits. The second is the cores of the rays in the bright color, through a mask of a new shader (`lumenOpticsCore`); it covers only the height of the light.
- A strength above 1 fills the body of the curtain before the rays are applied, so the gaps stay dark at each strength. The rays go from 10 % to 100 % of the body (was 25 % to 100 %), and the part of the rays is 0.75 in light appearance, so a part of the color stays between the rays.
- The color changes along the curtain: a slow noise along the page width moves the light between the first and the second color.
- A card on the paper page has 75 % of the card color (was 85 %), and its bevel shows the light behind it again. The light in the slab has a gain of 6 and a fade of 200 pt in light appearance (was 4 and 150), and 35 % of white (was 55 %).
- Dark appearance keeps its strength; its rays have deeper gaps from the new range.
- Display with no range: the page shows the first layer only, which now has the color and the rays.
- The lint passed and the math tests passed (13); no reviewer saw this build.

**Folds in place of lines (2026-11-29).** The owner saw the build above and said that the light shows now, but it looks like vertical lines that flicker. A trace also showed that the second page layer costs too much. Three causes, each with a measure of a capture or of a trace:

| Problem | Cause | Change | Before | After |
| --- | --- | --- | --- | --- |
| The light flickers | The ray noise changed in its place with the time, and a steep curve made each small change a ray that appears or goes out | Time moves the folds along the curtain (about 2 pt each second); the pattern changes slowly | Change of the top of the page between two captures: 99th percentile 20 levels | 5 levels |
| The rays are lines | A ray was a function of the page width only, with a steep curve: straight, parallel, with hard sides | A ray is a fold of the curtain. The slope of a noise folds a sheet, and the light is the density of the sheet: 0.6 / sqrt((1 + 1.6 slope)^2 + 0.36). The folds change with the height, and each ray has its own length | Steepest edge 5.8 levels for each pixel | 0.9 |
| A scroll loses frames | The second page layer ran the light function on each pixel a second time | The page tint is drawn at one half of the size and the cores at one third, then made larger; the light has no fine detail | GPU median 22.4 ms, 214 hitches in 12 seconds | 1.8 ms, 19 hitches |

- The noise gives its slope with the same four hash reads, so a fold costs the same as the old ray.
- The displayed frames each second were 57 to 60 in light appearance and 55 to 60 in dark appearance. Two seconds of each trace show 41 to 46: the automatic scroll stands still at its turn, and today's look shows the same two values with 1 hitch, so they are not lost frames.
- Dark appearance had 14 hitches, and today's look had 1. The frames that draw the cards again take about 24 ms on the GPU (95th percentile); the card shader reads the light two times for each pixel at the full size. A production stage must make that part cheaper.

**Values of light appearance (owner decision, 2026-11-29).** The owner set the four sliders of the gallery at the device and selected these values. They are the start values of the gallery now.

| Value | Selected | Before |
| --- | --- | --- |
| Strength of the light | 5 | 4 |
| Part of the rays | 0.7 | 0.75 |
| Part of white in the bright color | 65 % | 35 % |
| Exposure of the bright color | 1.4 stops | 1.2 stops |

The bright color with these values is lighter than the paper page in each mood, also when a display clips it to white, so the dark text keeps its contrast. Dark appearance keeps its values; the owner did not look at it in this round.

**Dark appearance (2026-11-29).** The owner asked for the same work on dark appearance. A capture showed the same weak point: the light was a dim haze, also at a strength of 6. Top of the page: today (15, 38, 61), the optics (10, 21, 34). The cause: the form of the light (the folds, the rays, two curtains) has about one third of the alpha that the text limit permits, and the strength fills only the body of the curtain.

- A new value, the glow, moves the light to its limit. The weights of the two curtains give the part of the permitted alpha at a point; a glow above 1 moves that part to 1 with a soft limit, so the alpha stays under the alpha that the colors of the point permit. Light appearance has a glow of 1 and does not change.
- Top of the page with a glow of 2.5: (13, 29, 51); with 4: (15, 37, 63), which is the level of today. The top of the first card goes from (19, 30, 44) to (25, 47, 74) with a glow of 4; today it is (14, 22, 31). So the cards show more light than today at each of these values.
- The start value is 3. The gallery has a slider for the glow in dark appearance, beside the strength and the rays.
- **Owner decision (2026-11-29):** the owner looked at dark appearance on the device and selected the start values: a strength of 1, the rays at 0.8, and a glow of 3.
- Not measured after this change: the frames of a scroll. The glow adds no read of the light function.

**On the Overview root (2026-11-29).** The owner asked to move the selected look to the real Overview root and to make the card shader cheaper. The OpenSpec change `build-light-optics-on-overview` holds the contract and the tasks.

- The page backdrop of the Overview root draws the curtain and puts the light in the environment, and `lumenCard` draws the optical surface when the light is there. No call site of `lumenCard` changed. A sheet and a pushed page get the environment of the root, so a card also tests that it is on the root itself.
- The light takes its time from the loop clock of the aurora (`LumenLoop`), so it continues from the same frame after a sheet. A card gives its frame in window coordinates.
- Reduce Transparency and Increase Contrast keep the opaque card and the calm aurora. The Overview root in a regular width (an iPad at its full size), each other root, a pushed page, and a sheet keep the current light and veil.
- An independent review found two defects, and both are fixed. The optics also applied to the Overview root on an iPad, which no check covered; they apply in a compact width now. The hue of a tile was above the optical surface and not in the text limit; an optical card draws no hue. The review also found a step in the light of a card where the fold noise starts, a lean of the folds that could jump after a stop, and a test that read the flag of the recipe; the folds now start over a range of the detail, the lean uses the loop clock, and the test calculates the luminance.
- The responses to a tilt and to a touch are not on the Overview root. The gallery keeps them.
- A capture of the Overview root on the device in light appearance shows the curtain, the paper page, and the tint in the top of the first card.

Cost of a frame, from 12 second traces of the gallery during an automatic scroll. The values change much from trace to trace, so a single trace is not a result.

| Build | Appearance | Hitches in 12 seconds |
| --- | --- | --- |
| Today's look | light | 0 and 1 |
| Optics, before this stage | light | 19 |
| Optics, card in two views (the inside at one half of the size, the bevel band at the full size) | light | 118 |
| Optics, no fold noise where frost removes the rays | light | 12 and 15 |
| Optics, before this stage | dark | 14 |
| Optics, no fold noise where frost removes the rays | dark | 8, 22, and 37 |

- The card in two views was worse, because each card then has one more pass off the screen. It is not used.
- The shader reads no fold noise where frost removes the rays, which is most of a card. The light there has the mean of the folds.
- A scroll keeps 55 to 60 displayed frames in a second in each trace. The frames that draw the cards again take 20 to 29 ms on the GPU (95th percentile), so the cost of the card shader stays an open point.
- Checked on the Overview root itself, on the iPhone 17e Simulator with a touch tool: dark appearance, a scroll, a pushed page, a sheet, Increase Contrast, Reduce Transparency, and Reduce Motion; and a regular width on the iPad Air Simulator, which keeps the aurora. A Simulator has no range above white, so the bright cores have a check on the device only. Not checked: a trace of the Overview root during a scroll, because the device takes a capture but no touch.

**The scroll lean is removed (2026-11-29).** The owner looked at the Overview root on the device and said that the light jumps to each side during a scroll and is not native. The owner then named what moves: the folds of the page light go to a side that depends on the direction of the scroll, mostly in light appearance.

- The cause was the scroll response: the folds leaned with the speed of the scroll, up to 180 pt at the top of the curtain at the full speed, and the speed of a finger changes its value and its sign. The light draws 30 times in a second, so each change was a step. The speed of the scroll was the only scroll input of the page light.
- The lean is removed from the shaders, the responses, the gallery, and the tests, with the stretch of the refraction at the edges. The page light now has no input from a scroll. It stays in place while its page scrolls, as section 9 states for the aurora, and the response to a scroll is the card that moves under the light.
- Limits of the measures. A first measure, the sideways match of the light under the status bar between video frames of the Simulator, gave moves of up to 27 pt; it was wrong, because content passes under the status bar during a scroll, and the same measure gave similar values after the lean was removed. A second measure, the light in the page margin beside the cards, did not show the lean in dark appearance on the Simulator before the change (median change of one frame 0.00, 90th percentile 0.08 levels), and it can see a move (10 seconds of drift change it by 3.9). So the Simulator with a synthetic swipe did not reproduce what the owner saw on the device, and the owner's observation is the evidence for the cause. The device takes no touch from the tools and is not a video source, so no measure of the device exists.
- In the gallery during its automatic scroll, the light in a moving card changed in each video frame (60 frames in a second), so a card does not keep an old light between the draws of the page light.
- The owner checked the build without the lean on the device (2026-11-29): the folds stand still during a scroll in light appearance.

**Tilt and touch on the Overview root (2026-11-29).** The owner asked for the two responses on the real screen. The OpenSpec change `add-light-optics-tilt-and-touch` holds the contract.

- Tilt: `NativeLightOpticsMotion` in the App target left the DEBUG condition. The app puts one reader in the environment, and the page of the light optics starts it only while the optics are active and the loop runs. The values are the gravity vector and its time; the responses object keeps two filtered angles in memory.
- Touch: a long press of 0.12 seconds with a limit of 10 pt of movement, beside the other gestures of an optical card, sends the ring from the point of the finger. The start of a scroll sends no ring, the action of the card runs as before, and no haptic is added. A press does nothing while the light stands still. The first build sent the ring when a tap ended; on the Simulator a tap on the Cash flow card opened its page at once, so the ring had no time to show, and the ring moved to the hold.
- The privacy review passed with notes: no permission and no usage description for device motion, no required-reason API, no stored, logged, or sent value, and the reader is not in the Mac target or an extension. The gallery ran the same read on the device with no usage description, which agrees. One note is fixed: the reader keeps the samples closure of each page that started it (see the review below). One note is not from this change: the scenario "Privacy declarations" of the shell contract says that the manifest declares no collected data, and the manifest declares six types.
- Not built: a Settings switch (Reduce Motion stops the responses), a response of the hero threads, and the responses in a regular width.
- An independent review and a check on the Simulator (2026-11-30) found three defects in the first build, and each is fixed. First, the SwiftUI long press gave its value when the finger went down, so each tap and each start of a scroll sent a ring. Second, the drag gesture with no minimum distance, which gave the point, stopped the scroll: on the iPhone 17e Simulator a swipe that started on a card did not move the page. The card now has a system long press recognizer (`UILongPressGestureRecognizer` through `UIGestureRecognizerRepresentable`, 0.12 seconds, 10 pt) that works together with each other recognizer; it gives the point when the hold starts and takes nothing from the scroll or the button. Third, the stop of one page stopped the shared reader for each page; the reader now keeps one closure for each page and stops Core Motion when the last page stops.
- On the Simulator with the fixed build: a swipe that starts on the Week card scrolls the page up and down, a tap on the Week card opens its page, and a hold on the Daily average card shows the ring in the difference of two captures; three seconds after the release the ring is gone.
- The review also noted that the loop of the page light does not stop in a serious thermal state, as the loop of the hero does. That was not changed then; the record of 2026-12-01 below changes it.
- The owner checked the fixed build on the device (2026-11-30): the tilt, the ring after a hold on a card, and a scroll that starts on a card work.

**Aurora in a lit sky (2026-11-30).** The owner looked at the light on the device and said that the blue streaks can look like defects of the display: bright long bands. The owner asked for more of a background, more fill, and the structure of an aurora in the sky.

- The cause: the form drew each ray as the density of a folded sheet, a few bright soft streaks on a dim body, and the glow of dark appearance moved those peaks to the limit. Nothing filled the sky between them.
- The new form has three parts. A glow of the sky: a wide soft field from the top of the screen, with a color that changes slowly along the width (35 % of the light). Two bands: each has a bent lower edge of about 34 pt, is brightest above it, and fades to the top; the second band is 67 pt lower. Rays: a fine texture of two noises with cells of 30 and 12 pt and a small contrast, in place of the density of a sheet.
- In light appearance the color brighter than white was first the whole band, which a capture shows as wide white areas; it is now only the part of a band just above its lower edge, as in an aurora.
- Start values: the lower edge 0.08, the decay 3, the level of the first band 0.45 in dark appearance and 0.42 in light appearance, the contrast of the rays 0.9 and 0.4, the part of the rays 0.8 and 0.5, the part of the band with no areas 0.6. Each is a launch argument, so a variant needs no build.
- The weights of the bands and the glow sum to 1, so the alpha of the light stays under the alpha that its colors permit, as before. The contrast tests ran again for this form on 2026-11-30 and pass.
- Captures of the gallery and of the Overview root on the device show a filled sky in dark appearance in each mood and bright ribbons above a colored glow in light appearance. The owner looked at this form on the device (2026-11-30) and said that it looks like an aurora.
- The values of light appearance that the owner selected (strength 5, exposure 1.4 stops, 65 % of white) stay. The part of the rays went from 0.7 to 0.5, because the texture has a different meaning in the new form.

**Cost of the aurora form (2026-11-30).** The aurora form went to `main` with no trace on the device. A trace of the Overview root on the iPhone 17 Pro Max then showed a hot device and a frame that the GPU did not finish in time.

| 12 second trace | GPU time of a frame, median | Hitches | Thermal state |
| --- | --- | --- | --- |
| Overview root at rest, aurora form | 48.9 ms | 270 | Serious |
| Gallery with an automatic scroll, aurora form | 30.9 ms and 35.4 ms | 323 and 379 | Serious |
| Gallery, the old light and veil (control) | 3.4 ms | 1 | Serious |
| Gallery, the fold form (2026-11-29) | 4.4 ms | 15 | Nominal |
| Overview root at rest, with the profile | 13.5 ms | 3 | Nominal |
| Gallery with an automatic scroll, with the profile | 5.2 ms | 1 | Nominal |
| Gallery, the old light and veil (control) | 3.7 ms | 0 | Nominal |

- A trace of 60 seconds of the Overview root, which the owner was asked to scroll, showed 24 to 29 displayed frames in each second and 1649 hitches: each frame was late. It does not show if a scroll was in it, so it is not a result for a scroll.
- The cause is the form, not the heat: the control has the same time in the two thermal states. The aurora form read 13 noises for each read of the light (four along the width and two of the rays for each band, and one for the tone of the glow), and a pixel of a card reads the light two or three times. The fold form read much less.
- The fix keeps the form. The bend of the hem, the scale of the color, the bright and dim areas, and the tone of the glow depend only on the place along the page width and on time. Swift now calculates them one time for a frame, as a table with a row for each 4 pt (`LumenOpticsProfile`), and gives the table to each shader (`Shader.Argument.floatArray`). A pixel reads two rows and makes a line between them. The noise of the rays stays in the shader. The responses object of the page keeps the table of the last frame, so the page and each card share one calculation; the time of the table moves in steps of 1/30 of a second.
- The look is the same: on the Simulator, with a fixed seed and no motion, the mean difference between a capture before and after is 0.14 levels of 255 in light appearance and 0.09 in dark appearance, and 0.09 % of the values differ by more than 2 levels (the clock of the status bar).
- The tilt has no part in the cost: the gallery with the tilt and with no tilt had the same time.
- Not known: the part of the hero and of the other content in the 13.5 ms of the Overview root at rest. The phone was hot before the first trace; the long run of the app with the expensive form is the probable cause, and this was not measured. The scroll by hand is in the next record.
- The loop of the page light does not stop in a serious thermal state. With the expensive form this let the heat and the late frames continue. The record of 2026-12-01 below changes this.

**Scroll of the Overview root (2026-11-30).** The owner scrolled the Overview root by hand on the iPhone 17 Pro Max during two traces. The phone was in a serious thermal state in each trace of this record, but one.

| Trace | Hitches | GPU time of a frame, median | Main thread busy |
| --- | --- | --- | --- |
| Debug build, scroll by hand, 50 seconds | 1295 | 6.8 ms | 84 % |
| Release build with the chart correction, scroll by hand, 25 seconds | 746 | 32.7 ms | 42 % |
| Release build at rest, 25 seconds | 2 | 12.3 ms | 32 % |
| Release build at rest, 12 seconds, fair thermal state | 11 | 3.1 ms | 47 % |
| Gallery with an automatic scroll, the aurora form with the profile, 12 seconds | 2 | 4.1 ms | not read |
| Gallery with an automatic scroll, the old light and veil (control), 12 seconds | 1 | 3.4 ms | not read |

- In the Debug trace the main thread was the limit: 1197 of the 1295 hitches name an expensive update of the app. The time profile of the main thread gives three parts: the daily chart 30 %, the display of the layers that have a shader 22 %, and the profile table of the light 12 %.
- The daily chart was the largest part and is not a part of the light. The overlay of the outlier breaks reads the chart geometry, so SwiftUI runs its content again for each frame of a scroll, and that content calculated the upper limit of the scale again for each day. The overlay now gets the limit and the outlier days before the geometry reader (`NativeOverviewDailyChart+Columns.swift`). In the Release trace of a scroll the chart is 0.5 % of the main thread time. `./tools/test-ios.sh ui VeyrandiUITests/NativeOverviewTests/testOverviewChartModeAndCustomizationSurviveRelaunch` passes with the correction.
- The profile table is cheap in a Release build: 0.25 ms for a calculation and 0.6 % of the main thread time in a scroll. The 12 % was a property of the Debug build.
- In the Release trace the GPU is the limit: 693 of the 746 hitches name expensive GPU work, and the display showed 25 to 52 frames in each second.
- The gallery did not show the cause. In the gallery, with an automatic scroll and in the same thermal state, the aurora form and the old light have almost the same GPU time and the same count of hitches. The first conclusion from this, that the light was not the cause, was wrong: the next record shows that the card light is the cause on a long page.
- The GPU time of a frame at rest is not a measure of the work of the app. In the Release trace at rest in a fair thermal state it went from 1 ms to 18 ms after 6 seconds, while the main thread did the same work at 30 frames in each second. The power state of the GPU is the probable cause. Compare the count of hitches at rest, and the GPU time only between traces that have the same frame rate.
- A Debug build gives a wrong picture of the main thread. Record a scroll of a screen with a Release build.
- A trace of 25 seconds in which the owner did no scroll is the "at rest, 25 seconds" row. The trace files were deleted to make room on the disk; the exported tables stay in `.local-output/lumen-audit/` of the main checkout.

**Card light outside the viewport (2026-11-30).** A Debug build got an automatic scroll of the Overview root (`NativeOverviewScrollProbe`, [testing](../testing.md#physical-device)): the offset of the page is a function of the clock, so a trace gives the GPU time for each place on the page, and no hand is necessary. Each trace of this table is the Overview root of the example book on the iPhone 17 Pro Max, with a travel of 3400 pt.

| Trace | Thermal state | GPU time of a frame, median | Hitches |
| --- | --- | --- | --- |
| As built, 283 pt for each second, 26 seconds | Serious | 41.6 ms | 662 |
| The light optics off (the old light and veil), 14 seconds | Serious | 3.8 ms | 10 |
| The page light on, each card with the plain veil, 14 seconds | Serious | 6.0 ms | 10 |
| No block below the lead, 14 seconds | Serious | 4.9 ms | 2 |
| With the correction, 283 pt for each second, 26 seconds | Fair | 5.0 ms | 37 |
| With the correction, 850 pt for each second, 14 seconds | Critical | 6.1 ms | 19 |
| With the correction, at rest, 12 seconds | Serious | 5.8 ms | 0 |

- The cost was the same at each place of the page: 35 ms to 51 ms in each band of 250 pt. Thus no single element was the cause.
- The cause was the light of the cards that are not on the screen. The page is 3600 pt long, more than four screens. The light of a card changes in each frame: the time moves it at 30 frames in each second, and a scroll changes the frame of the card. SwiftUI drew the two shader layers of each card of the page for each frame, also for a card outside the screen. The cost thus went with the length of the page and not with the screen.
- The gallery has a short page and few cards, so it did not show this cost. It is not a control for a root.
- The correction: a card draws its light only while it is in the viewport of its scroll view or less than 40 pt from it (`LumenOpticsReach`). The visual effect of the pane reads the bounds of the scroll view in the same pass as the frame of the card, turns the shader off, and makes the layer clear. No state changes and no view is made again, so a card that comes into the viewport has its light in the same frame. With no scroll view the card draws the light.
- A first form of the correction kept the result in a state value and replaced the pane with a plain shape. The GPU time fell to 4.5 ms, but 288 hitches of 304 in 26 seconds came from the main thread, which made the views of a card again at each change. It is not used.
- With the correction the GPU time is that of the old light, and the hitches that stay name an expensive update of the app and not the GPU: 35 of 37 and 19 of 19. These are traces of a Debug build, where the main thread is slow.
- Captures of a scroll at 850 pt for each second show each card at the edge of the screen with its light (`.local-output/lumen-audit/cull-mid-all.png` in the main checkout).
- The owner scrolled the Overview root of a Release build with the correction by hand on the device and confirmed that the scroll is smooth (2026-11-30). No trace of that scroll exists, and no trace in a nominal thermal state. A trace with the loop of the light stopped had 149 hitches in 14 seconds with a median GPU time of 3.0 ms; this was not examined. A switch that hides the tab bar was not verified on the screen, so its trace is not a result.
- The phone went to a critical thermal state after one hour of traces with the expensive form.

**Cross-fade of a mood change (2026-11-30).** A check before the archive of the Overview change found that the curtain did not change in a cross-fade. The curtain that goes out and the page color are in one `ZStack`, and SwiftUI puts a view that goes out below the others, so the page color hid it: for one frame the page had no light, and then the new curtain came in. The curtain now has a z index above the page color. A video on the Simulator shows the two curtains together during the change from a surplus month to a month with no record. The same change of a card was not examined in the video.

**Stop of the page light in a hot device (2026-12-01).** The owner decided that the loop of the page light stops in a serious or critical thermal state, as a hero loop does.

- `LumenPageBackdrop` reads the thermal state when the page is made and at each `ProcessInfo.thermalStateDidChangeNotification`. `LumenLoop.Conditions` is the one rule of the page light and of a hero loop, and the thermal state is its sixth stop condition.
- The light stays visible and still. On the Overview root the curtain, the light in each card, the tilt response, and the touch response stop with it, because each of them reads the one value of the page.
- The touch on the hem did not check that the light moves, so a hold on it kept a ring for the time after a stop. It now has the check of a card. This also corrects the same case in Low Power Mode.
- A stop puts the tilt at rest, so the light of a tilted device moves a small distance one time at the stop. A stop for Low Power Mode or for the scene does the same. This is not changed.
- The DEBUG gallery ignores the thermal state for the page light and the cards; a hero band in one of its sample cards stops. A trace of the Overview root in a serious state now shows the still light, so the trace table of 2026-11-30 above cannot be repeated in that state.
- Checked on the iPhone 17e Simulator with the thermal pressure level of the system ([testing](../testing.md#lumen-hero-kit-coverage)): at the nominal level 6.7 % of the samples of two captures change, at the heavy level no sample changes in five seconds and the light is visible, and after the return 7.1 % change.
- Not checked on a device: no command sets the thermal state of the iPhone from this session. `devicectl` has no such command, and Xcode gives only click access.

**Cost of the loops at rest (2026-12-01).** On the iPhone 17 Pro Max in a nominal thermal state, the page light of the Overview root with its cards uses 21.6 % of one core at rest, and the hero loop uses about 25 % more. On the Analytics, Capital, and Planning roots the page light uses about 7 %. The [integration record](lumen-elements-integration.md#11-device-gates-2026-12-01) has the traces and the cause: the Overview page is one stack that is not lazy, and each card has its own loop. It is a probable part of the cause of the heat of 2026-11-30; that is not measured. The hero loop of the Overview root was corrected the same day: it uses 16 % to 17 % alone, and the two loops use 30 % to 37 % in place of 41 % to 46 %. The cause was layout in the closure of the hero timeline, not the page stack. The page light is not changed.

**Cost of the page light of the Overview root (2026-12-01).** A second set of traces the same day gave the cause of the cost of the page light and a correction; the [integration record](lumen-elements-integration.md#correction-of-the-page-light-2026-12-01) has each trace. The loops of the cards that are not on the screen were not the largest part. The light of the one card on the screen changes a layer in the scroll content, and SwiftUI then examined the layer of each view of the page for each frame (3.5 % of one core), because the page is not lazy and a card had no group. The content of a card is now one geometry group, and a card that does not draw makes no shader arguments. At rest in a nominal thermal state the page light with its cards uses 17.2 % to 17.9 % in place of 19.9 % to 23.0 %, the hero loop 13.0 % in place of 16.4 % to 16.8 %, and the two loops 27.7 % in place of 30.5 % to 31.1 % (each at 30 frames each second). The picture did not change: 0.02 % and 0.04 % of the samples of two device captures with a fixed pattern differ. No shader changed.

- The light alone shows 60 frames each second in about one of three launches, because the timelines of the cards do not start with the timeline of the page light; this costs 4 to 5 points. It is not fixed. One observable clock for the page was tried and gives one phase, but its cost is the same as the cost it removes.
- The draw of the four shader layers of the light (5 % to 6 %) and the profile table (0.7 %) are not changed.

**One clock for each page (2026-12-01).** The owner selected one clock for the light and each hero loop. A page has one `LumenClock`, which one timeline of 30 frames each second moves; the optics light, each card, and each hero loop read it. Before, each loop had its own timeline, and in about one launch of three the display showed up to 60 frames each second, which cost 4 to 6 points of one core on the Overview root. With one clock, 9 traces on four roots showed 30 frames each second, and the cost at 30 frames each second is the same as before. The [integration record](lumen-elements-integration.md#one-clock-for-each-page-2026-12-01) has the traces.

**Open cases of the Overview light (2026-12-01).** Five cases of the Overview root had no evidence. A Debug build with two new launch arguments ([testing](../testing.md#physical-device)) gave it. The Simulator is the iPhone 17e; the device is the iPhone 17 Pro Max with an optimized Debug build.

- **A change from a surplus month to a deficit month, and the cross-fade in the cards.** A prepared book has December with a surplus and November with a deficit. With the time of the mood change multiplied by 8, a capture each 0.9 seconds shows the page light and the light of a card go from the first color to the second in the same steps, in light and in dark appearance. The mean color of a region of the page went from (217, 229, 233) through (224, 228, 228) to (233, 226, 220), and that of a card from (235, 246, 247) through (239, 241, 240) to (250, 242, 235). No capture shows a page or a card with no light. In the middle of the change the card is 1 to 3 levels nearer to the page color than a linear mix, because two layers change their opacity. The hero, the amount, and the sentence change at once; only the light takes the 0.9 seconds.
- **The change at its normal speed was not judged.** In a video of the Simulator the picture did not change for 0.4 seconds during the month change; the host had a load average of 48 at that time. This is not evidence for a device.
- **Low Power Mode.** On the Simulator, with the state of the system set, the light and the hero stop: no sample of 170,819 changes in 5 seconds, against 5.4 % before and 6.7 % after. The page keeps the weak tint and has no bright part of the curtain, as the design says. Not checked on a device.
- **A scroll of a cool device.** One travel of the full page down and up in 26 seconds, in a nominal thermal state and light appearance: 60 frames each second, 6 hitches with 104 ms in total (4.0 ms for each second), a median GPU time of 6.4 ms, and 43.5 % of one core. The probe scroll draws 60 frames each second; a scroll of 120 frames each second is not measured.
- **The same scroll of a warm device has many hitches.** The device went from nominal to fair and to serious in about 12 minutes of scroll traces, while it charged. In a fair state the scroll had 39 and 74 hitches (25 and 47 ms for each second). In a serious state three traces had 3, 62, and 61 hitches. Each hitch is one frame of 16.7 ms. The cause was not examined; the system limits the processor of a hot device.
- **Dark appearance on the device.** The captures of the top of the page and of the page at an offset of 1,500 points show the curtain, the light of each card, and readable text. At rest the two loops use 32.3 % of one core in a fair state, the same as in light appearance. A scroll in dark appearance had 39 hitches in a fair state and 3 and 61 in a serious state, which is the range of light appearance in those states. The appearance came from the override argument and not from the system setting.
- **The stop of the light in a hot device, on the device.** The traces put the device in a serious thermal state. At rest in that state, two captures with 2 seconds between them have no changed sample of 217,800, a trace of 6 seconds has no displayed frame, and the light is visible. This closes the open point of the record above.

**Open parts of the tilt and the touch (2026-12-01).** The list of open parts below had five lines about the tilt and the touch. A comparison with the code gave their real state, and the owner decided the parts that were open. The OpenSpec change `complete-light-optics-tilt-and-touch` holds the contract.

- Three lines were old. A touch that starts a scroll sends no ring since the system long press of 2026-11-30. The App target owns Core Motion since 2026-11-29, and the privacy review of that date passed. The hero threads respond to the tilt: `LumenOpticsPage` gives the motion source of the app to its responses object, and the hero of the Overview root reads that object, so the highlight band shows there since 2026-11-29. ADR 0019 and the Lumen foundation said that no root gave a live tilt; the code was different. The owner decided that the band stays.
- Settings has the switch "Tilt and touch effects" in the Appearance group below Haptics, on by default. It is one Boolean of the device preferences. While it is off, the page starts no motion reader, a hold sends no ring, and the tilt is zero, so the band of a card and of the hero is not drawn. The light continues to move. This replaces the "Tilt effects" switch of the elements plan (2026-11-28), which stopped only the tilt.
- The tilt used the axes of the device. An iPhone that keeps a compact width in a landscape orientation, and an iPad window in a compact width, have the light optics, and a tilt to a side moved the light up and down there. The reader now gives the interface orientation with each sample, and the responses turn gravity about the screen axis before they calculate the angles. A test gives the gravity of an upright device in each of the four orientations and a lean to the right side of the screen, and gets the same tilt.
- A slow start is still a hold: a finger that stays for more than 0.12 seconds and then moves the page sends a ring. The contract names a finger that moves at once, so this is not changed.
- The DEBUG launch argument `-overview-probe-tilt` ([testing](../testing.md#physical-device)) holds a tilt on the Overview root, because a Simulator has no motion sensor.
- Checked on the iPhone 17 Simulator (iOS 27.0) with the example book and a held tilt. The measure is the mean luminance of the hero in 12 columns across its width. The hero has its own wave of light, which moves across the width and changes a column by 5 to 7 levels of 255, so one capture is not a measure. The measure takes the lowest value of each column in ten captures, which removes the wave, and compares it with the same value of the hero with no tilt.
- With a tilt of 0.3 to the right, the columns between 67 % and 83 % of the width are 8.6 and 8.1 levels brighter, and the two columns next to them 5.3 and 3.1; each other column differs by 2.4 levels at most. The center of the band for that tilt is 75 % of the bundle. In a mean of three captures the same tilt to the left gives 10.9 and 11.1 levels between 17 % and 33 %, where the center is 25 %.
- With the switch off and the tilt argument still present, the hero has no band: the two columns of the band differ by 0.5 and 0.6 levels, and no column by more than 2.5. With the switch on again they differ by 8.3 and 8.4.
- A tilt of 0.45 to the right moves the mean color of the right foot of the chart card from (246, 247, 249) to (235, 245, 245), the tint of the curtain. With the same tilt to the left, the left foot of that card does not change; the light at that side has almost no color in this pattern, and this was not examined.
- A hold of 1.4 seconds on a card with the switch off changes 4.65 % of the samples of the screen between two captures, and a pair with no touch changes 4.67 %. With the switch on, the same hold changes 10.52 %, against 4.87 % with no touch. An AXe tap does not move a switch of this system; a touch with a delay of 0.15 seconds does.
- A scroll that starts on a card moves the page. The captures did not show whether a ring starts with it: the page moves below the same pixels. The recognizer of 2026-11-30 is not changed.
- The privacy review of the change passed: no usage description, no permission, and no new required-reason API (the manifest of the app declares `UserDefaults` with the reason `CA92.1`); no motion or orientation value is stored, logged, or sent; the reader stays in the App target. One note is not changed: a page that leaves with no `onDisappear` call leaves its place in the reader.

**The tilt on the device (2026-12-01).** The iPhone 17 Pro Max, an optimized Debug build of `main` with the change above, the example book with a new store for each launch, light appearance unless noted, a nominal thermal state. The measure is the one of the Simulator record above: the lowest value of 12 luminance columns of the hero in six captures, one each second, against the same value with `-overview-probe-tilt 0`, which reads no sensor and draws no band.

- **A defect, found and fixed.** A device that lies still on a table had a band at full strength in the middle of the hero: the middle columns were 8.2 to 12.1 levels of 255 brighter than with no tilt response, in two series. The band was drawn for each lean that is not exactly zero, and the lean of a still device is small but not zero; the rest pose moves it to the middle. Thus the contract "no tilt, no band" was not met on a device, and the Simulator did not show it, because it has no sensor. The band now grows with the size of the tilt (full at 30 % of the tilt range, as the band of a card is stronger with a larger tilt), and below 2 % of its strength it is not drawn (`LumenHeroBand.presence`, ADR 0019).
- With the correction, a still device has no band: each column is within 1.6 levels of the hero with no tilt response, in two series. A held tilt of 0.3 to the right makes the columns between 67 % and 83 % of the width 7.9 and 6.8 levels brighter; to the left, the columns between 17 % and 33 % 11.6 and 10.5 levels brighter; in dark appearance to the right, 9.0 and 10.3 levels.
- **Cost at rest**, 12 second traces of the Overview root, nominal thermal state, no hitch in any trace:

| Build | Tilt | Frames each second | App, % of one core |
| --- | --- | --- | --- |
| Before the correction | No tilt response | 30 | 28.8 and 25.2 |
| Before the correction | Live sensor, still device | 60, and 41 to 30 | 30.0 and 28.3 |
| Before the correction | Held tilt of 0.3, no sensor | 30 | 27.5 |
| With the correction | No tilt response | 30 | 25.9 and 25.9 |
| With the correction | Live sensor, still device | 60 down to 41, and 30 | 29.7 and 25.5 |

- While the band is drawn it moves 60 times each second, so the screen shows 60 frames and the app uses about 4 % of one core more. With the correction a still device stops the band; in one of two traces it moved for the first seconds after the launch, while the rest pose of the sensor settled, and the band had a strength that no capture shows. The sensor read alone costs no measurable part. A device in a hand always has a small tilt, so the band moves there; that cost is the cost of the response.
- A held tilt (`-overview-probe-tilt 0.3`) draws the band and does not move it, so its trace shows 30 frames each second; it is not a measure of a live tilt.
- Tools: on the device, the launch argument `-native.tiltAndTouchEffects <66616c7365>` did not turn the switch off, although the same argument does on the Simulator and on the Mac; the cause was not examined, and `-overview-probe-tilt 0` was used in its place. A `-native-test-store` identifier that was launched many times opened the first launch screen (Currency) on the device; a new identifier for each launch fixed it.
- **The owner checked the build with the correction on the device by hand (2026-12-01):** a tilt to each side moves the band of the hero to the side of the tilt, a device that lies still has no band after some seconds, and with the Tilt and touch effects switch off in Settings a tilt and a hold on a card change nothing while the light moves. Not checked: the landscape orientation. The iPhone 17 Pro Max has a regular width there and shows no light optics, so it needs an iPhone that keeps a compact width or an iPad window in a compact width.

**Cost of the hero band (2026-12-01).** The band draws 60 times each second while the tilt is live, and in dark appearance it draws the thread layer two times. The DEBUG argument `-overview-probe-tilt-period` swings the held tilt from one side to the other in the given seconds, so the band moves in each frame. Traces of 12 seconds at rest on the iPhone 17 Pro Max, optimized Debug build of `main` at `67346f071`, nominal thermal state, the example book in a separate test store, a tilt of 0.3 with a period of 3 seconds:

| Overview root | No tilt | Swinging tilt |
| --- | --- | --- |
| Light appearance, the two loops | 28.0 % and 30.7 % (60 frames each second) | 26.8 % (30 frames each second) |
| Light appearance, the light only | 20.2 % | 17.8 % |
| Dark appearance, the two loops | 31.2 % (43 frames each second) | 29.8 % (60) and 28.7 % (30) |
| Dark appearance, the light only | 14.2 % | 14.6 % |

- The band adds no cost that these traces can show: each value with the swinging tilt is in the range of the values with no tilt. The spread of one case is 2 to 3 points, and the phase of the hero loop and of the light (30 or 60 displayed frames each second) is a larger effect. With the hero loop stopped, the band also stops, so the rows "the light only" give the cost of the tilt in the shaders of the light, which is also in the noise.
- A held tilt that does not move gave the same result in a series before: 27.6 % against 28.0 % and 28.2 % with the two loops.
- Two traces of the series are not used: one showed 10 frames each second and 0.7 % of one core, one 7.9 % in dark appearance; the cause was not examined.
- Not measured: a tilt from the motion sensor of a hand, which also runs the filter of the tilt at the rate of the sensor.
- Note from the record "The tilt on the device (2026-12-01)" above: the column "No tilt" of this table is a still device with the live sensor. Before the correction of that record such a device drew the band in the middle of the hero at 60 frames each second, so that column is not a hero with no band. `-overview-probe-tilt 0` gives a hero with no tilt response.

**Not fixed.**

- The corners of the card shader are circular.
- Each card has its own loop.
- The shaders of the prototype are in the Release shader library, because a shader file has no Debug condition.
- The noise has no copy in Swift.
- The gallery is a page with synthetic content, not the Overview root.
- The responses in a regular width: an iPad at its full width and a large iPhone in a landscape orientation have no light optics, so they have no tilt and no ring.
- The device checks of the record of 2026-12-01 above ("Open parts of the tilt and the touch") are not done.

## Limits of this evidence

- The device evidence of 2026-11-28 is one screen: the Overview root in light appearance. The records of 2026-12-01 above add dark appearance, a scroll, and the other roots at rest. `devicectl` can launch the app and capture the screen; it cannot tap, so a month change was seen only on the Simulator.
- Extended dynamic range for the output of a SwiftUI shader is not confirmed.
- The privacy review of the device motion read was done on 2026-11-29 and again for the change of 2026-12-01 ([ios-privacy](../../.agents/skills/ios-privacy/SKILL.md)); the records above have the results.
- No frame time, energy, or temperature value exists for a shader on each card. A prototype on the device must measure them.
- The effect of refraction under text on the contrast is not measured. The text floor stays 4.5:1.

## Sources

- The three reports and the three scripts in the table above.
- Apple, `layerEffect(_:maxSampleOffset:isEnabled:)`, `Shader`, `Glass`, and `Image.DynamicRange` documentation (Xcode documentation search, 2026-11-28).
- [Shader motion research](shader-motion-research.md) of 2026-10-17, which rejected a gyroscope parallax on covers. The owner request above reverses that verdict for the light and the veil only ([section 10](spec/10-motion-and-feedback.md)).
- Device screenshots: `.local-output/lumen-audit/` (local only).
