# Design

## Context

See proposal.md. The idle page builds a fixed `aisugs` group of two buttons at the top of the conversation. The page is a flex column with a sticky composer at its end. The facts already exist: the week over week comparison (`analysisComparison`), the scope snapshot of the evidence lane (`aieSnapshot`, with the records and the monthly subscription cost), and the ranked categories (`aieCats`).

## Decisions

- **Reuse the answer's facts.** The questions are built from the same snapshot the answer uses, so a figure in a question is a figure the answer can confirm, and hidden mode applies the same rule (no figure). Alternative rejected: a separate list of canned questions per period.
- **Keep the two existing actions.** The first question keeps the `ai-example` action and text, and the change request keeps `ai-example-move`, so the review panel, the P1 tests, and the processing example are unchanged. The computed questions use `ai-ask:<n>` and read their sentence from the render.
- **Anchor with layout, not scrolling.** The group takes the free space above it (`margin-top: auto` inside the flex column) so it sits on the composer at every height; no scroll position is managed.

## Public test boundaries

Rendered markup through the Node harness: the four rows and their actions, the computed sentences against the comparison and the snapshot, the chip, the run started by a computed question, the empty-conversation rule, hidden mode, the week scope fallback, Russian, and the anchoring rule in the stylesheet.

## Risks / Trade-offs

- [The answer does not address a "why" question literally] → accepted for the mockup; the fixture answer is the evidence card for the scope, which is what the question points at.
