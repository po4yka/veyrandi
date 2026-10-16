# Design

## Context

The active rate is a native button. Its shared summary applies relative `.secondary` styling to a caption HStack, so the button tint reaches both Manual and the date. DESIGN.md lines 536 and 1299 require the canonical secondary caption role and at least 4.5:1 normal text contrast.

## Decisions

Use the existing native save and relaunch journey as the public boundary. Preserve all currency, exact-rate, original-balance, and action assertions. Capture the active combined row, locate Manual and the persisted spoken date separately with the existing exact OCR helper, then measure both actual glyph cores on their observed canvas. The date locator uses the row's spoken suffix after Manual and trims only surrounding accessibility separators. It does not guess the clock date or add a date-calculation contract.

Record both ratios before requiring each to reach 4.5. A missing text leaf or OCR mismatch fails the fixture and is not evidence of the intended color red. No contrast helper, floor, screenshot algorithm, or appearance driver changes are allowed.

Only after the installed native color red is observed, bind the shared metadata HStack to the existing `ShellSecondaryLabel` asset with its module bundle. Keep the active rate tint, date, labels, accessibility combination, font, layout, and financial values intact. The shared component also keeps this role when presented outside a button. No new color values or appearance APIs are needed.

## Risks / Trade-offs

- Native accessibility combines the date with other row text. Verify the exact persisted spoken suffix and capture both the original row and each glyph leaf; missing or ambiguous text remains red.
- An explicit canonical label role changes caption ink in the summary's existing call sites. Inspect the affected installed row and retain the existing rate/persistence assertions.
- The light native flow is the regression boundary. The existing four canonical asset variants remain unchanged; this test does not claim new dark or Increase Contrast runtime acceptance.


## Reference and bounded native deviation

Read docs/design/mockups/root-screens.html and root-screens.handoff.md at Main 0d362b4072373971348d059edde32ea94dec009f. The Settings handoff and stRateManual phrase pair reference manual provenance and its date. This fix preserves the existing native Manual/date wording and geometry. The only deviation addressed is the active Button's relative style inheriting tint rather than the DESIGN.md secondary caption role. Existing canonical ShellSecondaryLabel supplies the role; no mockup geometry or financial example becomes a test oracle. The native light original row and glyph crops establish this boundary. Dark, Increase Contrast, Russian, Reduce Transparency and iPad runtime acceptance are not newly claimed by this bounded test.
