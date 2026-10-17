# Design

## Context

See proposal.md. The review body (`aitReviewBody`) already computes the sent rows (category totals, the records of the scope, the extras of the evidence lane, the question) and the excluded rows with reasons and counts (`aitExcluded`). The fact bar of the Insights cards (`anFactBar`) draws a 10 pt neutral track with an ink fill and an accessible label.

## Decisions

- **Reuse the rows and the bar.** The envelope reads the same lists the groups read, so the two never disagree, and draws the share with the existing fact bar. Alternative rejected: a separate illustration (DESIGN.md keeps Paper and flat marks).
- **One sentence, no enumeration.** "{count} with their amounts, dates, and categories go to {recipient}. Everything else stays on this iPhone." The ledger carries the names; the sentence stays short at every text size.
- **Share by kinds, not by bytes.** The fill is sent kinds over all listed kinds; the label says so. Bytes are not known in the mockup and would invent a figure.

## Public test boundaries

Rendered markup through the Node harness: the envelope before the first group, the sentence, the two columns with their names and counts, the fill width, hidden mode, and Russian.

## Risks / Trade-offs

- [The ledger repeats the Sent and Not sent groups] → accepted; the groups keep the reasons and the per-row detail, the ledger is the glance.
