## Contract and scope
DESIGN.md lines 536–538 and the existing summary-card contract require secondary captions and label-colored meaning-changing status words. The reference is `docs/design/mockups/difference-card.html` at bb511fd083c8f28f2a0422009b3ef45de86e7985; `.agents/skills/ios-mockup-implementation/references/component-crosswalk.md` maps this catalog to DifferenceCard. DESIGN.md and the specification decide the color roles.

## Cause and correction
The caption applies the concrete ShellSecondaryLabel color to its composed Text. The interpolated Estimate run currently uses relative `.primary`, which resolves to that enclosing concrete style in the observed render. Set that run to semantic `Color.primary` explicitly. Keep the enclosing canonical caption style.

Incomplete is a separate DifferenceCardHero word, outside captionText. Its actual retained snapshot keeps the hero black. Do not change its source or any other hero to fix the caption. The same estimateWord function also applies when an Incomplete card has an estimated complete side, so that caption receives the same correction.

## Public test boundary
Use the existing installed `DifferenceCardSnapshotTests/testCardEstimate` and `testCardIncomplete` image comparisons. The retained real normal-comparison failure and exact glyph colors establish red. Source checks do not establish visual green. Review a fresh corrected Estimate and Incomplete render before any explicit baseline maintenance; compare normally afterward. Preserve both runtime profiles independently. The parent owns native runs and reviewed baseline maintenance.

## State and platform
This changes a SwiftUI text color only, with no new state, concurrency, platform dependency, privacy surface, or authority. Use a semantic color rather than fixed black or a guessed tint. Keep Dynamic Type, layout, accessibility labels, and motion unchanged.
