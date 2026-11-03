# Proposal

## Why

The native Add chooser has only Manual entry. DESIGN.md section 6 and the root
handoff (section "Records and entry") define four more methods that end in the
same draft review: Text card, Voice, Receipt or photo, and File import of an
invoice or a bill. The review summary sentence (`sentence-review-drafts-summary`)
and the review of the data to send on a cloud route (`redesign-review-request-envelope`)
exist only in the HTML mockup.

## What Changes

- The Add chooser shows a "With AI" group: Text card, Voice, Receipt or photo,
  and File import. Each method opens a step in the Add sheet.
- Text card: up to 600 characters, Try an example, the data path caption, and
  Analyze.
- Voice: a stage, Start and Stop in the dock, live captions with heard marks on
  the device route, then a Transcript header with Record again, the editable
  transcript, and "Analyze · N heard". Speech runs on the device with
  `SpeechAnalyzer`; audio is not stored or sent.
- Receipt or photo: the document camera or a photo, a crop step with four corner
  handles, and on-device text recognition with Vision.
- File import: a PDF, an image, or a text file up to 10 MB, read on the device
  with PDFKit and Vision. A bank statement goes to Import a bank file.
- Review drafts: one summary sentence, one card per item with its check, values,
  category, the From quote in the tint fill, the reasons that need a decision,
  Edit in form, and Remove; a Not understood group; Saves to; Save selected.
- Review the data to send: on a cloud route that asks for it, a sheet with one
  sentence, Sent and Not sent lists, a share bar, and the exact text, before
  anything is sent.
- An exact parser reads amounts and dates. The on-device model only proposes
  names, kinds, and categories for passages that the parser confirms.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ledger-models`: adds the native assisted entry methods, the draft review, and
  the review of the data to send.

## Impact

New code in `Sources/VeyrandiApplication/Capture`, `Sources/VeyrandiIntegrations/Capture`,
`Sources/VeyrandiUI/Capture`, and `App/NativeCaptureComposition.swift`; the Add
sheet; the String Catalog; three usage descriptions (microphone, speech
recognition, camera). No new dependency, no stored format change, and no
network route: the shipping composition provides no cloud recipient.
