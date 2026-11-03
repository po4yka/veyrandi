# Design

## Decisions

- **Attachments outside the ledger.** An attachment never changes an amount,
  so it lives in its own book store, keyed by the record. Core's `Attachment`
  descriptor holds the opaque reference, type, size, and checksum. The body stays
  inside the SQLite file, so deleting the book's listed stores removes every
  attachment. A restored book starts without attachments.
- **Photos become JPEG.** ImageIO applies the orientation, limits the long side
  to 2,400 pixels, and writes JPEG, which drops location and camera metadata.
- **Hidden mode.** A receipt shows amounts, so hidden mode hides attachments.
- **Estimates are labeled.** The estimate counts 600 overhead tokens, one token
  for every three characters, and the full output limit, rounded up at the fourth
  decimal, from the dated prices of the model list. It is never shown as the
  charge. Reported usage and charge come only from the provider response.
- **Trip link.** The draft carries the trip; after acceptance the link is saved
  through the Overview session, as the form does. A failed link keeps the draft.
- **Unavailable routes.** No request code exists for the three routes; the rows
  cannot be chosen.

## Risks / Trade-offs

- [Attachments are not in the archive] → stated in F-017; an export coverage
  choice is still open.
- [OpenAI and Anthropic model lists have no prices] → the page says that the
  provider account shows the charge.
