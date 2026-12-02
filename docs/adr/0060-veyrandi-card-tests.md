# 0060. Decisions in VeyrandiCardTests

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### Card tests

- The test runs in the iOS unit lane because the app loads the glyphs on iOS. (`Tests/VeyrandiCardTests/GlyphTests.swift`)
- In a virtual machine a render test draws the card and then cancels before text recognition. Vision cannot load the accurate recognizer there, and the fast level misreads the euro sign and Cyrillic text. A Mac that is not a virtual machine runs the recognition. (`Tests/VeyrandiCardTests/DifferenceRenderSupport.swift`)

### Localization

- The compiled catalog omits English values that equal their key. The test reads the source catalog. (`Tests/VeyrandiCardTests/CatalogTests.swift`)
- A period that ends with the abbreviation dot of the Russian month gets no second dot in the label. (`Tests/VeyrandiCardTests/DifferenceRussianTests.swift`)
- A missing Russian translation falls back to English and shows a Latin word. The test finds such strings. (`Tests/VeyrandiCardTests/DifferenceRussianTests.swift`)
- The test replaces each no-break space with a plain space. The result then does not depend on the locale format. (`Tests/VeyrandiCardTests/LumenFigurePartsTests.swift`)
