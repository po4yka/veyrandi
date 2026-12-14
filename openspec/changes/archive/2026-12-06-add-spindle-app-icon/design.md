## Context

The owner chose the sketch "Веретено" on 2026-12-06. This is the first accepted drawing of the alternate-icon series, so the look that the owner saw is the contract. The picked picture shows the drawing at 180 px and at 60 px, where the three lit heads merge into one teal cap and the fades look soft. The 1024 px source shows thinner threads and three small dots.

## Decisions

Name the document `App/VeyrandiSpindle.icon`, the case `spindle`, and the preview image set `AppIconSpindle`. The name of the document is the name that the system uses for the alternate icon, so `project.yml` lists it in `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES` after `VeyrandiCoinPlain`. The iOS target includes the folder `App`, so it needs no other entry. The rule `app-icon-set` reads the case names from `NativeAppIcon.swift`, so it needs no change. The row order is the dollar sign, no sign, and the spindle.

Keep the drawing of the picked sketch: the same curve, 11 threads, spans, pitch, violet outer threads (`#5B55C9` light, `#8089F2` dark), azure inner threads (`#3F82C9`, `#58A2DE`), three lit threads that go from violet to azure to teal, and the teal end (`#0B8F7D`, `#2EE6C5`). The owner answered on 2026-12-06, about slate ink or aurora colours: "Можно использовать разные варианты". About mint and green at the lit end of a thread (the question was whether the removal of mint and green applies to the lit end): "нет, для конца нити разрешено". Only these values changed, to make the Home Screen sizes match what the owner saw:

| Value | Sketch | Production | Reason |
| --- | --- | --- | --- |
| Thread weight | 15 px | 19 px | A thread of the sketch is 0.9 px at 60 px; the heavier thread keeps the soft look of the picked picture and sits better beside the bold system icons |
| Scale on the tile | 1 | 1.08 about the tile centre | The mark has the extent that the picked picture shows beside the tile |
| Fade in and out | 110 px and 130 px | 140 px and 170 px | The picked picture shows long soft fades |
| Teal end of a lit thread | 150 px | 190 px | The merged cap of the picked picture |
| Head radius | 0.95 of the weight | 0.85 of the weight | The three heads merge into one cap and do not read as a bead |

Icon Composer cannot blur, so each fade is a stroke gradient along the thread: each thread is one smooth path with one multi-stop linear gradient, with the stops placed at the arc lengths of the fades. A path of cubic curves replaces the polyline of short segments of the sketch.

The document has one group `01-threads` with three layers, `01-threads-L`, `01-threads-D`, and `01-threads-mono`, as the thread group of the coin documents has. The opacity specializations show the light layer in Default, the dark layer in Dark, and the monochrome layer in the tinted appearances. The `ictool` renders of Clear Light and Clear Dark show the single-colour drawing in white: the system uses the tintable layer for the Clear appearances. Glass is off on the layers: the system draws the glass of the tile, and a thin stroke with glass on gives no gain in a test render. There is no painted tile, bevel, or sheen. The field is the gradient of the coin documents.

The single-colour drawing keeps the extent of the bundle. Its fades are 85 % of the colour fades and end at an opacity of 0.06 and not at 0, so the mark does not shrink in the tinted appearances. A lightness order replaces the hue: the outer threads at 0.9, the inner threads at 0.62, and the lit threads and their heads at 1.0.

The previews of the row are exports of the document with `ictool` for the Default appearance at 2x and 3x of the row size, as for the other two icons.

## Risks

A blind evaluation of the sketch on 2026-12-06 named five risks. They are checks of the production render and not verdicts: hairlines that weaken at 60 px (the heavier weight and the sheet at 60 px), fading ends that vanish in the single-colour appearances (the floor opacity of the monochrome layer), a thin look beside the bold system icons (the strip of iOS 27 icons on the same sheet), a reading as a leaf or a feather (the owner chose the drawing, so the drawing stays), and violet outside the app palette (the owner allowed different colour variants, "Можно использовать разные варианты").

Stated limits of the drawing that the owner picked, kept as risks and not as defects of the production render: at 40 px and 29 px the threads merge into a soft shape, the mark is lighter than the filled system icons, and it can read as a leaf or a feather.

The Mac application is not changed: macOS has no alternate icon of an installed application.
