# Design

## Context

See proposal.md. Currency already owns pinned minorUnits; the card receives Money
and does no financial arithmetic. Existing content and hero tests are the public
formatting boundaries. The card's motion is a SwiftUI rendering behavior.

## Decisions

- Set explicit fraction precision from Currency in both formatter paths. Keep
  locale-controlled symbols, ordering, grouping, and U+2212. Test independent
  literal expectations for MGA, JPY, EUR, and KWD in English and Russian.
- Include the complete SummaryChip value in the summary view's identity. Its
  existing Hashable conformance includes entity, kind, name, glyph, and color.
  Preserve the existing state/form identity and amount-only update behavior.
- Keep the documented direct generator command and set its executable bit.
  Exercise the actual executable with a temporary synthetic outlined SVG.

## Validation and TDD applicability

Use observed red/green tests at HeroFigure.parts and DifferenceCardContent, then
at the generator command. Do not add a public API solely to inspect SwiftUI
identity. Motion uses source inspection and render checks at DifferenceCard;
appearance has no unit-test red/green cycle. Compare existing Simulator snapshots
without recording. Run check.sh, analyze.sh, and the snapshot lane.

## Boundaries and risks

The card remains a value-driven main-actor view. No stored data, clock, network,
permission, or dependency changes. Keep hidden-state behavior and Reduce Motion.
Static snapshots cannot establish animated transitions or spoken VoiceOver;
record the exact motion inspection and its limits in evidence.md.
