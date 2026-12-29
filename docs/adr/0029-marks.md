# 0029. Decisions in Marks

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiUI: Entity marks

- A mark is decoration, and the row names the category. In hidden mode a mark has no color and shows no category. (`Sources/VeyrandiPresentation/Marks/NativeEntityMark.swift`)
- The glass thread is a symbol with two layers: the body of the line is primary and the strip of light is secondary. Hierarchical rendering shows the glass, and monochrome rendering shows a plain line for the chip, the disc, the widgets, and Increase Contrast. It needs no shader and no bitmap. (`Sources/VeyrandiPresentation/Marks/NativeEntityMark.swift`)
- The mark sets the size of a glyph with a font, not with `resizable()`. A resizable symbol fits its ink to the frame, so each glyph gets a different scale and line width. The 24-unit box of a glyph is 0.864 of the font size at the small image scale. (`Sources/VeyrandiPresentation/Marks/NativeEntityMark.swift`)
- The marks of services are outlines in one JSON file, not symbols. A symbol has 27 variants and takes about 21 KB in the compiled catalog, so 300 symbols take about 6 MB. The outlines take 0.9 MB, and 0.3 MB after compression. (`Sources/VeyrandiPresentation/Marks/NativeServiceGlyph.swift`)
- The widget extensions compile the glyph and carry the file of the outlines, as they do with the symbols and the fonts, because they do not link the presentation module. The Upcoming widget then takes 21 MB in place of 16 MB on the Simulator (2026-12-29). (`project.yml`)
- The letter of a service with no drawing is an outline too, because a text in an `Image` that a `Text` holds loses its position. (`Sources/VeyrandiPresentation/Marks/NativeServiceGlyph.swift`)
- A row glyph grows with Dynamic Type to 1.4 times its size, so that it stays in the 40 pt height of the mark. (`Sources/VeyrandiPresentation/Marks/NativeEntityMark.swift`)
- In Upcoming, each mark has the 40 pt width of the planned ring, so that the names of recorded and planned payments start on one line. (`Sources/VeyrandiUI/Overview/NativeOverviewUpcoming.swift`)
