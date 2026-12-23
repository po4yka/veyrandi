# Drawing technique

This file tells a worker how to draw the layers of an icon document with Python and SVG. It gives the numbers that worked and the numbers that failed, and a checklist to run before a drawing goes to a panel or to the owner. The owner decisions are in [Owner rules in force](owner-rules.md). The Apple rules and the renderer facts are in [Apple rules, Icon Composer and the renderer](icon-composer.md). The protocols are in [Working method](method.md). The history of each number is in [History of the primary icon](history-primary.md) and [Exploration of the alternate icons](history-alternates.md).

## How to read the statements

Four kinds of statement appear in this file. Each statement names its kind.

- An owner decision has the owner's Russian words in quotation marks, an English gloss in parentheses and the date.
- A measured finding comes from a panel, an audit or a render. It has its numbers. Panel numbers are relative: the judges worked from images, and they said that their hex and pixel values are estimates.
- A tool fact comes from a command, a script or a document. A tool fact can change with a new Xcode.
- An inference is a reading of the coordinator or of a writer of this guide. It says "inference".

A panel verdict is not an owner decision. Where two sources disagree, the text gives both with their dates and says which one is newer or stronger. The checks that were never done are in [What was never verified](#what-was-never-verified).

## Generator structure and SVG layers

### Toolchain and canvas

- Write each layer with a Python script that uses only the standard library. No image library was installed in the research shell, and none is needed.
- Draw on the 1024 px canvas. Each SVG file has `width="1024" height="1024" viewBox="0 0 1024 1024"`. The artwork is square and unmasked. The system draws the mask of the tile.
- Write `icon.json` with `json.dump(indent=2)`. Write SVG as plain text.
- Render a layer to PNG with `resvg` at a fixed size, or with `rsvg-convert -w 1024 -h 1024`. Use `magick` (ImageMagick 7) for sheets, crops and resizes.
- Render a document with `ictool`. The binary is inside Icon Composer. `xcrun ictool` is a shim for `actool` and rejects `--export-image`. The full command is in [Apple rules, Icon Composer and the renderer](icon-composer.md).
- Render small sizes at the real pixel size with `ictool --width N --height N`. A 1024 render that is shrunk later gives a dark fringe in Clear at 87 and 60 px that the real render does not have. The shrink with Lanczos is not the iOS downscaler either. (tool fact, 2026-12-05)

### Structure of a generator

1. Put the palette, the geometry and the weights in named constants at the top of the script. Name each constant (for example `R` for the coin radius or `P` for the pitch). Place nothing by eye. The owner asks for the system of axes, centres, ratios and tangencies in numbers first.
2. Read the knobs from environment variables (`W`, `FIN`, `FOUT`, `HEAD`, `SCALE`, `TAIL`, `DX`, `DY`, `MFLOOR`, `MFADE`, `GLASS`). One command then makes one variant. The Spindle was tuned in four quick renders on 2026-12-06 in this way. The first render used the generator defaults (W 17, head 0.95, fades 110 and 130, mono floor 0.2). The second used W 20, head 1.1 and floor 0.06. The shipped values are W 19, HEAD 0.85, TAIL 190, FIN 140, FOUT 170, MFLOOR 0.06 and MFADE 0.85. (measured finding, 2026-12-06)
3. Build a centreline for the bundle as a spline. Offset each thread sideways from the centreline. Cut each thread to its own span.
4. Write each thread as one smooth cubic path with its own gradient. Do not write polylines of short segments (see [How a thread is drawn](#how-a-thread-is-drawn)).
5. Write three drawings of each layer: light (`-L.svg`), dark (`-D.svg`) and one colour (`-mono.svg`). See [Deriving Dark and mono layers](#deriving-dark-and-mono-layers).
6. Build the lists back to front. Write them to `icon.json` reversed, because the first group and the first layer in the file are the top ones. (tool fact, 2026-12-04)
7. Print the placement line (box, centre, margins) and write a guide image (centre cross, a square from 162 to 862, a circle of radius 350). Fix the numbers before you look at the picture.
8. Render the six appearances at 1024, 180 and 60 px. For a production document, render the full set. The Spindle set is 6 appearances by 7 sizes (1024, 180, 120, 87, 60, 40, 29), which is 42 PNG files with no `ictool` error. A second export from the committed document was byte-equal to the first.
9. Run the silhouette test and the [checklist](#checklist-before-a-drawing-goes-to-a-panel-or-to-the-owner) at the end of this file.

The research toolkit was a chain of scripts: `mark.py` (the build and the tinted twins), `mark2.py` (a `Curve` class and the coin), `mark3.py`, `mark4.py` (the bundle with fixed weight), `mark5.py` (the light and dark pair). Each round had its own script named after the concept. These files are local, outside Git, in `.local-output/icon-research/`, and can be absent. The production generator for the Spindle was `spindle/build.py` in the same folder. The documents in `App/` are the source of truth for the shipped icons.

### Construction budget of the research team

- The working budget of the craft research was 1 background shape plus 2 to 4 foreground shapes, at most 1 or 2 crossings, round ends, smooth curves built from circles and tangent arcs on a grid, thick strokes (one twelfth of the mark width), clear gaps between neighbours and a frontal view. Each crossing is a deliberate glass event. These counts and the one-twelfth stroke width are the working numbers of the research team. They are not Apple numbers. (research proposal, date not recorded)
- The Spindle does not follow this budget: it has 11 threads and no crossing. The budget applies to the object icons and to new sketches only as a starting point (inference).

### Layer files and `icon.json`

Two documents with SVG layers show the structure. `App/VeyrandiSpindle.icon` has one group, `01-threads`, with three layers. The Glass coin `App/VeyrandiCoin.icon` (not in the app since 2026-12-23; the commit `164ef65ad` of `main` holds it) has four groups, top to bottom: `04-glyph`, `03-rim`, `02-coin`, `01-threads`. Each group has the three drawings (`-L`, `-D`, `-mono`) as three layers.

| Group | Glass | Shadow | Translucency | Specular |
| --- | --- | --- | --- | --- |
| Spindle `01-threads` | false on all layers | none | off | false |
| Glass coin `01-threads`, `03-rim`, `04-glyph` | false | none | off | false |
| Glass coin `02-coin` | true on `-L` and `-D`, false on `-mono` | neutral, opacity 0.28 | off | false |

These values come from the documents (checked in the repository on 2026-12-06). The Plain coin had the same four groups and no sign in `04-glyph`. The Plain coin `04-glyph` files are 354 bytes each: they hold a gradient definition and no drawn path, so the layer set matches the Glass coin.

- Per-appearance ground: use a `fill-specializations` list with the default entry first and the dark entry `{appearance:"dark"}` second. This is the tested rule and the production form. The sample of 2026-12-04 paired a `fill` key with a dark-only specialization, and the engine ignores that pairing. The facts of the format are in [Apple rules, Icon Composer and the renderer](icon-composer.md). The production ground is a linear gradient in `display-p3`: light from `0.9725,0.9765,0.9882` to `0.9137,0.9216,0.9490`, dark from `0.0706,0.0824,0.1059` to `0.0275,0.0353,0.0510`. (tool fact, 2026-12-05; the pairing of 2026-12-04 is superseded)
- Per-appearance visibility of a layer: use `opacity-specializations` on the layer. The first entry `{value:N}` is the default. Then add `{appearance:"dark",value:N}` and `{appearance:"tinted",value:N}`. Spindle: `threads-mono` is 0 / dark 0 / tinted 1, `threads-D` is 0 / dark 1 / tinted 0, `threads-L` is 1 / dark 0 / tinted 0.
- Write a colour as `"display-p3:r,g,b,a"` with 4 decimals. A flat fill is `{"solid":...}`. A gradient is `{"linear-gradient":[top,bottom]}`.
- Glass: a light-like mark (a bundle of threads) goes in a group with glass off and shadow none, because it is light and not a solid body. The Spindle renders were byte-identical with glass on and off (18 of 18 files, 1024, 180 and 60 px, six appearances). Production keeps glass off. (measured finding, 2026-12-06)

### How a thread is drawn

- One thread is one SVG path with one `stroke="url(#gN)"`. The gradient is a `linearGradient` with `gradientUnits="userSpaceOnUse"`, `x1,y1` at the start of the path, `x2,y2` at the end, and many stops with `stop-opacity`. Icon Composer cannot blur, so a fade is a gradient along the thread. Use no SVG filter. (tool fact, 2026-12-06)
- Use one smooth cubic path for each thread. Take every 5th sample of a 4 px resample (a 20 px step) and run it through Catmull-Rom to Bezier. A polyline of short segments, or a fade made of many short two-stop strokes, gives hairline seams at the joints. The same rule is "exact lines and arcs only, so the stroke has no seams". (pitfall, 2026-12-04 and 2026-12-06)
- Line ends: `stroke-linecap="butt"` and `stroke-linejoin="round"` for the Spindle. The fade hides the butt end. A lit thread ends in a circle (the head) of radius head x weight x scale in the end colour. Earlier bundles used round caps on all threads (12.5 px caps on the head cut of the coin icon).
- Draw an exact ellipse as a path with two arc commands. Bake the rotation into the arc. Do not use a `transform` attribute, so that gradients stay in canvas space. Build curves with a turtle-style class (forward, turn) so that each join is tangent.
- Spindle geometry (1024 canvas, then the whole drawing scaled 1.08 about (512,512)):
  - Centreline spline through (214,640), (360,560), (512,500), (664,452), (812,420).
  - 11 threads. Thread j is offset sideways by (j-5) x pitch(u), with pitch(u) = 9 + 25 x sin(pi x (0.08 + 0.84u))^1.4. The pitch is about 9 px at the ends and 34 px in the middle, so the bundle opens in the middle and closes at both ends. Before the scale of 1.08 the pitch is 9 to 34 px. After the scale it is 9.7 to 36.7 px.
  - Threads j = 0 and 10 are the outer threads. Threads j = 8, 9 and 10 are lit and run to u = 1. Here e = |j - 5| / 5. The other threads end at u = 0.98 - 0.12 x (1 - e) - 0.03 x (j mod 3), and every thread starts at u = 0.02 + 0.1 x (1 - e) x (j mod 2), so that the starts and the ends are at different places. The three lit threads have a head circle at the end.
  - Final values: weight 19 px (stroke 20.52 after scale), head 0.85 of the weight, fade-in 140 px, fade-out 170 px, teal end 190 px, scale 1.08.
- The sketch values (function `swell` of `new-abstract/sketch.py`) were weight 15 (0.9 px at 60 px), scale 1, fades 110 and 130, teal end 150, head 0.95. Production changed them to match the soft look of the picture that the owner picked at 180 and 60 px. (measured finding, 2026-12-06). The shipped files agree with the final values: 11 paths with `stroke-width="20.52"` (19 x 1.08), 3 head circles of radius 17.44 (0.85 x 19 x 1.08), `stroke-linecap="butt"` and a mono floor of 0.06 (checked in `App/VeyrandiSpindle.icon`, 2026-12-06).

### Fades, gradients, the lit part and the teal end

1. Build keys for each thread: arc length, colour, alpha. Use 6 keys for each fade with alpha t x t x (3 - 2t) (smoothstep).
2. Convert each arc length to a gradient offset. Project the path point on the chord from start to end. Clamp the offsets to be non-decreasing and to 0..1. The projection is exact only for a gently curved thread.
3. Fade in over 140 px and fade out over 170 px (times scale 1.08). A fade that ends in alpha 0 lets the thread go into the page, so it has no cut end. (A thread with no fade-out ends in a round dot.)
4. Lit thread: ink colour up to half of the length, then a gradient from ink to azure over 110 x scale px, then solid azure, then a gradient from azure to teal over the last 190 px (the tail is capped at length minus lit start minus 120 px).
5. Palettes of the Spindle, with the hex as written in the generator:

| Role | Light | Dark |
| --- | --- | --- |
| Ink (outer threads, violet) | `#5B55C9` | `#8089F2` |
| Soft (inner threads) | `#3F82C9` | `#58A2DE` |
| Lit (azure) | `#2F6BE6` | `#2F7BFF` |
| Teal end | `#0B8F7D` | `#2EE6C5` |

6. The head of a lit thread has radius 0.85 x weight. At 1.1 x the three heads read as beads on the 1024 render. At 0.85 the three heads merge into one teal cap. (finding, 2026-12-06, medium confidence)
7. Mask alternative: a mask built from 48 nested bands (band k starts later than band k-1, opacity (t - prev) / (1 - prev) from smoothstep) gives a smooth rise and no comb. It was used for whole bundles in the research. The Spindle uses a gradient on each thread. A fade made of about 64 stacked white strokes in 64 `<g opacity>` groups gave 42 to 50 KB SVG files and has never been checked in the Icon Composer app. Do not use it.
8. Do not bake a glow. Stacked wide strokes (22 to 96 strokes, 159 to 676 px wide, opacity 0.003 to 0.04) change nothing that the eye sees, and they make concentric steps in the halo. If a halo is needed, use one radial or elliptical gradient with 6 or more stops. (measured finding, 2026-12-05)

### A part of a bundle that passes over another

- Method of the loop sketch: draw the first bundle for u from 0 to about 0.5. Paint a band in the ground colour over the crossing with half-width hw = (n - 1) / 2 x 19 + W / 2 + 13. Draw the second bundle from u = 0.5, so that it hides the first with a clean gap.
- In an Icon Composer document, put the whole thread in the back layer. Put only the front part, with a faded end, in a front layer. Set glass off and shadow none on the front group. Two butt-joined glass groups show a seam, and glass on a soft alpha fade gives rough artefacts. (tool fact, 2026-12-04)
- The loop shape itself read as the letter Q for 3 of 3 readers. The method is sound. The shape is rejected (see [Catalogue of readings and rejected ideas](readings.md)).

### What the engine draws

| Feature | Result | Source and date |
| --- | --- | --- |
| Strokes, linear and radial gradients, `stop-opacity`, `fill-opacity` | Render in layers with glass on | tool fact, 2026-12-05 |
| Masks, `clipPath` (also nested) | Render in `ictool`. A critic of round y advised a pre-clipped copy, because the import in Icon Composer may drop `clipPath`. Never checked in the app | tool fact, 2026-12-05 |
| SVG filters (`feGaussianBlur`) | Do not render | tool fact, 2026-12-05 |
| `blur-material`, `refractivity-*`, lighting keys | Accepted, no visible effect. Draw refraction by hand | tool fact, 2026-12-05 |
| Shadow kinds | `neutral`, `layer-color`, `none`. `chromatic` fails. `layer-color` gives a blue halo on the dark ground | tool fact, 2026-12-05 |
| Group translucency 0.5 | Shows layers below softly, fades from the top down. Above 0.2 it fades the lower rim of a coin. On threads under glass it gives only a dim blurred ghost | tool fact, 2026-12-05 |
| Engine specular on a rim group | Made beads and a white pixel at 87 and 60 px. Specular off removes it | tool fact, 2026-12-05 |
| Engine specular on a body group | A dark fringe at the coin edge in Clear. Specular off fixes it | tool fact, 2026-12-05 |

An older route (2026-12-04) rendered SVG with `feGaussianBlur` to PNG layers with `resvg`. Later marks use flat SVG layers with gradients and no blur. Use SVG for a flat mark. For glass that bends a shape, use rendered glass.

## Rendered glass

Source of this section: the four rounds of 2026-12-23. It is a tested technique, not a production route: no `App/*.icon` uses it and the renderer is not in the repository.

- Cause: Icon Composer draws no refraction from the document (`refractivity-*` and `blur-material` have no visible effect). A lens drawn by hand from gradients looks like a draft. The reference icons use rendered glass.
- Method: a small deterministic ray tracer in Swift computes the glass (Snell refraction through a rounded bevel, a refractive index that changes with the wavelength, a small frost, a directional rim light from the top left). It writes 1024 px pictures. This is not an image model, so the ban on generated pixels does not apply.
- Document: three PNG layers in one group, with glass, specular, shadow and translucency off. The light picture is visible in Default, the dark picture in Dark, and a white picture with the lightness as its alpha in Clear and Tinted. `ictool` rendered all six appearances of 35 marks in four rounds with no seam.
- Draw a thread as one line from edge to edge, and put the glass over it. Two drawings that meet at the rim read as disconnected (4 of 4 readers of the first V and S; 1 of 3 still says so for the joined V).
- Let the bright shape touch the bevel. The bend and the colour fringe show only there. A shape that stays in the flat centre shows no glass.
- Close the gaps between glass bars. A gap shows the raw shape behind the glass as a stray sliver.
- Keep the dispersion low (0.10) where a long straight glass edge lies on a bright shape. A dispersion of 0.42 gives an orange line along the edge, and the reader of each of the two marks with such an edge called it a rendering artefact. A curved bevel can keep 0.34 to 0.42.
- Do not cut a shape at a line to put one half over the glass. The shadow of the glass falls on one half only and leaves a seam. Fade the upper copy out round the crossing.
- Keep the coin round where it goes under the first glass bar: use no `warp` for that bar, and let each next bar show the edge of the coin again. A warp of the first bar pulls the coin into an egg.
- A plain disc behind bars reads as a plate. A relief on its face makes it a coin. Keep the relief clear of the first bar.
- For the light version of the leaf, make the fill deeper (`#4038B4` to `#1C62B2`, alpha 0.90) and lower the reflection (`env` 0.24). The contrast at 29 px goes from 15.0 to 21.7, and the dark version does not change.
- Repeat one slice in every bar: end the coin 0.028 (of a half tile) before the right side of the first bar and shift the sample point by whole bar widths. A coin that touches the side of a bar, or that a joint cuts, looks like a mistake.
- A wide flat rim (15 percent of the radius) helps the plate reading. The finished coin has 13.5 percent; 11 percent looked like a button to the author.
- Build a curve from at least 700 points. A curve of 40 segments leaves a hair at each joint on the convex side of a glass blade.
- Where several blades meet at one lit point, lower the light of each blade near the point and dissolve the lower blades under the top one. Else the light adds up and makes a hard white step.
- Use 160 samples for a finished picture. At 48 samples the edge of a coin behind glass looks dotted at 1024 px.
- Make the bevel wide. A bevel of almost half the width of the glass, with a matching thickness, lets the bright shape melt inside the glass. A narrow bevel with a flat centre looks like a sticker. (finding, second round)
- Let the bevel follow the local width of a tapered body. A constant bevel leaves a crease along the centre line and a tear in the shape behind it.
- Keep the frost below 0.004 where two glass bodies overlap. A frost of 0.012 leaves visible grain at 40 samples for each pixel.
- Give the glass body a colour of its own when it carries the meaning. Clear columns disappear at 29 px, and blue columns stay.
- For Clear and Tinted, raise the middle tones of the lightness before it becomes the alpha (`-level 10%,96%,1.55`). It makes glass bodies easier to see in Tinted dark.
- Contrast at 29 px (standard deviation of Lab lightness, Default then Dark): money sign 22.4 and 31.2, V 19.4 and 29.8, bars 25.7 and 36.1, leaf 20.0 and 27.9. The Glass coin has 10.6 and 15.5, the references 24.0 (median).
- Contrast of the second round, same measure: V with two glass arms 16.5 and 23.6, V with a solid arm 23.2 and 33.3, V of threads 19.3 and 30.2, coin with rising columns 22.4 and 34.0, coin with two bars 27.1 and 40.0, coin with three bars 26.6 and 39.4, leaf 15.5 and 26.4.
- Limits: the Tinted dark appearance stays dim, as in the current icons. No device check exists. The PNG layers get no live lighting from the system.

## Thread weight, count and pitch

### Owner decisions

The home of all owner decisions is [Owner rules in force](owner-rules.md). This list keeps the decisions that set a thread number.

- "Средний: 10–12 нитей" (medium weight: 10 to 12 threads), decision 8 after the audit of 2026-12-05. The values behind it are 10 to 12 threads, a line of 11 to 13 px and a pitch of 24 to 28 px on the 1024 canvas. The gap between two threads is never below one line. Thinner or denser threads become a flat wedge at 87 px and below.
- On 2026-12-04 the owner rejected one large thread: "Почему одна крупная нить? Используй маленькие и тонкие и их пучки, как в дизайне приложения." (why one large thread? use small and thin threads and their bundles, as in the app design). The same message asked for a correct placement of the parts against each other. It said no to one thick tube of light.
- For the direction "through glass" the owner answered the coordinator "Да, 6–7 нитей" (yes, 6 to 7 threads; 2026-12-06). The notes of the time session record the same answer as "Да, 6–7 потолще" (yes, 6 to 7, thicker). It applies to the through-glass direction only. The same session records "Да, 3–4 нити" (yes, 3 to 4 threads) in the comments of its scripts and in its notes for the lens builds. These words come from that session and not from the chat of the coordinator, so treat the count of 3 to 4 as a report of the time session (inference). All judges still called every build a draft: after four lens builds 7 of 7 judges said draft, and fewer threads did not change the verdict. The judges advised 3 to 5 thick threads. The owner never adopted that advice.

The Spindle (weight 19 px, 11 threads, pitch 9 to 34 px) is outside the 11 to 13 px line range of the coin rule. On 2026-12-06 the owner sent the coordinator the image of sketch 6 "Веретено" (Spindle) in its colour treatment with the words "Мне нравится этот концепт и реализация. Заведи sub-session для её доведения до продовой реализации." (I like this concept and its realisation; open a sub-session to bring it to production). The coordinator matched the image to `new-abstract/sk/swell-LA.svg` and `swell-DA.svg` (function `swell` of `new-abstract/sketch.py`), which is candidate C08 of the blind evaluation. The owner accepted the drawing as shown, so its look is the contract. The contract text in `docs/specs/application-icon.md` says "about ten" threads, and the drawing has 11. Reading (inference): the range of 11 to 13 px belongs to the coin icon, and the Spindle values come from the owner pick. Only the pick of the drawing is an owner decision. The name Spindle is a default of the coordinating session. The reasons of the owner are not recorded.

### What survives at each size

The value 1 px at a size of N px equals 1024 / N canvas px. These numbers are computed from the rule values and the Spindle values, not measured on a device.

| Size (px) | Canvas px per output px | Owner range, line 11 to 13 px | Owner range, pitch 24 to 28 px | Spindle stroke 20.52 px | Spindle pitch 9.7 to 36.7 px |
| --- | --- | --- | --- | --- | --- |
| 180 | 5.7 | 1.9 to 2.3 | 4.2 to 4.9 | 3.6 | 1.7 to 6.5 |
| 120 | 8.5 | 1.3 to 1.5 | 2.8 to 3.3 | 2.4 | 1.1 to 4.3 |
| 87 | 11.8 | 0.9 to 1.1 | 2.0 to 2.4 | 1.7 | 0.8 to 3.1 |
| 60 | 17.1 | 0.6 to 0.8 | 1.4 to 1.6 | 1.2 | 0.6 to 2.2 |
| 40 | 25.6 | 0.4 to 0.5 | 0.9 to 1.1 | 0.8 | 0.4 to 1.4 |
| 29 | 35.3 | 0.3 to 0.4 | 0.7 to 0.8 | 0.58 | 0.3 to 1.0 |

What was seen (renders and sheets; no device):

- Threads of 8.5 to 10 px on the 1024 canvas turn into a flat blue and teal patch at 87 px and below. A test on a copy (width 15, 9 threads, pitch 30.6) raised a texture proxy from 0.27 to 0.91 at 87 px and from 0.35 to 0.69 at 60 px. The proxy is a Michelson metric and is not a law of legibility. Targets of the audit: width 13 to 15 px or more, pitch 28 to 30 px or more, 8 to 10 threads, designed for the 87 px step. (measured finding, 2026-12-05)
- The audit also said that the width-to-pitch ratio is the real difference to the hero graphic of the app: about 0.6 in the marks and about 0.9 in the hero. It advised a stroke of 11 to 12 px (ratio 0.7 to 0.75). At 60 px no design with 16 to 18 threads shows lines, because the pitch is about 1 px. Change the count and the pitch together. A stroke 40 percent wider at the same pitch closes the gaps.
- The audit set a limit of 85 px as the Apple thin-line rule. That number is the research team's own number and not an Apple number. The audit named a "brief versus guideline" conflict, not a blocker. Keep the owner rule.
- Spindle at 60 px: threads read as stripes. At 40 px the bundle is a leaf-like blue shape with a teal cap and an outer violet edge. No thread can be counted. At 29 px the threads merge into a soft shape (stated limit). Nobody measured the extent at 40 and 29 px; only sheets exist.
- Old family of threads (a pale coin beside a fan of threads): the coin stays at 7.5 to 13.4 times the luminance of the ground at 60 px, the threads are marginal at 120 px and gone at 87 px. Horizontal bundles had no moire. Diagonal and curved bundles beat at 87 to 120 px.
- Two stacked coins and a coin with a hole lose the coin reading at 60 and 40 px (pill, can, lid, washer, nut). If a stack is needed, leave a visible gap of 6 to 10 px and keep three luminance bands at 60 px.
- Texture and moire in the coin face: a lattice of threads seen through the face beats against the outer bundle at 87 and 60 px. Lower its opacity, shift it half a pitch, and cut slivers under 40 px long or 6 px thick.

## How threads run

### Rules

- Threads run edge to edge of the canvas and pass behind the coin. In the loose-thread model, each variant with a thread end inside the canvas (soft fade, round ends, crossings, common fade) read as a flying coin for 18 of 18 readers. (measured finding, 2026-12-05)
- This rule is for an icon with an object (the coin). The Spindle has no object, so the reading of a flying coin does not apply to it, and its thread ends fade inside the canvas. "Nothing cut by the tile edge" is a rule that the coordinator wrote in brief v2 for new alternate icons. No owner statement decides one general rule for thread ends. This is an open point: see [Open points](open-points.md).
- A line that ends at an object reads as a speed line. A clean tail cut alone gave "moving" for 3 of 3 readers. Faded tails alone gave 3 of 3. Both together (threads pass behind the coin, leave on the far side, clean cut ends) gave "moving" 0 of 3. (measured finding, 2026-12-05)
- Rule for the end of a thread near a coin: every end is at least 40 px outside the canvas or at least 30 px under the coin, so that no end shows inside the canvas. The covered threads must leave on the far side. None ends in the face or passes in front.
- One shared bearing, equal gaps and threads on one side only read as a speed trail, a comb, hair or exhaust. Cross the full canvas at different angles, let several threads cross behind the coin, and use no fade or taper. (Critics proposed three angle families of -14, +9 and +31 degrees.)
- Never stair-step and never use a ruler-straight start or end. The owner said (2026-12-05, on draft h-r5): "1. Нити действительно идут ступенькой 2. Они начинаются и заканчиваются 'по линейке', что режет глаз 3. Сделай линии более разрозненными и хаотичными 4. Сделай линии более приглушёнными и фоновыми, монета должна быть основным элементом" (the threads really go in steps; they start and end "by a ruler", which hurts the eye; make the lines more scattered and chaotic; make the lines more muted and background, the coin must be the main element). The owner added: closer to the iOS 27 system icons.
- Scatter is not a tangle. The owner direction relayed by panels (rounds u to x, 2026-12-05, a panel report and not a verbatim quote): scattered and irregular, not one near-parallel family, not a net or X-knot, muted behind the coin and bleeding off the canvas. A hairline field over the whole tile becomes a net or hair in Clear and Tinted.
- The stage of 2026-12-05 froze the threads and the ground (owner statement 17 on draft d-2; seed 15640, STRAYS=2, STRAY0=14, STRAY1=26, SPREAD=10, BAND=680, BOW=80, R=305). The owner said the coin was the fault, not the threads.

### Why: the readings that each rule prevents

| Fault | Reading | Evidence |
| --- | --- | --- |
| Thread ends inside the canvas | Flying coin, comet, rocket | 18 of 18 readers |
| Vertical threads | Barcode, harp, saucer with a beam | round c |
| Wedge with the longest thread in the middle | Arrow (forbidden) | round d |
| Long wedge, steep diagonal cut | Feather | round d |
| 45 degree sheared cut | Cap, hat, wing, flag | round d |
| Half-pitch step (13.5 px) | Blunt comb | round d |
| Stagger under one pitch, or a 50 px stagger | Stairs, ragged flag at 60 px | round k |
| Per-thread colour runs | Neighbours look drawn with different pens; two bright neighbours merge to a pale speck | round i and k |
| Bundle on a bare page, full strength | Grid or grating | app facts, 2026-12-05 |

### Stair steps

The stair step at 60 and 87 px on diagonal threads and thread ends was never fully solved from round c to round s. Judges called it a limit of the fixed thread weight. What lowered it: a level head run, a shallow cut, a rise of at most 1 px per 4 px near the head, a pitch of 24 to 28 px, and ends on one cut line. Level or vertical threads stay clean. An optional small-size layer with a weight of 11 px and a pitch on multiples of 24 or 28 px was proposed and never built. Fading opacity instead of length was also proposed and not tested.

### Head cut that worked

- Free threads end in round caps (12.5 px) on one shallow straight cut with a steady step of 13.5 px. The lowest free thread is the longest. The start is level. Round f2 called the result a clean wedge.
- A tail cut must be exactly vertical or perpendicular. A lean of 3.6 degrees (1.7 px per thread over 299 px) made a jagged stair at 87 and 60 px. The fix was about -1.7 px per thread.
- A band of 12 threads with round ends that passes behind the coin and leaves on the far side (`h-band2`, about 704 px wide, plus or minus 3) read as "still" for 5 of 5 readers. The first band (742 px) broke the safe square.
- A conflict in advice for the head: one critic wanted a staggered head (0 to 55 px, steps of 20 px or more, at most 4 steps). Round k said to keep a straight vertical cut, because a slanted cut lost and a 50 px stagger looked like a flag. The cut on one x is the later and stronger finding (a reader panel, round k, 2026-12-05).

### Clearance between a thread and the coin

- A free thread clears the rim by 24 px or more, or overlaps it by 20 px or more, or touches at an exact tangent. Gaps of 7 px, 10.5 px and a long kiss of 0 to 4 px over 60 px were flagged as defects. The fix moved the coin 13.5 px (half a pitch), which opened a gap of 12.5 px.
- A thread that dives under the rim at about 20 degrees is cut into a thin sharp wedge (a thorn). Enter at 35 degrees or more, or end it under the rim with an overlap of 20 px or more.
- Put the coin base on a dark gap between two threads, not on a thread centreline (a sliver and a glint appeared). A tangent of 0 to 1 px reads as balanced on a line: use an overlap of 2 to 3 px or a clear gap. Overlap abutting fills by 1 to 2 px to avoid dotted seams.
- Bend radius of a thread: at least 3 x the weight. Highlight end: thread end minus 0.02 of the length, or a grey stub shows.

### Colour of a thread

- Brightest-neighbour difference below 0.10 in lightness. Run shift of about 4 percent in the light theme. Highlight only threads 1, 5 and 9 (a gap of 3 threads or more). Cap the highlight at 80 percent of the white rim.
- The mint head needs a graded run (azure, sky, mint) and mint only near the cut. Mint is now removed from the coin icon (see [Colour and ground](#colour-and-ground)).
- Per-thread flat colour was advised by critics (round t, 2026-12-05) with opacity steps 0.55, 0.40, 0.35 in light and 0.75, 0.55, 0.40 in dark. The round-t thread spec was 11 threads of 11 to 13 px with round caps and no gradient along the length. Flat colours: mint `#19C3A6`, azure `#2F7BFF`, violet `#6B4BFF`, sky `#1E9BD8`; light pastels `#74DCC0` and `#C9BCFF`. Set the strength with the opacity of the group, not with the opacity of each thread, so that crossings do not double-darken. A group under glass takes a translucency of 0.7 in light and 0.4 in dark. These are critic values and were not checked in a render. The owner later removed mint and green. The later direction of the owner is a muted thread with a lit part only at the end.

## Coin geometry

The Glass coin was the primary icon until 2026-12-23. The Plain coin is the same coin with no sign. The owner removed both from the app on 2026-12-23; the commit `164ef65ad` of `main` holds the documents. Both are frontal. The numbers below come from rounds on 2026-12-05. The numbers are on the 1024 canvas unless said otherwise. The final geometry is in these documents; the research does not record which values were finally built.

### Owner decisions on the coin

- "Монета выглядит деформированной и не похожа на монету. Исправь это." (the coin looks deformed and does not look like a coin; fix it), 2026-12-05, on `f-place1`. Causes: face ellipse turned 18 degrees but edge straight down (a skewed cylinder), rim 23 percent of the radius round a see-through middle (ring, lens), edge 15 percent of the diameter (puck). Repair: a right cylinder, an edge along the minor axis, a thin edge, a narrow raised rim.
- "Теперь монета превратилась в таблетку/наклейку" (now the coin has become a tablet or a sticker), statement 22, 2026-12-05. Polish passes had removed thickness.
- "Сейчас монетка похожа на фишку/таблетку, исправь это" (the coin now looks like a chip or a tablet; fix it), statement 24, 2026-12-05. The owner then said "Да, принимай как основу" (yes, accept it as the base) for fix `d9-a`.
- One frontal plain round coin that is not deformed and not flying. Glass with a rim, a field and a ledge. No gold or beige, no dots, no teeth, no tilt. A light and a dark variant. The owner rejected a ring of dots because it reads as a gear: "Сейчас монетка из-за множества точек похоже не шестерёнку или колесо. В остальном направление работы и дизайн правильные." (now the coin, because of the many dots, looks like a gear or a wheel; in all other respects the direction of the work and the design are right; 2026-12-04).
- On draft d-2 (2026-12-05, statement 17) the owner rejected the coin. The notes keep the words only in English: "such a bright blue must go" and "more a sticker than a coin" (paraphrase, not verbatim Russian). The coin must be translucent with more detail.

### Numbers that worked and numbers that failed

| Part | Worked | Failed or flagged |
| --- | --- | --- |
| Tilt (ratio of the ellipse) | Frontal, as decided by the owner. Draft q-1 (ratio 0.75, coin 670 px wide, with a wall): coin first for 5 of 6, moving 0 of 6 | Ratio 0.70: drifting (moving 3 or 4 of 6). Ratio 0.82 with a thin wall: button (coin first 3 of 6). Tilted ellipse with a thick wall: lens, porthole, puck. Audit proposal 0.85 to 0.9 and a judge proposal 0.74 to 0.76 were not built. The y panel listed a tilted coin as to avoid |
| Coin size | About 59 percent of the tile in the final round, even margins. Variant A of the y panel: circle centre (512,500), radius 305 (610 px wide) | A pale coin that covers only 26 to 40 percent of the canvas was called too small (round n, pol). A frame of 60 to 70 percent is not in the research files |
| Rim | 24 px with a 2 px bevel (kc-all). 26 px thin (c-1: the cleanest single disc). 30 to 32 px with one 6 px step. 34 px with a 135 degree light-to-dark gradient (y panel A, r 271 to 305). At least 32 px so that it is 2 px or more at 60 px. A raised rim of about 38 px with a hard step (owner statement 22) | A wide even band (38 + 10 px) closed by a dark inner ring: chip inlay. A rim ring inside the disc: lens or target. Hairline ring of 3 to 5 px: breaks into dots at 87 px, vanishes at 60 px. A second ring or a double line: porthole, camera lens |
| Lip | Narrow lit lip of about 6 px, lit upper left, dark lower right (c7-a): no chip reading | A 30 px lip brings the chip back in light. A hard dark lip under the disc: web button, sticker, pre-iOS 26 button |
| Wall | One wall of 10 px in one tone (`#6E7FA8` at 70 percent, or a gradient `#6F7FAE` to `#4E5C88`). 14 px band under the lower half (kc-edge). 16 to 18 px (round coin2). Hue of the coin, a visible 3 px | Two or three thin lines at the lower right: stack of edge lines (porthole). 16 px with a wide shadow: puck (statement 24). Wall 1.4 to 1.7 x with k 0.70 or 0.78: puck or jar lid |
| Face | Domed gradient `#DCE3F7` at 35 percent to `#6E7FB5` at 25 percent. A lighter glass face about `#D6E0EE` in light. Threads in the face at 55 to 60 percent | Flat even face: sticker. Domed gradient on a matte face: tablet. Face as the page colour at 85 percent: invisible at 60 px |
| Sign | See [The sign](#the-sign) | See [The sign](#the-sign) |
| Shadow | One soft contact shadow: blur 10 px, cap 0.25, cool lavender tint (`#9AA3BD` at 0.25 in light). Or 18 px blur at 22 percent offset 20 px plus 60 px blur at 14 percent (kc-all). Production: neutral shadow, opacity 0.28 | Black multiply shadow: dirty halo and a 5 to 6 px navy fringe between thread and rim. Opacity 0.35 to 0.5: a hairline dark outline |
| Band of light | One soft band at about 14 percent, feather 24 px, above and clear of the sign | A diagonal band that crosses the sign: glare or lens flare |
| Specular on the rim | Peak about 70 percent, width 3 to 6 px, on the upper left arc only. Segments longer than 40 px | A single bright pixel along the lower rim, or one at 6 o'clock or 12 o'clock at 60 px: a notch or a dotted edge. The owner forbids teeth and dots. Cap near `#C9D2EA` at 40 to 60 percent and keep any pixel above `#DCE3F4` at least 25 degrees away from 6 o'clock |

- Tilt, wall and k conflicts: a colour judge of round f asked to lighten the light-theme wall (`#AAB4CC` to `#8190B0` was heavy). Other judges asked to deepen it. The repair deepened it to `#AEBCD4` to `#6E82A6`, and the re-check said "worse". Test both at 60 px. Do not take one judge's advice.
- Lip conflict (2026-12-05, round chip): the owner, object and craft judges chose the thin lit lip (c7-a, score 8). The small-size judge chose the 30 px lip (c7-d, survives 60 px; the thin lip is a hairline there). No measurement at 60 px settled it. Treat it as open.
- Wall conflict (2026-12-05): statement 22 asked a wall of about 16 px and a raised rim of about 38 px. Statement 24, later the same day, called a 16 px wall with a wide shadow a puck. Fix `d9-a` was accepted by the owner. The values of `d9-a` are in the research folder, not in this guide.
- Glass body: the Dec 5 note says glass on the body group gave a dark hairline round the wall, so set glass off on the body and keep it on the rim. The production document has the reverse (glass on `02-coin`, off on `03-rim`). The document is newer and is the source of truth.
- Translucency: the y panel advised 0.12 or less, because above 0.2 the lower rim fades. The production groups have translucency off.
- No ring of beads or reeding. A thin dark crescent under the disc, a metal bezel and a brushed-silver rim read as a camera lens or a watch case. Gold and beige were rejected by the owner.

### Coin values of the kc-all round and the shipped values

- Values of the kc-all fixes (1024 canvas, rounds of 2026-12-05): edge band 14 px under the lower half in `#5B6A9A` at 55 percent, with a lit edge `#DCE3F7` at 40 percent on the upper left. Rim 24 px with a 2 px bevel: light `#F2F5FF` at 70 percent, shade `#3C4A7A` at 45 percent. Threads in the face shifted by 10 px, blur 2 px, at 60 percent. Contact shadow: 18 px blur at 22 percent with an offset of 20 px, plus 60 px blur at 14 percent. Sign height 48 percent of the coin diameter. The engine draws no blur, so the blur values belong to the research renders and not to a shipped layer (inference). (measured finding, 2026-12-05)
- Shipped values of the Glass coin, light layers (measured in `App/VeyrandiCoin.icon`, 2026-12-06): the coin has its centre at (512,500) and a radius of 305. The wall is a disc of radius 305 at (512,510), so it shows 10 px below the face, with a gradient from `#7387B2` to `#5A709E` at 96 percent. The face is a disc of radius 304.5 in `#F1F2F6` with a body gradient `#A6BAE0`, `#93AAD6`, `#8099C8` at 83 to 85 percent, a white specular radial of 14 percent at (408,378), one white band of at most 11 percent, and a matte radial `#98AED8` of 39 percent on the disc of radius 270.
- Shipped rim (`03-rim-L.svg`): a ring from radius 305 to 278 (27 px) with a gradient from white through `#DCE6F6` at 44 percent to `#6278A8` at 92 percent, an inner band from 278 to 270 (8 px), an outer line of 2 px in `#5F769F` at 30 percent, an edge line of 3 px, and one highlight arc of 8 px with round caps on the upper left. The shipped rim is 27 px with an 8 px inner band. It is not the 24 px of the kc-all round.
- Shipped threads inside the coin layer: 11 paths of 12 px with round caps, drawn as a copy at scale 1.04 about (512,500) and shifted by (6,5). Their opacity is 0.058 to 0.071 under the rim ring (clip radius 304) and 0.132 to 0.161 in the face (clip radius 270). These values are far below the 55 to 60 percent of the research rounds.

### The sign

- Owner decision: "Цифры точно быть не должно. В крайнем случае можешь использовать $." (there must definitely be no digit; as a last resort you can use $), 2026-12-05. A numeral 1 was built, read as a coin for 3 of 3 readers, and the owner rejected it.
- Owner decision: "Бери основным доллары и как вариативный без знака." (take the dollar coin as the main one and the one with no sign as the variant), 2026-12-05. The hourglass was dropped. Panels wrote that the dollar is the owner's own last resort and so a compromise. It names one currency. (The notes of the coin rounds could not show the owner's last word; the memory note of the owner decisions gives it.)
- Owner decision on the hourglass phase: "сделай символ часов менее явным и ярким, он должен чуть различаться и не отвлекать на себя внимание" (make the hourglass symbol less obvious and bright; it must differ a little and not draw attention), statement 20, 2026-12-05. The rule stays for every sign: the coin leads, the sign is second.
- Without a sign the glass coin reads as a lens, a button or a Siri orb. Reader panel of round sign2: no sign, coin first 0 of 5. All signed variants were 5 of 5 except a square hole (0 of 5, "Home button"). Dollar gave "personal finance" for 5 of 5 readers. (measured finding, 2026-12-05)
- Must look struck (raised or incised by a light edge and a shade edge), not printed. A fine flat line sign was called a tablet or a sticker. Edge pair recipe: a lit edge at the upper left and a shade edge at the lower right, 4 px bands with a 2 px blur (white at 28 to 45 percent; shade `#1F2B57` to `#2B3768` at 28 to 38 percent). Bands of 1 px break into white speckles at 87 px, which the owner treats as forbidden dots. Use the soft two-copy form (`SOFT=1`) at 12 to 30 percent tone. The sign is cut by an SVG mask (`EMB=1`), which `ictool` renders. It gives a quiet sign that reads as part of the coin. The shift of the mono layer (`MLIP`) must be negative; a positive value gives a black tick at the coin side in Clear. Clear and Tinted share one mono layer set, so the glyph strength of the mono layer was tuned: `MGLYK` 0.9 was too loud, 0.55 was too weak, and 0.62 with `MREL` 1.5 was the compromise. (tool fact and measured finding, research rounds of 2026-12-05)
- Dollar form that worked: one fine round-capped S stroke with no fill, with the vertical bar only above and below the S (short ticks of about 34 to 50 px, none inside the S). A bar through the S gives a dark stem at 87 and 60 px and a typed-letter look. Round three picked `t3-d4`: 22 px stroke, 290 px high. Sign height was about 45 to 48 percent of the coin height.
- Stroke values differ by panel (a range, not one value): 16, 19, 22, 24, 29 and 44 px (minimum, small-size judge). The shipped value is 37 px: `App/VeyrandiCoin.icon/Assets/04-glyph-L.svg` cuts the S with a mask (stroke 37 px, butt caps, a tick of about 47.6 px above and below, no bar through the S). The centreline runs from y 349.3 to y 634.7, which is 285.5 px, or 46.8 percent of the coin diameter of 610 px. The round-capped form in the line above is the research form and is not the shipped form. (measured finding, 2026-12-06)
- Dollar risks: a glyph that looks like a font character with a full-height bar; at 87 and 60 px the S stair-steps and its bar breaks off; in Clear light it is a bright smudge. The centre of the sign is within about 10 px of the centre of the face.
- Tone: the sign is about 4 to 8 percent off the face tone, with no filled dark glyph. Light about `#6F7DA6` to `#6F7DB0` at 85 percent. Dark about `#A9B6DA` at 75 percent. Tone on tone gives a washed look at 60 px, so the lit and shade edges carry the shape. In the hourglass rounds the sign level was about 32 percent in light and 27 to 28 percent in dark. 23 percent vanished at 87 and 60 px. A light sign on a dark coin reads brighter than a dark sign on a light coin, so dark needs 3 to 5 points less. Clear and Tinted need a stronger level. (measured finding, 2026-12-05)
- Sign construction of rounds e and e3 (2026-12-05, before the struck relief): the sign is flat tone on tone and the threads cross it. Two ways were used: a thread layer of about 30 to 35 percent over the sign, or a multiply blend of about 72 percent in light and 62 percent in dark. The light-theme sign must not be the darkest value of the icon: the target is about 2.6 to 1 on the field, not 4 to 1. The dark sign stays below the brightness of the rim. (measured finding, 2026-12-05)
- Hourglass at 60 px: the waist closes and the sign becomes a bow tie or two dots. It needs shape fixes and not more tone: waist 14 px, bars 18 px, rounded corners of 8 px, neck 12 px, size about 230 x 130 px. (measured finding, round e1 and round h2, 2026-12-05; the hourglass is dropped)
- In Clear and Tinted every signed variant turned into a flat dark grey or purple glyph (a sticker), the darkest in Tinted dark. Use a fill of 10 to 12 percent, keep the edge pair, and put the sign at 40 to 55 percent opacity or add a 1.5 px highlight at the lower right.
- Rejected signs (the reasons are in [Catalogue of readings and rejected ideas](readings.md)): hole, rising line, bars, V mark, ledger rows, receipt, star, hourglass, numeral. The hourglass waist needs a width of about 34 px at 1024 (about 0.14 of the glyph width; never under 0.06) or it closes to a bow tie at 60 px.

### Threads seen through the glass face

- Do not use group translucency. It gives a dim blurred ghost.
- Redraw the bundle in its own layer above the face, clipped by an SVG mask, in a group with glass off, at opacity 0.85 to 0.9 (0.6 is too dim). A lens copy at scale about 1.18 about (512,500), shifted by (-8,+10) and clipped to the face reads as refraction (y panel, 2026-12-05, opacity 0.62 light and 0.85 dark). Scale above 1.2 deforms the coin. A shift above about 20 px makes a flying coin.
- A copy with no bend reads as an overlay or a fault. A second shifted copy reads as a ghost or a lens. Shift 2 to 6 px toward the centre only in the rim band and fade the shift to zero at r = 0.92.
- The final round used 55 to 60 percent inside the face, with a 30 percent fade in a 200 px circle round the sign, because threads cross the sign at its own brightness in Clear light. Opacity 0.2 does nothing and gives a flat solid. The final round is the newest value for the face.
- Threads must fade to 0 over the rim band (0 percent on the rim band, 25 percent inside, 10 percent behind the sign), or they cross the lit rim at full strength.

## Colour and ground

### Values

| Item | Value | Source |
| --- | --- | --- |
| App page, light / dark | `#F1F2F6` / `#07090D` | App facts, 2026-12-06 |
| App card, light / dark | `#FFFFFF` / `#12151B` | App facts |
| Slate ink, light / dark | `#3D5E7A` / `#92B6D5` | App facts |
| Lit thread, light / dark | `#2F6BE6` to `#0B8F7D` / `#2F7BFF` to `#2EE6C5` | App facts |
| Icon ground, light (production) | gradient `display-p3 0.9725,0.9765,0.9882` to `0.9137,0.9216,0.9490` | `App/` documents |
| Icon ground, dark (production) | gradient `display-p3 0.0706,0.0824,0.1059` to `0.0275,0.0353,0.0510` | `App/` documents |
| Earlier ground ranges (not production) | light `#F8F9FC` to `#E9EBF2` and `#E3EBEF` to `#F1F2F6`; dark `#12151B` to `#07090D` and `#07090D` to `#1A2140` | rounds of 2026-12-05 |
| Sketch tile of the abstract round | `#F1F2F6` / `#0A0D12` | brief v2 |

- Colour of a mark in the app is Slate. The first brief listed azure `#2F7BFF`, violet `#6B4BFF`, sky `#1E9BD8` and lavender as app colours. Those are aurora stops and lit-thread colours. Rounds 1 to 3 of three sessions followed that wrong list. Azure `#2F6BE6` is only on lit threads. (finding, 2026-12-06)
- Owner decision: "Также мяту и зелёный полностью убери" (also remove mint and green completely), 2026-12-05. Teal at the end of a lit thread: the owner answered "нет, для конца нити разрешено" (no; for the end of a thread it is allowed), 2026-12-06. This permits teal only at the end of a thread. The answer on slate ink or aurora colours was "Можно использовать разные варианты" (different variants may be used), 2026-12-06. The same day the owner said about closeness to the goal mark and to the spectrum of the app: "Пока это корректно и не AI-generated выглядит" (as long as it is correct and does not look AI-generated).
- Owner decision of 2026-12-04 (round 3, English paraphrase in the notes, not verbatim Russian): the palette is "too bright, acid, looks AI-generated". No saturated ground. Colour comes only in the light, in small areas, and for the coin from threads seen through frosted glass.
- The coin tone family: frost (a calm periwinkle) is the pick in the colour round; ink, dusk and prism were rejected as chip, lacquer and camera bezel. Mint was removed. A saturation of the face above about 15 to 22 percent, or a wash above 0.12 alpha, was on the avoid list of the y panel.
- Violet: judges said violet is not from the product and that a blue-to-violet gradient on hairlines looks like a stock AI logo (2026-12-06, a panel finding). The production Spindle still has a violet outer thread, because the owner said that colour variants are allowed and picked the drawing. The risk is named in the record. Do not add more violet.
- The rendered teal is duller than the app (saturation 0.46 to 0.53 against 0.80). The source `#19C3A6` rendered as about (91,192,168). The cause was not found (display-p3 against sRGB, stacking, opacity). Find the cause, then pre-compensate. (measured finding, 2026-12-05)
- Palette roles proposed by the craft research (not verified; date not recorded): each hue owns one job. Azure is the body, mint the live lit edge, violet the depth or the shadow side, and near-white on the front edge is the anchor of the mono layer. Azure to mint along the strand shows becoming with no extra shape. Do not carry the category colours of the app (coral, amber, cyan, gray) into the icon, because they are data encodings. Keep to 2 or 3 colours. The owner later allowed teal only at the end of a thread, so mint is now the teal end.
- A light Default needs a darker head colour (`#1FA88A` or `#16B497` for a mint head was advised) because mint on white is weak. The Spindle uses `#0B8F7D` in light.

## Appearances and contrast

### Engine facts

- An early test showed that Clear light, Clear dark, Tinted light and Tinted dark never use the dark layers, and that a light mark must also hold on a dark ground. (tool fact, 2026-12-05)
- A tinted appearance keeps only lightness. Dark blue or coloured threads vanish there. Fix: a white twin of each coloured layer (all stops `#FFFFFF`) with opacity 1 in tinted and 0 in default and dark, and the coloured layer hidden in tinted. The ictool Clear renders also show this white layer.
- Clear appearances: the observed `ictool` renders of the production documents show the monochrome layer in Clear (white threads on a glass tile). The production mono layer has default 0 and tinted 1, so the mechanism is not documented. The rule is to render the Clear appearance and look at it. Do not assume. (tool fact, 2026-12-06)
- `ictool` renders of Clear and Tinted are opaque and use a placeholder tint and a grey backdrop. Only a default purple tint was rendered. Absolute contrast values in these appearances are indicative. A tinted dark render without `--tint-color` gives a dull violet, and a white layer cannot be brighter than the tint. Compare tinted renders on the same tint. Options: `--tint-color`, `--tint-strength`, `--design-generation 26|27`. The test with `--tint-color` was not run.
- Spindle on the Home Screen (Simulator, 2026-12-06): all six appearances read as the Spindle with a complete bundle and a visible lit end. Tinted light with a teal tint shows white-green threads on a saturated green tile. Tinted dark is fainter than Tinted light. Clear light and Clear dark show white threads on glass tiles.

### Measured contrast

Audit of an earlier family (`free-t3-r`, a pale coin beside threads, 180 px, 2026-12-05). Luminance ratios, relative numbers:

| Appearance | Coin / ground | Thread / ground |
| --- | --- | --- |
| Default | 10.5 | 5.3 |
| Clear dark | 6.6 | 3.9 |
| Tinted light | 3.2 | 2.3 |
| Clear light | 2.7 | 2.0 |
| Tinted dark | 1.9 | 1.5 |

At 60 px the order is the same (10.0, 6.4, 3.1, 2.6, 1.9 for the coin). Tinted dark is the weakest appearance in every audit and every later round.

- In every early round (c and d) the Tinted and Clear appearances hold as a white or purple coin with white threads: no coin vanishes and none becomes a hole. Thread hairlines thin out in Tinted dark for sweeping compositions (wave1, lead1, turn1), so the coin carries the whole mark, and the Clear coins collapse to a solid white disc at 60 px. The toolkit limits the thread tone in the tinted modes, so only the coin separation can be tuned. (measured finding, 2026-12-05)
- Tinted dark was the weak appearance again in rounds v, w, z and three2: a dark hourglass on a dark violet coin, and a coin close in value to the ground, drop out at 60 px. Proposed fixes: lift the coin by 10 to 15 percent, or make the sign near-black (`#0E0A1F`) or lighter. Keep at least 3 to 1 for coin to ground and 4.5 to 1 for the sign. (panel proposal, 2026-12-05, not verified in a render)

Final dollar round (2026-12-05 19:23), sign minus face, sampled grey 0 to 255 in the same boxes:

| Draft | Clear light | Clear dark | Tinted light | Tinted dark |
| --- | --- | --- | --- | --- |
| `g1-b` | 47 | 73 | 55 | 21 |
| `g1-a` | 43 | 68 | 51 | 19 |
| `f1-d` | 37 | 57 | 43 | 16 |

The luminance ratio of the tinted dark sign on the face was about 1.15 to 1.17 to 1. In Default and Dark the drafts were pixel-identical. `g1-b` has a darker coin face in Clear and Tinted so that the sign and the lip separate. It won all four lenses. A proposed lift for Tinted dark (sign about `#7A5FD0` on face `#4B3A92`, or `#6A58C0`) is unverified.

- Targets from the panels (not verified): coin to ground 3 to 1 or more, sign to face 4.5 to 1 in the weak appearances. On a pale tile a light-theme sign about 2.6 to 1 on the field was the advice for the hourglass. The two targets belong to different signs. Do not mix them.
- Tinted dark coin: rim, thread and face are one purple (about rgb 91,62,167, 118,77,221, 83,58,147), so the coin is a flat purple blob. Repeated fix: rim the lightest part (near-white twin, about 25 percent lighter), wall about 20 percent darker, face a lighter step, 2 px dark keyline, lip about `#B9A6F0` at 55 percent. Judges asked for field about 60 to 70, sign 100 to 130 (sign at least 2.0 x field) and rim about 110 on the 0 to 255 scale. Each polish moved the result about 3 levels.
- Clear and Tinted light: white thread and white rim have the same tone, so the coin edge is lost at 87 px. Make the rim a little greyer (235 to 240), put a 2 px contact shadow on the left half of the rim, darken the face ground by about 6 points, use a tone gradient of plus or minus 6 percent, and use threads at 55 to 60 percent in the face. Darker threads in Clear (92 to 95 percent) cost thread contrast and made one head thread a bright speck at 60 px.
- The dark lip is close to a camera bezel: lower its peak by about 15 percent to `#94A6C8`. (panel proposal of the final round, 2026-12-05)
- A hard 1 px dark outline in Clear at the lower right: use 4 px, `#000` at 22 percent in light and 30 percent in dark, blur 3 px. A hard dark tick at 3 and 9 o'clock stayed to the last round.
- Semi-transparent thread ends make dots in Clear and Tinted. Use one contour per thread, not overlapping alpha shapes. In white layers use a lens mass at fill-opacity 0.62 with a gap mask around threads. A gap of 8 px round a thread disappears at 60 px.
- Default and Dark were byte-identical in an old audit because the document hard-coded one gradient. Make a visible difference or leave it. A change of 2 to 6 levels is invisible.
- Rounds opt, pick and pol found Clear and Tinted identical for all candidates. Fix them once for all. The 60 px dark rim can alias to a dotted line with a notch above the coin: snap the coin edge to the pixel grid at 60 px and check that no highlight pixel lies outside the coin.
- Dark theme scores higher with blind readers. Light is the weaker theme (a pale coin rim on a pale ground, `#F1F2F6`). Do not clip the rim top to pure white. Cap near 0.965, or use `#F4F7FC` and `#BCC9DD`.

## Mass against system icons

- iOS 27 system icons rest on one big mass at the optical centre. A thin line is only a detail. A bundle of hairlines has no mass. (finding, 2026-12-06)
- Root cause of the failure of the thread-only branch (round 5, 2026-12-06): a bundle of 10 threads that reads at 60 px is a single band 160 to 230 px wide. That is a brush stroke, and every simple stroke has a twin among letters and stock marks. Mass has to come from a body (glass), thick bands, or a large colour area. The last two break owner rules. The cause is the construction, not the finish. The owner then closed the branch: "Закрыть ветку" (close the branch), 2026-12-06. The owner later picked the Spindle from that same branch (see [Exploration of the alternate icons](history-alternates.md)).
- Silhouette ink area (a 250 x 270 crop at 60 px, round c): base 12475, curtain 11926, front 10292, rise 8717, place 8286, stand 7876, wave 7715, lead 7306, turn 7222. Marks with a heavy coin read as a puck or a plate. The grey standard deviation at 87 and 60 px (18 to 21 for every mark) does not tell marks apart.
- A real iOS 27 strip is a required control on every sheet. Judges that never saw one called real Apple icons (Shortcuts) "generic". The word "generic" is not a finding. Only the first reading and the 60 px size carry weight.
- Spindle named risks: hairlines weaken at 60 px, fading ends vanish in single-colour appearances, a thin look beside bold system icons, a reading as a leaf or feather, violet outside the palette. Mitigations: weight 19 px, floor opacity 0.06 in mono, a strip of system icons on the sheet. The leaf reading stays, because the owner chose the drawing.
- The blind panel of 2026-12-06 scored the Spindle row (C08): both readers called it a leaf or feather, finished score 2 and 2, product judge 3, craft headroom 2. Its score sum was 9 (the leaders had 14), rank 11 to 13 of 16 candidates, and the product judge ranked it 6th. It was not a panel leader. The owner chose it anyway, after the coordinator had advised a hybrid named "Гребень сквозь стекло" (crest through glass); the owner picked the Spindle drawing instead. The reasons of the owner are not recorded. Inference: the panel scored finish and mass at 60 px, while the owner rules fit C08 (the rules judge found 0 high breaches). The candidate map is in [Exploration of the alternate icons](history-alternates.md).
- Coin presence: in the final round the coin is about 59 percent of the tile. Default light is the coin with the least presence beside strong system icons (deepen the face about 5 percent in lightness, stay calm blue-lavender). The sign of Default light was weak (darken 8 to 10 percent, about `#8F9BC9` on `#AEB8E0`).
- The thread field is the one feature that no iOS system icon has (finding, 2026-12-05). A field over the whole tile is the first thing a viewer sees as not native.

## Placement

Write the numbers first, then draw. These limits are owner-fixed and repeated by every judge on 2026-12-05.

| Rule | Value |
| --- | --- |
| Safe square | Centred 700 x 700 px, from 162 to 862 on the 1024 canvas |
| Long side of the object box | 650 to 700 px (675 px, about 66 percent, was a good example) |
| Box centre | Within 12 px of the canvas centre (512,512). Examples were 0 to 9 px |
| Margins | Equal in pairs within 5 px |
| Threads | 10 to 12, line 11 to 13 px, pitch 24 to 28 px |
| Silhouette | Check in black on white at 29 px. Check threads as separate lines at 87 px |

- Spindle: the whole drawing is scaled 1.08 about (512,512) after the geometry above.
- Glass coin variant A of the y panel: centre (512,500), radius 305. Composition 1: the coin sits low and right of the middle, with the free upper threads over the rim. The owner said "Доводи композицию 1" (finish composition 1), 2026-12-05. Do not reopen it.
- A band that is 742 px wide broke the square. The fix was about 704 px.
- Hourglass sign size: 255 px (down from about 300) was the z result. The neck was at least 28 px. These numbers belong to a dropped sign.
- Placement scripts print a line with the box and margins and write a guide image (centre cross, a square of 162 to 862, a circle of radius 350). Read the box with `magick ... -format %@ info:`.
- Show several variants of elements and compositions, not one. The owner asked for this on 2026-12-04.

## Deriving Dark and mono layers

1. Draw the light layer first with the light palette. Test it on the light ground and on the dark ground, because Clear and Tinted use it.
2. Draw the dark layer with the dark palette in the same generator, in the same geometry. For the Spindle the dark ink is `#8089F2`, soft `#58A2DE`, lit `#2F7BFF`, teal `#2EE6C5`. Light colours do not simply invert. Glow exists in the dark theme of the app and not in the light theme.
3. Draw the mono layer from the light layer with all stops set to `#FFFFFF`. Replace hue by lightness: Spindle outer threads at alpha 0.9, inner threads at 0.62, lit threads and heads at 1.0. Make the fade 0.85 of the colour fade (`MFADE` 0.85). End the fade at a floor opacity of 0.06, not 0 (`MFLOOR` 0.06), so the mark keeps its extent in tinted renders. The first concept had floor 0.2 and factor 0.6. The white layer must not exceed the lightness that the tint can show.
4. For the coin, make a mono layer for each group. Use a darker face in Clear and Tinted so that the sign and the lip separate. Make the sign a lighter edge pair. A cut-out glyph in a white twin shows threads through the hole, so use a dark glyph on the light twin of the coin.
5. Set `opacity-specializations` as in the table of the Spindle: light layer 1 / dark 0 / tinted 0, dark layer 0 / dark 1 / tinted 0, mono layer 0 / dark 0 / tinted 1.
6. Check that the dark ground has a visible difference. Check that the mono layer is not brighter than the white rim.
7. Render the six appearances at 1024, 180 and 60 px. Compare the Clear and Tinted renders on the same tint.

## Checklist before a drawing goes to a panel or to the owner

Run each item on every changed file and every variant, not only on the first one.

1. Placement: print the box, the centre and the margins. The box is inside the safe square from 162 to 862, the long side is 650 to 700 px and the centre is within 12 px of (512,512).
2. Weight: 10 to 12 threads, line 11 to 13 px, pitch 24 to 28 px, gap not below one line. A different count needs an owner answer for that direction. The Spindle is the stated exception.
3. Threads run edge to edge and behind the coin. No end is inside the canvas near the coin. No end is closer than 24 px to the rim without an overlap of 20 px or a tangent. No thread enters the rim at under 35 degrees.
4. No stair step, no ruler-straight start or end, no equal gaps, no common bearing, no tangle. Ends are on one shallow cut, or are different and faded for the Spindle.
5. Each thread is one smooth path with one gradient. No polyline, no SVG filter, no baked glow, no nested group opacity, no stacked strokes.
6. The coin is frontal, a right cylinder, with a narrow lit lip, one wall in one tone, one soft contact shadow and no second ring. It has no dots, no teeth, no reeding, no notch, no bright single pixel on the rim. The check at 87 and 60 px shows no dotted edge.
7. The sign is struck, not printed, and it is not the first thing the eye sees. Coin first for all readers. No digit, no letter that is not the dollar sign.
8. Colour: Slate ink, azure only on lit threads, teal only at the end of a thread, no mint or green elsewhere, no gold or beige, no saturated ground, no aurora in the ground. No extremist sign: check a new sign against the database of hate symbols before drawing (Othala, Algiz, Tiwaz, Sowilo, Jera, Eiwaz, valknut, triskelion and the sun wheel are out). The owner said on 2026-12-06 about Norse symbols or meaning: "Можно использовать и то и другое – строги правил нет" (both may be used; there are no strict rules). That answer does not lift the check.
9. Render six appearances at 180 and 60 px (and 120, 87, 40 and 29 px for a production candidate). Read Clear and Tinted on the same tint. Look at Tinted dark first.
10. Run the silhouette test: all layers in solid black with `resvg` at 960 px, composite, threshold 40 percent, shrink to 240, 120, 60 and 29 px and a 29 px version enlarged 5 times with `-filter point`.
11. Show one colour at 60, 40 and 29 px. The mass is one form on a colour field and not a hairline band.
12. Put the candidate on a sheet beside a real app screen and a strip of iOS 27 system icons at 150 and 60 px. Add the owner picture or the previous winner as a control. The sheet that goes to the owner is the file that the last judge saw (in 9 of 12 rounds it was not).
13. Name the nearest mark in the app and say how the candidate differs from it. A crop of an app screen is forbidden.
14. Blind readers get neutral file names, no theme and no project path. Report "N of M readers" and no percentages.
15. Ask the owner one question for a sheet of 4 to 6 sketches that differ in silhouette. Build an `.icon` only for the sketch that the owner picks. About 65 documents were built in rounds 1 to 4 of three sessions and none was accepted.

## What was never verified

- No physical iPhone, no iPad, no widget stack, no VoiceOver reading and no other wallpaper or tint was checked for any icon. Home Screen captures exist only for the Spindle, in a Simulator.
- Icon Composer (the app) was not used to import masks, nested group opacity, `clipPath`, radial gradients, 5 groups or files over 40 KB. Only `ictool` rendered them.
- The extent of the Spindle at 40 and 29 px and in Tinted exists only as sheets. No measurement was made.
- Tinted dark contrast of the coin (about 1.15 to 1.17 to 1) was never confirmed as fixed. The proposed `#7A5FD0` on `#4B3A92` was not built.
- The 29 px solid-black silhouette test was not run on the coin rounds. Judges used enlarged 4 times tiles.
- Which lip width is right (thin or 30 px) has no measurement at 60 px.
- The macOS icon (supported platforms `shared`, Dock and Finder look) was never checked in Xcode. `ictool` gave identical PNGs for macOS and iOS (RMSE 0).
- Three Home Screen captures of the Spindle in system dark (Clear, Dark and Tinted style) are byte-identical. The reason (the chosen style did not change the screen) is an inference. The Clear and Tinted captures were taken in system light.
- No log of the built `Info.plist` (`CFBundleAlternateIcons`) exists.
- All panel hex and pixel values are estimates from images.
