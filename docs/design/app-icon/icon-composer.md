# Apple rules, Icon Composer and the renderer

This section holds the Apple rules that apply to the icons of the app, the facts of the Icon Composer document format, and the limits of the renderer. Each limit has a symptom and a fix. The owner rules are in [Owner rules in force](owner-rules.md). The drawing method is in [Drawing technique](technique.md). The pipeline and the install steps are in [Icons in the app and the production pipeline](pipeline.md). The history of each round is in [History of the primary icon](history-primary.md) and [Exploration of the alternate icons](history-alternates.md). The open questions are in [Open points](open-points.md).

The Glass coin (`App/VeyrandiCoin.icon`) and the Plain coin (`App/VeyrandiCoinPlain.icon`) left the app on 2026-12-23. This file still uses them as the measured example of a coin with SVG layers. The commit `164ef65ad` of `main` holds the two documents.

Four kinds of statement appear in this section. Keep them apart.

- Owner decision: a decision of the owner, with the owner's words and the date.
- Tool fact: a behaviour of `ictool`, Icon Composer or the renderer. A script or a render proved it.
- Panel or audit finding: a count or a measurement from a panel, a reader or an audit.
- Inference: a reading of the coordinator. The text says "inference".

## Apple rules that apply

Apple sources named by the research: the Human Interface Guidelines page "App icons" (`developer.apple.com/design/human-interface-guidelines/app-icons`), WWDC25 session 220 (the new look of app icons), WWDC25 session 361 (Icon Composer), the WWDC26 lab session 8012, WWDC17 session 822, Meet with Apple 208, the Apple document "Creating your app icon using Icon Composer", the Apple article "Configuring your app to use alternate app icons" (Xcode 26), and App Review guideline 4.1. The research read the HIG page only through summaries. Nobody read its exact wording in full. Treat each HIG rule below as a reading of a summary until someone checks the page.

| Rule | Reason and source | Status |
| --- | --- | --- |
| Use one concept with a minimal number of shapes. | Glass refraction is very sensitive to the count, size and overlap of shapes. Fine features look busy when the system adds shadows and highlights. WWDC26 lab 8012. | Apple rule |
| Use bold weights and round corners. Avoid thin lines and sharp edges. | Light then travels along the edges. WWDC25 220, the Settings gears example. Apple gives no number. | Apple rule. The number "no stroke narrower than about one twelfth of the canvas" belongs to the research team. |
| Do not bake light into the art. Leave specular highlights, shadows between layers, bevels, blur and glow to the system. | A baked effect is static and conflicts with the dynamic effects. Icon Composer documents say: remove blur, shadow, specular, opacity, translucency and background colours before export, and set them in the tool. | Apple rule |
| Give foreground layers clear edges. | Soft or feathered edges get poor system highlights. The system applies glass to large simple shapes, not to text or thin lines. | Apple rule |
| Export square layers with no rounded mask. | A baked mask hurts the specular highlight and the edges. | Apple rule |
| Prefer a frontal, flatter view to realistic 3D or complex perspective. | Realistic 3D competes with the material. Apple redrew Chess from realistic 3D to a frontal flat view. Perspective is acceptable with a purpose (Preview magnifier). | Apple practice |
| Do not copy standard UI components or app screenshots into the icon. Make a graphic representation of the content. | HIG. The 2026 lab (8012) allows a metaphor that refers to part of the interface. | The reconciliation "borrow one idea or one line quality and redraw it as a new object" is a reading of the research. It is not an Apple rule. |
| Keep the core features in all appearances. Do not swap elements per appearance. | HIG and WWDC25 220. | Apple rule |
| Use a coloured, soft light-to-dark gradient for the ground, not pure black or white. | Apple suggests the System Light and System Dark gradients and colour that lets Default and Dark differ. | Apple has no statement that black is wrong. The reason "glass has nothing to refract" is an inference. |

Apple's own redraws mostly remove things. Messages has one background and one foreground. Podcasts changed a stencil into stacked shapes. Photos has fewer overlapping petals. Home lost its baked shadows and bevels. Contacts moved its tabs inside the shape. Photo Booth now uses the full canvas. Nobody found a total layer count for Apple icons.

One claim failed verification. Several research notes said that Apple advises overlapping shapes "with transparency and blur". The verifier did not find this wording in the HIG, and the HIG demands clear edges. Use translucency only as an accent at a crossing. The "Rand" quote and the "silhouette first" blog claim also failed verification. The research uses the 2026 lab and one cited designer instead.

Practitioner views on glass differ. One designer says the uniform highlight makes light icons fuzzy. A second says every icon gets a glass edge that designers cannot turn off. A third says the mask helps most apps. The attributions of two of these views are not verified. An icon with a dark ground and luminous threads avoids the worst case of the first view. This is an inference.

## Canvas, grid and clearances

- The iPhone, iPad and Mac icon uses a 1024 px canvas. The Apple Watch icon uses 1088 px. Apple gives templates for Figma, Sketch, Photoshop and Illustrator. They include the grid.
- The artwork is square and unmasked. The system adds the rounded mask (the squircle). The corner radius is concentric with the hardware.
- Keep the primary content centred. The foreground need not fill the canvas. Keep the whole mark inside the central grid area with a margin.
- Do not let a shape run to the canvas edge when the mask would clip the idea. Symptom: the art reads as a window on a larger scene (the crop test). Fix: keep the mark inside the grid and give it a clear margin. Exception for an icon with an object: the Glass coin threads run edge to edge and pass behind the coin on purpose, because a thread end inside the canvas reads as a flying coin (measured finding: 18 of 18 readers in the loose-thread round, 2026-12-05). The Spindle has no object, and its thread ends fade inside the canvas. Nothing in the owner statements fixes a general rule for thread ends. That question is open: see [Open points](open-points.md). The drawing rules are in [Drawing technique](technique.md).
- The research placement number for a centred object is a box inside the centred 700 px square (162 to 862 px on both axes). A long side of about 675 px (66 percent) was the measured value of one round. These are working numbers of the research. They are not Apple numbers.
- A placement check reads the box with `magick -format %@ info:` and compares it with a guide image. The guide image shows a centre cross, the 162 to 862 square and a circle of radius 350.
- Watch icons need a centred variant, because the circle crops the corners. The project does not build a watch icon.

## The six appearances and how the system derives them

iOS has six appearances: Default, Dark, Clear light, Clear dark, Tinted light and Tinted dark.

| Appearance | What the document supplies | What the system does |
| --- | --- | --- |
| Default | The light drawing and the light ground. | It draws the glass edge and the shadow of the groups. |
| Dark | The dark drawing and the dark ground. | The same, with dark values. |
| Clear light and Clear dark | One single-colour (mono) drawing. | It derives the glass look from lightness. The glass is pinned and ignores the transparency slider of the system. |
| Tinted light and Tinted dark | The same single-colour drawing. | It keeps only lightness and applies the tint colour of the user. |

- Apple says the Clear and Tinted appearances derive from one grayscale (mono) annotation. Apple generates the variants that you do not provide. Icon Composer shows one layer set for Clear and Tinted.
- Tool fact (2026-12-05): a tinted appearance keeps only lightness. Dark blue or coloured threads vanish there. Fix: give each coloured layer a white twin (see [the white twin](#the-white-twin-for-tinted-appearances)).
- Apple advice for Clear and Tinted: keep at least one foreground element white or near-white, because some tints are light (as light as yellow). Use a wide tonal range. Never rely on colour alone. Design value first and hue second.
- Pitfalls named by the research: a dark tint still looks bad on detailed or low-contrast icons. A vivid colour turns muddy in Dark. A translucent main shape vanishes over a bright wallpaper in Clear. A mono silhouette must carry the mark.
- Panel finding (2026-12-05 to 2026-12-06): Tinted dark is the weakest appearance in every coin round. The dark sign on a dark violet coin drops out at 60 px. A coin close to the ground in value drops out too. Proposed targets from the panels: a coin-to-ground ratio of at least 3:1 and a sign contrast of at least 4.5:1. The research never confirmed that the problem is fixed.
- Tool fact (`ictool`, 2026-12-06): the observed `ictool` renders of the three production documents show the single-colour layer in the Clear appearances. The mechanism is not documented. The rule is to render and look, not to predict. Do not expect a distinct Clear drawing. The Norn-era exports of Clear light and Clear dark looked identical. The research recorded this as a limit of the native export.
- Tool fact (2026-12-06): `ictool` renders Tinted dark without `--tint-color` as a dull violet. A white layer cannot be brighter than the tint colour. Part of every Tinted dark failure is therefore a limit of the engine. Compare tinted renders only with the same tint.
- Audit finding (2026-12-05): the `ictool` Clear and Tinted renders are opaque. They have a placeholder tint and a grey backdrop, because the engine bakes the plate. The audit rendered only the default purple tint. Contrast ratios in these appearances are indicative only. Judge Clear transparency over a real wallpaper on a device.
- Home Screen observation of the Spindle (Simulator, 2026-12-06): all six appearances read as the spindle with a complete bundle and a visible lit end. Tinted light with a teal tint shows white-green threads on a saturated green tile. Tinted dark is fainter than Tinted light. Clear light and Clear dark show white threads on glass tiles. Nobody checked other tints or wallpapers.

## Document structure

An `.icon` document is a folder (a bundle). It holds `icon.json` and an `Assets/` folder. The primary document is `App/VeyrandiCoinBars.icon` (Coin behind glass, one group of PNG pictures, since 2026-12-23). The alternate document is `App/VeyrandiSpindle.icon` (Spindle, SVG layers). Each document has three kinds of top-level key: `groups`, `supported-platforms` and `fill-specializations`.

- A group has `name`, `layers`, `shadow`, `translucency` and `specular`.
- A layer has `name`, `image-name`, `glass` and, when it needs per-appearance visibility, `opacity-specializations`.
- Each layer points to one SVG file in `Assets/`. The SVG is 1024 by 1024 with `viewBox="0 0 1024 1024"`.
- The order in `icon.json` is front first. The first group in `groups` is the top group. The first layer in a group is the top layer. The generator builds back-to-front lists and writes them reversed. The Glass coin lists `04-glyph`, `03-rim`, `02-coin`, `01-threads`.
- The ground is a document fill. It is not a layer. The Spindle, the Glass coin and the Plain coin share the same ground (see the example below). The Coin behind glass has its own values, close to these: `#FBFCFE` to `#E7EAF2` for light and `#141820` to `#07090D` for dark. The display-p3 components of the shared fill, written as hex, are `#F8F9FC` to `#E9EBF2` for light and `#12151B` to `#07090D` for dark. They are the values of the owner decision of 2026-12-05 (see [Owner rules in force](owner-rules.md)). The dark ground is a near-black blue, not pure black, and not violet. The research advised a deep blue-violet ground for Default. The documents do not use it (the documents show this; the reason is an inference).
- Write a colour as `display-p3:r,g,b,a`, with 4 decimals for the generated values. A flat fill is `{"solid": ...}`. A gradient is `{"linear-gradient": [top, bottom]}`.
- `supported-platforms` lists `squares: ["iOS"]` only in all documents. The Mac target still builds the primary icon: on 2026-12-05 Xcode made `VeyrandiCoin.icns` and `ictool` renders it with `--platform macOS` with no error. Nobody inspected a Mac appearance other than the default. Whether Icon Composer needs `macOS` in the list is open. Tool fact (2026-12-05): `ictool` gave identical PNGs for `--platform macOS` and `--platform iOS` (RMSE 0), so only an Xcode build can show the Mac result.
- Never edit `icon.json` by hand when the document came from Icon Composer. The Norn-era documents were changed only in the app (save, close, reopen, export). The December 2026 documents come from a generator script that writes plain SVG layers and `icon.json`. The generator lives only under `.local-output/icon-research/` (local files outside Git, can be absent). No committed source can regenerate the layers. Keep the SVG files and `icon.json` as the source of truth.

### The documents with SVG layers

| Property | Glass coin and Plain coin | Spindle |
| --- | --- | --- |
| `icon.json` size | 6374 bytes. The two files are byte-identical. | 1984 bytes |
| Groups (top first) | `04-glyph`, `03-rim`, `02-coin`, `01-threads` | `01-threads` |
| Layers per group | three: `-mono`, `-D`, `-L` | three: `-mono`, `-D`, `-L` |
| Group `shadow` | `none` at 0.5, except `02-coin`: `neutral` at 0.28 | `none` at 0.5 |
| Group `translucency` | `enabled: false`, value 0.5 | `enabled: false`, value 0.5 |
| Group `specular` | `false` | `false` |
| Layers with `glass: true` | only `02-coin-D` and `02-coin-L` | none |
| Blend-mode keys | none | none |

The Plain coin keeps the threads, coin and rim SVG files byte-identical to the Glass coin. Only the three sign SVG files differ. They are empty placeholders of 354 bytes with gradient definitions and no path.

### Appearance switching with opacity specializations

The documents do not use one document per appearance. Each layer carries `opacity-specializations`. The first entry has no `appearance` key. It is the default value. The other entries name `dark` or `tinted`.

| Layer | Default | `dark` | `tinted` |
| --- | --- | --- | --- |
| `-L` (light drawing) | 1 | 0 | 0 |
| `-D` (dark drawing) | 0 | 1 | 0 |
| `-mono` (white single-colour drawing) | 0 | 0 | 1 |

- Default shows the `-L` layers. Dark shows the `-D` layers. Tinted shows the `-mono` layers.
- Clear light and Clear dark also show the `-mono` layers. Evidence: the `ictool` Clear renders show the white drawing. Inference of the coordinator: the engine applies the `tinted` key to all four Clear and Tinted appearances and never applies the `dark` key to them. No document describes this mechanism. Render each document and look at it.
- Each drawing set (light, dark and mono) is a full drawing. The three sets exist so that each appearance has its own value structure.
- Conflict, two statements. A note of 2026-12-05 says that Clear and Tinted "use the light layers and never the dark ones", so a light mark must also hold on a dark ground. The documents of 2026-12-06 show that Clear and Tinted show the `-mono` layers through the `tinted` key. Both statements agree that the dark key does not apply. The documents and the renders of 2026-12-06 are the stronger evidence for which layer shows. Keep the note of 2026-12-05 as a rule for the light ground: a mark that sits on the light ground must still read when the system puts it on a dark plate.

### The white twin for tinted appearances

- Symptom: a coloured thread layer vanishes in Tinted, because the system keeps only lightness.
- Fix: add a mono twin of each coloured layer. All its stops are `#FFFFFF`. Show it only for `tinted` (opacity 1) and hide the colour layer there. The same twin serves the Clear appearances (observed in the renders; see the note above on the mechanism).
- Lightness replaces hue in the Spindle mono layer. Outer threads use alpha 0.9. Inner threads use 0.62. Lit threads and heads use 1.0. The fade length is 85 percent of the colour fade (`MFADE` 0.85). The fade ends at opacity 0.06 and not at 0, so the mark keeps its extent in tinted renders. The first concept used a floor of 0.2 and a fade factor of 0.6 (`MFLOOR` 0.06 and `MFADE` 0.85 are the final values; checked in `build.py` and in the committed mono SVG).
- Glass coin: the mono sign is white at stop-opacity 0.27. The Clear and Tinted appearances share one layer set. A stronger sign would be louder in Clear. This is the reason why the sign is close to the coin face tone in Tinted dark at 60 px (known gap).

### Fill syntax per appearance

The ground differs per appearance only through `fill-specializations`.

- Write the default entry first, with no `appearance` key. Then write `{"appearance": "dark", "value": ...}`.
- Do not add a top-level `fill` key next to the list. With both keys, the engine ignores the list and the dark fill does not apply. Symptom: the Dark render shows the light ground. Fix: delete the `fill` key and move its value into the first list entry.
- The 2026-12-04 probe `format-test/t1.icon` and its copy `concepts/sample-format.icon` pair `fill` with a dark-only list. The engine ignores that pairing. The tested rule, and the production form, is a `fill-specializations` list with the default entry first and the dark entry second. The three production documents use this form. (The probe files are local research files that can be absent.)
- The Spindle uses `linear-gradient` for both entries. The coin documents use the same fills.

### Annotated example

This is the Spindle document `App/VeyrandiSpindle.icon/icon.json`, shortened. It was checked against the file and against `App/VeyrandiCoin.icon/icon.json`. The comments are not valid JSON. Remove them in a real file. The groups and layers of the Glass coin follow the same pattern.

```
{
  "groups": [                       // first group = top group
    {
      "layers": [                   // first layer = top layer
        {
          "image-name": "01-threads-mono.svg",   // file in Assets/
          "name": "01-threads-mono",
          "glass": false,           // system draws the tile glass; layer stays flat
          "opacity-specializations": [
            { "value": 0 },                         // default
            { "appearance": "dark",   "value": 0 },
            { "appearance": "tinted", "value": 1 }  // Tinted and Clear
          ]
        }
        // 01-threads-D.svg: 0 / dark 1 / tinted 0
        // 01-threads-L.svg: 1 / dark 0 / tinted 0
      ],
      "name": "01-threads",
      "shadow": { "kind": "none", "opacity": 0.5 },
      "translucency": { "enabled": false, "value": 0.5 },
      "specular": false
    }
  ],
  "supported-platforms": { "squares": ["iOS"] },
  "fill-specializations": [         // no top-level "fill" key
    { "value": { "linear-gradient": [
        "display-p3:0.9725,0.9765,0.9882,1.00",
        "display-p3:0.9137,0.9216,0.9490,1.00" ] } },
    { "appearance": "dark", "value": { "linear-gradient": [
        "display-p3:0.0706,0.0824,0.1059,1.00",
        "display-p3:0.0275,0.0353,0.0510,1.00" ] } }
  ]
}
```

In the Glass coin, the group `02-coin` differs: its `shadow` is `{"kind": "neutral", "opacity": 0.28}` and its `-L` and `-D` layers have `"glass": true`.

## Groups, glass, shadow, specular and blend modes

- Apple structure: a background plus foreground layers in groups. The system renders the z-order from back to front. Icon Composer documents give the number four as a bound. The wording is ambiguous: it can mean four groups or four layers per group. One verifier read it as 1 to 4 layers per group. A HIG mirror says about 2 to 5 layers. The research working plan was at most 3 groups and 2 to 4 shapes. The Glass coin has four groups and shows one layer per group in each appearance. The research never settled the question.
- Glass properties (specular, blur, translucency, shadow) are set per group. Each imported layer renders as glass by default. A layer can opt out. To tune different shapes, put them in different groups. Individual mode gives each layer its own highlight and shadow. Combined mode treats the group as one object (a secondary source, not verified on its page).
- Specular modes per group: Off, Automatic, Inside, Outside. Apple advice: Automatic mostly works. Use Inside for a dark foreground on a light ground. Use Outside for a bright shape on a dark ground. If a narrow shape looks pillowy, turn specular off for the group or glass off for the layer. The Calendar numeral is the only Apple example of pillowy highlights. It is not a general minimum width.
- Defaults to start from (practice, not Apple rule): keep refraction, blur and translucency moderate. Normal blend is the default. Plus Lighter or Plus Darker adds vibrancy (Podcasts uses Plus Lighter on a dark ground). A neutral shadow is the safe default. A chromatic shadow suits colour on white.
- Production setting: all groups use `specular: false`, `translucency.enabled: false`, and no blend-mode key. Reason: the layers carry their own light, and the system draws the glass of the tile.
- Glass on a thread layer changes nothing. Test finding (2026-12-06): all 18 renders of the Spindle with `glass: false` and with `glass: true` (1024, 180 and 60 px, six appearances) are byte-identical. Production keeps `glass: false`, `shadow: none`, `specular: false` and translucency off for the Spindle.
- Light-like marks (thread bundles) go into a group with glass off and no shadow. They are light, not a solid body. Put the detail inside a shape so each layer keeps one clean outline for the glass edge.
- Glass coin: only `02-coin-D` and `02-coin-L` use glass. The mono layer, the rim, the sign and the thread layers use no glass.
- Shadow kinds. Tool fact of 2026-12-04: the probe uses `neutral`, `chromatic` and `none`. Tool fact of 2026-12-05 (undated note in the research memory): the valid kinds are `neutral`, `layer-color` and `none`. Chromatic fails. `layer-color` gives a blue halo on the dark ground. Production uses only `neutral` and `none`. Do not use `chromatic` until a render proves it.
- Keys `blur-material`, `refractivity-*` and lighting keys: the engine accepts them and changes nothing in `ictool` renders. Draw each refraction by hand. A y-panel (2026-12-05) found the same: engine refraction showed no visible effect.
- Group `translucency` fades a layer from the top down (iOS 27: only the lower end of a layer). A value of 0.5 on a pale disc shows the layers below softly in all six appearances. Above 0.2 it fades the lower rim of the coin (y-panel, 2026-12-05). A panel advised 0.12 or less for a coin group. Production uses translucency off. Use translucency only as an accent at a crossing.
- Threads seen through a glass face: group translucency gives only a dim blurred ghost. Instead, redraw the bundle in its own layer above the face, clipped by an SVG mask, in a group with glass off. Use opacity 0.85 to 0.9 (0.6 is too dim). A half-pitch shift of the lattice reads as refraction. A drawn copy scaled about 1.18 around the coin centre works. A scale above 1.2 deforms the coin. A shift above about 20 px makes a flying coin (panel finding).
- A seam between two butt-joined glass groups shows. Symptom: a bright or dark line where two groups meet, and the contract forbids such a seam across a continuous shape. Fix: do not butt two glass groups. Make one shape continuous in one layer. For an over-and-under crossing, the back layer holds the whole thread. The front layer repeats only the front part with a faded end. Set the front group to glass off and shadow none. Make crossings from solid layers, never from eraser paths or gaps.
- A bright seam can also come from group-level specular. The Norn Clear dark case (2026-10-15): the neckline outline came from group specular and not from the layer glass. The sample pixel (474,779) was 255 before and 112 after setting Specular Off for the Mono group (medium confidence). A first candidate that turned off only the layer glass did not remove it. Fix: set specular off per group.
- A dark hairline around a coin wall came from glass on the body group in a draft (2026-12-05 note). Fix then: glass off on the body, glass on the rim. The production document has the reverse: glass on the coin body layers and off on the rim layers. The research did not record when or why it changed. The production document is the later state. The reason is open.
- A cut-out glyph in a twin layer shows threads through it. Use a dark glyph on the light twin coin.
- Engine specular on the rim group made beads and one white pixel at 87 and 60 px in a draft. Fix: specular off for that group (the drawn arcs stay). Engine specular on the body made a dark fringe at the coin edge in Clear. Fix: specular off for the body. A white pixel at the lowest point of the rim (6 o'clock) survived one round. The owner forbids notches. Cap the drawn rim specular at about `#C9D2EA`, 40 to 60 percent, with a 3 to 6 px blur, and allow no pixel above `#DCE3F4` within 25 degrees of 6 o'clock.
- Pre-rendered raster light with glass off is a legitimate hybrid for one layer (the Camera and Preview icons, WWDC25 361). A verifier found that only a layer can opt out of glass, not the whole icon, and that evidence for wide use is thin. Treat a painted light layer as an exception. The project uses none.
- Group plan advice of the y-panel (2026-12-05, panel finding, not the production plan; evidence `mark/refine/round-y-panel.txt`, variant A, conflicts and must-avoid lists). At most four groups: (1) the ground and the threads, fixed, glass off, specular off, shadow off, translucency 0; (2) the coin glass body, Liquid Glass on, specular on, neutral shadow 0.20 in light and 0.45 in dark, translucency 0.12; (3) the hourglass sign in its own group with translucency 0, so the specular does not blur its relief; (4) the edge light, a crisp hairline and arcs, glass off, translucency 0, because a translucent group cannot keep an edge crisp. Keep the body opacity at 0.75 or less. Draw no dome highlight across the top half, because it gives a button look. Do not raise the translucency of the body group above 0.2, because the lower rim fades. The panel names a fallback: if the engine specular of group 2 doubles the drawn top arc, switch it off and keep the arcs. The production document has `specular: false` in every group.
- Light as a material (craft research, medium confidence): the light comes from Icon Composer and not from paint. Use an outside specular on a bright strand over a dark ground. Use a neutral shadow in Dark. Test a chromatic shadow in Default: the engine test above found that the kind `chromatic` fails and that `layer-color` gives a blue halo, so check the kind name first. Put a glow in the strand group with the Plus Lighter blend (Podcasts does this on a dark ground; this project never tested it). Use translucency only at a crossing. If a narrow shape looks pillowy, widen it or turn glass off for that layer. Think like a lighting designer and not like a 3D modeller (the Offform view).

## What the renderer supports in SVG layers

Tool facts from tests with `ictool` (2026-12-04 to 2026-12-06).

| Feature in an SVG layer | Result | Symptom or note |
| --- | --- | --- |
| Solid shapes, strokes | Renders | Production base. |
| `linearGradient`, `radialGradient` | Renders | The Glass coin uses both. |
| `stop-opacity`, `fill-opacity` | Renders | The Spindle fade uses `stop-opacity`. |
| `mask` | Renders | The Glass coin `01-threads-mono` layer and the three `04-glyph` layers use one `mask` each. |
| `clipPath` (also nested) | Renders | The three Glass coin `02-coin` layers (D, L and mono) use three `clipPath` elements each. |
| SVG filters (`feGaussianBlur` and others) | Do not render | No blur, no glow. |
| `blur-material`, `refractivity-*`, lighting keys | Accepted, no effect | Draw by hand. |
| `transform` attribute | Not tested as a failure | The Spindle layers have no `transform`. The Glass coin `02-coin` and `04-glyph` layers do use `transform`. The Spindle generator bakes the rotation of an ellipse into the arc commands, so gradients stay in canvas space. |

- Conflict about `clipPath`. A y-panel (2026-12-05) said: do not rely on `clipPath`, because the import may drop it, and keep a pre-clipped geometry copy. The layer-limit notes of 2026-12-04 and 2026-12-05 say `clipPath` renders, also nested. The shipped Glass coin document contains `clipPath` and `mask` elements and renders. The tests and the shipped files are the stronger evidence. The advice of the panel was a caution, not a test.
- The Spindle layers use no filter, no mask and no `clipPath`. They use one path per thread and gradients only.
- Icon Composer cannot blur. Make a soft end as a stroke gradient along the thread. Use one `path` with `stroke="url(#gN)"` and one `linearGradient` with `gradientUnits="userSpaceOnUse"`. Set `x1,y1` at the path start and `x2,y2` at the path end. Use many stops with `stop-opacity`.
- A fading end uses 6 keys per fade with smoothstep alpha `t*t*(3-2t)`. Each arc length converts to a gradient offset by projecting the path point onto the chord from start to end. Clamp the offsets to be non-decreasing and inside 0 to 1. Fade-in is 140 px and fade-out is 170 px in the drawing units of `build.py`, before the scale of 1.08 about the centre. The lit end tail is 190 px. Limit: the projection onto the chord is exact only for a gently curved thread.
- The older route (2026-12-04, "lumen") rendered SVG with `feGaussianBlur` to 1024 px PNG with `resvg` and put PNG layers in the bundle. Later marks write flat SVG layers directly. The Spindle returned to SVG with gradients only. Apple allows PNG only for mesh gradients and raster art.
- Draw an exact ellipse as a path with two arc commands. Bake the rotation into the arc. Build curves as tangent chains so each join is smooth.
- Export rules (Apple): SVG layers, full canvas size so they are already positioned, text converted to outlines, no canvas mask, names numbered back to front. Imported backgrounds must be full-bleed and opaque. The built-in solid and gradient of Icon Composer are usually enough, and the three production documents use them.

## Renderer limits, with symptom and fix

| Limit | Symptom | Fix |
| --- | --- | --- |
| Dark fill syntax. A top-level `fill` next to `fill-specializations`. | The engine ignores the list. The Dark ground does not apply. | Use only `fill-specializations`. Put the default entry first with no `appearance` key. |
| Seam between glass groups. Two butt-joined glass groups. | A visible seam at the join. | Make one continuous shape in one layer. Use the over-and-under method in [Groups, glass, shadow, specular and blend modes](#groups-glass-shadow-specular-and-blend-modes). Set the front group to glass off. |
| Glass on a layer with a soft alpha fade. | Rough artefacts at the faded edge. | Put the fade layer in a group with glass off and shadow none. |
| Hairlines on polyline strokes. A thread built from short segments, or a fade built from many short two-stop strokes. | Hairline seams at every joint. | Draw exact lines and arcs. Use one smooth cubic path per thread and one multi-stop gradient. The Spindle takes every 5th sample of a 4 px resample (a 20 px step) and converts it through Catmull-Rom to Bezier. |
| Stacked stroke halos and stepped fade bands. | Hard edges, or a comb. | Use one radial gradient. Or use nested cumulative mask bands (48 nested bands, each with opacity `(t-prev)/(1-prev)` from smoothstep, so no two bands meet edge to edge). The Spindle uses a per-thread gradient instead. |
| Tinted keeps only lightness. | Blue or dark threads vanish in Tinted. | Add the white twin layer. |
| Tinted dark without `--tint-color`. | A dull violet render. A white layer cannot beat the tint. | Compare only with equal tint. Do not tune the art to this render alone. |
| Pure black. A near-black ground. | The research found no Apple statement that black is wrong. The reason "nothing to refract" is an inference. | The production ground is a near-black blue (`#12151B` to `#07090D`), not `#000000`. The research recommended a deep blue-violet ground and a device comparison in Dark. The comparison never ran. |
| Semi-transparent shapes in Clear and Tinted. | Dots at the ends of overlapping alpha shapes (2026-12-06). A translucent main shape vanishes over a bright wallpaper. | Use one contour per thread. Do not overlap alpha shapes at an end. Keep the main shape opaque. Give the mono layer a floor opacity of 0.06 and not 0. |
| Hole cut in a shape. | In Clear and Tinted the hole fills in solid grey and becomes a stop square (square hole sign, 2026-12-05). | Do not cut a hole in the Glass coin. |
| A cut-out in a twin layer. | Threads show through it. | Use a dark glyph on the light twin. |
| Relief edge 1 px wide. | White specks or dots at 87 px. | Use a 4 px band with a 2 px blur, or two soft copies at 12 to 30 percent tone. |
| Thread head at 60 px. | A ragged stair at the thread head (open in the Glass coin). | Open point. See [Open points](open-points.md). |
| `cmp.sh` and `sheet.sh` helper scripts. | `cmp.sh` hard-codes the scratchpad folder of an old session. `sheet.sh` has an unused width and an unused label helper. | Change the temp folder `T` before reuse. These are local research files that can be absent. |

- Tinted dark behaviour in the Glass coin (known gap): the sign is close to the coin face tone at 60 px. A stronger sign would be louder in Clear.
- No check compares a preview image with its document. See [Icons in the app and the production pipeline](pipeline.md).

## Small sizes

- Render the small sizes at their real pixel size with `ictool --width N --height N`. Do not shrink a 1024 render. A dark fringe at 87 and 60 px in Clear is a resample effect. It is absent in the full-size render. The Lanczos resize of the audit is not the real iOS downscaler.
- Scale for a 1024 canvas: 120 px is 0.117, 87 px is 0.085 and 60 px is 0.0586. One pixel at 60 px is about 17 canvas px. A detail under 1 px at 60 px may stay at low opacity. The mark must read from the main shapes alone.
- Spindle numbers (computed from the generator). The thread stroke is 20.52 px on the canvas. That is 1.2 px at 60, 0.8 px at 40 and 0.58 px at 29. The pitch is 9.7 to 36.7 px after scaling. That is 0.57 to 2.2 px at 60, 0.38 to 1.4 px at 40 and 0.27 to 1.0 px at 29. At 40 and 29 px the threads merge into a soft shape. At 40 px the Default render still shows a leaf-like blue bundle with a teal cap and no countable threads. At 60 px the threads read as stripes. Nobody measured the extent at 40 and 29 px or in tinted appearances. Only render sheets exist.
- Owner decision, 2026-12-05, thread weight "Средний: 10–12 нитей" ("Medium: 10 to 12 threads"), for the coin icons. The decision fixed 10 to 12 threads of 11 to 13 px on the 1024 canvas with a pitch of 24 to 28 px. The gap between two threads never goes below one line width. Measured finding: thinner or denser threads become a flat wedge at 87 px and below. On 2026-12-06 the owner answered "Да, 6–7 нитей" ("Yes, 6 to 7 threads") for the through-glass direction only. The judge panel advice of 3 to 5 thick threads was never adopted by the owner.
- The Spindle uses 11 threads with a weight of 19 px and a pitch of 9 to 34 px in the drawing units of `build.py`. After the scale of 1.08 these are 20.52 px and 9.7 to 36.7 px on the canvas. The owner accepted this drawing as shown (2026-12-06, "Мне нравится этот концепт и реализация", "I like this concept and its realization"), so its look is the contract. The contract text says "about ten" threads and lists thread weight as a permitted difference. The owner decisions are in [Owner rules in force](owner-rules.md). The choice is in [Exploration of the alternate icons](history-alternates.md).
- The silhouette test for a mark: render every layer in solid black with `resvg` at 960 px. Composite them and threshold at 40 percent. Shrink the result to 240, 120, 60 and 29 px. Add a 29 px copy enlarged five times with `-filter point`.
- Judge at the real device size too. Apple names a 29 px size only as an example. The Icon Composer preview can mislead. A forum thread of July 2025 (beta 3) found that zooming the preview to about 6 percent reproduced the blur seen on a device. Apple gave no reply and the cause is not confirmed. One practitioner says that on-device refraction shows aliasing that Apple hides in marketing renders by exporting high resolution and downscaling. Judge refraction on a real device.

## `ictool`

- Tool fact: `xcrun ictool` is not the tool. It is an `actool` shim, and it rejects `--export-image`. Use the binary inside Icon Composer with its full path:

```
"/Applications/Xcode.app/Contents/Applications/Icon Composer.app/Contents/Executables/ictool" <doc>.icon --export-image --output-file <out>.png --platform iOS --rendition <R> --width <N> --height <N> --scale 1
```

- Put the document first in the argument list.
- `R` is one of `Default`, `Dark`, `ClearLight`, `ClearDark`, `TintedLight`, `TintedDark`.
- `--platform macOS` also works for the Mac default export.
- Optional flags named in the research notes: `--tint-color`, `--tint-strength` and `--design-generation 26|27`. The notes list them. No source records a test of their values. The tint test with `--tint-color` for Tinted dark never ran.
- A standalone Icon Composer may sit in `/Applications`. In December 2026 it was older (27.0) than the copy inside Xcode (27.2). Use the copy inside Xcode. The same directory holds a second tool, `icrtool`. No source describes it.
- Production render set for the Spindle: 6 appearances times 7 sizes (1024, 180, 120, 87, 60, 40, 29) gives 42 PNG files with no `ictool` error. Concept rounds render only 1024 px, or 1024, 180 and 60 px (18 files). A re-export from the committed document was byte-equal to the first export (the Default 1024 hashes match).
- Render loop pattern: loop over the six renditions and the size list. Send stdout to `/dev/null` and stderr to a file `err-<R>-<s>.txt`. Print FAIL on a non-zero exit. Delete the error files after a clean run. Count the files with `ls | wc -l` and expect 42. Build scripts of other sessions ran the renders in parallel and asserted exit code 0. Sizes checked for the Glass coin review: 180, 120, 87 and 60 px.
- Preview images for the Settings rows use `--output-file Sources/VeyrandiUI/Resources/AppIcons.xcassets/<Set>.imageset/<Name>@<2|3>x.png --width 60 --height 60 --scale <2|3>`. The sets are `AppIconCoinBars` and `AppIconSpindle`. Export them again after each document change. The CI image has no `ictool`, so no check compares them. See [Icons in the app and the production pipeline](pipeline.md).
- Comparison sheet at 1024: `montage` of the six renders resized to 256 px, tile 6x1, geometry `+8+8`, background `#808080`. Add a row of Default and Dark at 120, 60 and 40 px, and TintedDark and ClearLight at 60 px. Enlarge a 40 px render with `-filter point` to 120 px to see single pixels. The sheet tool is ImageMagick 7 (`magick`). Use the font `/System/Library/Fonts/Supplemental/Arial.ttf` at 22 to 24 pt and a background near `#7a7a7e`.
- The research shell had no PIL. The generators use the Python standard library only and write `icon.json` with `json.dump(indent=2)`. `resvg` renders SVG at a fixed size. `rsvg-convert -w 1024 -h 1024` renders sketches.
- Other tools that read an icon: `xcrun assetutil --info Assets.car` lists the icon entries of a built app (the Glass coin: 43 entries, four layer groups in light, dark and tintable appearances, and twelve vector layers). The built `Info.plist` must show `CFBundlePrimaryIcon` with the name `VeyrandiCoinBars` and `CFBundleAlternateIcons` with `VeyrandiSpindle` only.
- Blind reads, panels and renders at `ictool` fidelity are not a physical-device check. The device icon API gives a 60 pt by 3x image (180 px) without a placeholder. It is not proof of the Home Screen appearance. Nobody saw the Glass coin, the Plain coin or the Spindle on a physical device.
- Icon Composer app behaviour seen in the Norn smoke (2026-10-09, version 27.0 build 129): a Color preset click did not apply through accessibility, but the Kind menu worked. File, Export gives all six iOS appearances. Group controls are Individual, Automatic specular, Blur, Refraction, Translucency and Shadow. The Mono Options control that the Apple guide describes was absent in both copies, so Tinted on/off combinations stayed unverified.

## iOS 27 rendering facts

- Tool and Apple fact: an Icon Composer file made for iOS 26 renders with the new, sharper specular in iOS 27 without a recompile. Apple reduced translucency in its own icons. This is not automatic. Review every icon.
- Translucency now fades only the lower end of a layer. Legacy auto-segmented icons carry more translucency. Rebuild them as Icon Composer documents. Design the main shape opaque and use translucency only at a crossing.
- iOS 27 adds refraction height and strength controls and an inverse refraction. The renderer in `ictool` ignored the refraction keys in the tests above. The project did not test the new controls.
- Reported at beta level only (MacRumors, 2026-06-16, low confidence): iOS 27 puts several distinct glass layers into the art, raises contrast, and appears to remove the tilt shimmer in beta 1 (fixed highlights at the top and bottom edges). Readers also complained of dark specular highlights and dark seams between layers. Do not build an idea on the tilt shimmer.
- Apple's iOS 27 system icons come from a screenshot of the system kept as a local research file. Comparison sheets crop it. Use real system icons as the reference at 150 px and 60 px.
- Home Screen checks on the Simulator (iOS 27.0): create a dedicated Simulator when other sessions own the existing ones, and set the icon style in Home Screen "Customize". Three captures taken "in system dark" are byte-identical. In system dark the chosen style did not change the capture. The Clear and Tinted shots were therefore taken in system light. The cause is an inference. The Simulator and capture steps are in [Icons in the app and the production pipeline](pipeline.md) and [Working method](method.md).

## Facts never verified

- No source records a check of any icon document on a physical iPhone, a signed build, an iPad, a widget stack, VoiceOver or another wallpaper.
- Nobody observed Clear dark, Tinted dark and other tint colours of the Glass coin and the Plain coin on a Simulator. Only `ictool` exports exist.
- Nobody read the HIG page "App icons" word for word.
- The question whether the Apple limit of four counts groups or layers per group is open.
- Whether a pre-rendered light layer with glass off suits a whole mark is open.
- Whether tilt shimmer is gone in iOS 27 is open.
- Whether `supported-platforms` must list `macOS` is open.
- The size of the Spindle extent in tinted appearances is not measured.
- The `Info.plist` listing of `CFBundleAlternateIcons` was read once and no log holds it.
