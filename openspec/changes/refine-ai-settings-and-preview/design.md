# Design

## Context

See proposal.md. The route list (`stAiPage`) builds radio cells from the route table with one caption each; the recipient table and the payer table exist. The preview body (`anAiPreviewBody`) renders the sentence with `echip` for the target and plain text for the source, and after Apply renders the locked rows with Saved and the recomputed totals. The hero digit roll (`moRoll`) animates only the Overview heroes; the Saved state's checkmark (`.rec-check`) draws once with `rec-draw`.

## Decisions

- **Short payer words, a second table.** The long payer sentences stay for the review sheet; the route rows use a short payer table ("your API account", "your ChatGPT plan", "your OpenRouter account"), EN and RU. Alternative rejected: shortening the review sheet's words too.
- **Breathing orb, one more canvas.** The device row uses the same orb markup as the runs (`orbCanvas('breathing', 20)`); `orbTarget` prefers the open sheet, so the Settings sheet animates it and the page waits. When not ready, the row keeps the reason and no canvas.
- **A compact roll for the preview totals.** A small helper marks the changed digits of a total the way `moRoll` does and animates them with `moAnimate`; it runs once after Apply from the before values kept on the preview. Under Reduce Motion `moAnimate` does nothing and the text stays final.
- **The check draws once per result.** The result object remembers that it drew, as the provenance footer does.

## Public test boundaries

Rendered markup through the Node harness: the route captions and the device orb by readiness, the two chips in the sentence, the Saved check with its draw class after Apply and its absence on a second render, and the digit markup of a changed total.

## Risks / Trade-offs

- [The settings test pins the old route caption] → changed on purpose and recorded.
