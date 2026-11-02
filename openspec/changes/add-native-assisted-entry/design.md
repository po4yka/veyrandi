# Design

## Context

See proposal.md. The Add sheet owns one `NavigationStack`. Manual entry pushes
the form; the new methods push `NativeCaptureFlow` in the same stack.

## Decisions

- **Exact values first.** `NativeCaptureParser` (Application layer, no Apple
  framework) reads amounts as `ExactDecimal` from localized tokens ("4,50",
  "1 234,56", "2,400.00"), dates (ISO, day.month.year, "12 Oct 2026", today,
  yesterday), and currency candidates (ISO codes, symbols, words). An ambiguous
  token gives no amount. A model never supplies an amount or a date.
- **On-device model as a proposal.** `FoundationModelsCaptureExtractor` asks the
  system model for passages, names, income, and a category from the listed
  names. A proposal is used only for a passage in the text, a name in the text,
  and a listed category. A model failure returns the parser result.
- **Decisions on the card.** A card needs a decision for no amount, several
  amounts, a currency other than the account, no date (today is used), or an
  invoice or a bill (Save records it as paid). Such a card starts unchecked. No
  amount or another currency cannot be saved from the review; Edit in form
  opens the ordinary form with an unsaved draft.
- **Save selected.** Each checked card becomes an ordinary entry draft, is
  prepared by `NativeEntryPreparation`, stored before acceptance, and committed
  through `NativeLedgerSession.commit`. A failure stops at that card and keeps its
  draft in Drafts.
- **Summary sentence.** `NativeCaptureReview.summary` gives the count, the noun
  (expense, income, item), up to three names with amounts of checked ready cards,
  the remaining count, one shared category chip (not for income), and the
  not-understood count. `NativeCaptureSummaryText` joins the spans with the
  locale's list connectives.
- **Data envelope.** `NativeCaptureEnvelope` lists what a cloud route sends (the
  text, category names, today's date) and what stays (audio, image, file,
  accounts, balances, other records, location). The sheet and Send read the same
  payload. The shipping composition provides no cloud route; a DEBUG UI test
  argument adds a local test recipient.
- **Privacy.** Audio stays in memory in `SpeechCaptureTranscriber`. Images and
  files are read in memory; the image is not kept with the record. No capture
  text is logged.

## Public test boundaries

Host Swift Testing: parser, review rules, summary sentence (EN and RU), envelope,
and the model merge rule. XCUITest: Text card to Saved, and the cloud route data
review before Send.

## Risks / Trade-offs

- [Speech and camera need a device] → not covered by Simulator tests.
- [An invoice is recorded as paid] → the card says so and starts unchecked;
  planned payments from documents stay open.
- [No attachment] → the receipt image is not kept; F-017 owns attachments.
