# Design

## Context

See proposal.md. `recTextBody` draws the field, a link row (Record again for Voice, Try an example for the Text card), the data-path markup (`recPathMarkup`: the line and a Change route button), the Saves to line, and the dock. The grey capsule shape comes from the rule for standalone `rec-link` actions (R2F-19).

## Decisions

- **A header row, not a fourth line.** Record again moves into a row above the field, with a label at the left. The row is only drawn for the Voice source. Alternative rejected: a trailing control inside the field (it would collide with the text and the masked digits in hidden mode).
- **Text button, not a capsule.** In the header the button drops the capsule fill and keeps the tint color and the 44 pt height. The shared capsule rule stays for Try an example, Change route in other surfaces, and the receipt retake.
- **Split the path markup.** `recPathCaption` is the line with its glyph; `recPathMarkup` adds Change route for the surfaces that keep it (the Text card, the idle Voice stage, the receipt and file methods). The transcript phase draws the caption alone. Change route remains reachable from the unavailable-method explanation (`recWhyBody`) and from Settings.
- **No new color or motion token.** The label uses `--label2`, as the caption does.

## Public test boundaries

Rendered markup through the Node harness: the document order of the header, the field, the caption, the Saves to line, and the dock; the action and label of the button; the glyph; the absence of `rec-fix:route`; the Text card; hidden mode; the cloud route; Russian. The stylesheet text is checked for the 44 pt rule. The harness does not check layout.

## Risks / Trade-offs

- [The Voice sheet has no route shortcut after Stop] → accepted; the person chooses a route before recording, the idle stage keeps Change route, and Settings owns the route.
