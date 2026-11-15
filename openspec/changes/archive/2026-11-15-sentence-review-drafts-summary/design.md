# Design

## Context

See proposal.md. `recReviewBody` drew the summary from `recFound` ("Found {count} in your text") or `recFoundSome`. The cards (`recDraftCard`) show the quote in `.rec-src` with a `mark.rec-span` that used the neutral `--fill`. The summary sentence pattern is `.sent`, `.v`, `echip`, and `pn`, as in the AI change preview.

## Decisions

- **One function, `recReviewSummary`.** It takes the live cards, the selected cards, and the open not-understood spans, and returns the sentence markup. The review body only places it.
- **The count word is a connective.** Up to three items, the number is spelled out ("Two expenses") in the secondary color, so the three data figures of DESIGN.md section 4 are the amounts. More than three items use digits for the count and for the rest, and drop the amounts, so the sentence still holds at most three figures. Alternative rejected: amounts for the first two items in the long form (four figures).
- **Nouns by kind.** Expense gives "expense", Income gives "income" ("incomes" in the plural), and any other or mixed kind gives "item". A planned payment, a refund, and a transfer are not named as expenses.
- **The chip is named once.** It appears when every live item has the same non-empty category and no item is a transfer. The Income category adds no chip because the noun already says it. "both", "all", or "in" joins the chip to the sentence.
- **A decision hides the amount.** An amount shows only for a card that is checked and passes the card checks. A person who unchecks a card sees its amount leave the sentence.
- **Not understood is a second sentence.** "1 not understood." follows the first, so the first keeps its three figures.
- **The quote fill is the ring tint.** `color-mix(in srgb, var(--tint) 14%, transparent)` over the card surface. The worst case over every palette and mode (label color on the fill, over each surface in `color-tokens.json`) is 15.2:1 in light, 10.5:1 in dark, 14.8:1 in Increase Contrast light, and 8.2:1 in Increase Contrast dark, above the 4.5:1 and 7:1 floors. No color token changes.
- **No reveal.** The cards keep no animation (DESIGN.md section 10).

## Public test boundaries

Rendered markup through the Node harness: the summary text, its chips and figures, the legend and Selected row, the cases above, hidden mode, Russian, the stylesheet rule of the quote, and the absence of animation on the cards.

## Risks / Trade-offs

- [The sentence grows with long item names] → the names wrap; the amounts do not.
- [Spelled-out counts need a Russian form for each noun] → covered for the three nouns; native code uses the String Catalog plural variations.
