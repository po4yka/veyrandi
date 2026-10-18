# Design

## Context

See proposal.md. The answer section (`anAiAnswer`) builds each claim in `aieClaim`. The citation was a 44 pt button with a grey 20 pt disc drawn by a CSS counter, and it opened the Evidence sheet. `chip(id, text)` already builds the sticker chip of a summary sentence from `chipTone` and the category glyph. `aieSources` already builds the source rows of a claim for the sheet, and `aieRecordRow` is the record row of the sheet and of the Records list.

## Decisions

- **One chip function.** The citation reuses `chip(id, text)`. The category claim passes its category. The other claims pass `uncat`, whose tone is the neutral `--c-uncat` and whose glyph is the neutral dashed circle. Alternative rejected: a second chip style for citations.
- **The number is printed.** The chip prints the number, so the CSS counter is removed. The button keeps its 44 pt target and the chip inside it is not a second control. The accessible name stays on the button.
- **The tap changes meaning, the sheet stays.** The citation action is `aie-cite:<claim>` and toggles the rows. The Evidence sheet keeps `aie-evidence:<claim>` and opens from Show all. The sheet and its focus return are unchanged.
- **One source of rows.** `aieSources` takes a row limit and returns the full count. The inline rows and the sheet cannot disagree. Record claims show record rows. Budget, subscription, and planned claims show their cells.
- **State in `AIE`.** `AIE.cites` is a set of claim IDs. It is cleared when a run starts, when an answer is delivered, and on the review resets. Rendering never writes the result, so history restore and equality checks do not change.
- **Strip in the category Evidence.** The strip is built by the existing `aieStrip` from the result categories and leads the Evidence body of the `rank` claim. Hidden mode keeps no strip, so the empty track of the card is gone too.

## Public test boundaries

Rendered markup and events through the Node harness: the card without a strip, the strip in the category Evidence only, the chip classes, tone, number, and accessible name, the inline rows and Show all for a record claim and a budget claim, collapse, the sheet and focus return, the reset on a new answer, hidden mode, and Russian. Layout and the touch target are not measured by the harness.

## Risks / Trade-offs

- The total claim chip shows a dashed circle glyph, the neutral mark of the app. A dedicated neutral citation glyph is a later visual choice.
- Rows inside the card sit on the card fill. The harness cannot check their contrast or spacing; the handoff lists the browser render as not run.
