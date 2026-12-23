# Study of the icon references

Date: 2026-12-23. Status: a dated research record, not a rule. [Owner rules in force](owner-rules.md) owns the decisions. A number in this file is a measured finding. A sentence that starts with "Inference" is a reading of the author of the study.

Question: what do the references in `~/Downloads/icons_references/` teach about app icon design, and what follows for the Veyrandi icons?

## Answer

- **A strong icon says one thing with one large shape.** Two or three parts are the usual maximum. The best marks put two meanings in one shape: a pigeon that is also a keyhole, a Z that is also an hourglass, two glass sheets whose overlap is the letter L.
- **Glass is worth its cost only when the glass makes the sign.** In the strongest glass icons one bright, solid shape lies under or between the glass, and the glass bends it into the message. Glass as a surface finish adds nothing at 60 px.
- **The shipped Veyrandi icons are quiet in both contrast and colour.** The Glass coin in Default is among the quietest icons of the whole set. The dark appearance is in the normal range of the iOS 27 system icons.
- **The references are not a standard for contrast.** Their median contrast is about 1.4 times the median of the iOS 27 system icons. Compare a Veyrandi icon with the system icons first and with the references second.

## Sources

| Author | Works | Files | Published | Content |
| --- | --- | --- | --- | --- |
| Kubai (Dribbble) | 82 | 83 images | 2026-12-09 to 2026-12-14 | One icon on each image. Concepts for system apps, finals for small apps, and nine sheets of concepts. |
| ktnr (Dribbble) | 64 | 168 images, 37 videos | 2026-04-19 to 2026-12-01 | Series: icon, keyline grid, Dock, Home Screen, notification, appearances. |
| SDYMOON DESIGN (Behance) | 12 | 67 images | 2025-02-04 to 2026-10-22 | Icon collections and complete mascot brands. |

All 355 files were viewed: the images on contact sheets, each video as six frames, and the long boards and the glass icons again at a larger size. The folder is a local file set outside Git and can be absent. Paths below are relative to it. The authors give almost no reasons in words, so the lessons come from the pictures.

## Lessons

### Idea

1. Fuse two meanings in one shape. Examples: Pigeon VPN (`ktnr_dribbble/2026-04-24_app-icon-for-vpn`), NoteZ (`Kubai087_dribbble/2026-12-10_notez-app-icon`), Layerwise (`ktnr_dribbble/2026-09-01_app-logo-design-and-brand-direction`), and the terminal prompt that becomes a face (`ktnr_dribbble/2026-07-06_terminal-app-icon`). An icon that shows only the category (a wallet, a card, an arrow) needs style to be remembered.
2. Reduce from the concept to the final. Kubai shows both for several apps. NoteZ went from a badger to one letter. Do It went from a sheet of concepts to a D cut by a cross. Trackk went from a bee to the notebook itself. CAVN went to five overlapped ovals. In each pair the final has fewer parts and is nearer to the product or the name.
3. Select one of three compositions and commit to it: the tile is the object (camera, calendar, calculator keys), one object on a quiet ground, or one large shape that the edge of the tile cuts. A cut gives scale and character only when the shape stays clear without the missing part (fitness runner, `ktnr_dribbble/2026-04-20_fitness-app-icon-for-women`).

### Form and size

4. Make the mark large. In 29 icons with one mark on a plain ground, the long side of the mark is 73 percent of the tile (median) and 68 to 78 percent in the middle half. The mark covers 31 percent of the tile area (median).
5. Move a mark off the centre only by a visible amount and for a reason. Most measured marks are within 2 percent of the centre. Aethera puts three nodes low and right (`ktnr_dribbble/2026-05-27_ai-platform-a-logo-app-icon-design`), and the empty space becomes part of the sign.
6. Use the keyline grid to check optical size, not to find the idea. The ktnr grid has circles of about 87, 53 and 37 percent of the tile (read by eye). Round marks go to a larger circle than square marks.

### Colour and light

7. Separate by lightness first. Colour is optional: a quarter of the 107 measured tiles are almost neutral (mean Lab chroma below 6).
8. Use one hue family and one small accent. Examples: the orange equals key (`Kubai087_dribbble/2026-12-09_concept-app-icon-for-calculator-keyboard`) and the warm corner of Cromma Code (`Kubai087_dribbble/2026-12-12_cromma-code-app-icon`).
9. Get depth from few cues: a light rim on the tile, one soft contact shadow, and one gradient inside the shape, with the light from above.

### Appearances and context

10. Design the dark and clear appearances. The usual change is simple: the silhouette stays, the ground goes dark, and the colour stays on the mark. Heartly shows it in three tiles (`sdymoondesign_behance/2026-06-03_app-icon-design-dating-app`). MyVinyl shows a complete redesign for it: the new icon drops the coloured stack and crops the record large (`ktnr_dribbble/2026-08-04_myvinyl-app-icon-design`).
11. Judge beside Apple icons. ktnr and SDYMOON usually show an icon in the Dock and on the Home Screen beside system icons, and often in a notification.

## How the glass icons are built

Six icons were examined at a large size: AI Studio (`Kubai087_dribbble/2026-12-12_ai-studio-app-icon`), Layerwise, Mirrors (`ktnr_dribbble/2026-06-15_mirror-app-icon-design-liquid-glass-minimal-design`), Butterfly (`ktnr_dribbble/2026-07-01_ai-platform-logo-ai-platform-app-icon`), Droppy (`ktnr_dribbble/2026-08-14_app-icon-design-droppy-macos-app`) and Quanta (`sdymoondesign_behance/2026-06-26_icon-design`).

- The glass is almost as dark as the ground. The bright part is a solid white or light shape under the glass, not the glass.
- The shape is sharp outside the glass and bent and soft inside it. This change is what tells the viewer that the material is glass.
- The rim is a hairline with uneven light: bright toward the light and almost absent on the other side. An even rim looks like an outline.
- Colour dispersion is short and rare. A warm or a blue touch appears only where a bright shape meets a glass edge. All other parts are neutral.
- Quanta uses no refraction. Thin ellipses of one green lie over each other, each overlap is lighter, and the centre becomes the brightest point.
- Limit for production: `ictool` renders no SVG blur, and the refraction keys change nothing ([Apple rules, Icon Composer and the renderer](icon-composer.md)). The bend, the soft edge and the dispersion must be drawn with shapes and gradients.

## What survives at small sizes

98 tiles of Kubai and ktnr were reduced to 60 and 29 px and read by one reader, who knew the originals. This is not a blind test.

| Result at 29 px | Examples |
| --- | --- |
| Holds | Calculator keys, NoteZ, Do It, Rockshot, bonsai, fitness runner, Flick flame, padlock, Layerwise, black cat |
| The shape holds but the finish is gone | AI Studio (the dispersion disappears), Droppy (the drop is weak and the eyes hold), Mirrors (the play triangle is vague) |
| Fails | Butterfly (the hairline wings disappear and an eye stays), CAVN (five ovals become one cloud), the card and phone (one dark block), and each word, signature, number plate and fine texture |

The common cause of a failure is a message that lives in a hairline, in small text, or in a small step between two near tones.

## Measurements

Method: each tile was cropped to its centre 86 percent. "Contrast" is the standard deviation of Lab lightness with the crop at 25 px, which equals a 29 px tile. "Colour" is the mean Lab chroma. The control is 18 iOS 27 system icons from a local comparison sheet. The three shipped documents were rendered with `ictool` at 512 px. The Plain coin is within 1 unit of the Glass coin in each value. The scripts, the sheets and the values are in `.local-output/icon-research/reference-study`, a local folder that can be absent.

| Set | Contrast | Colour |
| --- | --- | --- |
| 107 reference tiles, median (middle half) | 24.0 (17.9 to 28.5) | 21.6 (6.2 to 36.2) |
| 18 system icons, median (middle half) | 16.7 (13.9 to 25.9) | 24.8 (4.6 to 46.1) |
| Glass coin, Default / Dark | 10.6 / 15.5 | 10.5 / 15.0 |
| Spindle, Default / Dark | 11.8 / 15.7 | 9.2 / 10.4 |
| Glass coin, Clear light / Clear dark | 12.5 / 21.5 | 0 / 0 |
| Spindle, Clear light / Clear dark | 10.2 / 17.8 | 0 / 0 |
| Glass coin, Tinted light / Tinted dark | 14.2 / 7.2 | 49.8 / 23.5 |
| Spindle, Tinted light / Tinted dark | 11.6 / 6.0 | 57.9 / 14.2 |

Low contrast alone is not a fault: Phone has the lowest contrast of the control (7.2) and a very strong colour (74.4). The Glass coin in Default is low in both. Only one of the 18 system icons (Reminders) and 2 of the 107 references are lower in both values.

The step in lightness between the mark and its ground, on the same 0 to 100 scale:

| Mark | Default | Dark | Clear light | Clear dark | Tinted light | Tinted dark |
| --- | --- | --- | --- | --- | --- | --- |
| Coin face (Plain coin) | 21 | 30 | 26 | 45 | 29 | 13 |
| Spindle | 37 | 49 | 29 | 51 | 33 | 16 |

The 29 references with a clean mask have a median step of 48, and 31 to 67 in the middle half. Only 2 of the 29 have a smaller step than the coin in Default. The Tinted dark render uses the default tint of `ictool`, which is dull ([Apple rules, Icon Composer and the renderer](icon-composer.md)).

Size: the Spindle is 64 percent of the tile wide and 41 percent high, and it covers 13 percent of the area. The coin is about 59 percent of the tile, which is about 27 percent of the area.

## What this means for the Veyrandi icons

### The references agree with the current rules

- A standalone mark with its own silhouette, a quiet ground, colour in small areas, and no digit.
- The light theme is weaker than the dark theme, and Tinted dark is the weakest appearance ([Drawing technique](technique.md)). The measurements above give the same order for the Default, Dark and Tinted dark renders of the two marks.
- System icons belong on each comparison sheet. Without the control, this study would have called the Dark coin too weak.

### The references do not agree with the current practice

- Size. The working limit of 650 to 700 px for the long side is 63 to 68 percent of the tile, the lower quarter of the references. That limit is a rule of the coordinator, not of the owner ([Owner rules in force](owner-rules.md)).
- Mass. The Spindle has less than half of the median area. Only Butterfly has less, and Butterfly fails at 29 px.
- Field behind the object. The study found no reference with a field of free curves behind its main object. The nearest are the rays of Raven and the faint construction lines of Rockshot. The owner accepted and froze the threads of the coin, so this is a remark and not a proposal.
- Role of the glass. In the coin the glass is a material: it dims the threads but does not change them. Inference: this is the difference between the coin and the strongest glass references, and it agrees with the owner statement that threads must have behaviour and not be a material.

### Ideas to test, in this order

No idea here is an owner decision. The first two change values only. The last two need a question to the owner before a drawing.

1. Glass coin, Default: make the coin face darker, so that its step from the ground goes from 21 to about 30, the value of the Dark icon. An earlier round proposed a darker face too ([Drawing technique](technique.md)). Keep the calm blue-lavender hue, because the owner rejected a bright blue coin.
2. Glass coin and Spindle, Tinted dark: make the mark lighter. The steps of 13 and 16 are the smallest of all renders.
3. Spindle: a heavier and larger variant for 40 and 29 px. This is already a question for the owner in [Open points](open-points.md).
4. A new alternate icon with one or two solid bright shapes that glass bends into the sign. The earlier lens builds bent bundles of threads, and readers saw an optics diagram. The judges of the flat lens asked for a few very thick threads or a filled lens, and nobody drew either ([Open points](open-points.md)). The glass references support this direction. It conflicts with the rule for thin threads, and the owner closed the role of glass as a separate object, so ask first.

## Do not copy

- Eyes. About 40 of the 107 measured tiles have a face or eyes (count by eye). Two dots give life at low cost, but they are now the default of these authors, and they do not suit the calm tone of the app.
- Sticker outlines, four-point sparkles for AI, purple gradients, and a black tile with a grey rim. Each one appears many times across the set.
- Wallets, cards and trend arrows for finance. The owner rejected obvious objects.
- A scene that needs a large size, such as the vending machine, the desk radio or the detective scene of Clued.
- The protected marks and drawings of these authors. Use the method, not the shapes.

## Limits

- Three authors with a similar taste made the set. It does not represent the App Store, and nothing in it shows downloads, taps or recall.
- Most works are concepts on a ground that the author selected. Real wallpapers were not tested.
- The 107 tiles are not independent. Some show one app in several appearances.
- The contrast value does not know what is mark and what is ground. It ranks icons and does not judge them.
- The size and step values use a mask that was checked by eye. Icons with a diagonal ground, a cut mark or a busy ground gave a wrong mask and were left out.
- The system icons come from a sheet of 148 px tiles, so their values are less exact. Their mark size was not measured.
- No Veyrandi icon was inspected on a device in this study, and no blind reader saw a sheet.
